# 7. Validation checklists

## 7.1 Architecture approval

- [ ] EMU restrictions are accepted by engineering and security.
- [ ] new-enterprise and migration implications are funded.
- [ ] GitHub.com versus GHE.com is decided.
- [ ] enterprise shortcode is approved.
- [ ] for GHE.com, subdomain and 30-character username limit are accepted.
- [ ] external/open-source collaboration model is documented.
- [ ] private versus internal repository standard is approved.
- [ ] contractor guest model is approved.
- [ ] OIDC one-enterprise-per-Entra-tenant limitation is accepted.

## 7.2 Entra readiness

- [ ] production tenant selected.
- [ ] two emergency accounts exist and are tested.
- [ ] Global Administrator consent is scheduled and temporary.
- [ ] Cloud Application Administrator is assigned for implementation.
- [ ] security groups and owners exist.
- [ ] privileged groups use direct membership.
- [ ] no team-sync group relies on nesting.
- [ ] UPN normalization report has no unresolved conflicts.
- [ ] Conditional Access is report-only for pilot.
- [ ] provisioning and sign-in logs have owners and retention.
- [ ] P1/P2, Intune, Identity Governance, GitHub, and Copilot licensing is confirmed for the selected controls.
- [ ] B2B External ID MAU billing and Azure-subscription linkage are confirmed if guest identities are used.
- [ ] contractor identity type and cross-tenant trust are documented.

## 7.3 GitHub bootstrap

Related setup: [03 S1](03-github-enterprise-setup.md#s1-secure-the-github-setup-user) through [03 S4](03-github-enterprise-setup.md#s4-verify-the-entra-enterprise-application).

- [ ] enterprise is explicitly EMU.
- [ ] setup user password is vaulted.
- [ ] setup user 2FA is enabled.
- [ ] setup-user recovery codes are vaulted.
- [ ] enterprise SSO recovery codes are vaulted separately.
- [ ] SCIM PAT has only `scim:enterprise`.
- [ ] token is not stored in source control or tickets.
- [ ] OIDC is enabled from GitHub.
- [ ] correct Entra application is installed.

## 7.4 SCIM configuration

Related setup: [03 S5](03-github-enterprise-setup.md#s5-enable-the-guest-collaborator-app-role) through [03 S11](03-github-enterprise-setup.md#s11-start-provisioning).

- [ ] correct tenant URL is configured.
- [ ] connection test passes.
- [ ] notification email is monitored.
- [ ] accidental deletion prevention is enabled.
- [ ] deletion threshold is one below the smallest unacceptable per-cycle event; approver and test are documented.
- [ ] scope is assigned users and groups.
- [ ] every team group to be connected to a GitHub team is assigned to the application.
- [ ] user mappings are reviewed.
- [ ] group mappings are reviewed.
- [ ] roles mapping is tested.
- [ ] users in multiple assigned groups receive one deterministic enterprise role.
- [ ] on-demand provisioning passes for all pilot personas.
- [ ] full provisioning is started only after pilot acceptance.

## 7.5 Access control

Related setup: [03 S12](03-github-enterprise-setup.md#s12-connect-entra-groups-to-github-teams) and [03 S13](03-github-enterprise-setup.md#s13-scope-contractor-access).

- [ ] enterprise owners are minimal and named.
- [ ] standard users receive User role.
- [ ] contractors receive Guest Collaborator role.
- [ ] organization base permission is None.
- [ ] contractors use repository-collaborator access where possible.
- [ ] sensitive repositories are private.
- [ ] team membership is sourced from Entra.
- [ ] repository permissions are assigned to GitHub teams.
- [ ] manually added memberships are identified and minimized.
- [ ] organization owners understand internal-repository exposure.

## 7.6 Conditional Access

- [ ] office egress tested.
- [ ] mine primary egress tested.
- [ ] mine failover egress tested.
- [ ] VPN and remote work tested.
- [ ] Git HTTPS tested.
- [ ] Git SSH tested.
- [ ] PAT behavior tested.
- [ ] Codespaces and `github.dev` tested if in scope.
- [ ] GitHub Apps and OAuth apps inventoried.
- [ ] importer and CI/CD paths tested.
- [ ] emergency accounts excluded and alerted.

## 7.7 Lifecycle

- [ ] joiner creates a managed account.
- [ ] mover removes old access.
- [ ] leaver disables GitHub and invalidates sessions.
- [ ] urgent leaver process confirms `user.suspend` and SCIM success.
- [ ] provisioning quarantine is treated as a leaver-security incident.
- [ ] reactivation restores the existing account.
- [ ] soft/hard deprovisioning and the Entra 30-day hard-delete boundary are documented.
- [ ] contractor expiry works.
- [ ] username changes are controlled.
- [ ] ownership-transfer procedure exists.
- [ ] terminated-user sample review passes.

## 7.8 Recovery

- [ ] setup-user credentials can be retrieved by authorized custodians.
- [ ] setup-user 2FA is tested.
- [ ] enterprise recovery codes are readable.
- [ ] next unused consecutive recovery code is tracked.
- [ ] custodians understand recovery grants 24-hour setup-user access only.
- [ ] Entra emergency accounts are tested.
- [ ] emergency sign-in alerts fire.
- [ ] GitHub Support route is documented.
- [ ] recovery exercise produces evidence and actions.

## 7.9 Production acceptance

- [ ] all pilot success criteria pass.
- [ ] no unresolved high-severity defects.
- [ ] service desk is trained.
- [ ] user communication is issued.
- [ ] migration waves and rollback triggers are approved.
- [ ] trial migration, source-write freeze, migration logs, unsupported data, and mannequin handling are approved.
- [ ] self-hosted runners are isolated from OT and untrusted fork workflows.
- [ ] operations calendar is assigned.
- [ ] source documentation has been rechecked for changes.
