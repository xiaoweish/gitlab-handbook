---
title: "Secrets Manager Plugin Architecture Strategy"
status: proposed
creation-date: "2025-11-17"
authors: [ "@ken.mcdonald" ]
coaches: []
approvers: []
owning-stage: "~sec::sscs"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This design document proposes future architectural enhancements to GitLab's Secrets Manager that will enable direct client access to OpenBao through custom plugins and profiles. The proposal focuses on building GitLab-specific logic directly into OpenBao using the [OpenBao Profiles feature](https://openbao.org/blog/profiles/), allowing the Vue frontend, CLI tools, and Kubernetes operators to interact directly with OpenBao using User JWT tokens, while maintaining security through GitLab's OIDC provider.

This architecture builds upon the existing [Secrets Manager design document](../secret_manager/) and represents an evolution toward a more distributed, plugin-based approach that reduces the need for GitLab Rails to proxy secret operations.

## Motivation

The current Secrets Manager architecture requires GitLab Rails to act as a proxy for most secret management operations. While this provides a centralized control point, it introduces several limitations:

1. **Performance overhead**: All secret operations must pass through GitLab Rails, adding latency and increasing load on the Rails application.
2. **Operational complexity**: Rails must maintain awareness of all secret operations, increasing the complexity of the system.
3. **Limited extensibility**: Adding new secret management capabilities requires changes to both Rails and OpenBao, making it harder to iterate quickly.
4. **Security surface area**: Rails has visibility into secret values during provisioning, which increases the risk of accidental logging or exposure.

By moving toward direct client access to OpenBao with custom plugins, we can:

- **Improve performance**: Clients can interact directly with OpenBao, reducing latency and Rails load.
- **Enhance security**: GitLab Rails no longer needs to see secret values during provisioning, reducing the risk of accidental exposure.
- **Increase flexibility**: Custom OpenBao plugins can implement GitLab-specific logic without requiring Rails changes.
- **Eliminates operational complexity**: Less code to manage and maintain.
- **Enable better scaling**: Direct access patterns allow for better horizontal scaling of secret operations.

### Goals

- Enable direct access to OpenBao from Vue frontend, CLI tools, and Kubernetes operators using User JWT tokens
- Implement OpenBao Profiles subsystem to support GitLab-specific business logic
- Build custom OpenBao plugins that encapsulate GitLab-specific business logic
- Maintain security through GitLab's OIDC provider as the trusted identity source
- Reduce the operational burden on GitLab Rails by moving secret operations closer to OpenBao
- Provide a foundation for future enhancements and extensibility

### Non-Goals

- This document does not propose changes to the existing Secrets Manager implementation
- This document does not cover the implementation details of specific plugins (to be addressed in separate design documents)
- This document does not propose changes to the existing pipeline JWT authentication flow

## Proposal

The proposed architecture introduces direct client access to OpenBao while maintaining security through GitLab's OIDC provider. The key components of this architecture are:

1. **OpenBao Profiles**: Leverage OpenBao's profiles feature to implement GitLab-specific authentication, authorization and business logic as required
2. **Custom OpenBao Plugins**: Build GitLab-specific plugins that encapsulate business logic and integrate with GitLab's permission system
3. **Direct Client Access**: Enable Vue frontend, CLI tools, and Kubernetes operators to call OpenBao directly using User JWT tokens
4. **OIDC Integration**: Maintain GitLab's OIDC provider as the source of truth for authentication

### Architecture Overview

The architecture supports two primary access patterns:

1. **Frontend Access**: Vue frontend directly calls OpenBao endpoints using User JWT tokens
2. **Client Tooling Access**: CLI tools and Kubernetes operators authenticate with GitLab's OIDC provider and then call OpenBao directly

Both patterns rely on GitLab's OIDC provider to establish trust and issue JWT tokens that OpenBao can validate.

## Design and implementation details

### Frontend Architecture

The Vue frontend will interact directly with OpenBao for secret operations, using User JWT tokens issued by GitLab's OIDC provider.

