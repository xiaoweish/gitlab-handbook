---
title: "PostgreSQL - OLTP Database"
---

## Status

**Graduated** - Approved for use

## Owner

[To be assigned]

## Description

PostgreSQL is GitLab's approved relational database management system (RDBMS) for Online Transaction Processing (OLTP) workloads. It serves as the primary data store for transactional data, user information, project metadata, and other structured data requiring ACID compliance.

## Why This is a Key Abstraction

PostgreSQL has been selected as the standard OLTP database for GitLab because:

1. **Proven at Scale**: Successfully powers GitLab.com and large self-managed instances
2. **Feature Rich**: Provides robust support for complex queries, transactions, and data integrity
3. **Open Source**: Aligns with GitLab's values and eliminates vendor lock-in
4. **Strong Ecosystem**: Extensive tooling, community support, and operational expertise within GitLab
5. **Consistency**: Using a single RDBMS reduces operational complexity and allows teams to share knowledge and best practices
6. **Self-Managed Compatible**: Can be deployed in customer environments without licensing concerns

## Current State

GitLab.com is currently running PostgreSQL at scale coordinates `[1,1,0]` in the [Scale Cube](/handbook/engineering/architecture/practice/scalability/#the-scale-cube):

- **X-axis (Cloning)**: Multiple fully replicated instances (primary read-write with several read-only secondaries)
- **Y-axis (Componentization)**: Some data (e.g., diffs) is being migrated off the database to other storage systems
- **Z-axis (Federation)**: Not currently implemented

## Use Cases

Use PostgreSQL for:

- Transactional data requiring ACID compliance
- Structured data with complex relationships
- Data requiring strong consistency guarantees
- Application state that needs to be queried flexibly
- User data, authentication, and authorization
- Project metadata, issues, merge requests, and other core GitLab entities

## Do Not Use For

Consider alternatives for:

- **Analytics / OLAP queries**: Use ClickHouse (candidate key abstraction)
- **Large binary data**: Use Object Storage
- **High-frequency event streaming**: Use NATS (candidate key abstraction)
- **Ephemeral cache data**: Use Redis
- **Full-text search**: Use Elasticsearch/OpenSearch
- **Code search**: Use GitLab Zoekt

## Integration Guidance

### For New Features

When building new features that require data persistence:

1. **Start in the Monolith**: Follow the `[AMF]` principle - Always Monolith First
2. **Use Existing Patterns**: Follow GitLab's established database patterns and conventions
3. **Consider Scalability**: Think about relationships and future componentization needs
4. **Review Schema Changes**: All schema changes must go through proper review processes

### Best Practices

- Follow [Database Guidelines](/handbook/engineering/architecture/guidelines/database/)
- Ensure proper indexing for query performance
- Use database migrations for schema changes
- Monitor query performance and database load
- Consider read replica usage for read-heavy workloads
- Avoid storing large binary data directly in PostgreSQL

### Performance Considerations

- Design schemas with scalability in mind
- Use appropriate data types and constraints
- Implement proper connection pooling
- Monitor and optimize slow queries
- Consider partitioning for large tables
- Be mindful of replication lag when using read replicas

## Related Key Abstractions

- **Redis**: For caching and reducing database load
- **Object Storage**: For binary data that would otherwise bloat the database
- **ClickHouse** (candidate): For analytical queries that would be inefficient in PostgreSQL

## Support and Resources

- [Database Guidelines](/handbook/engineering/architecture/guidelines/database/)
- [Scalability Practice](/handbook/engineering/architecture/practice/scalability/)
- Internal PostgreSQL documentation and runbooks
- Database team office hours and Slack channels

## Questions or Issues

For questions about using PostgreSQL or proposing changes to this key abstraction:

1. Consult the Database Guidelines
2. Reach out to the Database team
3. For architectural decisions, engage the Architecture Board through the [Architecture Workflow](/handbook/engineering/architecture/workflow/)
