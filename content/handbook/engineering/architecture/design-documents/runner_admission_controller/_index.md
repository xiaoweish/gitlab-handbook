---
title: "GitLab Runner Admissions Controller"
status: proposed
creation-date: "2023-03-07"
authors: [ "@ajwalker", "@johnwparent", "@josephburnett" ]
coach: [ "@ayufan" ]
approvers: [ "@DarrenEastman", "@engineering-manager" ]
owning-stage: "~devops::<stage>"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

The GitLab `admission controller` (inspired by the [Kubernetes admission controller concept](https://kubernetes.io/docs/reference/access-authn-authz/admission-controllers/)) is a security-focused solution to validate jobs before they are routed for execution.

Admission controllers are external services that connect to the [GitLab KAS Job Router](../runner_job_router/) through gRPC streaming connections. They receive job validation requests and respond with binary accept/reject decisions based on organizational security policies, compliance requirements, and access control rules.

## Motivation

To comply with segregation of duties, organizational policy, or security requirements, customers in financial services, the US federal government market segment, or other highly regulated industries must ensure that only authorized users can execute jobs on specific runner environments.

In this context, using the term environments is not equivalent to the definition of the environment used in the GitLab CI environments and deployments documentation. Using the definition from the [SLSA guide](https://slsa.dev/spec/v0.1/terminology), an environment is the "machine, container, VM, or similar in which the job runs."

Key use cases include:

- **Lawrence Livermore National Laboratory (RCE)**: Users must have a system account on the target runner environment for CI jobs to execute. The admission controller validates user permissions against internal directory services before allowing job execution.
- **Financial Services**: Segregation of duties requires that only authorized personnel can execute jobs in production-adjacent environments, with validation against compliance management systems.
- **Federal Government**: Security clearance levels must be validated against external systems before allowing access to classified runner environments.

### Current Access Control Limitations

GitLab's current job-to-runner assignment mechanism provides basic filtering based on:

- **Runner scope**: Instance, group, or project-level runners
- **Tag matching**: Jobs specify required tags that runners must possess
- **Protected runners**: Special runners for protected branches and tags

However, these mechanisms lack fine-grained access control based on:

- **User identity**: No validation of which users can access specific runners
- **External systems**: No integration with organizational directory services or compliance systems
- **Dynamic policies**: No ability to apply complex business rules or time-based restrictions
- **Audit requirements**: Limited visibility into access control decisions

## Goals

- Implement a security-focused admission control system that allows external policy engines to validate job execution permissions
- Provide binary accept/reject decisions based on organizational security policies and compliance requirements
- Enable integration with external systems (LDAP, compliance databases, quota systems) for access control decisions
- Support hierarchical policy enforcement at instance, group, and project levels
- Maintain fail-closed security model where jobs cannot execute without explicit admission approval

## Non-Goals

- **Intelligent job routing**: Optimizing job-to-runner assignment based on cost, performance, or capacity is handled by the job router's selection engine
- **Job mutation**: Modifying job properties (tags, variables, etc.) for convenience or routing optimization
- **Runner pool management**: Automatic scaling or load balancing of runner resources
- **Performance optimization**: Improving job throughput or reducing latency (separate from security validation)

## Proposal

Implement admission controllers as external security policy engines that connect to the GitLab KAS Job Router through gRPC streaming connections. These controllers validate jobs before runner routing and provide binary accept/reject decisions based on organizational policies.

### Architecture Overview

```text
External Admission Controllers
            ↓ (gRPC streaming)
GitLab Rails → KAS Job Router → GitLab Runner
            (job validation)
```

### Guiding Principles

- **Security-first**: Fail-closed model where jobs cannot execute without explicit admission approval
- **External integration**: Controllers can consult any external system for policy decisions
- **Hierarchical enforcement**: Sequential validation through instance, group, and project-level controllers
- **Operational simplicity**: Controllers connect outbound to KAS, enabling deployment behind firewalls
- **Audit transparency**: All admission decisions are logged with reasoning

### How Admission Controllers Work

Admission controllers are configured through runner `config.toml` files using a `required_admission_controllers` field. When runners connect to the job router, they register their scope and required controllers, enabling KAS to determine which controllers to consult for each job based on the project hierarchy.

#### Runner Registration and Controller Discovery

**Runner Registration Process:**

When runners connect to KAS, they register with their scope and admission control requirements:

1. **Scope Registration**: Runners identify their level (instance, group, or project) and which namespace they belong to
2. **Controller Requirements**: Runners report their `required_admission_controllers` from config.toml
3. **Capability Tracking**: KAS maintains a registry of which controllers are required at each hierarchy level

**Controller Discovery Logic:**

When KAS receives a job in `preparing` state from GitLab Rails:

1. **Project Context**: KAS identifies the job's full project hierarchy (for example, `acme-corp/finance/trading-app`)
2. **Hierarchy Traversal**: KAS traverses instance → group → project levels to collect all required controllers
3. **Controller Consultation**: KAS consults all discovered controllers before responding to GitLab Rails with accept/reject
4. **Hierarchical Validation**: All controllers at all applicable levels must approve for the job to be accepted

**Scenario 1**: Project-based access control

A financial services organization needs to ensure only authorized projects can execute jobs on production runners.

1. **Runner Configuration**: Production runners specify required controller in `config.toml`:

   ```toml
   [[runners]]
     name = "production-runner"
     required_admission_controllers = ["compliance-check"]
   ```

2. **Controller Registration**: Deploy "compliance-check" admission controller that connects to KAS through gRPC streaming

3. **Job Routing**: When job targets production runner, KAS identifies "compliance-check" requirement and sends validation request

4. **Policy Validation**: Controller receives job validation request containing user ID, project ID, and job details, then queries internal compliance database

5. **Decision**: If project is authorized, controller responds with "accept"; if unauthorized, responds with "reject" with audit reasoning

**Scenario 2**: User-based runner access validation

Lawrence Livermore National Laboratory requires users to have system accounts on target runners.

1. **Runner Configuration**: LLNL runners specify user validation requirement:

   ```toml
   [[runners]]
     name = "llnl-secure-runner"
     required_admission_controllers = ["user-account-check"]
   ```

2. **Controller Deployment**: Deploy "user-account-check" controller behind LLNL firewall that connects outbound to KAS

3. **Validation Flow**: When job targets LLNL runner, KAS consults "user-account-check" controller with user information

4. **Directory Integration**: Controller queries internal directory service to verify user has account on target system

5. **Access Decision**: Controller responds with "accept" if account exists, "reject" with detailed reasoning if not

**Scenario 3**: Time-based and quota enforcement

An organization implements business hours restrictions and resource quotas.

1. **Runner Configuration**: Quota-managed runners specify policy controller:

   ```toml
   [[runners]]
     name = "quota-managed-runner"
     required_admission_controllers = ["resource-policy"]
   ```

2. **Policy Integration**: "resource-policy" controller integrates with quota management system and scheduling policies

3. **Multi-Policy Validation**: For each job request targeting quota-managed runners, KAS consults controller which validates:
   - Current time against business hours policy
   - User's current resource consumption against quotas
   - Project's remaining compute budget

4. **Comprehensive Decision**: Controller responds with "accept" only if all policies are satisfied, "reject" with specific policy violation details for user feedback

#### Job Lifecycle

Jobs requiring admission control follow an extended lifecycle with validation before runner routing:

```mermaid
stateDiagram-v2
   created --> preparing
   preparing --> accept
   preparing --> reject
   reject --> failed
   accept --> pending
   pending --> running
   running --> completed
   running --> failed
   failed --> created: retry
   completed --> created: retry
```

**State Descriptions:**

1. **preparing**: Job is being validated by admission controllers
1. **accept**: All required controllers have approved the job
1. **reject**: At least one controller has denied the job
1. **pending**: Job is waiting to be picked up by a runner
1. **running**: Runner is executing the job

**Admission Control Process:**

1. When job enters `preparing` state, KAS sends validation requests to all applicable controllers in hierarchy order (instance → group → project)
1. Controllers must respond within configured timeout (default: 30 seconds)
1. If any controller rejects or times out, job transitions to `reject` → `failed`
1. If all controllers accept, job transitions to `accept` → `pending` and becomes eligible for runner routing
1. When a runner picks up the job, it transitions from `pending` to `running`
1. Rejected jobs are terminal failures and cannot be automatically retried

**Hierarchical Validation Example:**

For a job in project `acme-corp/finance/trading-app` targeting a group runner with `required_admission_controllers = ["security-clearance"]`:

1. **Instance-level**: Check if any instance-wide "security-clearance" controller is connected
2. **Group-level**: Check "acme-corp/finance" group for "security-clearance" controller
3. **Project-level**: Check "acme-corp/finance/trading-app" project for "security-clearance" controller
4. **Validation**: All found controllers must approve before job can be routed

**UI Integration:**

1. Job status displays current admission control state and which controllers are being consulted
1. Rejection reasons are shown to users for transparency
1. Admission control history is preserved for audit purposes

#### gRPC Protocol

**Validation Request Payload:**

```protobuf
message JobValidationRequest {
  string job_id = 1;
  map<string, string> variables = 2;  // GitLab predefined variables
  repeated string tags = 3;
  repeated string project_path = 4;  // e.g., ["acme-corp", "secure-app"]
  string user_login = 5;
  int64 user_id = 6;
  string ref = 7;
  bool protected_ref = 8;
}
```

**Validation Response Payload:**

```protobuf
message JobValidationResponse {
  string job_id = 1;
  AdmissionDecision decision = 2;
  string reason = 3;  // Optional explanation for decision
}

enum AdmissionDecision {
  ACCEPT = 0;
  REJECT = 1;
}
```

### Implementation Details

#### KAS Job Router Integration

1. **gRPC Service**: Implement admission control service in KAS for controller connections
1. **Controller Registry**: Maintain registry of connected controllers with their scope and capabilities
1. **Validation Pipeline**: Integrate admission control into job routing pipeline before runner routing
1. **Hierarchical Processing**: Consult controllers in instance → group → project order
1. **State Management**: Track job admission status and controller responses in Redis
1. **Timeout Handling**: Implement configurable timeouts with automatic job failure on timeout

#### GitLab Rails Integration

1. **Job State Extension**: Add `preparing`, `accept`, and `reject` states to job lifecycle
1. **UI Updates**: Display admission control status and rejection reasons in job details
1. **API Extensions**: Expose admission control status through GraphQL and REST APIs
1. **Audit Logging**: Log all admission control decisions for compliance and debugging

#### Controller SDK

1. **gRPC Client Library**: Provide SDK for implementing admission controllers in various languages
1. **Connection Management**: Handle automatic reconnection and health checking
1. **Configuration**: Standardized configuration for controller scope and connection parameters
1. **Examples**: Reference implementations for common use cases (LDAP, quota enforcement, etc.)

## References

- [GitLab Runner Job Router Design](../runner_job_router/)
- [Kubernetes Admission Controllers](https://kubernetes.io/docs/reference/access-authn-authz/admission-controllers/)
- [SLSA Terminology Guide](https://slsa.dev/spec/v0.1/terminology)
