---
title: "Availability Measurement for GitLab SaaS Services"
description: "This policy specifies how availability is measured for GitLab.com, GitLab Dedicated and GitLab Dedicated for Government"
controlled_document: true
---

## GitLab Service Level Agreement - Availability Definition

### Service Availability Commitment

GitLab will use commercially reasonable efforts to make the [Covered Experiences](#covered-experiences)
available with a Monthly Uptime Percentage of at least **99.9%** during each calendar month.

### Covered Experiences

The following GitLab features and services are covered under this SLA ("Covered Experiences"):

1. Issues and Merge Requests
1. Git Operations (push, pull, clone via HTTPS and SSH)
1. Container Registry operations
1. Package Registry operations
1. Pages hosting
1. API Requests (limited to the above Covered Experiences only)

### Downtime Minute Definition

A **"Downtime Minute"** occurs when either:

(a) The **Error Rate** in a given minute exceeds **20%** with a minimum threshold of **50** [Valid Customer Requests](#valid-request-definition) during that minute; OR

(b) The Service was unavailable as determined by GitLab's internal and external monitoring systems.

**"Error Rate"** means the percentage of Customer's [Valid Customer Requests](#valid-request-definition)
to [Covered Experiences](#covered-experiences) that result in server errors
(defined as HTTP `5xx` status codes or connection timeouts exceeding 30 seconds) during a 1-minute period.

Downtime Minutes do not include any [Excluded Minutes](#excluded-minutes) as defined in this document.

### Valid Request Definition

**"Valid Request"** means a request that meets all of the following criteria:

1. **Properly authenticated and authorized** - The request includes valid authentication
   credentials and the user has appropriate permissions for the requested operation

1. **Correctly formed** - The request:
   1. Uses documented API endpoints, parameters, and methods
   1. Follows GitLab's published API specifications and documentation
   1. Contains syntactically correct Git commands (for Git operations)
   1. Includes required headers and properly formatted request bodies

1. **Within usage limits** - The request:
   1. Does not exceed documented rate limits
   1. Does not exceed size limits (e.g., file size, repository size, payload size)
   1. Originates from non-blocked IP addresses or users
   1. Complies with fair use policies

1. **Non-malicious** - The request:
   1. Does not attempt to exploit security vulnerabilities
   1. Does not contain malicious code or payloads
   1. Is not part of a DDoS or other attack pattern
   1. Does not attempt to circumvent access controls

1. **Supported operations** - The request:
   1. Targets features included in the customer's subscription tier
   1. Uses generally available features (not experimental/beta)

The following are excluded from Valid Requests:

1. Requests that receive HTTP `4xx` errors due to client-side issues
1. Requests to deprecated API endpoints after the deprecation date
1. Requests from automated testing or monitoring tools not operated by GitLab
1. Preflight/OPTIONS requests
1. Health check or status endpoint requests

### Excluded Minutes

The following minutes are excluded from being counted as Downtime Minutes:

1. Scheduled Maintenance windows communicated at least 48 hours in advance
1. Emergency maintenance necessary to address critical security or data integrity issues
1. Force Majeure events or general Internet connectivity issues
1. Issues caused by Customer's use of the Service in violation of the Terms of Service
1. Issues caused by equipment, software, or services not provided or controlled by GitLab
1. Features or services explicitly labeled as Alpha, Beta, or Preview
1. Customer-initiated actions that cause service disruption

### Calculating Monthly Uptime Percentage

**"Monthly Uptime Percentage"** is calculated as:

$$\text{Monthly Uptime Percentage} = \frac{\text{Total Minutes in Month} - \text{Downtime Minutes}}{\text{Total Minutes in Month}} \times 100$$

Where:

- **"Total Minutes in Month"** = Total number of minutes in the calendar month
- **"Downtime Minutes"** = Total number of minutes in a calendar month when
  Covered Experiences met the Downtime Minute definition,
  excluding any Excluded Minutes

### Service Credits

If the Monthly Uptime Percentage falls below 99.9%, Customer may request Service Credits according to:

| Monthly Uptime Percentage | Service Credit |
|---------------------------|----------------|
| 99.5% - < 99.9% | 5% of monthly fees |
| < 99.5% | 10% of monthly fees |

### Credit Request Process

To receive a Service Credit, Customer must:

1. Submit a request within 30 days after the end of the affected month
1. Include information about when the Service was unavailable
1. Provide reasonable detail about attempted access to Covered Experiences

GitLab will verify the claim against internal monitoring data and, if validated, issue credits against future invoices.

### Remedy

This SLA and any applicable Service Credits constitute Customer's sole and exclusive remedy for any failure to meet the Service Availability commitment.
