---
owning-stage: "~devops::tenant scale"
title: 'Organizations ADR 007: Organization sign in'
status: accepted
creation-date: "2025-11-19"
authors: [ "@peterhegman" ]
---

## Context

Due to some privacy and security concerns with the previous organization sign in flow documented in [Organizations ADR 005](./005_organization_login.md) the flow will be modified to avoid leaking information about the organization the user is signing into. Previously we planned to redirect to branded organization sign in pages at `gitlab.com/o/<org-path>/users/sign_in` after entering your email/username. Concerns were raised about redirecting users with generic email addresses (such as `john@gmail.com`) to branded organization sign in pages and leaking information about the organization.

## Decision

For the first iteration of protocells we will not redirect to branded organization sign in pages (e.g. `gitlab.com/o/<org-path>/users/sign_in`). You will enter your email/username on the global sign in page and will be routed to the correct cell using a cookie.

## Sign in flow

When signing into the legacy cell we will show the password field with JavaScript without reloading the page so that password managers can prefill the password field. See [consequences](#consequences) for more information about password managers and signing into an organization on the protocell.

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
  User ->> Browser: Enter email/username
  User ->> Browser: Click "Continue" button
  Browser ->> Router: AJAX POST email/username
  Router ->> LegacyCell: Route to legacy cell
  LegacyCell ->> Typology: Request cell for email/username
  Typology ->> LegacyCell: Return cell ID
  
  alt If user is on Legacy Cell
    LegacyCell ->> Browser: Return success (no cookie)
    Browser ->> Browser: Show password field with JavaScript (no reload)
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    Browser ->> Router: POST credentials
    Router ->> LegacyCell: Route to legacy cell
    LegacyCell ->> Browser: Authenticate
  else If user is on Protocell
    LegacyCell ->> Browser: Return success with cell ID cookie
    Browser ->> Router: Reload the page - GET /users/sign_in?login=foo@bar.com (with cell ID cookie)
    Router ->> Protocell: Route to protocell from cookie
    Protocell ->> Browser: Render sign-in page with email/username prefilled and password field shown
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    Browser ->> Router: POST credentials
    Router ->> Protocell: Route to protocell
    Protocell ->> Browser: Authenticate
  end
```

### Format of AJAX POST request to Rails -> Typology service

#### Request

```http
POST /users/sign_in/login
Host: gitlab.com
Content-Type: application/json

{
  "email": "john@gmail.com",
}
```

### Response for user on legacy cell

**Status:** `200 OK`

**JSON Body:**

```json
{
  "status": "success",
}
```

**Cookies Attached:**

None

### Response for user on protocell

**Status:** `200 OK`

**JSON Body:**

```json
{
  "status": "success",
}
```

**Cookies Attached:**

- `cell_id`: ID of the cell the user should be routed to

### Response for user not found

**Status:** `401 Unauthorized`

**JSON Body:**

```json
{
  "status": "unauthorized",
}
```

**Cookies Attached:**

None

### OmniAuth

Users on the protocell must first enter their email/username before the OmniAuth options (e.g Google, SAML, etc) will work. If they try to use the OmniAuth options before entering their email/username they will get an error message. We will adjust the error message to explain they need to first enter their email/username.

### Signing in with a passkey

Since passkeys will be stored on the specific cell you are signing into we first need to route the user to the cell they are signing into. The `Sign in with passkey` button will be shown after the user enters their email/username and they have been routed to the cell they are signing into.

### Alternative Access

If a user knows their organization path they can directly access organization sign in pages at `gitlab.com/o/<org-path>/users/sign_in`.

## Consequences

When signing into an organization on the protocell we will be required to reload the sign in page after entering email/username to route to the protocell. This means that some password managers may require an extra click to fill the password in the second step.

## Future iterations

Users with verified domains (e.g. `john@apple.com`) will be redirected to organization sign in pages (e.g. `gitlab.com/o/<org-path>/users/sign_in`). Users with generic email addresses (such as `john@gmail.com`) will go through the flow using `/users/sign_in` using a cookie to route to the protocell.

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
  User ->> Browser: Enter email/username
  User ->> Browser: Click "Continue" button
  Browser ->> Router: AJAX POST email/username
  Router ->> LegacyCell: Route to legacy cell
  LegacyCell ->> Typology: Request cell for email/username
  Typology ->> LegacyCell: Return cell ID
  
  alt If user is on Legacy Cell
    LegacyCell ->> Browser: Return success (no cookie)
    Browser ->> Browser: Show password field with JavaScript (no reload)
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    Browser ->> Router: POST credentials
    Router ->> LegacyCell: Route to legacy cell
    LegacyCell ->> Browser: Authenticate
  else If user is on Protocell
    alt If user has verified domain (e.g. john@apple.com)
      LegacyCell ->> Browser: Return success with redirect URL of gitlab.com/o/<org-path>/users/sign_in?login=john@apple.com
      Browser ->> Router: Redirect with JavaScript - GET /o/<org-path>/users/sign_in?login=john@apple.com
    else If user has no verified domain (e.g. john@gmail.com)
      LegacyCell ->> Browser: Return success with cell ID cookie
      Browser ->> Router: Reload the page - gitlab.com/users/sign_in?login=john@gmail.com (with cell ID cookie)
    end
    Router ->> Protocell: Route to protocell
    Protocell ->> Browser: Render sign-in page with email/username prefilled and password field shown
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    Browser ->> Router: POST credentials
    Router ->> Protocell: Route to protocell
    Protocell ->> Browser: Authenticate
  end
```
