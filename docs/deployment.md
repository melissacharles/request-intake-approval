# Deployment

The design uses three environments: **Dev** (unmanaged, where I build), **Test** and **Prod** (managed only). So far I've built and tested Dev only. Steps 3 and 4 haven't been run against a Test or Prod environment yet.

## Prerequisites

- [Power Platform CLI](https://learn.microsoft.com/power-platform/developer/cli/introduction) (`pac`)
- [PnP PowerShell](https://pnp.github.io/powershell/) 3.x, which needs PowerShell 7.4 or later
- An Entra app registration for PnP (see below)
- A SharePoint site per environment
- Requesters and approvers need a Microsoft 365 license with Exchange, for the confirmation, outcome and approval emails. Admins who watch the alerts channel also need Teams. My dev tenant started on Business Basic without Teams, so I added the Business Basic plan that includes Teams before building the alerts.

I work on a Mac and installed the tools with Homebrew and the .NET SDK:

```bash
brew install --formula powershell
brew install --cask dotnet-sdk
dotnet tool install --global Microsoft.PowerApps.CLI.Tool
pwsh -c 'Install-Module PnP.PowerShell -Scope CurrentUser -Force'
```

`dotnet tool install` puts `pac` in `~/.dotnet/tools`, so add that folder to your `PATH`.

### PnP app registration

PnP PowerShell no longer ships a shared sign-in app, so each tenant needs its own. Register it once:

```powershell
Register-PnPEntraIDAppForInteractiveLogin -ApplicationName "RIA PnP" -Tenant <tenant>.onmicrosoft.com
```

Sign in as an admin and accept the consent prompt. The command prints a client ID. Pass it as `-ClientId` to the provisioning script.

## 0. Create the site

```powershell
Connect-PnPOnline -Url "https://<tenant>-admin.sharepoint.com" -ClientId "<pnp-app-client-id>" -Interactive
New-PnPSite -Type TeamSiteWithoutMicrosoft365Group -Title "Requests Dev" `
    -Url "https://<tenant>.sharepoint.com/sites/requests-dev" `
    -Owner "<admin>@<tenant>.onmicrosoft.com" -Wait
```

I use a team site without a Microsoft 365 group, so the site doesn't come with a group, mailbox and team that the platform never uses.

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

This exports both the unmanaged and managed packages, unpacks the unmanaged one into `solution/src/` for source control, and leaves both zips in `out/`.

The Power Platform CLI no longer unpacks canvas apps, so the app stays as an `.msapp` file in `solution/src/CanvasApps/`. The script copies the app's `.pa.yaml` screen files into `solution/canvas-src/` so app changes are readable in a diff. That folder is a read-only copy. Edit the app in Power Apps Studio, not there.

Commit `solution/src/` and `solution/canvas-src/` after every export. Then check that `solution/src/environmentvariabledefinitions/` has no `environmentvariablevalues.json` files, so no Dev values are in the package.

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
2. Share the app with the requester group, and give that group Edit permission on the Requests list. The app reads and cancels requests with each user's own SharePoint connection.
3. Submit one test request end to end and check the Requests list, the approval email and the outcome email.

Repeat with the Prod settings file.

## The Form

Microsoft Forms isn't solution-aware. Each environment needs its own form, owned by the service account in prod. The intake flow's trigger reads the form ID from `ria_IntakeFormId`, so set it in that environment's settings file. The ID is the `id=` value in the form's edit URL. Recreate the form or duplicate it from Dev. It has five required questions:

| # | Question | Type | Maps to |
|---|---|---|---|
| 1 | Summary | Text | Title |
| 2 | Request type | Choice: Software Access, Equipment, Facilities, Training, Other | RequestType |
| 3 | Your department | Choice: Finance, HR, IT, Operations, Member Services | Department |
| 4 | Describe what you need and why | Long text | Description |
| 5 | Priority | Choice: Low, Normal, High | Priority |

Set the form to record names, so the flow gets the requester's email.

The intake flow reads answers by question ID, not question text. Check the question IDs on the new form (open `/formapi/api/forms('<form-id>')/questions` while signed in to Forms). If they differ from Dev, update the field mapping in `Create request item`, `Get routing rows for request type` and `Keep department specific rows` in Dev and release a new version.

## Rolling back

Import the previous managed version. `out/` only holds the latest export and isn't in git, so keep each released managed zip somewhere safe. Managed solution imports replace the components, and data in SharePoint is untouched.
