---
title: "Cells: Organization postgres migration"
status: proposed
creation-date: "2025-01-15"
authors: [ "@pravar" ]
coach: "@jarv"
approvers: [ "@jarv", "@luciezhao" ]
owning-stage: "~devops::tenant scale"
dris: ["@pravar"]
toc_hide: true
---

## Summary

This blueprint outlines the complete strategy for migrating GitLab's organization data from our legacy infrastructure in Google Cloud Platform (GCP) to our new cell architecture running on Amazon Web Services (AWS). We're moving approximately 600GB of PostgreSQL data from a read-only replica of our GCP Patroni cluster to an AWS RDS Aurora instance. The migration leverages AWS Database Migration Service (DMS) and uses a full-load approach, meaning we'll copy all the data once without ongoing synchronization. This is made possible by the cross-cloud VPN connectivity we've already established between GCP and AWS, which provides a secure encrypted tunnel for data transfer.

This document serves as the foundational reference for our first cohort of organization data migration and establishes repeatable patterns that we can apply to subsequent cohorts. We're also evaluating alternative tools like Siphon for future migrations, but DMS is our chosen approach for Cohort 1.

## Goals

Our primary objectives for this migration are:

- Successfully migrate approximately 600GB of PostgreSQL data from the GCP Patroni archived replica to the AWS protocell RDS instance
- Take advantage of the existing cross-cloud VPN infrastructure (specifically the GCP HA VPN connected to AWS Transit Gateway) to securely transfer data
- Achieve a consistent data transfer rate of approximately 5MB per second during the full load phase
- Create a repeatable and well-documented migration pattern that we can use for future cohort migrations
- Validate data integrity both before and after the migration to ensure no data loss or corruption

### Scope

This blueprint covers the following areas:

- How the cross-cloud network is structured (GCP HA VPN connecting to AWS Transit Gateway)
- How we configure AWS DMS to perform the full-load migration
- How we prepare both the source database (GCP archived replica) and target database (AWS Aurora) for migration
- How we monitor the migration process, validate the results, and determine when migration is complete

### Out of Scope

This blueprint does not cover:

- Change Data Capture (CDC) or ongoing replication—this is a one-time migration, not a continuous sync
- Setting up logical replication on the production primary database
- Application-level changes needed for multi-cloud operation
- DNS cutover and how traffic gets routed to the new infrastructure
- Migration of non-PostgreSQL data stores or other databases

## Requirements

For this migration to succeed, we need to meet several key requirements:

**Network and Performance**: We need a minimum of 5 Gbps of sustained throughput between GCP and AWS to move 600GB of data efficiently. The VPN infrastructure must be capable of handling this volume.

**Time Window**: We have a 14-day window to complete the full load migration. This gives us flexibility but also sets a clear deadline.

**Data Integrity**: Every row of data must be accurately transferred. We'll validate that checksums match between source and target to ensure nothing was corrupted or lost during transfer.

**Source Isolation**: The migration must read from an archived replica, never from the production primary database. This ensures we don't impact live traffic or create replication slots on production.

**Security**: All data crossing between clouds must be encrypted using VPN tunnels. No unencrypted data should traverse the internet.

**Monitoring**: We need real-time visibility into migration progress, throughput, and any errors that occur.

**Repeatability**: The process must be well-documented so we can repeat it for subsequent cohorts without reinventing the wheel.

## Non-Goals

We're explicitly not trying to achieve:

