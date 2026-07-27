# 4. Pilot and cutover runbook

## 4.1 Pilot objectives

The pilot must prove:

- corporate account creation through SCIM;
- OIDC-only user authentication;
- correct enterprise role assignment;
- employee and contractor separation;
- team synchronization from security groups;
- least-privilege repository access;
- reliable access from representative mine and office networks;
- correct offboarding and session invalidation;
- viable emergency recovery; and
- no critical integration breakage from Conditional Access.

## 4.2 Pilot cohort

Use 10-25 users covering:

- two platform administrators;
- software engineers from at least two teams;
- security and audit readers;
- one service desk analyst;
- one contractor guest collaborator;
- one remote worker;
- one user from each representative mine-site network path;
- one user with a long or unusual UPN;
- owners of critical CI/CD or GitHub integrations.

Do not pilot only with identity administrators on corporate office networks.

## 4.3 Pre-pilot checklist

Complete the setup sequence through the immediate items in [03 S14](03-github-enterprise-setup.md#s14-harden-and-close-out) before opening the pilot. The post-pilot S14 items stay gated on pilot acceptance.

- [ ] EMU enterprise is provisioned.
- [ ] hosting and shortcode are final.
- [ ] setup user, 2FA, and recovery materials are vaulted from [03 S1](03-github-enterprise-setup.md#s1-secure-the-github-setup-user).
- [ ] SCIM token is vaulted from [03 S2](03-github-enterprise-setup.md#s2-create-the-scim-token).
- [ ] Entra emergency accounts are tested.
- [ ] Guest Collaborator app role and pilot group assignments are ready from [03 S5](03-github-enterprise-setup.md#s5-enable-the-guest-collaborator-app-role) and [03 S6](03-github-enterprise-setup.md#s6-assign-pilot-groups-to-app-roles).
- [ ] UPN collision and length checks are complete and covered by [03 S10](03-github-enterprise-setup.md#s10-validate-with-provision-on-demand) pilot personas.
- [ ] Conditional Access is report-only.
- [ ] test organizations, teams, and repositories exist.
- [ ] audit and provisioning log owners are available.
- [ ] support and rollback contacts are scheduled.

## 4.4 Pilot test cases

### Authentication

1. Start from the GitHub enterprise URL.
2. Authenticate with Entra.
3. Confirm MFA or authentication-strength requirement.
4. Confirm the managed user has no GitHub password.
5. Test browser session expiry and reauthentication.
6. Confirm My Apps/IdP-initiated expectations are communicated because OIDC does not support IdP-initiated authentication.

### Provisioning

1. Provision a new employee.
2. Update display name.
3. change enterprise role in Entra.
4. suspend by removing app assignment.
5. reactivate by restoring assignment.
6. confirm sessions are invalidated at suspension.
7. inspect Entra provisioning and GitHub audit events.

### Group and repository authorization

Use the group-to-team connection procedure from [03 S12](03-github-enterprise-setup.md#s12-connect-entra-groups-to-github-teams); this test verifies the result.

1. Add a user to an Entra team group.
2. Verify GitHub team membership.
3. Verify expected repository role.
4. Remove the user from the group.
5. Verify membership and access removal.
6. Confirm a manually added organization member follows the documented manual-removal behavior.

### Contractor isolation

Use the contractor scoping model from [03 S13](03-github-enterprise-setup.md#s13-scope-contractor-access); this test verifies the result.

1. Provision with Guest Collaborator role.
2. Grant one private repository or approved organization.
3. Confirm no broad internal-repository access.
4. Confirm organization base permission is None.
5. Confirm repository-collaborator access is limited to named private repositories.
6. If organization membership is used, test every internal repository in that organization.
7. Expire or remove the assignment.
8. Confirm suspension and access removal.

### Remote-site connectivity

Test:

- main office;
- primary mine-site egress;
- mine-site failover link;
- corporate VPN;
- approved home-working path;
- engineering VDI;
- Git over HTTPS;
- Git over SSH;
- web UI;
- required IDE extensions;
- Codespaces and `github.dev`, if used.

### Automation and integrations

Inventory every:

- GitHub App;
- OAuth app;
- classic or fine-grained PAT;
- deploy key;
- Actions workflow;
- self-hosted runner;
- GitHub-hosted runner dependency;
- external CI/CD system;
- GitHub Enterprise Importer activity.

Test the originating IP and authentication model against Conditional Access. Prefer GitHub App installation tokens for durable automation.

For self-hosted runners:

- do not deploy them to OT, mine-control, or safety-system segments;
- use a dedicated non-OT network zone;
- prefer ephemeral or just-in-time runners;
- restrict repositories through runner groups;
- do not allow untrusted fork pull-request workflows to execute on them;
- verify the runner cannot reach systems beyond its approved deployment targets.

### Recovery

Run a controlled tabletop and technical test:

1. Verify two custodians can retrieve the GitHub setup-user credentials.
2. Verify setup-user 2FA works.
3. Verify enterprise recovery codes exist and are readable.
4. Verify Entra emergency accounts can sign in.
5. Confirm alerts fire for emergency-account use.
6. Do not disable production authentication merely to prove the process unless GitHub and change owners approve a dedicated recovery exercise.

## 4.5 Pilot success criteria

- 100% of pilot identities provision correctly.
- no unresolved duplicate or over-length usernames.
- standard users receive no enterprise administration privilege.
- guest collaborators cannot browse unintended internal repositories.
- group changes reach GitHub and are evidenced in logs.
- deprovisioning disables the account and invalidates sessions.
- critical office, mine, VPN, and failover paths work.
- critical automations do not depend on employee PATs without an accepted exception.
- recovery credentials and alerts are tested.
- all Severity 1 and 2 defects are closed.

## 4.6 Migration from an existing personal-account enterprise

This is a separate workstream from identity configuration.

Key facts:

- an existing personal-account enterprise cannot be converted in place to EMU;
- users receive new managed accounts;
- organizations and repositories must move to the new enterprise;
- external collaboration and public-repository workflows must be redesigned;
- developer workstations may need new credentials, account switching, and remote URLs;
- integrations, Apps, secrets, runners, webhooks, rulesets, and policies must be inventoried and retested.

Engage GitHub's account team and use supported migration tooling. Do not begin production repository migration until the EMU identity pilot is accepted.

Before choosing a migration method:

- decide between organization and repository migration;
- understand which teams, permissions, settings, and metadata migrate;
- plan organization and repository namespace changes;
- define migration-service-account roles, token scopes, and CAP exceptions;
- run trial migrations;
- plan Git LFS, Actions, webhooks, Apps, secrets, environments, rulesets, and IP allow lists;
- plan mannequin reclamation and contribution attribution;
- define migration-log acceptance criteria.

## 4.7 Cutover preparation

Create:

- migration inventory and owner for every organization;
- repository criticality classification;
- dependency and integration inventory;
- user/account mapping;
- communications plan;
- service desk knowledge article;
- developer credential transition instructions;
- freeze window;
- rollback criteria;
- business validation roster;
- status dashboard and command channel.

## 4.8 Recommended rollout waves

1. **Wave 0 - platform team:** identity, security, and GitHub administrators.
2. **Wave 1 - low-risk engineering:** repositories with limited integrations.
3. **Wave 2 - shared platforms:** common libraries and CI/CD.
4. **Wave 3 - business applications:** operational and corporate systems.
5. **Wave 4 - sensitive/critical systems:** OT-adjacent, safety, mine planning, and high-availability workloads.
6. **Wave 5 - contractors and long-tail users:** after guest access and expiry controls are proven.

Do not use a big-bang migration unless the repository estate is small and GitHub has validated the approach.

## 4.9 Cutover-day sequence

1. Confirm go/no-go criteria.
2. Confirm Entra and GitHub service health.
3. Confirm setup-user and recovery access.
4. Freeze affected repository administration.
5. Halt source writes, including pushes, issues, pull requests, reviews, and comments, or use a supported source lock/archive option.
6. Record the source snapshot timestamp and how divergent writes would be handled on rollback.
7. Verify target users and groups are assigned.
8. Provision target identities and validate errors.
9. Migrate the approved repository wave using supported tooling.
10. Review migration logs and unsupported-data reports.
11. Reconfigure teams, Apps, webhooks, secrets, environments, runners, rulesets, and policies.
12. Reclaim mannequins and validate attribution where applicable.
13. Run smoke tests.
14. Obtain business-owner validation.
15. Monitor sign-in, provisioning, audit, CI/CD, and service desk telemetry.
16. Close the freeze only when acceptance criteria pass.

GitHub Enterprise Importer does not lock source repositories by default, and GitHub cautions against locking unless you are certain about recovery. Prefer a controlled administrative write freeze or an approved archive/lock procedure. Also assume destination workflows can execute after migration; establish Actions policy, secrets, environments, and runner controls before allowing destination writes.

## 4.10 Rollback triggers

Pause or roll back the current wave for:

- administrators unable to access both normal and recovery paths;
- widespread username or SCIM mapping failure;
- incorrect enterprise-owner assignment;
- contractor access broader than designed;
- critical CI/CD failure;
- mine-site access failure without an approved alternate path;
- unresolved repository integrity or permission discrepancy;
- sustained Entra provisioning quarantine;
- audit evidence not reaching the monitoring platform.

Rollback should target the current migration wave. Avoid disabling EMU authentication as a routine rollback method because reconfiguration is disruptive.

## 4.11 Communications

Tell users:

- the managed account is corporate-owned;
- sign-in starts at GitHub and redirects to Entra;
- the managed account cannot contribute outside the enterprise;
- a personal account may still be required for approved open-source work;
- how to switch accounts in browser, Git, and Git Credential Manager;
- which repositories and organizations are moving and when;
- where to report provisioning, sign-in, and access issues;
- that account sharing is prohibited.

## Sources

- [Choosing an enterprise type](https://docs.github.com/en/enterprise-cloud@latest/admin/concepts/enterprise-fundamentals/choose-an-enterprise-type)
- [Getting started with Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/understanding-iam-for-enterprises/getting-started-with-enterprise-managed-users)
- [About support for Conditional Access Policy](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/about-support-for-your-idps-conditional-access-policy)
- [Migrating your enterprise to a new identity provider or tenant](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/reconfiguring-iam-for-enterprise-managed-users/migrating-your-enterprise-to-a-new-identity-provider-or-tenant)
- [Overview of a migration between GitHub products](https://docs.github.com/en/enterprise-cloud@latest/migrations/using-github-enterprise-importer/migrating-between-github-products/overview-of-a-migration-between-github-products)
- [About locked repositories](https://docs.github.com/en/enterprise-cloud@latest/migrations/overview/about-locked-repositories)
- [Secure use reference for GitHub Actions](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions)
