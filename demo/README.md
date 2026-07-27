# EMU Entra object demo

`New-EmuDemoEntraObjects.ps1` creates disposable Microsoft Entra objects that mirror the group and role model used by this guide.

## What it creates

With the default `-Prefix DEMO-GH` and `-AppDisplayName DEMO-GitHub-EMU-OIDC`, the script creates:

- 8 Entra security groups:
  - role groups: `DEMO-GH-EMU-Enterprise-Owners`, `DEMO-GH-EMU-Users-Pilot`, `DEMO-GH-EMU-Users-Production`, `DEMO-GH-EMU-Guest-Collaborators`;
  - team groups: `DEMO-GH-TEAM-DataPlatform-Engineers-Write`, `DEMO-GH-TEAM-MineSystems-Integration-Write`, `DEMO-GH-TEAM-Security-AppSec-Maintain`, `DEMO-GH-TEAM-Platform-EnterpriseAdmins`;
- a stand-in application registration named `DEMO-GitHub-EMU-OIDC` with three app roles: **Enterprise Owner**, **User**, and **Guest Collaborator**; and
- 8 group-to-app-role assignments, one for each demo group.

## Important: stand-in application only

This script does **not** create the real **GitHub Enterprise Managed User (OIDC)** application. In production, that application appears in the tenant only when an administrator consents during the GitHub OIDC setup flow in [03 S3](../docs/03-github-enterprise-setup.md#s3-enable-oidc-single-sign-on). It cannot be created by hand.

The demo application is only a safe stand-in for demonstrating the group and app-role model before or outside the real GitHub setup. The script never touches GitHub.

## Prerequisites

- PowerShell 7 or later.
- Azure CLI (`az`).
- An interactive Azure CLI sign-in with `az login`.
- Permission to create Entra security groups and application registrations in the tenant.
- Microsoft Entra ID P1 or P2 for group-based app-role assignment. Without P1/P2, group assignment can fail even if group and application creation succeeds.

## Usage

From this folder:

```powershell
pwsh -NoProfile -File .\New-EmuDemoEntraObjects.ps1 -WhatIf
```

Create the default demo objects:

```powershell
pwsh -NoProfile -File .\New-EmuDemoEntraObjects.ps1
```

Use a different name prefix or stand-in app display name:

```powershell
pwsh -NoProfile -File .\New-EmuDemoEntraObjects.ps1 -Prefix DEMO-GH-LAB -AppDisplayName DEMO-GitHub-EMU-OIDC-Lab
```

Remove the demo objects:

```powershell
pwsh -NoProfile -File .\New-EmuDemoEntraObjects.ps1 -Remove
```

Preview removal first:

```powershell
pwsh -NoProfile -File .\New-EmuDemoEntraObjects.ps1 -Remove -WhatIf
```

> **Match the parameters you created with.** `-Remove` finds objects by name, so a run created with a custom `-Prefix` or `-AppDisplayName` must be removed with the same values, or nothing is deleted and the objects stay in the tenant:
>
> ```powershell
> pwsh -NoProfile -File .\New-EmuDemoEntraObjects.ps1 -Prefix DEMO-GH-LAB -AppDisplayName DEMO-GitHub-EMU-OIDC-Lab -Remove
> ```
>
> The script prints the exact cleanup command for the current run in its summary.

## Running non-interactively

The script declares `ConfirmImpact = 'High'`, so it prompts before each change. In a pipeline or a non-interactive shell, add `-Confirm:$false`:

```powershell
pwsh -NoProfile -File .\New-EmuDemoEntraObjects.ps1 -Confirm:$false
```

Exit code is `1` if any app-role assignment failed, so a failed demo build does not look successful.

## Removal safety

Every object the script creates carries this ownership marker:

```text
[EmuDemoEntraObjects:v1]
```

`-Remove` requires that marker before deleting anything. This prevents name-only cleanup from deleting unrelated tenant objects.
