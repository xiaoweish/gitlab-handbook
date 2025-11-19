---
owning-stage: "~devops::tenant scale"
title: 'Organizations ADR 007: Organization sign in'
status: accepted
creation-date: "2025-11-19"
authors: [ "@peterhegman" ]
---

## Context

Due to some privacy and security concerns with the previous Organization sign in flow documented in [Organizations ADR 005](./005_organization_login.md) the flow will be modified to avoid leaking information about the organization the user is signing into. Previously we planned to have branded organization sign in pages at `gitlab.com/o/<org-path>/users/sign_in`. Concerns were raised about redirecting users with generic email addresses (such as `john@gmail.com`) to branded organization sign in pages and leaking information about the organization.

## Decision

For protocells we will not have branded organization sign in pages at organization scoped URLs (e.g. `gitlab.com/o/<org-path>/users/sign_in`). You will sign into gitlab using the global sign in page and will be routed to the correct cell behind the scenes. 

### Sign in flow

```mermaid
sequenceDiagram
  actor User as User
  participant Browser as Browser
  participant Router as Router
  participant LegacyCell as Legacy Cell
  participant Typology as Typology Service
  participant Protocell as Protocell

  User ->> Browser: Navigate to gitlab.com/users/sign_in
  Browser ->> Router: GET /users/sign_in
  Router ->> LegacyCell: Route to legacy cell
  LegacyCell ->> Browser: Render sign-in page
  User ->> Browser: Enter username/email
  User ->> Browser: Click "Continue" button
  Browser ->> LegacyCell: POST username/email
  LegacyCell ->> Typology: Request cell for username/email
  Typology ->> LegacyCell: Return cell ID
  LegacyCell ->> Browser: Set cookie with cell ID
  LegacyCell ->> Browser: Redirect to gitlab.com/users/sign_in
  Browser ->> Router: GET /users/sign_in (with cell cookie)
  Router ->> Protocell: Route to protocell from cookie
  Protocell ->> Browser: Render sign-in page
  User ->> Browser: Enter password
  User ->> Browser: Click "Sign in" button
  Browser ->> Protocell: POST credentials
  Protocell ->> Browser: Authenticate
```

#### OmniAuth

OmniAuth options (e.g Google, SAML, etc) will be shown on legacy cell and protocell sign in pages. Using OmniAuth sign in when signing into protocell will result in an error.

#### Signing in with a passkey

Since passkeys will be stored on the specific cell you are signing into we first need to route the user to the cell they are signing into. The `Sign in with passkey` button will be shown after the user enters their username/email and they have been routed to the cell they are signing into.

#### Alternative Access

For protocells there are no branded organization sign in pages (e.g. `gitlab.com/o/<org-path>/users/sign_in`). You must sign in through the global sign in page.

## Consequences

- Some password managers may require an extra click to fill in password in the second step.
- Not possible to directly sign into an organization without using the two step flow.
