# 2. Microsoft Entra tenant and identity design

> **Where this fits.** Complete this document before starting the setup runbook in [03](03-github-enterprise-setup.md). It produces the security groups, app-role design, and username assessment that steps S6, S9, and S10 consume, plus the emergency accounts and Conditional Access baseline relied on from [05](05-operations-security-and-recovery.md). The Entra *enterprise application* itself does not exist yet: it is installed when you consent during the GitHub OIDC flow at S3.

## 2.1 Use the corporate production tenant

Use HIO's established production Entra tenant unless legal separation, data residency, merger, or identity-governance requirements explicitly require another tenant.

A dedicated "GitHub-only" tenant usually creates avoidable risk:

- duplicate workforce identities;
- delayed offboarding;
- separate MFA and Conditional Access policy;
- separate emergency administration;
- weak HR lifecycle integration; and
- a future tenant migration that disrupts GitHub SCIM identities, groups, PATs, and SSH keys.

If a temporary test tenant is used, treat migration to production as a major change. GitHub cannot edit an existing IdP configuration in place; authentication and provisioning are disabled and reconfigured.

## 2.2 Tenant prerequisites

Confirm:

- corporate domains are verified and UPNs are stable;
- employee and contractor identities have an authoritative lifecycle source;
- duplicate aliases and UPN prefixes have been assessed;
- administrators can use the Entra admin center;
- audit and sign-in logs are retained centrally;
- required licenses are available; and
- the GitHub EMU enterprise has been **ordered and provisioned by GitHub**, so the setup-user invitation is available. Authentication and provisioning are not configured until [03](03-github-enterprise-setup.md).

### Licensing gate

| Capability | Minimum licensing consideration |
| --- | --- |
| Entra group-based enterprise-app assignment | Microsoft Entra ID P1 or P2 |
| Conditional Access | Microsoft Entra ID P1 for users in scope |
| Risk-based Conditional Access | Microsoft Entra ID P2 |
| Access reviews / advanced governance | Entra ID Governance, Entra Suite, or supported P2 capability |
| Compliant-device requirement | Microsoft Intune plus applicable Entra licensing |
| GitHub Copilot for managed users | Copilot Business or Copilot Enterprise seat |

Guest collaborators do not consume a GitHub license while unaffiliated, but they generally consume a seat once they become an organization member or repository collaborator. Confirm commercial terms before the pilot.

If contractors use Entra B2B guest accounts, include Microsoft Entra External ID monthly-active-user billing and any Identity Governance add-ons. Link the workforce tenant to an Azure subscription as Microsoft requires for correct External ID billing and feature access.

## 2.3 Administrative role separation

Use least privilege:

| Task | Entra role |
| --- | --- |
| Consent to the OIDC application during GitHub setup | Global Administrator, required by the GitHub OIDC setup flow |
| Configure enterprise application and provisioning | Cloud Application Administrator, Application Administrator, or application owner as supported |
| Configure Conditional Access | Conditional Access Administrator |
| Manage security groups | Groups Administrator or approved delegated group owner |
| Read sign-in and provisioning evidence | Security Reader, Reports Reader, or approved monitoring role |

Use a temporary, approved Global Administrator activation for OIDC consent. Do not leave the implementation account permanently privileged merely because it performed initial consent.

## 2.4 Entra emergency access

Before changing Conditional Access:

1. Create at least two cloud-only emergency accounts using the tenant's `.onmicrosoft.com` domain.
2. Do not synchronize or federate these accounts.
3. Assign permanent active Global Administrator as Microsoft recommends for emergency accounts.
4. Register phishing-resistant authentication, preferably separate FIDO2 security keys.
5. Store credentials and keys in separate secure locations.
6. Exclude the accounts from Conditional Access policies that could block emergency sign-in.
7. Alert on every sign-in and audit event.
8. Test at least every 90 days from a designated secure workstation.

These Entra accounts are not GitHub users and do not replace the GitHub EMU setup user.

## 2.5 Group design

Create security groups before enabling provisioning.

