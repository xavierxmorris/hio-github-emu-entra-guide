# 6. Troubleshooting

## 6.1 User is assigned but no GitHub account appears

Related setup: [03 S6](03-github-enterprise-setup.md#s6-assign-pilot-groups-to-app-roles), [03 S8](03-github-enterprise-setup.md#s8-set-provisioning-scope-and-safety-controls), [03 S10](03-github-enterprise-setup.md#s10-validate-with-provision-on-demand), and [03 S11](03-github-enterprise-setup.md#s11-start-provisioning).

Check:

1. provisioning is started;
2. scope is **Sync only assigned users and groups**;
3. the user or a supported security group is assigned;
4. an actual app role is assigned, not an unusable default assignment;
5. the user is not only a nested group member;
6. provisioning logs show the user in scope;
7. the SCIM connection test succeeds;
8. the application is not in quarantine.

Use **Provision on demand** and inspect each mapping.

## 6.2 SCIM connection test fails

Related setup: [03 S7](03-github-enterprise-setup.md#s7-create-the-scim-provisioning-connection), using the token from [03 S2](03-github-enterprise-setup.md#s2-create-the-scim-token).

### 401 or 403

- confirm the token was created by the EMU setup user;
- confirm classic PAT scope is exactly sufficient, including `scim:enterprise`;
- confirm the token has not been revoked;
- confirm the secret was copied without whitespace;
- create and test a replacement token if compromise or corruption is suspected.

### Incorrect Tenant URL

GitHub.com:

```text
https://api.github.com/scim/v2/enterprises/{enterprise}
```

GHE.com:

```text
https://api.{subdomain}.ghe.com/scim/v2/enterprises/{subdomain}
```

Do not use an organization SCIM endpoint for an EMU enterprise.

## 6.3 Provisioning returns 409

Related setup: [03 S9](03-github-enterprise-setup.md#s9-review-user-and-group-attribute-mappings) and [03 S10](03-github-enterprise-setup.md#s10-validate-with-provision-on-demand).

A `409` commonly indicates a normalized username conflict.

1. compare the UPN prefix for conflicting users;
2. normalize punctuation to dashes;
3. check guest `#EXT#` forms;
4. check duplicates across domains;
5. change the UPN or the tested `userName` mapping;
6. retry on-demand provisioning.

## 6.4 Provisioning returns 400 for username

Related setup: [03 S9](03-github-enterprise-setup.md#s9-review-user-and-group-attribute-mappings) and [03 S10](03-github-enterprise-setup.md#s10-validate-with-provision-on-demand).

Check:

- username plus `_SHORTCODE` is no more than 39 characters on GitHub.com;
- the normalized value does not start or end with `-`;
- it does not contain `--`;
- the mapping does not produce an empty value.

GHE.com managed usernames have a smaller effective character budget because of the hidden suffix.

## 6.5 User has the wrong enterprise role

Related setup: [03 S6](03-github-enterprise-setup.md#s6-assign-pilot-groups-to-app-roles), [03 S8](03-github-enterprise-setup.md#s8-set-provisioning-scope-and-safety-controls), [03 S9](03-github-enterprise-setup.md#s9-review-user-and-group-attribute-mappings), and [03 S10](03-github-enterprise-setup.md#s10-validate-with-provision-on-demand).

Check:

1. the Entra assignment has the intended app role;
2. the provisioning scope is assigned users/groups;
3. `roles` is mapped correctly;
4. `AppRoleAssignmentComplex` is used as expected;
5. the user is not receiving multiple conflicting assignments;
6. a fresh provisioning cycle or on-demand update completes.

Treat accidental Enterprise Owner assignment as a security incident until reviewed.

## 6.6 Guest Collaborator role is missing

Related setup: [03 S5](03-github-enterprise-setup.md#s5-enable-the-guest-collaborator-app-role).

Use GitHub's documented Entra manifest procedure. The required role ID is:

```text
1ebc4a02-e56c-43a6-92a5-02ee09b90824
```

Do not invent another GUID. Peer-review the manifest before saving.

## 6.7 Group is provisioned but cannot connect to a team

Related setup: [03 S6](03-github-enterprise-setup.md#s6-assign-pilot-groups-to-app-roles) and [03 S12](03-github-enterprise-setup.md#s12-connect-entra-groups-to-github-teams).

Check:

- it is an Entra security group, not a Microsoft 365 group;
- members are direct rather than nested;
- the group is assigned to the EMU enterprise app;
- the group has completed SCIM provisioning;
- the GitHub team has no parent or child team relationship;
- manually added team members were removed before initial connection;
- the team is not already connected to another group.

## 6.8 Removed user still appears in an organization

Related setup: [03 S11](03-github-enterprise-setup.md#s11-start-provisioning) and [03 S12](03-github-enterprise-setup.md#s12-connect-entra-groups-to-github-teams).

SCIM suspension and organization membership are related but not identical.

- Removing the enterprise-app assignment disables the managed account.
- A user added to an organization manually may remain listed until manually removed.
- A user added through a connected IdP group is removed according to group-derived membership after all relevant group paths are removed.

Verify the account is disabled, then remove residual manual membership using the documented process.

## 6.9 Contractor sees too many repositories

Related setup: [03 S13](03-github-enterprise-setup.md#s13-scope-contractor-access).

Check:

- the contractor is a Guest Collaborator;
- organization base permission is None;
- the contractor was added as a repository collaborator rather than organization member;
- sensitive repositories are private, not internal;
- the contractor is not in an Entra team group that grants broader access;
- no direct repository or organization assignment remains.

Internal repositories retain minimum read visibility for organization members even when base permission is None.

## 6.10 OIDC sign-in fails

Related setup: [03 S3](03-github-enterprise-setup.md#s3-enable-oidc-single-sign-on), [03 S4](03-github-enterprise-setup.md#s4-verify-the-entra-enterprise-application), and [03 S10](03-github-enterprise-setup.md#s10-validate-with-provision-on-demand).

Check:

1. user has a successfully linked SCIM identity;
2. user is assigned to the Entra enterprise app;
3. user starts from GitHub rather than relying on IdP-initiated sign-in;
4. OIDC consent and application are in the correct tenant;
5. Conditional Access result and failure reason;
6. network path and proxy behavior;
7. only one OIDC EMU integration is configured for the tenant;
8. GitHub and Entra service health.

## 6.11 Git over HTTPS works but SSH or PAT fails

With OIDC CAP, GitHub can validate IP conditions for each user PAT or SSH-key authentication.

Check:

- originating public IP;
- VPN or proxy egress;
- named-location coverage;
- token/SSH key belongs to the intended managed user;
- sign-in and Conditional Access logs;
- whether a non-human GitHub App would be more appropriate.

## 6.12 Actions, importer, Codespaces, or an app is blocked

Identify the authentication mode:

| Mode | CAP behavior |
| --- | --- |
| User PAT | User CAP can apply and block by IP |
| User SSH key | User CAP can apply and block by IP |
| User-delegated OAuth/GitHub App request | App server IP can be evaluated |
| GitHub App as app/installation | Not a user request; user CAP does not apply |
| Deploy key | CAP IP conditions do not apply |

Prefer GitHub App installation authentication. For GitHub Enterprise Importer, GitHub specifically warns that the service account may need an Entra CAP exemption.

## 6.13 Provisioning enters quarantine

Related setup: [03 S7](03-github-enterprise-setup.md#s7-create-the-scim-provisioning-connection), [03 S8](03-github-enterprise-setup.md#s8-set-provisioning-scope-and-safety-controls), and [03 S11](03-github-enterprise-setup.md#s11-start-provisioning).

1. open Entra provisioning logs;
2. identify the first repeated failure;
3. verify SCIM token and endpoint;
4. check accidental deletion threshold;
5. identify staged leaver disables or deletes that have not reached GitHub;
6. treat unresolved leaver suspension as a security incident;
7. resolve username, mapping, threshold, or credential errors;
8. use Provision on Demand for urgent users where supported;
9. confirm the GitHub account is suspended and audit events succeeded;
10. restart provisioning only after the root cause is understood;
11. monitor the next cycle.

Do not repeatedly restart without resolving the triggering error.

## 6.14 User was hard-deprovisioned

An Entra user is hard-deleted after the deleted-user retention period, normally 30 days. GitHub then deletes the linked SCIM identity, PATs, SSH/GPG keys, app authorizations, and user-owned repositories.

- The GitHub managed account cannot be restored.
- Provision a new account if the person returns.
- Existing resources and comments are not merged into the new account.
- Existing commits can be attributed to the new account only where email matching permits.

## 6.15 IdP or tenant migration is required

Plan for disruption:

- authentication and provisioning cannot be edited in place;
- existing SCIM identities are deleted when authentication is disabled;
- users and groups must be reprovisioned;
- PATs and SSH keys associated with managed users are deleted;
- group-to-team links are removed and must be recreated;
- normalized SCIM `userName` must remain stable to relink existing managed accounts;
- GitHub assistance is required if normalized usernames will change.

## 6.16 Setup user cannot sign in

Related setup: [03 S1](03-github-enterprise-setup.md#s1-secure-the-github-setup-user) and [03 S3](03-github-enterprise-setup.md#s3-enable-oidc-single-sign-on).

- use the vaulted username and password;
- use the setup-user 2FA recovery material;
- use enterprise SSO recovery codes for IdP outage scenarios;
- if password reset is required, contact GitHub Support because normal email reset does not apply;
- preserve an audit trail of recovery access.

## Sources

- [Username considerations](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/iam-configuration-reference/username-considerations-for-external-authentication)
- [Microsoft Entra provisioning tutorial](https://learn.microsoft.com/entra/identity/saas-apps/github-enterprise-managed-user-oidc-provisioning-tutorial)
- [Conditional Access support](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/about-support-for-your-idps-conditional-access-policy)
- [Migrating to a new IdP or tenant](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/reconfiguring-iam-for-enterprise-managed-users/migrating-your-enterprise-to-a-new-identity-provider-or-tenant)
- [Deprovisioning and reinstating users with SCIM](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/deprovisioning-and-reinstating-users)
- [Setting base permissions for an organization](https://docs.github.com/en/enterprise-cloud@latest/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/setting-base-permissions-for-an-organization)
