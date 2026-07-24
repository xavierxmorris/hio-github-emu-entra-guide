# 3. GitHub enterprise, OIDC, and SCIM setup

## 3.1 Before the change

Obtain or confirm:

- a GitHub Enterprise Cloud enterprise explicitly provisioned for EMU;
- GitHub.com or GHE.com hosting decision;
- immutable enterprise shortcode or GHE.com subdomain;
- setup-user invitation;
- Entra Global Administrator for the OIDC consent step;
- Cloud Application Administrator for provisioning;
- approved pilot users and security groups;
- secure vault for setup credentials and recovery material;
- change window and rollback contacts.

Do not configure a standard GitHub Enterprise Cloud enterprise application by mistake. The Entra application must be **GitHub Enterprise Managed User (OIDC)** for the recommended design.

## 3.2 Secure the GitHub setup user

GitHub creates one non-SCIM setup account named:

```text
{SHORTCODE}_admin
```

Using a private/incognito browser:

1. Accept the invitation and set a unique password.
2. Enable GitHub two-factor authentication.
3. Save the setup user's 2FA recovery codes.
4. Store the password and recovery codes in the enterprise password vault.
5. Give access to a very small number of named custodians.
6. Record an auditable checkout procedure.
7. Do not use this account for routine GitHub administration.

The setup user is required to change authentication, migrate IdPs, or recover the enterprise.

## 3.3 Create the SCIM token

While signed in as the setup user:

1. Create a **personal access token (classic)**.
2. Grant the minimum required scope:

   ```text
   scim:enterprise
   ```

3. GitHub's EMU setup guidance requires this token to have **no expiration**.
4. Copy it once and store it in the approved secret vault.
5. Record the token owner, purpose, creation date, rotation owner, and recovery procedure.
6. Never place it in source control, tickets, chat, screenshots, or implementation notes.

This long-lived PAT is an exception for the SCIM integration. It should not become a general automation credential.

## 3.4 Configure OIDC from GitHub

Sign in as the setup user.

1. Open the enterprise settings.
2. Select **Identity provider**.
3. Select **Single sign-on configuration**.
4. Under **OIDC single sign-on**, select **Enable OIDC configuration**.
5. Select **Save** to be redirected to Entra.
6. Sign in to Entra with the approved Global Administrator.
7. Review the requested permissions.
8. Select **Consent on behalf of your organization**.
9. Accept installation of **GitHub Enterprise Managed User (OIDC)**.
10. Return to GitHub.
11. Download, print, or copy the enterprise SSO recovery codes.
12. Store recovery codes separately from normal admin credentials.
13. Select **Enable OIDC Authentication**.

OIDC notes:

- one Entra tenant supports only one OIDC EMU integration;
- custom OIDC claims are not supported;
- IdP-initiated authentication is not supported;
- the default OIDC token lifetime is one hour;
- session lifetime changes require an Entra token lifetime policy and careful testing;
- OIDC CAP support is Entra-specific.

## 3.5 Confirm the Entra enterprise application

In the Entra admin center:

1. Browse to **Entra ID** > **Enterprise apps**.
2. Open **GitHub Enterprise Managed User (OIDC)**.
3. Record the application object ID in the secure implementation record.
4. Confirm **Assignment required** and assignment behavior align with the design.
5. Confirm only authorized administrators are owners of the application.
6. Assign the pilot security groups with their correct app roles.

Do not add all employees at this stage.

## 3.6 Configure SCIM provisioning

In the same Entra enterprise application:

1. Open **Provisioning**.
2. Select **New configuration**.
3. Enter the SCIM Tenant URL.

   GitHub.com:

   ```text
   https://api.github.com/scim/v2/enterprises/{enterprise}
   ```

   GHE.com:

   ```text
   https://api.{subdomain}.ghe.com/scim/v2/enterprises/{subdomain}
   ```

4. Paste the setup-user PAT into **Secret Token**.
5. Select **Test Connection**.
6. If successful, select **Create**.
7. Open provisioning **Properties**.
8. Enable notification email and set a monitored distribution address.
9. Enable accidental deletion prevention. Because Entra quarantines the job only when the per-cycle count **exceeds** the threshold, set the threshold one below the smallest unacceptable bulk disable/delete event.
10. Record the threshold, approver for **Allow deletes**, and emergency handling procedure.
11. Test the threshold in the pilot with staged users.
12. Save the settings.

## 3.7 Configure provisioning scope

Set:

```text
Sync only assigned users and groups
```

This is required for controlled rollout and correct app-role provisioning.

Do not use "Sync all users and groups" for the initial or recommended steady-state design unless a documented business case and scoping controls justify it.

Treat provisioning scope as an identity-schema setting. Changing away from assigned users and groups can stop `AppRoleAssignmentComplex` from producing the expected roles.

## 3.8 Review user attribute mappings

Review, do not blindly replace, the gallery defaults.

Expected target attributes include:

