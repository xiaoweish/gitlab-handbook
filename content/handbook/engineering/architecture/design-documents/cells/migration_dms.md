---
title: "Cells: Organization postgres migration"
status: proposed
creation-date: "2025-01-15"
authors: [ "@pravar" ]
coach: "@jarv"
approvers: [ "@jarv", "@luciezhao"" ]
owning-stage: "~devops::tenant scale"
dris: ["@pravar"]
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This blueprint defines the infrastructure and methodology for migrating GitLab organization data (~600GB Cohort 1 PostgreSQL database) from legacy cell (patroni cluster in GCP) to protocell(RDS in AWS) using AWS Database Migration Service (DMS). The migration uses a **full-load only** approach from an archived replica, leveraging cross-cloud VPN connectivity established between GCP and AWS.

This document serves as the foundational reference for Cohort 1 organization data migration and establishes patterns for subsequent cohort migrations.

## Goals

- Migrate ~600GB PostgreSQL database from GCP patroni cluster archived replica to AWS protocell RDS PostgreSQL
- Leverage existing cross-cloud VPN infrastructure (GCP HA VPN ↔ AWS Transit Gateway)
- Achieve consistent migration throughput of ~5MB/s during full load
- Provide a repeatable migration pattern for future cohort migrations
- Ensure data integrity with pre and post-migration validation

### Scope

This document covers:

- Cross-cloud network architecture overview (GCP HA VPN ↔ AWS Transit Gateway)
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

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                              CROSS-CLOUD MIGRATION ARCHITECTURE                          │
│                                     Cohort 1 - Full Load                                 │
└─────────────────────────────────────────────────────────────────────────────────────────┘

┌────────────────────────────────────┐              ┌────────────────────────────────────┐
│       Legacy Cell (GCP)            │              │       Protocell (AWS)              │
│            (Source)                │              │          (Target)                  │
│                                    │              │                                    │
│  ┌──────────────────────────────┐  │              │  ┌──────────────────────────────┐  │
│  │   Production Primary         │  │              │  │     RDS PostgreSQL        │  │
│  │     Patroni cluster          │  │              │  │        (Target)              │  │
│  │                              │  │              │  │                              │  │
│  │   [NOT USED FOR MIGRATION]   │  │              │  │  - db.r6g.4xlarge            │  │
│  └──────────────────────────────┘  │              │  │  - Multi-AZ enabled          │  │
│                                    │              │  │  - ~1TB storage              │  │
│  ┌──────────────────────────────┐  │              │  └──────────────▲───────────────┘  │
│  │   Patroni Replica            │  │              │                 │                  │
│  │   (Migration Source)         │  │              │                 │                  │
│  │                              │  │              │  ┌──────────────┴───────────────┐  │
│  │  - Point-in-time snapshot    │  │              │  │      AWS DMS Instance        │  │
│  │  - ~600GB data               │  │              │  │                              │  │
│  │  - Read-only                 │  │              │  │  - dms.r6i.4xlarge           │  │
│  │  - Isolated from prod traffic│  │              │  │  - Multi-AZ enabled          │  │
│  └──────────────┬───────────────┘  │              │  │  - Full Load Only            │  │
│                 │                  │              │  │  - 16 parallel tables        │  │
│                 │                  │              │  └──────────────▲───────────────┘  │
│                 │                  │              │                 │                  │
│  ┌──────────────▼───────────────┐  │              │  ┌──────────────┴───────────────┐  │
│  │        VPC Network           │  │              │  │        VPC Network           │  │
│  │    (gitlab-production)       │  │              │  │     (cells-prod-vpc)         │  │
│  │     CIDR: 10.x.0.0/16        │  │              │  │     CIDR: 10.y.0.0/16        │  │
│  └──────────────┬───────────────┘  │              │  └──────────────┬───────────────┘  │
│                 │                  │              │                 │                  │
└─────────────────┼──────────────────┘              └─────────────────┼──────────────────┘
                  │                                                   │
                  │                                                   │
┌─────────────────▼───────────────────────────────────────────────────▼──────────────────┐
│                           CROSS-CLOUD VPN CONNECTIVITY                                  │
│                                                                                         │
│     ┌─────────────────────────┐                    ┌─────────────────────────┐         │
│     │    GCP HA VPN Gateway   │◄──────────────────►│   AWS Transit Gateway   │         │
│     │                         │    4 x IPsec       │                         │         │
│     │  - 2 interfaces         │     Tunnels        │  - VPN Attachment       │         │
│     │  - BGP ASN: 65001       │                    │  - VPC Attachment       │         │
│     │  - ECMP enabled         │    ~5 Gbps         │  - BGP ASN: 64512       │         │
│     └─────────────────────────┘   Aggregate        └─────────────────────────┘         │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

### Cross-Cloud VPN Architecture

The VPN infrastructure provides secure, high-bandwidth connectivity between GCP and AWS:

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                              VPN TUNNEL CONFIGURATION                                    │
└─────────────────────────────────────────────────────────────────────────────────────────┘

           GCP                                                      AWS
    ┌──────────────────┐                                    ┌──────────────────┐
    │  HA VPN Gateway  │                                    │  Transit Gateway │
    │                  │                                    │                  │
    │  ┌────────────┐  │         Tunnel 0                   │  ┌────────────┐  │
    │  │ Interface 0│──┼────────────────────────────────────┼──│   CGW-1    │  │
    │  │            │──┼────────────────────────────────────┼──│            │  │
    │  └────────────┘  │         Tunnel 1                   │  └────────────┘  │
    │                  │                                    │                  │
    │  ┌────────────┐  │         Tunnel 2                   │  ┌────────────┐  │
    │  │ Interface 1│──┼────────────────────────────────────┼──│   CGW-2    │  │
    │  │            │──┼────────────────────────────────────┼──│            │  │
    │  └────────────┘  │         Tunnel 3                   │  └────────────┘  │
    │                  │                                    │                  │
    └──────────────────┘                                    └──────────────────┘

    ┌─────────────────────────────────────────────────────────────────────────┐
    │                        TUNNEL SPECIFICATIONS                             │
    ├─────────────┬────────────────┬────────────────┬─────────────────────────┤
    │   Tunnel    │  GCP Interface │  AWS CGW       │  Per-Tunnel BW          │
    ├─────────────┼────────────────┼────────────────┼─────────────────────────┤
    │   tunnel-0  │  interface-0   │  cgw-1         │  1.25 Gbps              │
    │   tunnel-1  │  interface-0   │  cgw-2         │  1.25 Gbps              │
    │   tunnel-2  │  interface-1   │  cgw-1         │  1.25 Gbps              │
    │   tunnel-3  │  interface-1   │  cgw-2         │  1.25 Gbps              │
    ├─────────────┴────────────────┴────────────────┴─────────────────────────┤
    │   AGGREGATE THROUGHPUT: ~5 Gbps (ECMP load balancing)                   │
    │   PROTOCOL: IPsec/IKEv2 with BGP dynamic routing                        │
    └─────────────────────────────────────────────────────────────────────────┘
```

**Key VPN Configuration Details:**

- **GCP Side**: HA VPN Gateway with Cloud Router (BGP ASN 65001)
- **AWS Side**: Transit Gateway with 2 Customer Gateways (BGP ASN 64512)
- **Redundancy**: 4 tunnels across 2 interfaces for high availability
- **Routing**: BGP with ECMP for automatic failover and load distribution
- **Encryption**: IKEv2 with AES-256-GCM

### AWS DMS Migration Flow

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                            DMS FULL LOAD MIGRATION FLOW                                  │
└─────────────────────────────────────────────────────────────────────────────────────────┘

    ┌─────────────────────────────────────────────────────────────────────────────────┐
    │                           DMS REPLICATION INSTANCE                               │
    │                                                                                  │
    │   Instance: dms.r6i.4xlarge  │  vCPUs: 16  │  Memory: 128 GB                    │
    │   Multi-AZ: Yes  │  Storage: 500 GB                                             │
    │                                                                                  │
    │   ┌─────────────────────────────────────────────────────────────────────────┐   │
    │   │                      FULL LOAD TASK                                      │   │
    │   │                                                                          │   │
    │   │   ┌─────────────┐      ┌─────────────┐      ┌─────────────┐             │   │
    │   │   │   Source    │      │    DMS      │      │   Target    │             │   │
    │   │   │  Endpoint   │─────►│   Engine    │─────►│  Endpoint   │             │   │
    │   │   │             │      │             │      │             │             │   │
    │   │   │ GCP Replica │      │ - Extract   │      │   AWS RDS   │             │   │
    │   │   │   Patroni   │      │ - Transform │      │  Protocell  │             │   │
    │   │   │             │      │ - Load      │      │             │             │   │
    │   │   └─────────────┘      └─────────────┘      └─────────────┘             │   │
    │   │                                                                          │   │
    │   │   Migration Type: full-load (NO CDC)                                     │   │
    │   │   Parallel Tables: 16                                                    │   │
    │   │   LOB Mode: Limited (64KB)                                               │   │
    │   │   Batch Apply: Enabled                                                   │   │
    │   │                                                                          │   │
    │   └─────────────────────────────────────────────────────────────────────────┘   │
    │                                                                                  │
    └─────────────────────────────────────────────────────────────────────────────────┘

    ┌─────────────────────────────────────────────────────────────────────────────────┐
    │                         EXPECTED PERFORMANCE METRICS                             │
    │                                                                                  │
    │   Data Volume:        600 GB                                                    │
    │   Throughput:         8-9MB/s sustained                                         │
    │   Duration:           12-18 hours                                               │
    │                                                                                  │
    └─────────────────────────────────────────────────────────────────────────────────┘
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
- Internal: Migration POC Results (link to internal issue)
- Internal: VPN Setup Runbook (link to internal runbook)