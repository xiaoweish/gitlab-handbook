---
owning-stage: "~devops::tenant scale"
title: 'Organizations ADR 007: Organization sign in'
status: accepted
creation-date: "2025-11-19"
authors: [ "@peterhegman" ]
---

## Context

Due to some privacy and security concerns with the previous organization sign in flow documented in [Organizations ADR 005](./005_organization_login.md) the flow will be modified to avoid leaking information about the organization the user is signing into. Previously we planned to redirect to branded organization sign in pages at `/o/<org-path>/users/sign_in` after entering your email/username. Concerns were raised about redirecting users with generic email addresses (such as `john@gmail.com`) to branded organization sign in pages and leaking information about the organization.

## Decision

Users will go through the sign in flow on the global sign in page (`/users/sign_in`) and be routed to the correct cell behind the scenes. In the future when organizations support verified domains, users with a verified domain will be redirect to branded organization sign in pages (e.g. `/o/<org-path>/users/sign_in`).

## Sign in flow

### Without verified domains

```mermaid
sequenceDiagram
  actor User as User
  participant Browser as Browser
  participant Router as Router
  participant LegacyCell as Legacy Cell
  participant Topology as Topology Service
  participant Protocell as Protocell

  User ->> Browser: Navigate to gitlab.com/users/sign_in
  Browser ->> Router: GET /users/sign_in
  Router ->> LegacyCell: Route to legacy cell
  LegacyCell ->> Browser: Render sign-in page
  User ->> Browser: Enter email/username
  User ->> Browser: Click "Continue" button
  Browser ->> Router: AJAX GET /users/sign_in/login?login=john@gmail.com
  Router ->> Topology: Request cell using `login` param
  Topology ->> Router: Return cell ID
  alt If user is on Legacy Cell
    Router ->> LegacyCell: Route to legacy cell
    LegacyCell->>Browser: JSON response { "sign_in_path": null }
    Browser ->> Browser: Show password field with JavaScript (no reload)
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    Browser->>Router: POST /users/sign_in { "login": "john@gmail.com", "password": "foo" }
    Router ->> Topology: Request cell using `login` param
    Topology ->> Router: Return cell ID
    Router ->> LegacyCell: Route to legacy cell
    LegacyCell ->> Browser: Authenticate
  else If user is on Protocell
    Router ->> Protocell: Route to protocell
    Protocell->>Browser: JSON response { "sign_in_path": '/users/sign_in?login=john@gmail.com' }
    Browser ->> Router: Navigate to sign_in_path from JSON response using JavaScript
    Router ->> Topology: Request cell using `login` param
    Topology ->> Router: Return cell ID
    Router ->> Protocell: Route to protocell
    Protocell ->> Browser: Render sign-in page
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    Browser->>Router: POST /users/sign_in { "login": "john@gmail.com", "password": "foo" }
    Router ->> Topology: Request cell using `login` param
    Topology ->> Router: Return cell ID
    Router ->> Protocell: Route to protocell
    Protocell ->> Browser: Authenticate
  end
```

### With verified domains

In the future when organizations supports verified domains we will be able to redirect users with a verified domain to branded organization sign in pages (e.g. `/o/<org-path>/users/sign_in`).

```mermaid
sequenceDiagram
  actor User as User
  participant Browser as Browser
  participant Router as Router
  participant LegacyCell as Legacy Cell
  participant Topology as Topology Service
  participant Protocell as Protocell

  User ->> Browser: Navigate to gitlab.com/users/sign_in
  Browser ->> Router: GET /users/sign_in
  Router ->> LegacyCell: Route to legacy cell
  LegacyCell ->> Browser: Render sign-in page
  User ->> Browser: Enter email/username
  User ->> Browser: Click "Continue" button
  Browser ->> Router: AJAX GET /users/sign_in/login?login=john@gmail.com
  Router ->> Topology: Request cell using `login` param
  Topology ->> Router: Return cell ID
  alt If user is on Legacy Cell
    Router ->> LegacyCell: Route to legacy cell
    LegacyCell->>Browser: JSON response { "sign_in_path": null }
    Browser ->> Browser: Show password field with JavaScript (no reload)
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    Browser->>Router: POST /users/sign_in { "login": "john@gmail.com", "password": "foo" }
    Router ->> Topology: Request cell using `login` param
    Topology ->> Router: Return cell ID
    Router ->> LegacyCell: Route to legacy cell
    LegacyCell ->> Browser: Authenticate
  else If user is on Protocell
    Router ->> Protocell: Route to protocell
    alt If user has verified domain (e.g. john@apple.com)
      Protocell->>Browser: JSON response { "sign_in_path": '/o/<org-path>/users/sign_in?login=john@apple.com' }
    else If user does not have verified domain (e.g. john@gmail.com)
      Protocell->>Browser: JSON response { "sign_in_path": '/users/sign_in?login=john@gmail.com' }
    end
    Browser ->> Router: Navigate to sign_in_path from JSON response using JavaScript
    Router ->> Topology: Request cell using `login` param
    Topology ->> Router: Return cell ID
    Router ->> Protocell: Route to protocell
    Protocell ->> Browser: Render sign-in page
    User ->> Browser: Enter password
    User ->> Browser: Click "Sign in" button
    alt If user has verified domain (e.g. john@apple.com)
      Browser->>Router: POST /o/<org-path>/users/sign_in { "login": "john@apple.com", "password": "foo" }
    else If user does not have verified domain (e.g. john@gmail.com)
      Browser->>Router: POST /users/sign_in { "login": "john@gmail.com", "password": "foo" }
    end
    Router ->> Topology: Request cell using `login` param
    Topology ->> Router: Return cell ID
    Router ->> Protocell: Route to protocell
    Protocell ->> Browser: Authenticate
  end
```

### AJAX GET /users/sign_in/login

#### Request

```http
GET /users/sign_in/login
Host: gitlab.com
Content-Type: application/json

{
  "login": "john@gmail.com",
}
```

#### Response

##### Request origin and current cell are the same

**Status:** `200 OK`

**JSON body:**

```json
{
  "sign_in_path": null
}
```

##### Request origin and current cell are different

**Status:** `200 OK`

**JSON body:**

```json
{
  "sign_in_path": "/users/sign_in?login=john@gmail.com"
}
```

##### User not found

**Status:** `401 Unauthorized`

**JSON body:**

```json
{
  "sign_in_path": null
}
```

### OmniAuth

Users on the protocell must first enter their email/username before the OmniAuth options (e.g Google, SAML, etc) will work. If they try to use the OmniAuth options before entering their email/username they will get an error message. We will adjust the error message to explain they need to first enter their email/username.

### Signing in with a passkey

Since passkeys will be stored on the specific cell you are signing into we first need to route the user to the cell they are signing into. The `Sign in with passkey` button will be shown after the user enters their email/username and they have been routed to the cell they are signing into.

### Alternative Access

If a user knows their organization path they can directly access organization sign in pages at `/o/<org-path>/users/sign_in`.

## Consequences

When signing into an organization on the protocell we will be required to reload the sign in page after entering email/username. This means that some password managers may require an extra click to fill the password in the second step.