```mermaid
graph TB

    subgraph "GitLab Frontend"
        Vue[Vue Frontend]
    end

    subgraph "GitLab Backend"
        Rails[OIDC Provider]
        GraphQL[GraphQL API]
        REST[REST API]
    end

    subgraph "OpenBao"
        OpenBaoCore[OpenBao Core]

        subgraph "Plugins"
            Plugin1[Plugin 1<br/>GitLab Custom]
            Plugin2[Plugin 2<br/>KVv2]
            Plugin3[Plugin 3<br/>PKI]
        end

        OIDCAuth[JWT/OIDC Auth Method<br/>GitLab Trust Established]
    end

    %% Vue to Rails - OIDC Authentication
    Vue -->|"OIDC Auth"| Rails

    %% Vue to Backend Services - OIDC for GraphQL and Services
    Vue -->|"API Requests"| GraphQL
    Vue -->|"API Requests"| REST

    %% GraphQL to OpenBao - Secret Operations with JWT/OIDC Auth
    GraphQL -->|"API Requests<br/>(Backend JWT/OIDC Token)"| OIDCAuth

    %% OpenBao Core routes to plugins
    OpenBaoCore --> Plugin1
    OpenBaoCore --> Plugin2
    OpenBaoCore --> Plugin3

    %% Direct Vue to OpenBao path with OIDC trust
    Vue -->|"API Requests <br/>(User JWT/OIDC Token)"| OIDCAuth

    %% OIDC Auth to OpenBao Core
    OIDCAuth -->|"Secret Operations<br/>Encryption/Decryption<br/>Key Management"| OpenBaoCore

    %% Rails establishes OIDC trust
    Rails -.->|"Establishes OIDC Trust<br/>JWT Configuration"| OIDCAuth

    style Vue fill:#3498db,color:#fff
    style Rails fill:#e74c3c,color:#fff
    style OpenBaoCore fill:#27ae60,color:#fff
    style OIDCAuth fill:#9b59b6,color:#fff
    style Plugin1 fill:#16a085,color:#fff
    style Plugin2 fill:#148f77,color:#fff
    style Plugin3 fill:#1abc9c,color:#fff
```

### Client Tooling Architecture

CLI tools and Kubernetes operators will authenticate with GitLab's OIDC provider and then interact directly with OpenBao.

```mermaid
graph TB

    subgraph "Client Tooling"
        CLI[GitLab Secrets CLI]
        K8sOp[Kubernetes Operator]
    end

    subgraph "GitLab Backend"
        Rails[OIDC Provider]
        GraphQL[GraphQL API]
    end

    subgraph "OpenBao"
        OpenBaoCore[OpenBao Core]

        subgraph "Plugins"
            Plugin1[Plugin 1<br/>GitLab Custom]
            Plugin2[Plugin 2<br/>KVv2]
            Plugin3[Plugin 3<br/>PKI]
        end

        OIDCAuth[JWT/OIDC Auth Method<br/>GitLab Trust Established]
    end

    %% Client Tooling to Rails - OIDC Authentication
    CLI -->|"OIDC Auth"| Rails
    K8sOp -->|"OIDC Auth"| Rails

    %% Client Tooling to GraphQL - API Requests
    CLI -->|"API Requests"| GraphQL
    K8sOp -->|"API Requests"| GraphQL

    %% GraphQL to OpenBao - Secret Operations with JWT/OIDC Auth
    GraphQL -->|"API Requests<br/>(Backend JWT/OIDC Token)"| OIDCAuth

    %% Direct Client Tooling to OpenBao path with OIDC trust
    CLI -->|"API Requests <br/>(User JWT/OIDC Token)"| OIDCAuth
    K8sOp -->|"API Requests <br/>(User JWT/OIDC Token)"| OIDCAuth

    %% OpenBao Core routes to plugins
    OpenBaoCore --> Plugin1
    OpenBaoCore --> Plugin2
    OpenBaoCore --> Plugin3

    %% OIDC Auth to OpenBao Core
    OIDCAuth -->|"Secret Operations<br/>Encryption/Decryption<br/>Key Management"| OpenBaoCore

    %% Rails establishes OIDC trust
    Rails -.->|"Establishes OIDC Trust<br/>JWT Configuration"| OIDCAuth

    style CLI fill:#3498db,color:#fff
    style K8sOp fill:#3498db,color:#fff
    style Rails fill:#e74c3c,color:#fff
    style OpenBaoCore fill:#27ae60,color:#fff
    style OIDCAuth fill:#9b59b6,color:#fff
    style Plugin1 fill:#16a085,color:#fff
    style Plugin2 fill:#148f77,color:#fff
    style Plugin3 fill:#1abc9c,color:#fff
```

### OpenBao Profiles