### Core application groups

```text
GH-EMU-Enterprise-Owners
GH-EMU-Users-Pilot
GH-EMU-Users-Production
GH-EMU-Guest-Collaborators
```

Recommended group controls:

- two named owners for every non-privileged group;
- a security/platform owner and a business owner for contractor groups;
- direct membership for privileged groups;
- no nested groups;
- no on-premises group nesting assumptions;
- expiration and sponsor for contractors;
- approval workflow for privileged membership;
- access reviews at least quarterly for owners and contractors;
- auditable naming, purpose, and ticket/reference metadata.

### Team groups

Create Entra security groups only after the GitHub organization and team model is agreed. Avoid creating one group per repository unless the scale and administration model justify it.

Suggested pattern:

```text
GH-TEAM-DataPlatform-Engineers-Write
GH-TEAM-MineSystems-Integration-Write
GH-TEAM-Security-AppSec-Maintain
GH-TEAM-Platform-EnterpriseAdmins
```

Nested group membership and Microsoft 365 groups cannot be connected to GitHub teams.

Every team group must also be **assigned to the Enterprise Managed User application** before GitHub can connect it to a team. Plan this alongside the role groups; see [03 S6](03-github-enterprise-setup.md#s6-assign-pilot-groups-to-app-roles).

A runnable demo of this group and role model is available in [demo](../demo/).

## 2.6 Username readiness assessment

For Entra, GitHub normally forms the managed username from the characters before `@` in the user's UPN, normalizes unsupported characters, and appends the enterprise shortcode.

Before pilot:

1. Export the intended pilot users' UPNs.
2. Take the portion before `@`.
3. Replace non-alphanumeric characters with `-`.
4. Flag values that begin or end with `-`.
5. Flag values containing `--`.
6. Append `_{shortcode}` and flag values over 39 characters on GitHub.com.
7. For GHE.com, flag values over the documented 30-character managed username limit.
8. Detect case-insensitive duplicates after normalization.
9. Include guest UPN patterns containing `#EXT#`.

Example collision:

```text
bob@hio.example
bob@contractor.example
```

Both can normalize to the same GitHub identifier. Entra B2B guest normalization does not simply use the entire text before `@`; GitHub excludes the encoded `#EXT#` portion. Resolve collisions in Entra before provisioning by using GitHub's documented examples and actual Provision on Demand output, then changing the UPN or using a tested custom `userName` mapping.

Do not change the production `userName` mapping casually. The normalized value is used to reconnect identities during a future IdP or tenant migration.

## 2.7 Enterprise app assignments and roles

Use **Sync only assigned users and groups**.

Assign:

- `GH-EMU-Enterprise-Owners` with the **Enterprise Owner** app role;
- `GH-EMU-Users-Pilot` or `GH-EMU-Users-Production` with the **User** role;
- `GH-EMU-Guest-Collaborators` with the **Guest Collaborator** role.

The `roles` SCIM mapping depends on app-role assignment. Microsoft documents that `AppRoleAssignmentComplex` works only when the provisioning scope is **Sync only assigned users and groups**.

Every group assigned to the application can contribute an app-role assignment. Before production, test users who belong to multiple assigned groups and prove that each user receives exactly one intended effective enterprise role. If conflicting roles are emitted, redesign using role-homogeneous groups, direct assignments, or another Microsoft-supported deterministic mapping. Never assume role precedence.

The **Guest Collaborator** role may be absent from a newly installed application. Enable it before assigning the contractor group, using the manifest procedure in [03 S5](03-github-enterprise-setup.md#s5-enable-the-guest-collaborator-app-role). Manifest changes must be change-controlled and peer-reviewed.

## 2.8 Conditional Access policy set

Build policies using named pilot groups and report-only mode first.

### Baseline user policy

- Include all users and all resources.
- Require MFA using an approved authentication strength.
- Exclude only documented emergency accounts and required directory synchronization identities.
- Move from report-only to enforced after reviewing impact.

### Privileged GitHub policy

Target:

- members of `GH-EMU-Enterprise-Owners`;
- administrators who can edit the GitHub enterprise application;
- administrators who can modify the GitHub access groups.

Recommended controls:

- phishing-resistant MFA;
- compliant or managed device at Entra sign-in where supported;
- risk-based blocking if licensed and operationally supported;
- no broad trusted-location bypass.

### Mining-site network considerations

Do not enforce location restrictions until these are documented and tested:

- corporate office internet egress;
- each mine site's primary and failover egress;
- remote worker VPN;
- satellite and carrier-grade NAT behavior;
- engineering VDI;
- approved CI/CD and integration egress;
- GitHub Actions, Codespaces, and GitHub App server addresses.

GitHub's OIDC CAP integration enforces Entra IP conditions for supported interactions, but it does not continuously enforce device compliance. Keep device control at Entra sign-in and endpoint-management layers.

### Deployment method

1. Create pilot include and exclusion groups.
2. Configure policy in report-only.
3. Review Entra sign-in logs for at least one representative operating cycle.
4. Test office, mine, home/VPN, mobile failover, CI/CD, SSH, HTTPS Git, Codespaces, and integrations.
5. Correct policy gaps.
6. Enforce for pilot.
7. Expand in batches.

## 2.9 Contractor lifecycle

First decide the contractor identity pattern:

- **HIO-managed Entra member account:** HIO owns credentials, MFA, device, and lifecycle.
- **Entra B2B guest:** the partner home tenant participates in authentication.

For B2B guests, explicitly configure and test inbound cross-tenant trust for MFA and device claims. Without trusted device claims, a compliant-device requirement can block the contractor. If MFA trust is not enabled, the contractor can be challenged by the HIO resource tenant. Test trusted and untrusted partner tenants and non-Entra identities.

For contractors:

- use named Entra identities, never shared accounts;
- record sponsor, company, work package, start date, and end date;
- assign the **Guest Collaborator** app role;
- grant only required organization/team/repository access;
- prefer private repositories;
- set access expiry;
- run recurring access reviews;
- remove app and group assignments at end of engagement;
- validate GitHub suspension and session invalidation.

Entra access reviews require appropriate Microsoft Entra ID Governance, Entra Suite, or supported P2 licensing depending on the capability.

## 2.10 Tenant readiness exit criteria

- two Entra emergency accounts are tested and monitored;
- admin roles and implementation identities are approved;
- UPN collision assessment is complete;
- security groups and app-role design are approved;
- contractor process has sponsor and expiry controls;
- Conditional Access pilot policies are in report-only mode;
- log retention and alert owners are identified; and
- production and recovery network paths are tested.

## Sources

- [Configure GitHub Enterprise Managed User (OIDC) for automatic user provisioning](https://learn.microsoft.com/entra/identity/saas-apps/github-enterprise-managed-user-oidc-provisioning-tutorial)
- [Manage emergency access accounts in Microsoft Entra ID](https://learn.microsoft.com/entra/identity/role-based-access-control/security-emergency-access)
- [Require multifactor authentication for all users](https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-mfa-strength)
- [What are access reviews?](https://learn.microsoft.com/entra/id-governance/access-reviews-overview)
- [Manage application user and group assignments](https://learn.microsoft.com/entra/identity/enterprise-apps/assign-user-or-group-access-portal)
- [Conditional Access overview and licensing](https://learn.microsoft.com/entra/identity/conditional-access/overview)
- [Authentication and Conditional Access for External ID](https://learn.microsoft.com/entra/external-id/authentication-conditional-access)
- [Microsoft Entra External ID pricing and billing](https://learn.microsoft.com/entra/external-id/external-identities-pricing)
- [Username considerations for external authentication](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/iam-configuration-reference/username-considerations-for-external-authentication)
- [Enabling guest collaborators](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-accounts-and-repositories/managing-users-in-your-enterprise/enabling-guest-collaborators)
- [People who consume a GitHub license](https://docs.github.com/en/enterprise-cloud@latest/billing/reference/github-license-users)