- Zero-downtime migration with Change Data Capture (that's a future consideration)
- Bi-directional or ongoing replication between clouds
- Direct migration from the production primary database

---

## Architecture Overview

### Understanding the Migration Flow

Before diving into the technical diagrams, let's understand what happens during the migration at a high level. AWS DMS acts as the orchestrator—it connects to our GCP Patroni archived replica through the VPN tunnel, reads data in parallel from multiple tables, and writes that data into our AWS RDS Aurora instance. The VPN provides the secure encrypted path for all this data to travel between clouds. DMS handles the complexity of reading from the source, transforming the data if needed, and writing to the target in an optimized way.

### High-Level Migration Architecture

This diagram shows the main components involved in the migration and how they communicate:

```mermaid
sequenceDiagram
    participant RDS as AWS RDS
    participant DMS as AWS DMS
    participant VPN as AWS Large Bandwidth VPN/TGW
    participant Patroni as GCP PostgreSQL Patroni Replica
    participant GCPVPN as GCP HA-VPN

    VPN->>GCPVPN: Establish HA-VPN connection
    DMS->>Patroni: Request data migration from readonly replica
    DMS->>RDS: Start data transfer to RDS
    Patroni-->>DMS: Configure data migration
    RDS-->>DMS: Acknowledge data receipt
    DMS->>Patroni: Finish data migration process
    Patroni-->>RDS: Confirm data migrated successfully
```

### Cross-Cloud VPN Architecture

Our network connectivity between GCP and AWS is built on a sophisticated VPN setup. Let me explain what's happening here: GCP's Cloud Router (which uses BGP to manage routing) connects to AWS's Transit Gateway through four separate IPsec tunnels. These tunnels are distributed across two HA VPN interfaces on the GCP side and two Customer Gateways on the AWS side. This redundancy means if one tunnel fails, traffic automatically reroutes through the others. BGP with ECMP (Equal-Cost Multi-Path) routing ensures that traffic is load-balanced across all four tunnels, giving us approximately 1.25 Gbps per tunnel for a total of 5 Gbps aggregate capacity.

```mermaid
sequenceDiagram
    participant CR as GCP Cloud Router<br/>BGP ASN: 65001
    participant IF0 as HA VPN<br/>Interface 0
    participant IF1 as HA VPN<br/>Interface 1
    participant CGW1 as AWS Customer<br/>Gateway 1
    participant CGW2 as AWS Customer<br/>Gateway 2
    participant TGW as AWS Transit Gateway<br/>BGP ASN: 64512

    Note over CR,TGW: Cross-Cloud VPN Architecture<br/>4 IPsec/IKEv2 Tunnels | ~5 Gbps Aggregate

    CR->>IF0: Advertise routes
    CR->>IF1: Advertise routes

    IF0->>CGW1: Tunnel 0 (1.25 Gbps)
    IF0->>CGW2: Tunnel 1 (1.25 Gbps)
    IF1->>CGW1: Tunnel 2 (1.25 Gbps)
    IF1->>CGW2: Tunnel 3 (1.25 Gbps)

    CGW1->>TGW: VPN Attachment
    CGW2->>TGW: VPN Attachment

    Note over IF0,CGW2: ECMP Load Balancing across all tunnels

    TGW-->>CGW1: BGP route exchange
    TGW-->>CGW2: BGP route exchange
    CGW1-->>IF0: Encrypted response path
    CGW2-->>IF0: Encrypted response path
    CGW1-->>IF1: Encrypted response path
    CGW2-->>IF1: Encrypted response path
```

**Key VPN Configuration Details:**

On the GCP side, we have an HA VPN Gateway with a Cloud Router that uses BGP ASN 65001 to advertise routes. On the AWS side, we have a Transit Gateway with BGP ASN 64512 and two Customer Gateways for redundancy. The four tunnels provide high availability—if one fails, the others continue operating. All traffic is encrypted using IKEv2 with AES-256-GCM, which is a strong encryption standard. BGP with ECMP automatically distributes traffic across all available tunnels, so we get the full 5 Gbps capacity.

### AWS DMS Migration Flow

This diagram shows the complete data path from the GCP Patroni replica all the way to the AWS RDS instance. When DMS needs data, it sends a query through the VPN tunnel. The data comes back through the same encrypted tunnel and gets written to RDS. DMS can read from multiple tables in parallel (we're using 16 tables at a time) to maximize throughput. The entire 600GB dataset flows through this path, with DMS handling the orchestration and optimization.

```mermaid
sequenceDiagram
    participant Patroni as Legacy Cell<br/>GCP Patroni Archived Replica
    participant GCPVPC as GCP VPC<br/>gitlab-production
    participant HAVPN as GCP HA VPN<br/>Gateway
    participant Tunnels as IPsec Tunnels<br/>(4x 1.25 Gbps)
    participant TGW as AWS Transit<br/>Gateway
    participant AWSVPC as AWS VPC<br/>cells-prod-vpc
    participant DMS as AWS DMS<br/>dms.c5.9xlarge
    participant RDS as Protocell<br/>AWS RDS PostgreSQL

    Note over Patroni,RDS: Full Load Migration Flow (~600GB)

    DMS->>AWSVPC: Request data from source
    AWSVPC->>TGW: Route to GCP
    TGW->>Tunnels: Encrypted IPsec/IKEv2
    Tunnels->>HAVPN: BGP ECMP routing
    HAVPN->>GCPVPC: Route to Patroni
    GCPVPC->>Patroni: SELECT query

    Patroni-->>GCPVPC: Return rows
    GCPVPC-->>HAVPN: Route response
    HAVPN-->>Tunnels: Encrypted response
    Tunnels-->>TGW: ~5 Gbps aggregate
    TGW-->>AWSVPC: Route to DMS
    AWSVPC-->>DMS: Data payload

    DMS->>RDS: Bulk INSERT
    RDS-->>DMS: Acknowledge

    Note over DMS,RDS: Parallel load: 16 tables<br/>Throughput: 7-8 MB/s
```

---

## Design and Implementation Details

### Source Database: Archived Replica

We're not migrating directly from our production primary database. Instead, we create an archived replica—essentially a read-only copy of the database at a specific point in time. This approach has several important benefits. First, it completely isolates the migration traffic from production workloads, so our live systems aren't affected by the heavy I/O of reading 600GB of data. Second, we don't need to create replication slots on the production primary, which can cause performance issues. Third, we get a consistent snapshot of the data at a specific moment, which makes validation easier.

The archived replica is created from a point-in-time snapshot of the production database. It runs on Cloud SQL PostgreSQL 14 with a custom instance type that has plenty of memory to handle the read workload. The storage is about 1TB of SSD, and it sits in a private network within the GCP VPC. Only the DMS migration user has access to this replica, and that user has read-only permissions.

### Target Database: AWS Aurora PostgreSQL

Our target is an Aurora PostgreSQL cluster running on AWS. Aurora is a managed database service that provides high availability and automatic scaling. We're using PostgreSQL 14.x to match our source version. The instance class is db.r6g.4xlarge, which gives us plenty of compute and memory to handle the bulk inserts from DMS. Aurora's storage auto-scales, so we don't need to pre-allocate all 600GB upfront. We've enabled Multi-AZ deployment for high availability, and the cluster sits in private subnets within our cells-prod-vpc.

### DMS Task Configuration

The DMS task is where we define how the migration should work. We're using a full-load migration type because this is a one-time copy with no ongoing replication. We configure DMS to load up to 16 tables in parallel, which maximizes throughput while staying within the resource limits of our DMS instance (a c5.9xlarge). For large objects (LOBs) like text fields, we use limited mode with a 64KB threshold—this balances performance with proper handling of large data. We enable batch apply, which groups multiple inserts together for better write performance. The target table preparation is set to DO_NOTHING because we pre-create the schema using pg_dump before the migration starts. Finally, we set the commit rate to 50,000 rows, which is optimized for bulk inserts.

### Pre-Migration Checklist

Before we start the migration, we need to prepare both the source and target databases, as well as verify the network is ready.

**On the Source (GCP Patroni archived replica):**

First, we create the archived replica from a production snapshot. This gives us a consistent point-in-time copy of the data. Next, we create a dedicated DMS migration user with SELECT permissions on all tables—this user should have minimal privileges for security. We verify that the DMS instance can actually reach the replica through the VPN tunnel by testing the connection. Finally, we document the row counts for all tables so we can validate that the same number of rows made it to the target.

**On the Target (AWS Protocell RDS):**

We create the Aurora cluster in the target VPC with the appropriate security groups and subnet configuration. Before DMS starts writing data, we pre-create the schema using pg_dump with the -s flag (schema only) from the source database. This ensures the table structure, indexes, and constraints are already in place. We disable foreign key constraints and triggers during the migration because they can slow down bulk inserts and cause errors if data arrives out of order. We create a DMS migration user with write permissions on all tables.

**Network Verification:**

We verify that all four VPN tunnels are in the UP state. We check that BGP routes are being advertised correctly from both sides. We run iperf3 to test the actual bandwidth available—we're targeting 5 Gbps. Finally, we confirm that the DMS instance can reach both the source and target databases by testing connections.

---

## DMS Pre-Migration Assessment

Before we commit to running the full migration, we need to conduct a thorough assessment to identify potential issues and validate our assumptions. This assessment phase is critical for de-risking the migration and ensuring we have a smooth execution.

### Database Analysis

We start by analyzing the source database structure and content to understand what we're working with. We need to get the total size of the database and understand how it's distributed across tables. Some tables might be very large and could become bottlenecks, while others might be small and quick to migrate. We identify tables with large objects (LOBs) like text fields or binary data, as these require special handling in DMS and can impact throughput.

We check for any unusual PostgreSQL-specific data types or features that might not migrate cleanly to Aurora. For example, certain extensions or custom types might need special handling. We look for tables with millions of rows that might take a long time to migrate individually. We run queries to get exact row counts for every table, which gives us a baseline for validation after the migration completes.

We also check for tables without a primary key, as DMS prefers tables to have a primary key for efficient migration. If we find such tables, we need to plan how to handle them. We identify any foreign key relationships and understand the dependency order, in case we need to migrate tables in a specific sequence or disable constraints during migration.

### Network Assessment

We validate that the VPN infrastructure is ready for the migration workload by running several tests. We test the bandwidth between GCP and AWS using iperf3 or similar tools to confirm we can achieve the 5 Gbps target. If we can't hit this target, we need to investigate why and potentially upgrade the VPN or adjust our migration strategy.

We check the latency of the VPN connection—high latency can reduce throughput and cause timeouts. We verify that all four VPN tunnels are active and that BGP is properly advertising routes from both sides. We test the connection from the DMS instance to both the source and target databases to ensure there are no firewall or security group issues blocking the migration.

We also check for any network bottlenecks on the GCP side (like the Patroni replica's network interface) and on the AWS side (like the RDS instance's network interface). We verify that the DMS instance itself has sufficient network bandwidth and isn't constrained by its instance type. If we find any bottlenecks, we plan to upgrade resources or adjust the migration strategy.

### DMS Configuration Validation

We create a test DMS task that migrates a small subset of data (maybe one or two tables) to validate our configuration before committing to the full migration. This test run helps us identify any issues with the DMS task settings, connection problems, or data type incompatibilities early on.

We check that the DMS instance can successfully connect to both source and target databases. We verify that data is being transferred at the expected throughput rate. We validate that the data arriving at the target matches the source by comparing row counts and running checksums on a sample of rows.

We test the DMS task with different parallelism settings (number of tables loaded in parallel) to find the optimal configuration that maximizes throughput without overwhelming either the source or target database. We check how DMS handles large tables and LOBs to ensure they're being transferred correctly. We verify that the target database can keep up with the write rate from DMS and isn't becoming a bottleneck.

### Source Database Preparation

We verify that the archived replica is in good health and has sufficient resources (CPU, memory, disk I/O) to handle the read workload from DMS. If the replica is underpowered, it could become a bottleneck and slow down the entire migration.

We check that the replica is fully caught up with the primary (if it's a streaming replica) or that it's a consistent snapshot (if it's a point-in-time copy). We need to ensure we're migrating a consistent view of the data, not a partial or corrupted snapshot.

We verify that the DMS migration user exists and has the correct permissions. We check for any locks or long-running transactions that might block the migration. If there are long-running transactions, we need to wait for them to complete or plan to kill them before starting the migration.

We also verify that the source database has sufficient free disk space and that there are no maintenance operations (like VACUUM or ANALYZE) scheduled during the migration window. These operations could interfere with the migration and slow it down.

### Target Database Preparation

We verify that the Aurora cluster is healthy and has sufficient resources to handle the write workload. We check that the schema has been pre-created correctly using pg_dump. We verify that foreign key constraints and triggers are disabled as planned.

We check that the DMS migration user exists and has the correct permissions. We verify that the target database has sufficient free disk space for the incoming 600GB of data. We also check the Aurora cluster's parameter group settings to ensure they're optimized for bulk inserts (things like shared_buffers, maintenance_work_mem, etc.).

We run a test to ensure the target database can accept connections from the DMS instance and that there are no firewall or security group issues.

### Data Validation Planning

We plan how we'll validate the data after the migration completes. We identify which tables are critical and need 100% validation versus which tables can be spot-checked. For critical tables, we plan to run row count queries on both source and target to ensure the same number of rows migrated.

We plan to run checksum queries on large tables to ensure data integrity. We identify any tables with timestamps or sequences that might have changed during migration and plan how to handle those. We also plan for any application-level validation that might be needed—for example, if there are business rules about data consistency that we should verify.

### Risk Identification and Mitigation

During the assessment, we identify potential risks and plan mitigations for each:

**Large tables taking too long**: If a single table is very large, it might become a bottleneck. We plan to increase parallelism or adjust DMS settings to handle it more efficiently.

**Network bandwidth insufficient**: If our tests show we can't achieve 5 Gbps, we plan to upgrade the VPN or DMS instance before starting the migration.

**Data type incompatibilities**: If we find PostgreSQL-specific data types that don't migrate cleanly, we plan how to handle them (transform them, use custom converters, etc.).

**Foreign key constraint violations**: If data arrives out of order and violates constraints, we plan to disable constraints during migration and re-enable them after.

**Disk space issues**: If the target database runs out of space during migration, we plan to increase Aurora storage or migrate in batches.

**Source database performance degradation**: If the read workload from DMS impacts production, we plan to throttle the migration or run it during off-peak hours.

---

## Validation Strategy

### During Migration

While the migration is running, we continuously monitor the DMS CloudWatch metrics to track progress. We watch the throughput (rows per second and MB per second) to ensure we're on track to complete within the 14-day window. We monitor latency to detect any network issues. We watch for any table failures or errors that might indicate data corruption or connectivity issues. We set up CloudWatch alarms to alert us immediately if throughput drops below expected levels or if any errors occur.

We track which tables have completed and which are still in progress. If a table fails, DMS can usually restart from where it left off, but we need to monitor this carefully. We also monitor the source and target databases to ensure they're not becoming bottlenecks or running out of resources.

### Post-Migration

After the migration completes, we run comprehensive validation queries to ensure data integrity.

First, we run row count validation on both source and target:

```sql
-- Row count validation (run on both source and target)
SELECT schemaname, relname, n_live_tup 
FROM pg_stat_user_tables 
ORDER BY n_live_tup DESC;
```

This query shows us the number of live rows in each table. If the counts match between source and target, we know the migration was successful.

For large tables, we run checksum validation to ensure the data wasn't corrupted:

```sql
-- Checksum validation (sample large tables)
SELECT md5(string_agg(md5(t::text), '')) 
FROM (SELECT * FROM table_name ORDER BY id LIMIT 100000) t;
```

This query computes a checksum of the data. If the checksums match between source and target, we know the data is identical.

We also run application-level validation to ensure the data makes sense from a business perspective. For example, we might check that all foreign key relationships are intact, that sequences are at the correct values, and that any computed columns or views return the expected results.

### Monitoring

We track several key metrics throughout the migration:

**FullLoadThroughputRowsSource**: This metric shows how many rows per second DMS is reading from the source. We expect this to be at least 1000 rows/sec. If it drops below this, we investigate for network or source database issues.

**FullLoadThroughputRowsTarget**: This metric shows how many rows per second DMS is writing to the target. We expect this to match the source throughput. If it's lower, the target database might be the bottleneck.

**VPN Tunnel Status**: We monitor the status of all four VPN tunnels. If any tunnel goes DOWN, we investigate immediately and may need to restart the migration.

**DMS Task Status**: We monitor the overall status of the DMS task. If it enters an error state, we investigate and may need to restart.

**Network Throughput**: We monitor the actual network throughput between GCP and AWS to ensure we're achieving the expected 5 Gbps.

### Rollback Strategy

If something goes wrong during the migration, we have a clear rollback strategy. The source database (production primary and archived replica) remains completely untouched, so we can always re-run the migration. The target Aurora cluster can be dropped and recreated if needed. Since this is a full-load migration from an archived replica, we can restart from scratch without any issues. There's no ongoing replication to worry about, so rollback is straightforward.

---

## Security Considerations

Security is paramount when moving data between clouds. All cross-cloud traffic is encrypted using IPsec VPN tunnels with IKEv2 and AES-256-GCM encryption. The DMS instance runs in a private subnet with no public internet access, so it can only reach the source and target through the VPN. Database credentials are stored securely in AWS Secrets Manager on the AWS side and GCP Secret Manager on the GCP side. The DMS migration user has minimal required permissions—read-only on the source and write-only on the target. We don't use the production database credentials; instead, we create dedicated migration users with limited privileges.

We also ensure that the archived replica is isolated from production traffic and that only the DMS instance can access it. We monitor all access to the migration user accounts to detect any unauthorized activity.

---

## Risk Assessment

We've identified several potential risks and planned mitigations for each:

**VPN Tunnel Failure**: While unlikely, a VPN tunnel could fail during migration. We've mitigated this by building four tunnels across two interfaces with automatic failover. If one tunnel fails, traffic automatically reroutes through the others.

**DMS Task Failure**: The DMS task could fail due to a network issue, resource constraint, or data problem. We've mitigated this by designing the task to be restartable from the last checkpoint. If a table fails, we can often recover just that table without re-running the entire migration.

**Insufficient Network Bandwidth**: If the VPN can't deliver 5 Gbps, the migration will take longer than expected. We've mitigated this by pre-validating the bandwidth with iperf3 and having the option to upgrade the VPN or DMS instance if needed.

**Data Integrity Issues**: If data is corrupted during transfer, we'll catch it during validation. We've mitigated this by using strong encryption, validating checksums, and having a clear rollback strategy.

**Migration Exceeds Time Window**: If the migration takes longer than 14 days, we might miss our deadline. We've mitigated this by tuning DMS for maximum throughput, pre-validating the network, and having the option to increase parallelism or upgrade resources.

---

## Future Considerations

This migration establishes a pattern that we'll reuse for subsequent cohorts. We're planning to build Terraform modules that automate the creation of DMS tasks, making it faster and easier to migrate future cohorts. We're also evaluating Siphon as an alternative migration tool for some cohorts, as it might offer better performance or features for certain scenarios.

If future migrations require near-zero downtime, we can implement Change Data Capture (CDC) to continuously replicate changes from the source to the target. This would allow us to minimize the downtime window to just the final cutover.

For very large migrations, we might consider upgrading to AWS Dedicated Interconnect, which provides higher bandwidth and lower latency than VPN.

---

## References

- [AWS DMS Best Practices](https://docs.aws.amazon.com/dms/latest/userguide/CHAP_BestPractices.html)
- [GCP HA VPN Documentation](https://cloud.google.com/network-connectivity/docs/vpn/concepts/ha-vpn)
- [AWS Transit Gateway Documentation](https://docs.aws.amazon.com/vpc/latest/tgw/what-is-transit-gateway.html)
- Internal: Migration POC Results (https://gitlab.com/gitlab-com/gl-infra/tenant-scale/tenant-services/team/-/issues/329)
- Internal: Cross-cloud peering VPN Setup (https://gitlab.com/gitlab-com/gl-infra/tenant-scale/tenant-services/team/-/issues/335)
