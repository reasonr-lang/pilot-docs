# Sign-in

**Where:** the authentication module (`reasonr-auth`, required in `reasonr.yaml`), the ACLs `actor … = Auth.User` in each context, and the platform's `engine.yaml`.

Four kinds of people sign in to Fareline, and three kinds of machines:

| Who | How |
|---|---|
| staff | Keycloak's page, by password; invited by email |
| riders and drivers | by phone, on the app's own screen, with a texted code |
| business members | Keycloak's page; invited by their account's administrator |
| the integration service | client credentials of the service account `system-<role>` of each company's realm |
| an AI agent | the person's sign-in through the realm's public client `mcp` |

**A realm per company.** Each tenant's Keycloak realm is generated from the model by `reasonr-auth apply` (or imported whole by keycloak-config-cli in the platform's deployment): a client per app, the model's roles, a service account per external system, phone sign-in for the Rider and Driver apps. The same phone in two companies is two people.

**One identity, an actor per context.** A signed-in user is `Auth.User`, and each context's ACL says who that user is there: a rider in Riders, staff in Drivers, a member in Corporate.

[`auth.acl.rr`](https://github.com/reasonr-lang/pilot-model/blob/v0.7.11/src/contexts/Riders/acl/auth.acl.rr#L6-L8):

```rr from=pilot-model:src/contexts/Riders/acl/auth.acl.rr#L6
acl Auth
  actor Rider = Auth.User
  actor Staff = Auth.User
```

**The engine keeps the session**, and texts the phone's code through Twilio Verify:

```yaml
ingress:
  - type: http
    ui:
      auth:
        session:
          public: https://app.fareline.example.com
          key_env: REASONR_SESSION_KEY
          phone: { verify: { type: twilio, account_env: TWILIO_ACCOUNT, token_env: TWILIO_TOKEN, service: VA… } }
auth:
  - type: oidc
    issuer: https://sso.fareline.example.com/realms/{tenant}
    actor: { type: Auth.User }
    machine: client_id
```

**The integration service** answers the engine as each company's service account, with one master secret for every realm; so does the module's own account service, `reasonr-auth serve`.

## Why this way

Keycloak answers who a person is; the model answers what they may do. A realm per company keeps companies apart even at the identity provider, and generating it from the model means a new app or role reaches Keycloak with the release, not by hand. Nothing of Fareline runs inside Keycloak.

## The tests

The model's tests sign in with the test scheme. The module's own tests run the realm, the phone sign-in, the service accounts and an agent's MCP sign-in against a real Keycloak. In the demo tenant, the sign-in portal lets a tester be anyone, and `reasonr-auth seed` makes the demo people Keycloak users too.
