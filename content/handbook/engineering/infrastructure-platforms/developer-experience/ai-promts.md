---
title: "AI Prompts"
description: "This page describes the Ai Prompt Templates for the AI Transformation: Phase 1 "
---

## AI Transformation: Phase 1

### Staging environment Health Check

#### Use case and problem statement

Test Governance participates in Pipeline DRI duty. It means that the DRI for the whole week on a daily basis is looking into failing pipelines on various environments and tries to identify issues found by automated tests. One of the common patterns for test failures is environment health. It takes a lot of time to conclude environment’s health issues. AI can help with that. The next level would be to create an AI-Agent that can analyse logs early and stop running pipeline saving machine time.

#### How to measure

Tricky, but possible. Currently DRI spends on average 70% time reviewing pipelines. If it drops by 20% - it would be a success.

#### Adoption plan

Use template for a few months first by Pipeline DRIs and once it’s proven to give consistent results - create agent.

#### Prompt Template

Analyze the staging environment health by examining:

System Resources

* CPU utilization patterns
* Memory usage and potential leaks
* Disk space availability
* Network throughput and latency

Application Health

* Service availability and response times
* Error rates and types
* Database connection pools and query performance
* Cache hit rates and memory usage
* Queue lengths and processing times

Infrastructure Health

* Load balancer status and distribution
* Container/pod health (if applicable)
* SSL certificate validity
* DNS resolution issues
* External service dependencies

Data Integrity

* Database consistency checks
* Data synchronization with production (if applicable)
* Backup and recovery status
* Migration script completion

Configuration Issues

* Environment variable misconfigurations
* Feature flags and toggles
* Security settings and permissions
* Third-party service integrations

**Diagnostic Steps**

Provide a systematic approach to:

* Immediate Assessment: Quick checks to identify critical issues
* Deep Dive Analysis: Comprehensive investigation of root causes
* Impact Evaluation: Assessment of downstream effects
* Remediation Plan: Step-by-step recovery actions
* Prevention Measures: Recommendations to avoid recurrence

**Monitoring and Alerting**

Evaluate current monitoring setup:

* Are health checks properly configured?
* Are alerts firing appropriately?
* Are dashboards showing accurate metrics?
* What monitoring gaps exist?

**Recovery Priorities**

Prioritize fixes based on:

* Critical Path: What needs immediate attention?
* Dependencies: What order should fixes be applied?
* Risk Assessment: What are the safest approaches?
* Rollback Plan: What's the quickest way to restore service?

**Output Requirements**

Provide the list of Immediate Actions:

* Action item 1
* Action item 2
* Action item 3

**Health Status Report**

* Overall Health: [Healthy/Degraded/Unhealthy/Critical]
* Root Cause: [Primary cause of issues]
* Estimated Recovery Time: [Time to full recovery]
* Risk Level: [Risk of production impact]

### Help to identify gaps in feature’s test coverage

#### Use case and problem statement

There is a clear gap of test coverage (functional and non-functional). We can see it by reviewing customer bug reports and production incidents. Performing manual analysis can take months given the amount of GitLab’s features.

#### How to measure

Measure the amount of production incidents, critical issues and bugs reported by customers before the change and after the change.

#### Adoption plan

Given that making a full analysis is a one-time activity, it can be made iterative by embedding template usage during user-story refinement.

#### Prompt template

**Feature Context**

* Feature Name: [Name of the feature being analyzed]
* Link(s) to the feature with description: [Link, Link, etc.]
* Link(s) to supporting documentation: [Link, Link, etc.]
* Business Criticality: [Critical/High/Medium/Low]
* User Impact: [Number of users affected, business value]
* Technology Stack: [Frontend/Backend technologies, frameworks, databases]

**Current Test Coverage Status**

Existing Test Suite:

* Link to repository or folder with Unit Tests: [Link]
* Link to repository or folder with Integration Tests: [Link]
* Link to repository or folder with End-to-End Tests: [Link]
* Link to repository or folder with Performance Tests: [Link]
* Link to repository or folder with Security Tests: [Link]

Coverage Metrics (if available):

* Link to the latest report of Code Coverage: [Link]
* Link to the latest report of Branch Coverage: [Link]
* Link to the latest report of Function Coverage: [Link]
* Link to the latest report of Line Coverage: [Link]