The [OpenBao Profiles feature](https://openbao.org/blog/profiles/) will be used to implement GitLab-specific authentication and authorization logic. Profiles allow us to:

- Define custom authentication flows that integrate with GitLab's OIDC provider
- Implement GitLab-specific authorization policies
- Encapsulate GitLab permission logic within OpenBao

Profiles will be configured to:

1. **Validate JWT tokens** issued by GitLab's OIDC provider
2. **Extract GitLab-specific claims** from JWT tokens (user ID, project ID, group ID, permissions, etc.)
3. **Map GitLab permissions to OpenBao policies** based on the extracted claims
4. **Enforce GitLab's access control model** within OpenBao's plugin system

### Custom OpenBao Plugins

GitLab-specific plugins will be developed to encapsulate business logic that is currently handled in Rails. These plugins will:

1. **Integrate with GitLab's permission system**: Plugins will query GitLab's API (via GraphQL or REST) to validate permissions for specific operations
2. **Implement GitLab-specific secret management logic**: Handle GitLab concepts like projects, groups, and organizations
3. **Provide GitLab-aware secret operations**: Support GitLab-specific features like secret rotation policies, expiration, and audit logging

Example plugin responsibilities:

- **GitLab Permission Plugin**: Validates user permissions against GitLab's permission system
- **GitLab Metadata Plugin**: Manages GitLab-specific metadata associated with secrets (project associations, group hierarchies, etc.)
- **GitLab Audit Plugin**: Integrates secret operations with GitLab's audit logging system

### Authentication Flow

The authentication flow for direct client access will work as follows:

1. **Client requests OIDC token**: Client (Vue, CLI, or K8s Operator) authenticates with GitLab's OIDC provider
2. **GitLab issues JWT token**: GitLab's OIDC provider issues a JWT token containing user identity and permission claims
3. **Client calls OpenBao**: Client makes API requests to OpenBao, including the JWT token in the Authorization header
4. **OpenBao validates token**: OpenBao's JWT/OIDC auth method validates the token against GitLab's OIDC provider
5. **OpenBao extracts claims**: OpenBao extracts GitLab-specific claims from the token
6. **OpenBao applies policies**: OpenBao uses profiles to map claims to policies and authorize the operation
7. **Plugin executes logic**: If authorized, the appropriate plugin executes the requested operation

### Authorization Model

Authorization will be based on:

1. **JWT Claims**: User identity, project/group associations, and permission claims from GitLab
2. **OpenBao Policies**: Policies that map GitLab permissions to OpenBao capabilities
3. **Plugin Logic**: GitLab-specific authorization checks within plugins

The authorization model will maintain compatibility with GitLab's existing permission system while leveraging OpenBao's policy engine for enforcement.

### Integration Points

#### GitLab Rails

GitLab Rails will continue to play a role in:

- **OIDC Provider**: Issuing JWT tokens for authentication
- **Permission Management**: Maintaining the source of truth for user permissions
- **Policy Configuration**: Configuring OpenBao policies based on GitLab permissions (initially, with eventual migration to plugin-based management)
- **Audit Logging**: Receiving audit events from OpenBao plugins

#### OpenBao

OpenBao will handle:

- **Token Validation**: Validating JWT tokens against GitLab's OIDC provider
- **Policy Enforcement**: Enforcing access control policies
- **Secret Operations**: Performing encryption, decryption, and key management
- **Plugin Execution**: Executing GitLab-specific plugins for business logic

### Security Considerations

1. **Token Validation**: All JWT tokens must be validated against GitLab's OIDC provider
2. **Token Expiration**: JWT tokens should have short expiration times to limit exposure
3. **Permission Verification**: Plugins must verify permissions against GitLab's permission system, not rely solely on JWT claims
4. **Audit Logging**: All secret operations must be logged for compliance and security monitoring
5. **Network Security**: Direct access to OpenBao should be over HTTPS with proper certificate validation

### Implementation Phases

This architecture will be implemented in phases:

1. **Phase 1: OpenBao Profiles Setup**
   - Implement OpenBao Profiles configuration
   - Set up JWT/OIDC auth method with GitLab OIDC provider
   - Validate authentication flow

2. **Phase 2: Basic Plugin Development**
   - Develop initial GitLab-specific plugin(s)
   - Implement permission validation logic
   - Test plugin integration with OpenBao

3. **Phase 3: Direct Client Access**
   - Enable Vue frontend direct access
   - Enable CLI direct access
   - Enable Kubernetes Operator direct access

4. **Phase 4: Optimization**
   - Migrate existing functionality to plugins
   - Optimize performance
   - Complete audit logging integration

## Decisions

Key architectural decisions will be documented as ADRs (Architectural Decision Records) as the design evolves. Initial decisions to be made include:

- Plugin architecture and API design
- Profile configuration and policy mapping strategy
- Token lifetime and refresh mechanisms
- Permission verification approach (real-time vs. cached)
- Audit logging integration approach

## References

- [GitLab Secrets Manager Design Document](../secret_manager/)
- [OpenBao Profiles](https://openbao.org/blog/profiles/)
- [OpenBao Documentation](https://openbao.org/docs/)
- [GitLab OIDC Provider Documentation](https://docs.gitlab.com/ee/integration/openid_connect_provider.html)
- [Architecture Design Workflow](../../workflow/)

## Who

DRIs:

<!-- vale gitlab.Spelling = NO -->

| Role                | Who                                  |
|---------------------|--------------------------------------|
| Author              | Ken McDonald, Engineering Manager    |
| Co-Author           | Alex Scheel, Staff Engineer          |
| Product Leadership  | Jocelyn Eillis , Product Manager     |
| Engineering Leadership | Ken McDonald, Engineering Manager    |

<!-- vale gitlab.Spelling = YES -->