| Target | Purpose |
| --- | --- |
| `externalId` | Matching/filtering identifier |
| `userName` | Source of managed GitHub username |
| `active` | Account state |
| `roles` | Enterprise Owner, User, or Guest Collaborator |
| `displayName` | Display name |
| `name.givenName` | Given name |
| `name.familyName` | Family name |
| work email | Corporate email |

Checks:

1. `externalId` remains a supported matching attribute.
2. `userName` produces a unique value after GitHub normalization.
3. `roles` uses the gallery mapping based on app-role assignments.
4. `AppRoleAssignmentComplex` is present where required.
5. scope is **Sync only assigned users and groups**.
6. no sensitive HR attributes are added without a requirement.
7. changes are tested with a non-privileged pilot user first.
8. users who belong to several assigned groups resolve to one intended enterprise role, with no conflicting role values.

Changing `userName` after users are established can rename managed accounts and can complicate future tenant migration. Treat it as an identity-schema change.

## 3.9 Review group attribute mappings

Expected targets:

| Target | Purpose |
| --- | --- |
| `externalId` | Group matching |
| `displayName` | IdP group name in GitHub |
| `members` | Group membership |

Use Entra security groups. Do not expect:

- nested group expansion;
- Microsoft 365 group connections to GitHub teams; or
- GitHub repository permissions to be set by SCIM.

## 3.10 Pilot with on-demand provisioning

For each pilot persona:

1. Assign the user directly or through the correct pilot group.
2. Assign the intended app role.
3. Use **Provision on demand**.
4. Inspect the source attributes, transformations, SCIM request, result, and errors.
5. Verify the managed account appears in GitHub.
6. Verify username, display name, email, enterprise role, and active state.
7. Sign in from the supported GitHub flow.
8. Confirm the user cannot set a GitHub password.
9. Confirm expected organization and repository access only.

Pilot personas:

- standard employee;
- enterprise owner;
- contractor guest collaborator;
- user with punctuation or long UPN;
- user from a mine-site network;
- remote/VPN user;
- automation/integration test account only where unavoidable.

## 3.11 Start provisioning

After pilot acceptance:

1. Select **Start Provisioning**.
2. Monitor the Entra provisioning progress and logs.
3. Monitor GitHub enterprise audit events.
4. Add users in controlled batches.
5. Stop and resolve repeated errors before expanding scope.

Provisioning is asynchronous. Do not design an offboarding process that assumes every downstream group and UI change is instantaneous. Use on-demand provisioning for urgent validation and verify the resulting GitHub state.

## 3.12 Connect Entra groups to GitHub teams

After groups are provisioned:

1. Create or select the GitHub team.
2. Remove manually added team members before the first group connection.
3. In the team's settings, select the provisioned identity-provider security group.
4. Save the connection.
5. Grant the team the required repository role in GitHub.
6. Change membership only in Entra after the connection.

Constraints:

- one team connects to one IdP group;
- one IdP group can connect to multiple teams;
- connected teams cannot be nested parent/child teams;
- repository permissions are still administered in GitHub;
- group changes generate GitHub audit events and trigger reconciliation.

## 3.13 Enable guest collaborators

If **Guest Collaborator** is not available as an Entra app role:

1. Open the related app registration.
2. Open **Manifest**.
3. Search for role ID:

   ```text
   1ebc4a02-e56c-43a6-92a5-02ee09b90824
   ```

4. Follow GitHub's exact documented manifest block if the role is absent.
5. Save through change control.
6. Assign the contractor group to the Guest Collaborator role.
7. Provision a test contractor.
8. Set organization base permission to **None**.
9. Prefer repository-collaborator access to named private repositories instead of organization membership.
10. If organization membership is required, use a contractor-safe organization and confirm access to every private and internal repository.

## 3.14 Hardening after successful pilot

- reduce Entra application owners to the approved minimum;
- remove temporary Global Administrator privileges;
- enforce Conditional Access for the pilot;
- configure GitHub enterprise policies for repository creation and visibility;
- restrict PATs and OAuth apps according to the integration inventory;
- prefer enterprise-owned GitHub Apps for automation;
- configure audit-log streaming and alerts;
- document token rotation and recovery;
- prohibit normal use of the setup user.
- isolate self-hosted runners from OT and safety-system networks.

## Sources

- [Getting started with Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/understanding-iam-for-enterprises/getting-started-with-enterprise-managed-users)
- [Configuring OIDC for Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/configuring-oidc-for-enterprise-managed-users)
- [Configuring SCIM provisioning for Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/configuring-scim-provisioning-for-users)
- [Microsoft Entra OIDC provisioning tutorial](https://learn.microsoft.com/entra/identity/saas-apps/github-enterprise-managed-user-oidc-provisioning-tutorial)
- [Managing team memberships with identity provider groups](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/managing-team-memberships-with-identity-provider-groups)
- [Enabling guest collaborators](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-accounts-and-repositories/managing-users-in-your-enterprise/enabling-guest-collaborators)
- [Prevent accidental deletions](https://learn.microsoft.com/entra/identity/app-provisioning/accidental-deletions)
- [Setting base permissions for an organization](https://docs.github.com/en/enterprise-cloud@latest/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/setting-base-permissions-for-an-organization)