**Prompt**

Analyze the test coverage and identify gaps across these dimensions:

**Functional Coverage Gaps**

Core Functionality:

* Are all primary use cases tested?
* Are alternative user flows covered?
* Are all input validation scenarios tested?
* Are error handling paths verified?
* Are business rules and calculations tested?

User Interface (if applicable):

* Are all UI components tested?
* Are responsive design breakpoints covered?
* Are accessibility requirements tested?
* Are user interactions (clicks, forms, navigation) covered?
* Are visual regression tests in place?

API Coverage (if applicable):

* Are all endpoints tested?
* Are different HTTP methods covered?
* Are request/response formats validated?
* Are authentication and authorization tested?
* Are rate limiting and error responses covered?

**Non-Functional Coverage Gaps**

Performance Testing:

* Load testing under expected traffic
* Stress testing beyond normal capacity
* Volume testing with large datasets
* Endurance testing for extended periods
* Resource utilization monitoring

Security Testing:

* Input validation and sanitization
* Authentication mechanisms
* Authorization and permission checks
* Data encryption and secure transmission
* Vulnerability scanning

Compatibility Testing:

* Browser compatibility (if web-based)
* Mobile device compatibility
* Operating system compatibility
* Third-party integration compatibility
* Backward/forward compatibility

**Test Scenario Coverage Gaps**

Positive Test Scenarios:

* Happy path testing
* Valid input combinations
* Successful user workflows
* Expected system behaviors

Negative Test Scenarios:

* Invalid input handling
* Boundary condition testing
* Error condition handling
* System failure scenarios
* Network failure scenarios

Edge Cases:

* Extreme values (min/max)
* Empty or null inputs
* Special characters and encoding
* Concurrent user scenarios
* Data corruption scenarios

**Integration Coverage Gaps**

Internal Integrations:

* Database interactions
* Microservice communications
* Message queue processing
* Cache interactions
* File system operations

External Integrations:

* Third-party API calls
* Payment gateway integrations
* Email/notification services
* External data sources
* Cloud service integrations

**Data Coverage Gaps**

Data Scenarios:

* Different data types and formats
* Large datasets
* Empty datasets
* Corrupted data
* Historical data migration
* Data privacy compliance

Database Testing:

* CRUD operations
* Transaction handling
* Data integrity constraints
* Backup and recovery
* Performance with large datasets

**Environmental Coverage Analysis**

* Are tests running in production-like environments?
* Are different deployment configurations tested?
* Are environment-specific configurations covered?
* Are infrastructure failure scenarios tested?
* Are monitoring and alerting systems tested?

**Test Automation Gaps**

* What percentage of tests are automated?
* Which test types need automation?
* Are flaky or unreliable tests identified?
* Are tests part of CI/CD pipeline?
* Are test results properly reported and tracked?

**Risk Assessment Request**

Evaluate rick by following criteria:

* High-risk gaps: Areas where missing tests could cause critical failures
* Medium-risk gaps: Important functionality that needs better coverage
* Low-risk gaps: Nice-to-have test scenarios
* Technical debt: Areas where test quality needs improvement

**Output Requirements**

Critical Test Coverage Gaps (Fix Immediately)

* Gap 1: [Description, impact, recommended test type]
* Gap 2: [Description, impact, recommended test type]
* Gap 3: [Description, impact, recommended test type]

Important Test Coverage Gaps (Address Next Sprint)

* Gap 1: [Description, impact, recommended test type]
* Gap 2: [Description, impact, recommended test type]
* Gap 3: [Description, impact, recommended test type]

Test Coverage Improvements (Future Iterations)

* Improvement 1: [Description, benefit, effort estimate]
* Improvement 2: [Description, benefit, effort estimate]
* Improvement 3: [Description, benefit, effort estimate]

**Test Strategy Recommendations**

Immediate Actions (1-2 weeks):

* Action 1
* Action 2
* Action 3

Short-term Goals (1-2 months):

* Goal 1
* Goal 2
* Goal 3

Long-term Strategy (3-6 months):

* Strategy 1
* Strategy 2
* Strategy 3

Coverage Metrics Goals

