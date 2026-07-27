# 5. Operations, security, and recovery

## 5.1 Operating ownership

| Area | Primary owner | Secondary owner |
| --- | --- | --- |
| Entra enterprise app | Identity platform | Security |
| SCIM token | Identity platform | GitHub platform |
| GitHub setup user | GitHub platform custodians | Security |
| Conditional Access | Identity security | Network/security operations |
| Entra security groups | Delegated group owners | Identity governance |
| GitHub teams and repository roles | Organization/repository owners | GitHub platform |
| audit-log monitoring | Security operations | GitHub platform |
| contractor access | Business sponsor | Identity governance |
| recovery exercises | Security | Identity and GitHub platform |

## 5.2 Joiner process

This assumes the production setup follows the app-role assignments in [03 S6](03-github-enterprise-setup.md#s6-assign-pilot-groups-to-app-roles), provisioning start in [03 S11](03-github-enterprise-setup.md#s11-start-provisioning), and team connections in [03 S12](03-github-enterprise-setup.md#s12-connect-entra-groups-to-github-teams).

1. HR or contractor source creates the named Entra identity.
2. Required identity proofing and MFA registration complete.
3. Access request is approved.
4. User is assigned to the appropriate GitHub app-role group.
5. SCIM creates the managed account.
6. Team groups grant organization and repository access.
7. User validates OIDC sign-in.
8. Service desk records successful onboarding.

No GitHub administrator should manually create a normal managed user.

## 5.3 Mover process

1. Remove obsolete Entra team groups first.
2. Add newly approved groups.
3. Review enterprise app role.
4. Verify GitHub team and organization membership.
5. Remove any legacy manual memberships.
6. Review owned repositories, secrets, deployments, and approvals.

A mover process must remove old access, not merely add new access.

## 5.4 Leaver process

1. For a planned leaver, remove the GitHub enterprise-app assignment while the Entra object remains enabled.
2. Use Provision on Demand while the user remains selectable.
3. Confirm GitHub records `user.suspend`, `external_identity.deprovision`, and SCIM success. Do not treat "request sent" as completion.
4. Confirm the managed account is listed as suspended and existing GitHub access is blocked.
5. Disable the Entra account and revoke Entra sign-in sessions and refresh tokens.
6. Remove remaining GitHub-related Entra group memberships.
7. Transfer repository, issue, project, deployment, and approval ownership where required.
8. Review user-owned repositories before Entra hard deletion.
9. Review audit logs for post-termination activity.
10. Preserve records according to legal and records-management policy.

For an urgent or for-cause termination, block Entra access and revoke sessions immediately. Provision on Demand cannot process a disabled or deleted user, so coordinate unassignment and on-demand suspension first when the risk permits. If immediate Entra disable is mandatory, treat GitHub suspension as an urgent security dependency, clear any provisioning quarantine, monitor for the GitHub suspension events, and escalate through GitHub Support if the account cannot be suspended promptly.

### Soft versus hard deprovisioning

- Disabling, unassigning, removing all assigned groups, or soft-deleting an Entra user normally soft-deprovisions the GitHub account.
- A soft-deprovisioned account can be restored only with the same Entra object identity. GitHub restores supported account material when reprovisioned.
- Entra automatically hard-deletes a soft-deleted user after 30 days unless the user is restored.
- Entra hard deletion causes irreversible GitHub hard deprovisioning: the linked SCIM identity, PATs, SSH/GPG keys, app authorizations, and user-owned repositories are deleted. The old account cannot be restored or merged with a new account.

For rehiring, restore the same Entra object before hard deletion where appropriate. Consider disabling user-owned repository creation enterprise-wide, or transfer approved user-owned repositories before the 30-day boundary.

## 5.5 Daily monitoring

Review or alert on:

- Entra provisioning failures;
- application provisioning quarantine;
- invalid or expired SCIM credentials;
- unexpected enterprise-owner provisioning;
- GitHub `external_group.scim_api_failure`;
- repeated username conflicts;
- Conditional Access failures from new mine-site or integration IPs;
- setup-user sign-in;
- Entra emergency-account sign-in;
- sudden user or group deletion volume.

Treat a quarantined or stopped provisioning job as a security incident because leaver suspensions may not be applied. Until GitHub confirms suspension, existing user PAT and SSH access can remain a risk even if new Entra sign-in is blocked.

## 5.6 Weekly operations

- review provisioning success rate and backlog;
- reconcile pilot/production group assignments;
- review new enterprise owners;
- investigate manually managed organization/team membership;
- review integration failures related to CAP;
- inspect GitHub audit events for external groups and identity changes;
- confirm notification mailboxes are monitored.

## 5.7 Monthly operations

- review app owners and privileged group owners;
- review PAT and OAuth policy exceptions;
- review contractor expiry dates;
- review repository visibility, especially internal repositories;
- verify critical GitHub Apps still use least privilege;
- review mine-site egress changes with network operations;
- sample terminated users for complete deprovisioning evidence.

## 5.8 Quarterly controls

- run access reviews for enterprise owners and contractors;
- test Entra emergency accounts;
- validate GitHub setup-user credential retrieval and 2FA;
- verify enterprise recovery codes remain accessible;
- review Conditional Access exclusions and named locations;
- validate group-to-team mappings;
- review manually added organization members;
- run an offboarding test;
- review audit-log retention and alert coverage.

## 5.9 Annual or major-change controls

- rotate the setup-user SCIM token in a controlled window;
- test the new token in Entra before revoking the previous token;
- review OIDC consent and application ownership;
- review enterprise shortcode, hosting, and data-residency assumptions;
- conduct a GitHub/Entra outage tabletop;
- revalidate critical integrations and automation identities;
- review official GitHub and Microsoft guidance for changed behavior;
- update this runbook.

## 5.10 SCIM token rotation

GitHub's setup requires a non-expiring classic PAT, so compensate with vaulting, monitoring, and rotation.

Use the same token creator and connection-test controls as [03 S2](03-github-enterprise-setup.md#s2-create-the-scim-token) and [03 S7](03-github-enterprise-setup.md#s7-create-the-scim-provisioning-connection).

1. Schedule a change window.
2. Sign in as the setup user using the controlled checkout process.
3. Create a new classic PAT with only `scim:enterprise`.
4. Update the Entra provisioning secret.
5. Test connection.
6. Provision a test user on demand.
7. Confirm GitHub and Entra logs.
8. Revoke the previous PAT.
9. Update the secret inventory and evidence.

Never revoke the active token before a replacement connection is validated.

## 5.11 GitHub setup-user recovery

Store:

- password;
- 2FA method and recovery codes;
- enterprise SSO recovery codes;
- account username;
- vault location;
- authorized custodians;
- GitHub Support contact procedure.

If the setup-user password must be reset, GitHub documents that the normal email password reset flow does not apply; contact GitHub Support.

Enterprise SSO recovery codes:

- are single-use;
- must be consumed in consecutive order;
- grant 24 hours of access;
- can be used only by the setup user in an EMU enterprise; and
- restore administrative access, not normal workforce access or business continuity.

Track the next unused code, record every use, and replace or resecure the code set after an incident.

## 5.12 Entra outage or lockout

During an Entra incident:

1. Confirm the incident is Entra/identity related and not GitHub or network related.
2. Use Entra emergency accounts only for tenant recovery.
3. Alert security operations on emergency-account use.
4. If GitHub enterprise recovery is required, use the GitHub setup user and an enterprise recovery code.
5. Limit changes to those required for restoration.
6. preserve logs.
7. rotate exposed recovery material if required.
8. conduct a post-incident review.

## 5.13 Conditional Access and automation

Common failure modes:

- Actions using a user PAT are blocked by IP conditions.
- GitHub Enterprise Importer is blocked.
- Codespaces or `github.dev` use dynamic IP addresses.
- an OAuth or user-delegated GitHub App sends the app server IP, not the user's workstation IP.

Preferred remediation order:

1. redesign automation to use a GitHub App installation token;
2. use a dedicated non-human pattern approved by security;
3. allow only documented integration egress;
4. use a narrow, reviewed exception;
5. avoid broad bypasses for all users or all GitHub traffic.

## 5.14 Audit evidence

Retain:

- Entra app assignments and app roles;
- provisioning logs and quarantine events;
- Conditional Access results;
- emergency-account alerts;
- GitHub enterprise audit logs;
- external group SCIM success/failure events;
- enterprise-owner changes;
- contractor approvals and reviews;
- SCIM token rotation records;
- recovery drill results;
- migration and cutover approvals.

## 5.15 Security baselines

- minimum enterprise owners;
- phishing-resistant MFA for privileged users;
- private repositories by default;
- guest collaborators for contractors;
- no shared human accounts;
- no employee PATs for long-lived production automation;
- no unmanaged nested-group dependency;
- no direct production rollout without pilot;
- no reliance on a single mine-site network path;
- no unmonitored recovery credential use.
- no self-hosted Actions runner on an OT, mine-control, or safety-system segment.
- no organization base permission above None without an approved exception.

## Sources

- [Microsoft Entra provisioning tutorial](https://learn.microsoft.com/entra/identity/saas-apps/github-enterprise-managed-user-oidc-provisioning-tutorial)
- [Manage emergency access accounts](https://learn.microsoft.com/entra/identity/role-based-access-control/security-emergency-access)
- [Configuring SCIM provisioning](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/configuring-scim-provisioning-for-users)
- [Managing team memberships with IdP groups](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/managing-team-memberships-with-identity-provider-groups)
- [Automations in your enterprise](https://docs.github.com/en/enterprise-cloud@latest/admin/concepts/enterprise-fundamentals/automations-in-your-enterprise)
- [Downloading enterprise SSO recovery codes](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/managing-recovery-codes-for-your-enterprise/downloading-your-enterprise-accounts-single-sign-on-recovery-codes)
- [Accessing an enterprise if the IdP is unavailable](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/managing-recovery-codes-for-your-enterprise/accessing-your-enterprise-account-if-your-identity-provider-is-unavailable)
- [Deprovisioning and reinstating users with SCIM](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/deprovisioning-and-reinstating-users)
