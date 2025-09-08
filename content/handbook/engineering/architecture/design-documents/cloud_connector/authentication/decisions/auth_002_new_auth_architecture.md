---
title: "Cloud Connector ADR AUTH-002: New Auth architecture integration"
status: proposed
creation-date: "2025-09-08"
authors: [ "@mkaeppler" ]
coaches: [ "@grzesiek" ]
dris: [ "@mkaeppler" ]
owning-stage: "~devops::software supply chain security"
participating-stages: []
toc_hide: true
---

## Context

GitLab is working on [redesigning its auth stack](https://gitlab.com/gitlab-org/architecture/auth-architecture/design-doc).

We [found](https://gitlab.com/gitlab-org/gitlab/-/issues/545931) that Cloud Connector would benefit from this proposed new architecture in several ways:

- **Improve security:**
  - Reduce the number of GitLab-managed keys from 2 to 1
  - Reduce the number of token types used from 2 to 1
  - Reduce scope of tokens from "tenant" to "end user"
  - Minimize permissions granted by these access token
- **Reduce maintenance overhead:**
  - Reduce token issuer systems from 3 to 1
  - Reduce architectural drift between single- and multi-tenant setups

**NOTE:** The majority of this ADR is written with self-managed customers in mind, as Cloud Connector's primary purpose
is to broker trust between systems in GitLab-external trust boundaries and GitLab's own trust boundary. We treat gitlab.com
as a special case of this architecture, for which we may decide to add shortcuts to improve performance and therefore UX
in our multi-tenant env.

## Decision

Rework Cloud Connector's architecture to align with New Auth, with the following key changes:

- Collapse the two existing token types (IJWTs, UJWTs) into a single user-scoped token
- Centralize token issuing logic that is currently spread across GitLab Rails (multi-tenant IJWTs), the [Customers Portal](https://customers.gitlab.com) (CDot, single-tenant IJWTs) and the AI Gateway (UJWTs) into the Secure Token Service (STS), i.e. into the GitLab
  Adaptive Trust Environment (GATE)
- Centralize entitlement authority in CDot as the SSoT for both single- and multi-tenant use cases
- Replace entitlement and trust delegation through powerful IJWT access tokens by distributing two new credentials to customers:
  - A private key customers can use to create user tokens for accessing CC backends in their local L2 GATE
  - A cloud credentials ("CloudCreds") data structure that is used to validate these tokens in CC backends

We think this aligns well with a number of [stated requirements](https://gitlab.com/gitlab-org/architecture/auth-architecture/design-doc/-/tree/main/requirements):

| Requirements                                                                                                                                                                                                                  | Consequences                                                                                                                                                                                       |
| ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **AR2-EV-5:** Reduce complexity associated with making all authentication and authorization decisions inside GitLab monolith. <br><br>**AR3-IS-2:** Allow making selected authorization decisions outside of GitLab monolith. | Move business logic and database queries for permission checks from Rails monolith to STS/PDP.<br><br>Rails instead maps the final permissions to the session context.                             |
| **AR3-IS-3:** Support direct, pre-authenticated and pre-authorized, access to satellite services, without the need of going through GitLab monolith.<br><br>                                                                  | Migrate from UJWTs to a single generalized token that can be used both for proxied and Direct Access.                                                                                              |
| **AR3-IS-1:** Pre-authenticate incoming requests outside of GitLab monolith.<br><br>**AR5-ZT-1:** Move GitLab runtime architecture to a ZeroTrust model.                                                                      | Multi-layered auth with down-scoping as request progresses upstream.<br><br>Progress from instance/namespace scope to per-user scope.                                                              |
| **AR5-ZT-2:** Prevent lateral access via exfiltrated tokens.<br><br>**AR5-ZT-3:** Preauthenticate, preauthorize and sign a request before it reaches the deployment unit.                                                     | _Not part of this ADR. We could leverage DPoP instead to render leaked tokens unusable._                                                                                                           |
| **AR5-ZT-5:** Restrict and eventually remove usage of wide tokens (PAT / user cookie equivalent) from internal processing.                                                                                                    | Remove IJWTs. Use only user-scoped tokens.                                                                                                                                                         |
| **AR6-AS-1:** Application developers get “security by default”.                                                                                                                                                               | Remove necessity to call into Cloud Connector Ruby APIs at all the right places.<br><br>All permissions will be encoded into both session context as well as a token for making upstream requests. |

## Proposal

### Concepts and terms

**Existing today:**

- CC backend: GitLab-hosted cloud service such as the AI gateway that uses Cloud Connector auth
- RSA PKey: GitLab-held private key (root key) used to sign credentials used for accessing GitLab cloud services
- JWK: JSON Web Key, a JSON-based representation of these RSA keys
- JWT: JSON Web Token, a JSON-based representation of an access or identity token
- IJWT: Cloud Connector specific instance-scoped JWT (where instance means tenant/customer) for proxied backend access
- UJWT: Cloud Connector specific user-scoped JWT (obtained from CC backend by narrowing down a given IJWT)
- OIDC Discovery: Standard to distribute public keys as JSON objects over web APIs
- Direct Access: Ability for clients to directly access CC backend resources like AI gateway endpoints with a UJWT

**Borrowed from New Auth proposal:**

- URT: Uniform Request Token holding end-user entitlements
- STS: Secure Token Service, mints tokens before a request passes into Rails, where it expands into session context
- PDP: Holds and executes logic as it relates to granting user entitlements encoded in a token
- IAM_TS: Query and update IAM data, including Cloud Connector entitlements and customer keys

**New in this proposal:**

- Cloud Credentials (CloudCreds): A collection of entitlement and validation data, encoded as a JSON Web Signature (see [Cloud Creds data structure](#cloudcreds-data-structure)). Used to establish trust between self-managed customers and GitLab cloud services.

### Design criteria

- **Cloud entitlement front-loading.** All cloud entitlements should be readily accessible in the Rails user session, not just right before making requests upstream.
  - Streamlines permission access ([Unit Primitives](https://docs.gitlab.com/development/cloud_connector/configuration/) vs [Declarative Policy](https://docs.gitlab.com/development/policies/))
  - Simplifies business logic and improves developer ergonomics in Rails monolith
  - Reduces likelihood for security holes
- **Only user-scoped access tokens.** A token entering a CC backend service will always be tied to an end-user, not an instance or namespace. There will be only one kind of Cloud Connector token.
  - Reduces complexity in existing token management
- **Principle of least privilege.** A token minted to access cloud services contains the least amount of privileges necessary to access endpoint relevant to the originating request.
  - Reduces blast radius of leaked bearer tokens
- **Only short-lived tokens.** A token minted to access cloud services will be short-lived (minutes).
  - Reduces blast radius of leaked bearer tokens
- **Minimize drift between single- and multi-tenant setups.** In all cases, entitlements are issued and signed by CDot, and tokens are always minted in the same service component (the STS).
  - Reduces maintenance overhead as a result of two separate Ruby implementations and key holders
  - Cloud backends only need to discover keys held by CDot
- **Reduce number of secret keys in online systems.** Only CDot will hold a root key to sign CloudCreds.
  Optionally, the cloud STS holds the same key to streamline gitlab.com token verification.
  - Reduces maintenance overhead and security risks arising from holding more than one GitLab-managed key
- **No new components or infrastructure.** Build purely on systems already proposed with New Auth.
  - Minimizes system complexity and maintenance
- **Direct Access is not a special case.** Grant direct access to any CC backend without additional keys or implementations.
  - Minimizes system complexity and maintenance

### CloudCreds data structure

Instead of issuing IJWTs, which contain the set of all cloud entitlements a customer may have, we will instead issue two separate
credentials to customers:

- A private customer key in [JWK encoding](https://datatracker.ietf.org/doc/html/rfc7517), which can be used by any STS instance around the world to mint Cloud Connector tokens
- CloudCreds, a [JSON Web Signature (JWS)](https://datatracker.ietf.org/doc/html/rfc7515) containing:
  - A short-lived certificate for the private customer key, signed with the GitLab-held root key
  - A set of cloud entitlements, describing what a customer may access in GitLab cloud infrastructure
  - A cryptographic signature, created using the GitLab-held root key

CloudCreds are the primary vehicle by which we can delegate trust to self-managed customers who make
requests into GitLab cloud infrastructure. In a nutshell, customer-local STS instances will be able
to sign tokens for use with CC backends using their own private key, while Cloud Connector
backends can validate these tokens by first validating the corresponding CloudCreds, then using the
enclosed certificate (now proven valid) to validate the token itself.

#### Storage and life-cycle

JWKs and CloudCreds are emphemeral. While they originate from CDot and may be stored or cached in other systems,
CDot itself does not store them itself.
Because their utility expires along with the embedded certificate (after which no more tokens can be validated
with this certificate), new keys and CloudCreds need to be requested from CDot regularly.

Keys and CloudCreds are sent to the L2 cell-local [IAM_TS RPC service](https://gitlab.com/gitlab-org/architecture/auth-architecture/design-doc/-/blob/main/proposals/003-iam-ts-service.md) and its underlying database, where they are accessible to other GATE services.
Customer keys and CloudCreds will be scoped (and linked) to an Organization.

Both data structure are not needed in GATE levels other than L2, because they only used by STS to create Cloud Connector tokens,
which requires full access to detailed cloud entitlement storage. An exception could be if attestation delegation is used
to [distribute CloudCreds](#jws-distribution), in which case they should replicate to L1 and L0 Spanner as they need to be highly available
for token validation in CC backends.

#### Example

**Private key example:**

```json
{
  "kid": "(unique customer key ID)",
  "kty": "RSA",
  "n": "skXBc8oG...",
  "e": "AQAB",
  "d": "SKMReqtTa...",
  "p": "6DrXCjo...",
  "q": "xIUPs3Qs...",
  "dp": "tQepOj_KgTeW...",
  "dq": "i-QcdSYx4f...",
  "qi": "1_coWkify3c0..."
}
```

Because CloudCreds are a JWS, they consist of:

- A JOSE header, describing how the JWS is cryptographically signed
- A JWS Payload, holding data relevant to applications
- A JWS Signature, which receivers must validate to assert tamper-free data

**Payload example:**

```json
{
  "iss": "https://customers.gitlab.com",
  "exp": 1300819380,
  "pkey_kid": "(unique customer key ID)",
  "pkey_x5c": [
    "a54sdUGkhd..."
  ],
  "entitlements": {
    ...
  }
}
```

- `iss`: The JWS issuer
- `exp`: Expiration UNIX time (e.g. `now + 3 days`)
- `pkey_kid`: Must match the `kid` value of the customer's private JWK
- `pkey_x5c`: Base64-encoded X.509 DER certificate for the key identified by `pkey_kid`
  - Signed with the GitLab-held private root key
  - Expires at `exp`
- `entitlements`: Cloud entitlements for this tenant or customer. Structure is TBD, but they might
  be segmented by audience, i.e. which CC backend they are valid for

### Request and data flow

At a high level, there are two data flows:

1. An asynchronous (out-of-band) flow, to distribute CloudCreds.
2. A synchronous (in-band) flow, to mint and validate CloudCreds.

We will use the AI gateway as a representative example for any CC backend.

Legend:

- _italic text_: New functionality
- normal text: Existing functionality

#### Out-of-band: Customer triggers credential refresh

This flow triggers when a customer buys a new subscription or refreshes their access credentials.

1. Customer purchases subscription on `customers.gitlab.com` (CDot), stored in the local PG database
2. Rails/Sidekiq:
   1. Initiates access data sync from CDot on regular schedule
   2. Makes `cloudConnectorAccess` GraphQL query to CDot over HTTPS with the license key attached
3. CDot:
   1. Loads the long-lived, GitLab-owned private root key
   2. Verifies customer license and subscriptions
   3. _Creates new JWK + CloudCreds, includes them in response_
4. Rails/Sidekiq:
   1. _Sends Update Notification with JWK + CloudCreds to IAM-TS Update API_
   2. _IAM-TS stores JWK + CloudCreds in local `pg_iam` DB as encrypted blob_

```mermaid
sequenceDiagram
    participant Customer
    participant CDot
    participant CDotDB as PG (CDot)
    participant Rails as Rails/Sidekiq
    participant IAMTS as IAM_TS
    participant IAMDB as pg_iam Database

    %% Step 1: Customer purchases subscription
    Customer->>CDot: 1. Purchase subscription
    CDot->>CDotDB: Store subscription data

    %% Step 2a & 2b: Sidekiq initiates sync and Rails queries CDot
    Note over Rails: Regular schedule triggers<br/>Sidekiq job
    Rails->>CDot: 2. cloudConnectorAccess GraphQL query<br/>(HTTPS + license key)

    %% Step 3: CDot processing
    Note over CDot: 3a. Load long-lived GitLab-owned<br/>private root key
    CDot->>CDotDB: 3b. Verify customer license<br/>and subscriptions
    CDotDB-->>CDot: License verification result

    Note over CDot: 3c. Create new JWK + CloudCreds
    CDot-->>Rails: Response with JWK + CloudCreds

    %% Step 4: Rails sends to IAM_TS
    Rails->>IAMTS: 4a. Update Notification<br/>with JWK + CloudCreds
    IAMTS->>IAMDB: 4b. Store JWK + CloudCreds as encrypted blob
    IAMDB-->>IAMTS: Storage confirmation
    IAMTS-->>Rails: Update confirmation
```

#### In-band: End-user makes Duo request

1. Client requests `/api/v4/code_suggestions/completions` with PAT
2. _Envoy performs pre-auth step with STS and swaps PAT for two tokens:_
   1. A URT representing the GitLab Rails session entitlements (not part of this proposal)
   2. _A JWT for use with the AI gateway specifically_
3. STS/PDP:
   1. _Fetches JWK + CloudCreds via IAM-TS Lookup API_
   2. _Decodes customer JWK into RSA private key_
   3. _Decodes entitlements superset from JWS_
   4. _Creates new downscoped JWT for AIGW access, signed with customer JWK_
4. Envoy injects tokens into request, then forwards it to Rails
5. Rails:
   1. Handles `/api/v4/code_suggestions/completions`
   2. _Decodes entitlements from tokens into GitLab session context
      (Cloud Connector JWT must also remain intact in the session)_
   3. Duo business logic runs, acting on entitlements, collecting context etc.
   4. Business logic prepares request to AI gateway, attaches CC JWT
6. AI gateway:
   1. (async) Obtains public key for GitLab root key from CDot via OIDC key discovery
   2. _Obtains the JWS for this customer (see [JWS distribution](#jws-distribution))_
   3. _Validates signature of the JWS with key from step 1_
   4. _Validates the JWT with the pub key held in the certificate embedded in the JWS_
   5. Verifies that entitlements granted in JWS are a superset of entitlements requested in the token
   6. Performs requested operation and returns response

A notable property of this approach is that a Cloud Connector JWT can be at most as powerful
as the total entitlement set encoded in the CloudCreds JWS.

```mermaid
sequenceDiagram
    participant Client
    participant Envoy
    participant STS as STS/PDP
    participant IAMTS as IAM_TS
    participant Rails
    participant AIGW as AI Gateway
    participant CDot

    %% Step 1: Client request
    Client->>Envoy: 1. GET /api/v4/code_suggestions/completions<br/>(with PAT)

    %% Step 2: Envoy pre-auth with STS
    Note over Envoy: 2. Pre-auth step with STS<br/>swaps PAT for tokens
    Envoy->>STS: Token exchange request (PAT)

    %% Step 3: STS/PDP processing
    STS->>IAMTS: 3a. Fetch CloudCreds via Lookup API
    IAMTS-->>STS: CloudCreds response

    Note over STS: 3b. Decode customer JWK<br/>into RSA private key
    Note over STS: 3c. Decode entitlements superset<br/>from JWS
    Note over STS: 3d. Create downscoped JWT for AIGW<br/>signed with customer JWK

    STS-->>Envoy: URT + JWT tokens

    %% Step 4: Envoy forwards to Rails
    Envoy->>Rails: 4. Forward request with injected tokens

    %% Step 5: Rails processing
    Note over Rails: 5a. Handle /api/v4/code_suggestions/<br/>completions endpoint
    Note over Rails: 5b. Decode entitlements from tokens<br/>into GitLab session context<br/>(CC JWT remains intact)
    Note over Rails: 5c. Duo business logic runs<br/>on entitlements, collect context
    Rails->>AIGW: 5d. AI gateway request<br/>with CC JWT attached

    %% Step 6: AI Gateway processing
    par AI Gateway Validation
        AIGW->>CDot: 6a. (async) Obtain public key<br/>via OIDC key discovery
        CDot-->>AIGW: GitLab root public key
    and
        Note over AIGW: 6b. Obtain JWS for customer
        Note over AIGW: 6c. Validate JWS signature<br/>with root key
        Note over AIGW: 6d. Validate JWT with pub key<br/>from JWS certificate
        Note over AIGW: 6e. Verify entitlements superset<br/>vs requested entitlements
    end

    Note over AIGW: 6f. Perform requested operation
    AIGW-->>Rails: AI response
    Rails-->>Envoy: API response
    Envoy-->>Client: Final response
```

#### JWS distribution

To validate a token, a CC backend must have access to the CloudCreds JWS
because it holds the customer's total set of cloud entitlements as well as the public
key used to validate token signatures.

- **Option 1:** Nested attestation
  - **JWS is embedded in JWT**
  - No additional external state needed
  - Backend first validates inner JWS (with key from CDot) then outer JWT with key from JWS
  - Benefits:
    - Stateless approach, no external state management
    - Lower overall system complexity
  - Drawbacks:
    - Increased token size
- **Option 2:** Attestation delegation
  - **JWS is not embedded in JWT**
  - Only a reference to it (attestation)
  - JWS must therefore be accessible to cloud services
    - CDot could post this to cloud IAM_TS instead of just making it accessible to Rails
      - When validating a JWT, a cloud backend lazily loads the referenced JWS from the cloud IAM_TS
        - Alternatively: Cloudflare worker does this and injects it into the request path
  - Benefits:
    - Smaller token size
  - Drawbacks:
    - Increased system complexity
    - Additional state management needed

## Self-hosted and multi-tenant GitLab

The approach above contains some complexity that is necessary for trust delegation when briding customer-hosted
and GitLab-hosted services. With setups like [Duo Self-hosted](https://docs.gitlab.com/administration/gitlab_duo_self_hosted/)
and on gitlab.com, where all systems are deployed to the same trust boundary, shortcuts can be taken to increase
performance or reduce system complexity.

We suggest the following changes be made to the above approach when deploying Rails and CC backends into the same trust boundary.

### GitLab.com

- **No Sidekiq syncs.** On gitlab.com, we do not use Sidekiq to reconcile tenant subscription data between Rails and CDot.
  Instead, callbacks are made from CDot to the Rails APIs running on gitlab.com whenever subscription state changes.
  We propose to use the same mechanism to transmit CloudCreds from CDot to Rails in self-hosted or multi-tenant envs.
- **Use single private key.** Because the STS and CDot run in the same trust boundary on gitlab.com,
  we do not strictly need to issue an additional JWK to sign access tokens.
  Instead, we can deploy the STS and CDot with the same root key, and sign both the JWS and JWTs with the same key.
  This would allow us to omit the `pkey_x5c` element from CloudCreds, allowing for a leaner
  data structure, which could improve performance if it were to be transmitted as nested attestation. Both CloudCreds and tokens
  can then be validated with the public key obtained from a CDot OIDC discovery request. We can signal which key was
  used with the `pkey_kid` parameter in the JWS payload.

### Self-hosted and air-gapped environments

When self-hosting systems like the AI gateway, customers often run air-gapped setups. This means none of their systems
can reach out to CDot or other GitLab-hosted online services.

- **Fixed CloudCreds data structure.** Since CloudCreds cannot be synced from CDot in air-gapped envs,
  we will need to provision them differently, e.g. through a one-time setup step when setting up the license.
  The approach is overall TBD and be fleshed out in a future ADR.
- **Custom private key.** Allow customers to configure their own private root key when deploying the STS.
  When minting tokens, this key is used to sign tokens, and its public key will be embedded in the token
  as an `pkey_x5c` claim (see [self-contained JSON Web Tokens](https://curity.io/resources/learn/self-contained-jwts/)).
  This is necessary because OIDC Discovery is only supported with CDot under this proposal.

## Iterations

Today we carry all customer entitlements in the IJWT rather than CloudCreds. However, since both are JOSE
constructs, a natural progression path opens up:

- Instead of creating CloudCreds, continue issuing IJWTs via CDot
- Instead of storing CloudCreds in IAM_TS, store IJWTs
- Instead of minting new user-scoped tokens in STS, load IJWT from IAM_TS instead
- Inject IJWT into request path before request hits Rails

This allows us to put all required architectural pieces into place without reworking the entire permissioning
system.

## Alternatives

### Do nothing

We have the option to do some or none of what is proposed here, because unlike PATs, Cloud Connector tokens
  are not strictly needed before a request enters Rails, only once Rails makes upstream requests.
  This allows us to remain fully operational even if New Auth would otherwise be deployed in its entirety
  and dovetail into it over time.

### Cloud STS mints access tokens for self-managed

Instead of using trust delegation, we could "daisy-chain" STS instances such that for self-managed customers,
the local L2 GATE STS forward its request to the GitLab-hosted cloud STS. All customer permissions, regardless
of whether they are SM, Dedicated or gitlab.com customers, would need to be stored in the cloud IAM_TS DBs.

Since it would add significant latency for a SM customer to put a cloud service on every request path, these
token fetches from a cloud STS would need to be cached for some time (e.g. in Redis).

Rough request flow:

- Customer GitLab instance receives request
- Customer STS looks up CC token in a cache (e.g. Redis)
- If no token found: forward request to cloud STS
- Cloud STS contacts cloud IAM DB to find entitlements
- Cloud STS mints and returns token
- Customer STS caches and returns token

Benefits:

- Simpler architecture, less machinery needed
- No syncs with CDot needed; cloud STS always mints tokens
- No need to pass around keys or other credentials
- Keeps token size lean

Drawbacks:

- Cloud STS must be publicly routed so that any GitLab instance around the world can dial it
- Cloud STS needs to handle any customer traffic, not just that of gitlab.com
- Puts cloud service onto customer-local auth path (latency and reliability could suffer),
  but could be mitigated through caching and pre-fetching

For self-hosted/air-gapped setups, no forwarding would happen. Tokens are minted by the local STS.