* Target Code Coverage: [Percentage]
* Target Branch Coverage: [Percentage]
* Automation Ratio: [Percentage of automated vs manual tests]
* Test Execution Time: [Target for CI/CD pipeline]

### Help identifying correlation between feature flags and failing tests

#### Use case and problem statement

Another common pattern when analysing failing tests is finding correlation between E2E test failure and Feature flags.

#### How to measure

Tricky, but possible. Currently DRI spends on average 70% time reviewing pipelines. If it drops by 20% - it would be a success.

#### Adoption plan

Perhaps another AI-Agent candidate.

#### Prompt template

**Context**

* Environment: [staging/production/dev]
* Time Period: [when failures started - e.g., "last 24 hours" or "since Monday"]
* Test Suite: [unit/integration/e2e/all]

Current Situation
Failing Tests:

```none
[Paste test names or failure summary - e.g.:
- test_user_login: FAILED
- test_checkout_flow: FAILED
- test_payment_processing: FAILED]
 ```

  Recent Feature Flag Changes:

```none
  [List any feature flags modified recently - e.g.:
- new_checkout_flow: enabled 2 days ago
- payment_v2: toggled on/off yesterday
- user_auth_redesign: 50% rollout started]
```

**Analysis Request**

Analyze the correlation between feature flags and test failures by examining:

**Flag-Test Relationships**

* Which failing tests might be affected by each active feature flag?
* Are there tests that don't account for flag variations?
* Do any tests assume specific flag states?

**Timing Correlation**

* Do failure patterns align with flag deployment times?
* Are failures consistent or intermittent (suggesting percentage rollouts)?

**Environmental Differences**

* Are flag states consistent between test environments and where failures occur?
* Are there environment-specific flag overrides?

**Output Needed**

Likely Correlations (High Confidence):

* Flag X → Test Y: [brief explanation]
* Flag X → Test Z: [brief explanation]

Possible Correlations (Medium Confidence):
Flag A → Test B: [brief explanation]

**Immediate Actions:**

* [First thing to check/fix]
* [Second action item]
* [Third action item]

**Quick Verification Steps:**

* Check flag states in failing environment
* Run tests with flags disabled
* Verify test environment flag configuration

### Anomaly detection in application logs to troubleshoot MR tests failures

#### Use case and problem statement

See title. It takes hours to manually detect anomalies. This feature will help a lot with that.

#### How to measure

Tricky, but possible. Measure the time spent before this is introduced and after.

#### Adoption plan

This can be embedded in the MR as a comment to review detected anomalies.

**MR Context**

* Merge Request: [MR #123 or link]
* Branch: [feature/branch-name]
* Changed Files: [key files modified - e.g., auth.py, checkout.js]
* Test Status: [X/Y tests failing, which test suite]

**Failure Timeline**

* When: [time range - e.g., "started failing at 2:30 PM today"]
* Frequency: [every run/intermittent/specific tests only]
* Environment: [CI pipeline/staging/local]

**Log Data**
Application Logs:
`[Paste relevant log snippets from the timeframe when tests started failing]`
Test Execution Logs:
`[Paste test runner output, error messages, stack traces]`
System/Infrastructure Logs (if available):
`[Database logs, container logs, network logs, etc.]`

**Anomaly Detection Request**
Analyze the logs to identify anomalies that correlate with the MR test failures:

**Pattern Analysis**

* New error messages or exceptions not seen in baseline
* Unusual frequency of existing errors
* Response time spikes or performance degradation
* Resource usage anomalies (memory, CPU, connections)

**Timing Correlation**

* Log events that coincide with test failure timestamps
* Sequence of events leading up to failures
* Dependencies or services showing issues

**Code Change Impact**

* Log patterns related to modified code paths
* New database queries or API calls
* Authentication/authorization anomalies
* Data validation or serialization issues

**Output Required**
Critical Anomalies (Likely Causing Failures):

* Anomaly 1: [description + log evidence]
* Anomaly 2: [description + log evidence]

Suspicious Patterns (Worth Investigating):

* Pattern 1: [description + frequency/timing]
* Pattern 2: [description + frequency/timing]

Immediate Troubleshooting Steps:

* [First thing to check based on anomalies]
* [Second action item]
* [Third action item]

Root Cause Hypothesis: [Most likely explanation based on log analysis]
