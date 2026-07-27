# 1. Decision and architecture

## 1.1 Desired outcome

The target state is:

- every workforce GitHub account is created and controlled by HIO;
- users authenticate through Microsoft Entra ID rather than a GitHub password;
- Conditional Access is evaluated at sign-in and supported GitHub interactions;
- account creation, update, suspension, and group membership flow through SCIM;
- enterprise administrators, members, and contractors receive distinct roles;
- repository permissions remain least-privilege and auditable; and
- outages in Entra or a remote-site network do not permanently lock administrators out.

## 1.2 Recommended product choices

| Layer | Recommendation | Reason |
| --- | --- | --- |
| GitHub enterprise type | Enterprise Managed Users | Corporate-owned accounts and IdP-only authentication |
| Hosting | Decide between GitHub.com and GHE.com data residency before provisioning | Tenant URL, hostname, migration, and data-location implications differ |
| Authentication | OIDC with Microsoft Entra ID | GitHub recommends OIDC for Entra and supports CAP integration |
| Provisioning | SCIM through the GitHub Enterprise Managed User (OIDC) application installed by the OIDC consent flow | Supported paved-path lifecycle integration |
| Source of truth | Existing production corporate Entra tenant | Avoid a shadow identity system and duplicate joiner/leaver processes |
| User scope | Assigned users and groups | Supports controlled pilot, roles, and least privilege |
| Team source | Entra security groups | Microsoft 365 groups and nested memberships are unsupported for team connections |
| Contractor role | Guest collaborator | Prevents default access to enterprise-wide internal repositories |
| Automation identity | GitHub Apps | Granular permissions, short-lived tokens, and distinct audit identity |

## 1.3 EMU versus personal accounts

Choose EMU when the business requires corporate ownership of the account and accepts its collaboration restrictions.

Do not proceed until HIO explicitly accepts:

1. A managed user cannot contribute to repositories outside the enterprise.
2. A managed user cannot create public repositories or gists.
3. Developers doing open-source or cross-company work need a separate personal account.
4. Existing personal accounts are not converted into managed accounts.
5. An existing personal-account enterprise must be migrated to a new EMU enterprise.
6. OIDC is service-provider initiated; users normally start at GitHub or the enterprise URL, not the My Apps tile.

## 1.4 Hosting decision

### GitHub.com

- EMU usernames end in the enterprise shortcode.
- SCIM tenant URL:

  ```text
  https://api.github.com/scim/v2/enterprises/{enterprise}
  ```

- The shortcode is 3-8 alphanumeric characters, must be unique, and cannot be changed.

### GHE.com with data residency

- Code, user data, and other documented customer content are hosted in the selected region on an enterprise subdomain. Some telemetry, billing, support, Copilot, secret-scanning, and certificate-transparency data can be stored or transferred outside the region.
- SCIM tenant URL:

  ```text
  https://api.{subdomain}.ghe.com/scim/v2/enterprises/{subdomain}
  ```

- The managed username limit is 30 characters because a hidden shortcode is appended.
- Confirm supported integrations, migration tooling, region, legal requirements, and commercial terms with GitHub before selection.
- Validate the GitHub Data Protection Agreement and the current in-region/out-of-region data table with legal and privacy teams. If Copilot is enabled, separately evaluate the data-residency model policy.

## 1.5 Identity and access model

### Enterprise roles

Use separate Entra security groups for each role:

| Entra group | Entra app role | Intended membership |
| --- | --- | --- |
| `GH-EMU-Enterprise-Owners` | Enterprise Owner | Minimum number of named platform administrators |
| `GH-EMU-Users-Pilot` | User | Pilot cohort only |
| `GH-EMU-Users-Production` | User | Approved employees requiring GitHub |
| `GH-EMU-Guest-Collaborators` | Guest Collaborator | Sponsored vendors and contractors |

Rules:

- Keep enterprise-owner membership direct, small, monitored, and periodically reviewed.
- Treat the enterprise-owner group as Tier 0. Include its group owners and Entra roles that can change membership in privileged Conditional Access and access reviews.
- Do not place all developers in the owner group.
- Do not use nested groups.
- Do not use Microsoft 365 groups for GitHub team synchronization.
- Avoid dynamic membership for privileged groups.
- Use separate groups for license eligibility and repository authorization if business processes require different owners or review periods.
- Ensure each user resolves to one deterministic enterprise role. Users can inherit assignments from several app-assigned groups, so do not assume GitHub or Entra will safely choose between conflicting User, Enterprise Owner, and Guest Collaborator roles.
- If Microsoft Entra PIM for Groups is licensed, consider time-limited privileged membership, but validate SCIM activation and removal latency before relying on it. PIM is not a GitHub emergency-access mechanism.

### Organization and team groups

Use a predictable naming scheme:

```text
GH-ORG-{org}-Members
GH-TEAM-{org}-{team}-Read
GH-TEAM-{org}-{team}-Write
GH-TEAM-{org}-{team}-Maintain
GH-TEAM-{org}-{team}-Admin
```

