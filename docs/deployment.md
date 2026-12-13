# Deployment

Three environments: **Dev** (unmanaged, where I build), **Test** and **Prod** (managed only).

## Prerequisites

- [Power Platform CLI](https://learn.microsoft.com/power-platform/developer/cli/introduction) (`pac`)
- [PnP PowerShell](https://pnp.github.io/powershell/) 2.x and an Entra app registration for it (PnP needs its own client ID)
- A SharePoint site per environment

## 1. Provision SharePoint

Run once per environment:

```powershell
./scripts/Provision-SharePoint.ps1 `
    -SiteUrl "https://contoso.sharepoint.com/sites/requests-test" `
    -ClientId "<pnp-app-client-id>" `
    -IncludeSampleRouting
```

The script is safe to rerun. It skips lists and columns that already exist. Leave off `-IncludeSampleRouting` in prod and load real routing rows instead.

Copy the two list IDs it prints. They go in the deployment settings.

## 2. Export from Dev

```powershell
./scripts/Export-Solution.ps1 -EnvironmentUrl "https://contoso-dev.crm.dynamics.com"
```

This exports both the unmanaged and managed packages, unpacks the unmanaged one into `solution/src/` for source control, and leaves the managed zip in `out/`.

Commit `solution/src/` after every export.

## 3. Prepare deployment settings

Generate a settings file from the managed package once:

```powershell
pac solution create-settings --solution-zip out/RequestIntakeApproval_managed.zip --settings-file solution/deployment-settings.test.json
```

Fill in the environment variable values and the connection ID for each connection reference. `solution/deployment-settings.template.json` shows the shape. Settings files hold environment-specific IDs, so the real ones stay out of the repo (see `.gitignore`).

## 4. Import to Test, then Prod

```powershell
./scripts/Import-Solution.ps1 `
    -EnvironmentUrl "https://contoso-test.crm.dynamics.com" `
    -SettingsFile solution/deployment-settings.test.json
```

After import:
1. Turn on both flows. Flows that use connection references sometimes import turned off.
2. Share the app with the requester group.
3. Submit one test request end to end and check the Requests list, the Teams card and the outcome email.

Repeat with the Prod settings file.

## The Form

Microsoft Forms isn't solution-aware. Each environment has its own form, owned by the service account, and the intake flow's trigger points at that environment's form ID. Recreate the form from `docs/images/form.png` or duplicate it from Dev.

## Rolling back

Import the previous managed version from `out/` (or from the GitHub release). Managed solution imports replace the components, and data in SharePoint is untouched.
