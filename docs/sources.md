# First-party source register

Reviewed on **2026-07-24**.

GitHub links use the GitHub Enterprise Cloud `@latest` documentation channel. Microsoft links use live Microsoft Learn content. Portal labels and preview status can change; recheck these sources before production implementation.

## GitHub Enterprise Managed Users

- [Choosing an enterprise type for GitHub Enterprise Cloud](https://docs.github.com/en/enterprise-cloud@latest/admin/concepts/enterprise-fundamentals/choose-an-enterprise-type)
- [Getting started with Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/understanding-iam-for-enterprises/getting-started-with-enterprise-managed-users)
- [Configuring OIDC for Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/configuring-oidc-for-enterprise-managed-users)
- [Finding the object ID for your Entra OIDC application](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/finding-the-object-id-for-your-entra-oidc-application)
- [Configuring SCIM provisioning for Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/configuring-scim-provisioning-for-users)
- [Managing team memberships with identity provider groups](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/managing-team-memberships-with-identity-provider-groups)
- [Username considerations for external authentication](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/iam-configuration-reference/username-considerations-for-external-authentication)
- [Abilities and restrictions of managed user accounts](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/understanding-iam-for-enterprises/abilities-and-restrictions-of-managed-user-accounts)
- [Enabling guest collaborators](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-accounts-and-repositories/managing-users-in-your-enterprise/enabling-guest-collaborators)
- [Abilities of roles in an enterprise](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-accounts-and-repositories/managing-roles-in-your-enterprise/abilities-of-roles)
- [Downloading enterprise SSO recovery codes](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/managing-recovery-codes-for-your-enterprise/downloading-your-enterprise-accounts-single-sign-on-recovery-codes)
- [About support for your IdP's Conditional Access Policy](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/about-support-for-your-idps-conditional-access-policy)
- [Migrating your enterprise to a new identity provider or tenant](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/reconfiguring-iam-for-enterprise-managed-users/migrating-your-enterprise-to-a-new-identity-provider-or-tenant)
- [Automations in your enterprise](https://docs.github.com/en/enterprise-cloud@latest/admin/concepts/enterprise-fundamentals/automations-in-your-enterprise)
- [Setting base permissions for an organization](https://docs.github.com/en/enterprise-cloud@latest/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/setting-base-permissions-for-an-organization)
- [Deprovisioning and reinstating users with SCIM](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/provisioning-user-accounts-with-scim/deprovisioning-and-reinstating-users)
- [Accessing an enterprise if the IdP is unavailable](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/managing-recovery-codes-for-your-enterprise/accessing-your-enterprise-account-if-your-identity-provider-is-unavailable)
- [Data storage with data residency](https://docs.github.com/en/enterprise-cloud@latest/admin/data-residency/about-storage-of-your-data-with-data-residency)
- [Overview of a migration between GitHub products](https://docs.github.com/en/enterprise-cloud@latest/migrations/using-github-enterprise-importer/migrating-between-github-products/overview-of-a-migration-between-github-products)
- [About locked repositories](https://docs.github.com/en/enterprise-cloud@latest/migrations/overview/about-locked-repositories)
- [People who consume a GitHub license](https://docs.github.com/en/enterprise-cloud@latest/billing/reference/github-license-users)
- [Secure use reference for GitHub Actions](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions)

## Microsoft Entra ID

- [Configure GitHub Enterprise Managed User (OIDC) for automatic user provisioning](https://learn.microsoft.com/entra/identity/saas-apps/github-enterprise-managed-user-oidc-provisioning-tutorial)
- [Manage emergency access accounts in Microsoft Entra ID](https://learn.microsoft.com/entra/identity/role-based-access-control/security-emergency-access)
- [Require multifactor authentication for all users](https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-mfa-strength)
- [What are access reviews?](https://learn.microsoft.com/entra/id-governance/access-reviews-overview)
- [Customize attribute mappings](https://learn.microsoft.com/entra/identity/app-provisioning/customize-application-attributes)
- [Expression reference for provisioning mappings](https://learn.microsoft.com/entra/identity/app-provisioning/functions-for-customizing-application-data)
- [Provision on demand](https://learn.microsoft.com/entra/identity/app-provisioning/provision-on-demand)
- [Provisioning logs](https://learn.microsoft.com/entra/identity/monitoring-health/concept-provisioning-logs)
- [Application provisioning quarantine](https://learn.microsoft.com/entra/identity/app-provisioning/application-provisioning-quarantine-status)
- [Prevent accidental deletions](https://learn.microsoft.com/entra/identity/app-provisioning/accidental-deletions)
- [Manage users and groups assignment to an application](https://learn.microsoft.com/entra/identity/enterprise-apps/assign-user-or-group-access-portal)
- [Conditional Access overview and licensing](https://learn.microsoft.com/entra/identity/conditional-access/overview)
- [Authentication and Conditional Access for External ID](https://learn.microsoft.com/entra/external-id/authentication-conditional-access)
- [Microsoft Entra External ID pricing and billing](https://learn.microsoft.com/entra/external-id/external-identities-pricing)

## Currency notes

- GitHub documents OIDC CAP web-session protection as **public preview** at the review date.
- GitHub documents that OIDC and CAP support for EMU are available only with Microsoft Entra ID.
- GitHub documents one OIDC EMU integration per Entra tenant.
- Microsoft documents Global Administrator consent for the GitHub OIDC installation flow, while lower-privileged application roles can manage subsequent enterprise-app and provisioning tasks.
- Microsoft documents that access reviews require Entra ID Governance, Entra Suite, or supported P2 licensing depending on capability.
