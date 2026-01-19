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

This blueprint defines the infrastructure and methodology for migrating GitLab organization data (~600GB Cohort 1 PostgreSQL database) from legacy cell (patroni cluster in GCP) to protocell(RDS in AWS) using AWS Database Migration Service (DMS). The migration uses a **full-load only** approach from an archived replica, leveraging cross-cloud VPN connectivity established between GCP and AWS.

This document serves as the foundational reference for Cohort 1 organization data migration and establishes patterns for subsequent cohort migrations.

## Goals

- Migrate ~600GB PostgreSQL database from GCP patroni cluster archived replica to AWS protocell RDS PostgreSQL
- Leverage existing cross-cloud VPN infrastructure (GCP HA VPN <> AWS Transit Gateway)
- Achieve consistent migration throughput of ~5MB/s during full load
- Provide a repeatable migration pattern for future cohort migrations(we are also evaluating [Siphon](https://gitlab.com/gitlab-com/content-sites/handbook/-/blob/main/content/handbook/engineering/architecture/design-documents/siphon/_index.md) for other Cohort migrations as we write).
- Ensure data integrity with pre and post-migration validation

### Scope

This document covers:

- Cross-cloud network architecture overview (GCP HA VPN <> AWS Transit Gateway)
- AWS DMS configuration for full-load migration
- Source (GCP archived replica) and target (AWS Aurora) database preparation
- Migration monitoring, validation, and completion criteria

### Out of Scope

- Change Data Capture (CDC) or ongoing replication—this is a one-time full load migration
- Logical replication configuration on the primary database
- Application-level changes required for multi-cloud operation
- DNS cutover and traffic routing strategies
- Migration of non-PostgreSQL data stores

## Requirements

| Requirement | Description | Priority |
|-------------|-------------|----------|
| Network Bandwidth | Minimum 5 Gbps sustained throughput between GCP and AWS | High |
| Migration Window | Complete full load within 14-day window | High |
| Data Integrity | Validation checksums match between source and target | High |
| Source Isolation | Migration reads from archived replica, not production primary | High |
| Security | All cross-cloud traffic encrypted via VPN tunnels | High |
| Monitoring | Real-time visibility into migration progress and throughput | High |
| Repeatability | Documented runbooks for subsequent cohort migrations | Medium |

## Non-Goals

- Zero-downtime migration with CDC
- Bi-directional or ongoing replication
- Direct migration from production primary database

---

## Architecture Overview

### High-Level Migration Architecture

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

- **GCP Side**: HA VPN Gateway with Cloud Router (BGP ASN 65001)
- **AWS Side**: Transit Gateway with 2 Customer Gateways (BGP ASN 64512)
- **Redundancy**: 4 tunnels across 2 interfaces for high availability
- **Routing**: BGP with ECMP for automatic failover and load distribution
- **Encryption**: IKEv2 with AES-256-GCM

### AWS DMS Migration Flow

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

The migration source is an **Patroni archived replica** created from a point-in-time snapshot of the production database. This approach:

- **Isolates migration traffic** from production workloads
- **Eliminates impact** on primary database performance
- **Provides a consistent snapshot** for migration
- **Avoids need for replication slots** on production primary

**Archived Replica Specifications:**

| Attribute | Value |
|-----------|-------|
| Database Engine | Cloud SQL PostgreSQL 14 |
| Instance Type | db-custom (high memory) |
| Storage | ~1 TB SSD |
| Network | Private IP in gitlab-production VPC |
| Access | Read-only, DMS migration user only |

### Target Database: AWS Aurora PostgreSQL

**Aurora Cluster Specifications:**

| Attribute | Value |
|-----------|-------|
| Engine | Aurora PostgreSQL 14.x |
| Instance Class | db.r6g.4xlarge |
| Storage | Aurora auto-scaling |
| Multi-AZ | Enabled |
| Network | Private subnets in cells-prod-vpc |

### DMS Task Configuration

**Key Settings for Full Load:**

| Setting | Value | Rationale |
|---------|-------|-----------|
| Migration Type | `full-load` | One-time migration, no CDC required |
| Max Tables to Load | 16 | Maximize parallelism within instance limits |
| LOB Mode | Limited (64KB) | Balance performance with LOB handling |
| Batch Apply | Enabled | Improved write performance |
| Target Table Prep | DO_NOTHING | Schema pre-created via pg_dump |
| Commit Rate | 50000 | Optimized for bulk inserts |

### Pre-Migration Checklist

**Source (GCP Patroni archived replica):**

- [ ] Create archived replica from production snapshot
- [ ] Create DMS migration user with SELECT permissions
- [ ] Verify network connectivity from DMS to replica via VPN
- [ ] Document row counts for all tables

**Target (AWS Protocell RDS):**

- [ ] Create Aurora cluster in target VPC
- [ ] Pre-create schema using `pg_dump -s` from source
- [ ] Disable foreign key constraints
- [ ] Disable triggers
- [ ] Create DMS migration user with write permissions

**Network:**

- [ ] Verify VPN tunnel status (all 4 tunnels UP)
- [ ] Validate BGP routes are advertised correctly
- [ ] Test bandwidth with iperf3 (target: 5 Gbps)
- [ ] Confirm DMS instance can reach both endpoints

### Validation Strategy

**During Migration:**

- Monitor DMS CloudWatch metrics (throughput, latency, errors)
- Track table completion status via DMS console
- Alert on any table failures or errors

**Post-Migration:**

```sql
-- Row count validation (run on both source and target)
SELECT schemaname, relname, n_live_tup 
FROM pg_stat_user_tables 
ORDER BY n_live_tup DESC;

-- Checksum validation (sample large tables)
SELECT md5(string_agg(md5(t::text), '')) 
FROM (SELECT * FROM table_name ORDER BY id LIMIT 100000) t;
```

### Monitoring

**Key Metrics to Track:**

| Metric | Source | Alert Threshold |
|--------|--------|-----------------|
| CDCLatencySource | DMS CloudWatch | N/A (full load only) |
| FullLoadThroughputRowsSource | DMS CloudWatch | < 1000 rows/sec |
| FullLoadThroughputRowsTarget | DMS CloudWatch | < 1000 rows/sec |
| VPN Tunnel Status | GCP/AWS Console | Any tunnel DOWN |

### Rollback Strategy

Since this is a full-load migration from an archived replica:

- **Source remains intact**: Production primary and archived replica unaffected
- **Target can be recreated**: Drop and recreate protocell rds cluster if needed
- **Re-run migration**: Full load can be restarted from scratch

### Security Considerations

- All cross-cloud traffic encrypted via IPsec VPN tunnels
- Database credentials stored in AWS Secrets Manager / GCP Secret Manager
- DMS instance in private subnet, no public access
- Migration users have minimal required permissions

---

## Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| VPN tunnel failure | Low | Medium | 4-tunnel redundancy with automatic failover |
| DMS task failure | Medium | Medium | Restart from last checkpoint, table-level recovery |
| Network bandwidth insufficient | Low | High | Pre-validated 5 Gbps capacity |
| Data integrity issues | Low | High | Row count and checksum validation |
| Migration exceeds time window | Medium | Medium | Parallel load tuning, bandwidth upgrade option |

---

## Future Considerations

- **Cohort 2+ migrations**: Reuse this infrastructure and runbooks
- **Bandwidth upgrade**: Evaluate Dedicated Interconnect for larger migrations
- **Automation**: Build Terraform modules for repeatable DMS task creation
- **CDC capability**: If future migrations require near-zero downtime, implement logical replication

---

## References

- [AWS DMS Best Practices](https://docs.aws.amazon.com/dms/latest/userguide/CHAP_BestPractices.html)
- [GCP HA VPN Documentation](https://cloud.google.com/network-connectivity/docs/vpn/concepts/ha-vpn)
- [AWS Transit Gateway Documentation](https://docs.aws.amazon.com/vpc/latest/tgw/what-is-transit-gateway.html)
- Internal: Migration POC Results (https://gitlab.com/gitlab-com/gl-infra/tenant-scale/tenant-services/team/-/issues/329)
- Internal: Cross-cloud peering VPN Setup (https://gitlab.com/gitlab-com/gl-infra/tenant-scale/tenant-services/team/-/issues/335)