GitHub connects an IdP group to a team, but repository permissions are configured on the GitHub team. This separation is intentional:

- Entra controls **who is in the team**.
- GitHub controls **what the team can do**.

One Entra group can connect to multiple GitHub teams. One GitHub team can connect to one IdP group. A connected team cannot be a parent or child team.

## 1.6 Repository visibility model

For a mining enterprise, use:

- **Private** for OT-related code, mine planning, operational analytics, infrastructure, safety systems, commercial systems, and sensitive integrations.
- **Internal** only for material intended for broad enterprise discovery and use.
- no public visibility from the EMU enterprise.

A regular EMU user who becomes a member of one organization can access internal repositories across the enterprise. Contractors should therefore normally be guest collaborators, and sensitive repositories should be private.

Set every organization's **base permission to None** unless a documented exception is approved. Base permissions apply to all organization members. Internal repositories still have a minimum read visibility for organization members even when base permission is None.

For contractors, prefer adding the guest collaborator as a repository collaborator to named private repositories. If organization membership is required, use a contractor-safe organization, base permission None, and explicit testing against every internal repository.

## 1.7 Conditional Access model

OIDC allows GitHub to use Entra CAP IP conditions:

- web access and IP changes;
- authentication with user PATs; and
- authentication with user SSH keys.

Limitations that must be designed around:

- GitHub does not enforce Entra device-compliance conditions on every GitHub request.
- MFA conditions are enforced when the user signs into Entra, not continuously on each GitHub action.
- web-session CAP protection is documented as public preview.
- Codespaces and `github.dev` can be disrupted by strict IP policies.
- user-delegated GitHub Apps and OAuth apps can fail if the app server IP is not allowed.
- GitHub App installation-token calls are not user requests and are not evaluated by user CAP.

For remote mine sites:

1. Inventory all stable and failover egress paths.
2. Test VPN, satellite, carrier, proxy, and split-tunnel behavior.
3. Avoid relying on a single mine-site public IP.
4. Stage Conditional Access in report-only mode.
5. Keep a tested non-site-specific recovery path for administrators.

## 1.8 Authentication and recovery boundaries

There are two separate emergency mechanisms:

| Mechanism | Protects against | Required treatment |
| --- | --- | --- |
| Entra emergency access accounts | Entra administrator lockout | At least two cloud-only accounts, phishing-resistant credentials, CA exclusions, alerts, 90-day tests |
| GitHub EMU setup user and SSO recovery codes | GitHub access when IdP integration is unavailable | Vaulted password, GitHub 2FA, setup-user recovery codes, enterprise SSO recovery codes, controlled drills |

Do not use the GitHub setup user for daily administration.

## 1.9 Non-human identities

Use this order of preference:

1. GitHub App with installation tokens.
2. GitHub Actions `GITHUB_TOKEN` for repository-scoped work.
3. GitHub Actions OIDC to a cloud platform for cloud deployment.
4. Fine-grained PAT only where a supported GitHub App pattern is not available.
5. Classic PAT only where explicitly required, including the setup-user `scim:enterprise` token.

Do not tie critical production automation to an employee account.

Do not place self-hosted GitHub Actions runners on OT, mine-control, or safety-system network segments. Where self-hosted runners are unavoidable, place them in a dedicated non-OT segment, use ephemeral or just-in-time runners, restrict access with runner groups, and do not run untrusted fork pull-request workflows on them.

## 1.10 Required business decisions

Record these before implementation:

- GitHub.com or GHE.com data residency.
- New enterprise shortcode.
- Existing organizations and repositories to migrate.
- Open-source and external collaboration model.
- Employee and contractor eligibility rules.
- GitHub enterprise owner population.
- Organization and repository visibility policy.
- mine-site network and proxy paths.
- Conditional Access controls and exceptions.
- audit-log destination and retention.
- GitHub Copilot licensing and data policies, if in scope.
- recovery custodians and evidence requirements.

## Sources

- [Choosing an enterprise type for GitHub Enterprise Cloud](https://docs.github.com/en/enterprise-cloud@latest/admin/concepts/enterprise-fundamentals/choose-an-enterprise-type)
- [Getting started with Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/understanding-iam-for-enterprises/getting-started-with-enterprise-managed-users)
- [Configuring OIDC for Enterprise Managed Users](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/configuring-oidc-for-enterprise-managed-users)
- [Abilities and restrictions of managed user accounts](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/understanding-iam-for-enterprises/abilities-and-restrictions-of-managed-user-accounts)
- [About support for your IdP's Conditional Access Policy](https://docs.github.com/en/enterprise-cloud@latest/admin/managing-iam/configuring-authentication-for-enterprise-managed-users/about-support-for-your-idps-conditional-access-policy)
- [Setting base permissions for an organization](https://docs.github.com/en/enterprise-cloud@latest/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/setting-base-permissions-for-an-organization)
- [Data storage with data residency](https://docs.github.com/en/enterprise-cloud@latest/admin/data-residency/about-storage-of-your-data-with-data-residency)
- [Secure use reference for GitHub Actions](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions)
