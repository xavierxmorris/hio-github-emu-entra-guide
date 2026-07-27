# 3. Step-by-step setup: GitHub EMU, Entra OIDC, and SCIM

Fourteen steps, in order. Each step states **where** you work, **who** must run it, what to **do**, and how to **verify** before continuing.

Complete [02 - Entra tenant and identity design](02-entra-tenant-and-identity-design.md) first. Security groups, emergency accounts, and the UPN collision assessment are inputs to S6 and S10.

## 3.1 Three rules that set the order

1. **GitHub goes first.** The Entra enterprise application is created when you consent during the GitHub OIDC flow (S3). Do not pre-add a gallery instance and configure it for production; configure the application that the consent flow installs.
2. **Roles exist before assignments.** The **Guest Collaborator** app role must be present in the application (S5) before you can assign a contractor group to it (S6).
3. **Everything is validated before it is switched on.** Provision on demand (S10) proves the configuration for one user; **Start Provisioning** (S11) applies it to everyone in scope.

## 3.2 Step map

| Step | Action | Where | Who |
| --- | --- | --- | --- |
| S1 | Secure the GitHub setup user | GitHub | Setup user `{SHORTCODE}_admin` |
| S2 | Create the SCIM token | GitHub | Setup user |
| S3 | Enable OIDC single sign-on | GitHub, then Entra | Setup user + Entra Global Administrator |
| S4 | Verify the Entra enterprise application | Entra | Cloud Application Administrator |
| S5 | Enable the Guest Collaborator app role | Entra | Application Administrator or app owner |
| S6 | Assign pilot groups to app roles | Entra | Cloud Application Administrator |
| S7 | Create the SCIM provisioning connection | Entra | Cloud Application Administrator |
| S8 | Set provisioning scope and safety controls | Entra | Cloud Application Administrator |
| S9 | Review user and group attribute mappings | Entra | Cloud Application Administrator |
| S10 | Validate with Provision on demand | Entra, verify in GitHub | Cloud Application Administrator |
| S11 | Start provisioning | Entra | Cloud Application Administrator |
| S12 | Connect Entra groups to GitHub teams | GitHub | Enterprise or organization owner |
| S13 | Scope contractor access | GitHub | Organization owner |
| S14 | Harden and close out | Both | Change-approved administrators |

## 3.3 Prerequisites

Confirm before S1:

- a GitHub Enterprise Cloud enterprise explicitly provisioned for **EMU**;
- GitHub.com or GHE.com hosting decision, and the immutable shortcode or subdomain;
- the setup-user invitation email;
- an Entra **Global Administrator** available for the S3 consent step only;
- a **Cloud Application Administrator** for S4-S11;
- approved pilot users, security groups, and app-role design from [02 §2.5](02-entra-tenant-and-identity-design.md#25-group-design) and [02 §2.7](02-entra-tenant-and-identity-design.md#27-enterprise-app-assignments-and-roles);
- a secure vault for setup credentials and recovery material; and
- a change window with named rollback contacts.

> **Application name check.** The Entra application must be **GitHub Enterprise Managed User (OIDC)**. A standard "GitHub Enterprise Cloud" gallery application is a different integration and will not deliver this design.

---

## S1. Secure the GitHub setup user

**Where:** GitHub &nbsp;|&nbsp; **Who:** setup user

GitHub creates one non-SCIM account, the first enterprise owner:

```text
{SHORTCODE}_admin
```

Using a private or incognito browser window:

1. Accept the invitation and set a unique password.
2. Enable GitHub two-factor authentication.
3. Save the setup user's **2FA recovery codes**.
4. Download the **enterprise SSO recovery codes**. GitHub offers these during setup-user creation and again in S3; capture them at the first opportunity and store them separately from the password.
5. Store the password, 2FA codes, and SSO recovery codes in the enterprise password vault.
6. Grant vault access to a very small number of named custodians and record an auditable checkout procedure.

**Verify:** two custodians can independently retrieve the credentials, and a 2FA challenge succeeds.

**Note:** the setup user is required to change authentication, migrate IdPs, or recover the enterprise. Do not use it for routine administration.

---

## S2. Create the SCIM token

**Where:** GitHub &nbsp;|&nbsp; **Who:** setup user

1. While signed in **as the setup user**, create a **personal access token (classic)**.
2. Grant the minimum required scope:

   ```text
   scim:enterprise
   ```

3. Set **no expiration**. GitHub's EMU setup guidance requires this.
4. Copy the token once and store it in the approved secret vault.
5. Record the owner, purpose, creation date, rotation owner, and recovery procedure.

**Verify:** the token is in the vault and appears nowhere in source control, tickets, chat, screenshots, or implementation notes.

**Note:** this long-lived PAT is a documented exception for the SCIM integration only. It must not become a general automation credential.

---

## S3. Enable OIDC single sign-on

**Where:** GitHub, then Entra &nbsp;|&nbsp; **Who:** setup user + Entra Global Administrator

Signed in as the setup user:

1. Open the enterprise settings.
2. Select **Identity provider**.
3. Select **Single sign-on configuration**.
4. Under **OIDC single sign-on**, select **Enable OIDC configuration**.
5. Select **Save** to be redirected to Entra.
6. Sign in to Entra with the approved Global Administrator.
7. Review the requested permissions.
8. Enable **Consent on behalf of your organization**, then select **Accept** to install **GitHub Enterprise Managed User (OIDC)**.
9. Back in GitHub, **Download**, **Print**, or **Copy** the enterprise SSO recovery codes if you have not already stored them.
10. Select **Enable OIDC Authentication**.

**Verify:** OIDC shows as enabled in GitHub, and the application appears in the Entra tenant.

**Constraints to design around:**

- one Entra tenant supports only one OIDC EMU integration; additional enterprises must use SAML;
- custom OIDC claims and attributes are not supported;
- IdP-initiated authentication is not supported, so users start at GitHub, not the My Apps tile;
- the default OIDC token lifetime is one hour, and changing session lifetime requires an Entra token lifetime policy keyed to the application object ID recorded in S4;
- OIDC CAP support is Entra-specific.

---

## S4. Verify the Entra enterprise application

**Where:** Entra &nbsp;|&nbsp; **Who:** Cloud Application Administrator

1. Browse to **Entra ID** > **Enterprise apps**.
2. Open **GitHub Enterprise Managed User (OIDC)**.
3. Record the application **object ID** in the secure implementation record. It is required for token lifetime policy work.
4. Confirm **Assignment required** matches the design.
5. Confirm only authorized administrators are owners of the application.

**Verify:** exactly one GitHub EMU OIDC application exists, installed by the S3 consent flow, with an approved owner list.

**Do not** assign users or groups yet, and do not add all employees at any stage.

---

## S5. Enable the Guest Collaborator app role

**Where:** Entra &nbsp;|&nbsp; **Who:** Application Administrator or app owner

Run this before S6. You cannot assign a contractor group to a role that does not exist.

1. In the enterprise application, open **Users and groups** and check the available roles.
2. If **Guest Collaborator** or **Restricted User** is listed, the role is already available and you can skip to S6. Renaming `Restricted User` is optional and is done in the manifest at step 5.
3. Otherwise open the matching **App registration** > **Manifest**.
4. Search the manifest for this role ID:

   ```text
   1ebc4a02-e56c-43a6-92a5-02ee09b90824
   ```

5. If the ID is present but the `description` and `displayName` are not `Guest Collaborator`, rename both and save.
6. If the ID is absent, add this block under `appRoles`:

   ```json
   {
     "allowedMemberTypes": [
       "User"
     ],
     "description": "Guest Collaborator",
     "displayName": "Guest Collaborator",
     "id": "1ebc4a02-e56c-43a6-92a5-02ee09b90824",
     "isEnabled": true,
     "lang": null,
     "origin": "Application",
     "value": null
   },
   ```

7. Save through change control with peer review.

**Verify:** **Guest Collaborator** is selectable as a role when assigning a group in S6.

> The `id` value is critical. GitHub documents that the update fails if a different `id` is used.

---

## S6. Assign pilot groups to app roles

**Where:** Entra &nbsp;|&nbsp; **Who:** Cloud Application Administrator

Assign the role groups approved in [02 §2.7](02-entra-tenant-and-identity-design.md#27-enterprise-app-assignments-and-roles):

| Entra group | App role |
| --- | --- |
| `GH-EMU-Enterprise-Owners` | Enterprise Owner |
| `GH-EMU-Users-Pilot` | User |
| `GH-EMU-Guest-Collaborators` | Guest Collaborator |

### Also assign the team groups

GitHub requires an IdP group to be **assigned to the Enterprise Managed User application** before it can be connected to a team. Assign every `GH-TEAM-*` group you intend to connect at S12 now, or those groups will never provision and S12 will have nothing to select.

Assignment is what places a group in provisioning scope, but the app role you give it still feeds `roles` through `AppRoleAssignmentComplex`. Keep team groups role-homogeneous with the people in them, so a team group cannot hand a contractor the **User** role or an employee the **Guest Collaborator** role.

**Verify:** list every group assigned to the application and confirm no user sits in two assigned groups carrying different app roles. The emitted `roles` value is confirmed against real SCIM output at S10.

**Stop if** the membership review shows an overlap you cannot remove. Redesign with role-homogeneous groups, direct assignments, or another Microsoft-supported deterministic mapping. Never assume role precedence.

---

## S7. Create the SCIM provisioning connection

**Where:** Entra &nbsp;|&nbsp; **Who:** Cloud Application Administrator

In the same enterprise application:

1. Open **Provisioning**.
2. Select **+ New configuration**.
3. Enter the SCIM **Tenant URL** for your hosting choice.

   GitHub.com:

   ```text
   https://api.github.com/scim/v2/enterprises/{enterprise}
   ```

   GHE.com:

   ```text
   https://api.{subdomain}.ghe.com/scim/v2/enterprises/{subdomain}
   ```

4. Paste the S2 setup-user PAT into **Secret Token**.
5. Select **Test Connection**.
6. Select **Create**.

**Verify:** **Test Connection** succeeds.

**If it fails:** confirm the token was created by the setup user, carries `scim:enterprise`, has not expired, and that the tenant URL matches the hosting choice.

---

## S8. Set provisioning scope and safety controls

**Where:** Entra &nbsp;|&nbsp; **Who:** Cloud Application Administrator

### Scope

Set:

```text
Sync only assigned users and groups
```

This is required for controlled rollout and for correct app-role provisioning. Treat provisioning scope as an identity-schema setting: moving away from assigned users and groups can stop `AppRoleAssignmentComplex` from producing the expected roles. Do not use "Sync all users and groups" without a documented business case and compensating scoping controls.

### Safety controls

1. Open provisioning **Properties**.
2. Enable notification email and set a monitored distribution address, not an individual's mailbox.
3. Enable **accidental deletion prevention**. Entra quarantines the job only when the per-cycle count **exceeds** the threshold, so set the threshold one below the smallest unacceptable bulk disable or delete event.
4. Record the threshold, the approver for **Allow deletes**, and the emergency handling procedure.
5. Save.

**Verify:** scope reads "Sync only assigned users and groups", and the threshold, the **Allow deletes** approver, and the emergency procedure are recorded. Test the threshold with staged users during the pilot in [04](04-pilot-and-cutover-runbook.md).

---

## S9. Review user and group attribute mappings

**Where:** Entra &nbsp;|&nbsp; **Who:** Cloud Application Administrator

Review the gallery defaults; do not blindly replace them.

### Users

| Target | Purpose |
| --- | --- |
| `externalId` | Matching and filtering identifier |
| `userName` | Source of the managed GitHub username |
| `active` | Account state |
| `roles` | Enterprise Owner, User, or Guest Collaborator |
| `displayName` | Display name |
| `name.givenName` | Given name |
| `name.familyName` | Family name |
| work email | Corporate email |

Checks:

1. `externalId` remains a supported matching attribute.
2. `userName` produces a unique value after GitHub normalization, per the [02 §2.6](02-entra-tenant-and-identity-design.md#26-username-readiness-assessment) assessment.
3. `roles` uses the gallery mapping driven by app-role assignments.
4. `AppRoleAssignmentComplex` is present where required.
5. No sensitive HR attributes are added without a documented requirement.
6. Changes are tested with a non-privileged pilot user first.

### Groups

| Target | Purpose |
| --- | --- |
| `externalId` | Group matching |
| `displayName` | IdP group name in GitHub |
| `members` | Group membership |

Use Entra **security groups**. Do not expect nested group expansion, Microsoft 365 group connections to GitHub teams, or SCIM to set GitHub repository permissions.

**Verify:** mappings are saved and a diff of any change from the gallery default is recorded.

> Changing `userName` after users are established renames managed accounts and complicates future tenant migration. Treat it as an identity-schema change.

---

## S10. Validate with Provision on demand

**Where:** Entra, verify in GitHub &nbsp;|&nbsp; **Who:** Cloud Application Administrator

For each pilot persona:

1. Assign the user directly or through the correct pilot group.
2. Confirm the intended app role.
3. Run **Provision on demand**.
4. Inspect source attributes, transformations, the SCIM request including the emitted `roles` value, the result, and any errors. This is where the S6 role design is proven against real output.
5. Verify the managed account appears in GitHub.
6. Verify username, display name, email, enterprise role, and active state.
7. Sign in through the supported GitHub flow.
8. Confirm the user cannot set a GitHub password.
9. Confirm the account has no access beyond the enterprise default. Team and repository access is configured and verified at S12 and S13.

Cover these personas:

- standard employee;
- enterprise owner;
- contractor guest collaborator;
- user with punctuation in, or an unusually long, UPN;
- user on a mine-site network;
- remote or VPN user; and
- an automation or integration test account, only where unavoidable.

**Verify:** every persona provisions with the correct role and access.

**Stop if** any persona fails. Fix the mapping or group design before S11.

---

## S11. Start provisioning

**Where:** Entra &nbsp;|&nbsp; **Who:** Cloud Application Administrator

Start only after every S10 persona has passed and the result is formally accepted. **Start Provisioning** applies the configuration to everyone in scope, not just the test user.

1. Select **Start Provisioning**.
2. Monitor the Entra provisioning progress bar and logs.
3. Monitor GitHub enterprise audit events.
4. Add users in controlled batches.
5. Stop and resolve repeated errors before expanding scope.

**Verify:** the provisioning job is healthy, not quarantined, and the batch reconciles against the expected user list.

**Note:** provisioning is asynchronous. Do not design an offboarding process that assumes every downstream group and UI change is instantaneous. SCIM deprovisioning from Entra is the offboarding lever: it suspends the managed account and frees the licence. Use on-demand provisioning for urgent cases and verify the resulting GitHub state.

---

## S12. Connect Entra groups to GitHub teams

**Where:** GitHub &nbsp;|&nbsp; **Who:** enterprise or organization owner

Run this only after the group was assigned to the application at S6 and has provisioned to GitHub. GitHub requires that assignment before a group can be connected to a team.

1. Create or select the GitHub team.
2. Remove manually added team members **before** the first group connection.
3. In the team's settings, select the provisioned identity-provider security group.
4. Save the connection.
5. Grant the team its required repository role in GitHub.
6. From this point, change membership only in Entra.

**Verify:** adding a user to the Entra group produces GitHub team membership and the expected repository role; removing them reverses both.

Constraints:

- one team connects to one IdP group;
- one IdP group can connect to multiple teams;
- connected teams cannot be nested parent or child teams;
- repository permissions are still administered in GitHub; and
- group changes generate GitHub audit events and trigger reconciliation.

---

## S13. Scope contractor access

**Where:** GitHub &nbsp;|&nbsp; **Who:** organization owner

Guest collaborators cannot access internal repositories across the enterprise, **but they can access internal repositories in any organization where they are a member**. Scope accordingly.

1. Provision a test contractor with the **Guest Collaborator** role.
2. Set the organization's base permission to **None**.
3. Prefer repository-collaborator access to named **private** repositories over organization membership.
4. If organization membership is required, use a contractor-safe organization and test access against every private **and internal** repository in it.
5. Set an access expiry and a named sponsor.

**Verify:** the test contractor cannot browse any unintended internal repository.

---

## S14. Harden and close out

**Where:** GitHub and Entra &nbsp;|&nbsp; **Who:** change-approved administrators

Do the immediate items as soon as S13 completes. The items marked **(post-pilot)** are gated on pilot acceptance in [04](04-pilot-and-cutover-runbook.md), because the pilot must run with Conditional Access still in report-only mode.

Immediate:

- Reduce Entra application owners to the approved minimum.
- Remove the temporary Global Administrator privilege used in S3.
- Configure audit-log streaming and alerts.
- Document token rotation and recovery.
- Prohibit routine use of the setup user.
- Isolate self-hosted runners from OT and safety-system networks.

Post-pilot:

- **(post-pilot)** Move Conditional Access from report-only to enforced for the pilot cohort, following the deployment method in [02 §2.8](02-entra-tenant-and-identity-design.md#28-conditional-access-policy-set).
- **(post-pilot)** Configure GitHub enterprise policies for repository creation and visibility.
- **(post-pilot)** Restrict PATs and OAuth apps according to the integration inventory.
- **(post-pilot)** Prefer enterprise-owned GitHub Apps for automation.

**Verify:** work through [07 §7.3 to §7.5](07-validation-checklists.md) before opening the pilot to users, then continue to [04 - Pilot and cutover runbook](04-pilot-and-cutover-runbook.md).

## Sources

- [Getting started with Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/understanding-iam-for-enterprises/getting-started-with-enterprise-managed-users)
- [Configuring OIDC for Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/configuring-oidc-for-enterprise-managed-users)
- [Finding the object ID for your Entra OIDC application](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/finding-the-object-id-for-your-entra-oidc-application)
- [Configuring SCIM provisioning for Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/configuring-scim-provisioning-for-users)
- [Microsoft Entra OIDC provisioning tutorial](https://learn.microsoft.com/entra/identity/saas-apps/github-enterprise-managed-user-oidc-provisioning-tutorial)
- [Managing team memberships with identity provider groups](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/managing-team-memberships-with-identity-provider-groups)
- [Enabling guest collaborators](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-accounts-and-repositories/managing-users-in-your-enterprise/enabling-guest-collaborators)
- [Prevent accidental deletions](https://learn.microsoft.com/entra/identity/app-provisioning/accidental-deletions)
- [Setting base permissions for an organization](https://docs.github.com/en/enterprise-cloud@latest/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/setting-base-permissions-for-an-organization)
