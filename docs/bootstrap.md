# Bootstrap: one-time setup for a tenant

The `release` workflow deploys the Sample with an identity that signs in through OpenID Connect (OIDC), so the repository holds no secrets. Before the workflow can deploy, a person with administrator rights must set up that identity, its permissions and the GitHub environments, once for each tenant. This page lists those steps.

You need these roles to follow it:

- In Microsoft Entra ID, a role that can register applications and grant admin consent, such as Cloud Application Administrator. To give the application a directory role, you need Privileged Role Administrator.
- In Azure, Owner or User Access Administrator of the subscription, to assign roles.
- In Power Platform, Power Platform Administrator.
- In GitHub, admin access to the repository.

> **Status:** nobody has tried this page against a real tenant yet. We'll check each step against one, and update this page. The items still to check are at the end of the page.

Set up one environment at a time, such as `test` first, and `production` when you're ready to deploy to it. Until an environment has its variables, the `release` workflow skips its deployment.

## 1. Protect the GitHub environment

Protect the GitHub environment before you create the application that trusts it. Otherwise, a workflow on any branch could sign in as the application while you work through the other steps.

In the repository's **Settings** > **Environments**, open the environment, or create it if it isn't there. The `release` workflow creates `test` and `production` the first time it runs, without protection rules. Then:

1. Under **Deployment branches and tags**, allow only `main`. The application trusts any job that runs in the environment, so this stops a workflow on another branch from signing in as it.
2. For `production`, add **Required reviewers**, so that a person approves each deployment. Add them when you set up `production`, rather than before, because a person must approve each run even while the job only skips the deployment.

## 2. Create an application for each environment

Create a separate Entra ID application for each GitHub environment, such as `test` and `production`. A separate application means that the `test` job can't change production, even when its workflow is wrong.

For each environment:

1. In the Entra admin center, go to **App registrations** and create an application, such as `Contoso Power Platform deployment (test)`. It needs no redirect URI and no client secret.
2. Note its **Application (client) ID** and the **Directory (tenant) ID**.
3. Under **Certificates & secrets**, add a **federated credential** for GitHub Actions:
   - **Organization** and **Repository**: the repository that runs the workflow.
   - **Entity type**: `Environment`, and **GitHub environment name**: `test`.

   This gives the subject `repo:<owner>/<repo>:environment:test`. Only a job that runs in the `test` environment of that repository can sign in as the application.

## 3. Give the application its permissions

The deployment needs only the permissions for the settings in the environment's configuration. When an environment's configuration doesn't use a feature, leave out the permission for it.

| Feature | Setting | Permission |
| --- | --- | --- |
| Azure sign-in | always | A role on the subscription, such as `Reader`, so that the sign-in can select it. |
| Find, create or check the environment | `ppEnvironment` | Power Platform administrator rights: see [Power Platform](#power-platform). |
| Managed Environments | `ppEnvironment.managed` | Power Platform Administrator or Dynamics 365 Administrator. |
| Billing policy | `ppBillingPolicy` | Power Platform Administrator. In Azure, `Contributor` on the resource group, and permission to register resource providers in the subscription. |
| Security groups | `entraGroups` | Microsoft Graph application permission `Group.Read.All`, and `Group.Create` to create groups. |
| Everything inside the environment | `ppSolutions`, `dataverseTeams`, `applicationUsers`, `rolePrivileges`, `smokeTests`, `auditEnabled`, data restore | The System Administrator security role in the environment. |
| Exports in Blob Storage | `dataStorage` | `Storage Blob Data Contributor` on the storage account or the container. `Storage Blob Data Reader` is enough to restore. |

### Azure

In the Azure portal, open the subscription, select **Access control (IAM)**, and add a role assignment for the application. Give it `Reader` on the subscription, and the other roles in the table where the configuration needs them. Owner and Contributor don't give access to the data in Blob Storage: that needs a data role.

### Microsoft Graph

Only when the configuration has `entraGroups`: under the application's **API permissions**, add the Microsoft Graph **application** permissions `Group.Read.All` and `Group.Create`, and grant admin consent. The deployment makes the application an owner of each group that it creates, so it can update those groups without `Group.ReadWrite.All`.

### Power Platform

The deployment finds the environment through the Power Platform API, which lists only the environments that the application can see. For the application to create environments, and to manage billing policies and Managed Environments, it needs Power Platform administrator rights:

- Register it as a management application, with `pac admin application register --application-id <client-id>`.
- For billing policies, give it the Power Platform Administrator role in Entra ID.

Then, inside each environment that exists already, add the application as an application user with the System Administrator security role:

1. In the Power Platform admin center, open the environment, then **Settings** > **Users + permissions** > **Application users**.
2. Select **New app user**, choose the application, the root business unit, and the **System Administrator** role.

When the deployment creates an environment, it can't add itself to it with this step. See [What isn't checked yet](#what-isnt-checked-yet).

> **Warning:** the deployment's own application must keep the System Administrator role. Don't list it in the configuration's `applicationUsers` with other roles, or a run with `PowerPlatformAllowDestructive` removes the role, and later runs fail.

## 4. Add the variables

In the environment's settings in GitHub, add these **variables** (not secrets, because IDs aren't secret):

| Variable | Value |
| --- | --- |
| `ZF_SAMPLE_AZURE_TENANT_ID` | The Directory (tenant) ID. |
| `ZF_SAMPLE_AZURE_SUBSCRIPTION_ID` | The ID of the Azure subscription. |
| `ZF_SAMPLE_AZURE_CLIENT_ID` | The environment's Application (client) ID, from step 2. |

A job skips its deployment while its environment has none of the three variables, and fails when it has only some of them. The `production` job runs only after the `test` job deployed the same build.

Each job deploys only when the build's commit is still the head of `main`. So a re-run, or a late approval, never deploys an older commit over a newer one. The deployment uses `deploy.ps1` and `config/` from the build's commit.

## 5. Check the setup

1. To check your own sign-in without changing anything, run the deployment locally first, in what-if mode. Set the tenant and subscription first, because without them the deployment doesn't sign in:

   ```pwsh
   $env:ZF_SAMPLE_AZURE_TENANT_ID = '<tenant-id>'
   $env:ZF_SAMPLE_AZURE_SUBSCRIPTION_ID = '<subscription-id>'
   ./deploy.ps1 -EnvironmentName test -PowerPlatformWhatIf
   ```

   Azure PowerShell asks you to sign in with a device code, as yourself, so you need the same permissions as the application. The run then shows the `connectAzure` task as done, rather than a warning that it won't sign in.
2. Push a change to `main`, or run the `build` workflow on `main`. When the build succeeds, the `release` workflow starts. Check that the `test` job signs in to Azure and deploys.

While `config/` has no `ppEnvironment` or `ppSolutions`, the deployment signs in to Azure only. It signs `pac` in, and uses the Power Platform permissions, only when the configuration needs them. So these checks don't test the `pac` sign-in until then.

## What isn't checked yet

We still need to check these against a real tenant:

- How long the Azure PowerShell sign-in from `azure/login` can get new access tokens. It signs in with GitHub's OIDC token, which expires a few minutes after it's issued. The deployment gets a token for each API, such as Dataverse or Microsoft Graph, the first time it calls it. A call that comes later may fail with `AADSTS700024`. The workflow installs its tools before it signs in, to make the gap short. A long deployment may still need the extension to request a new OIDC token itself.
- Whether `pac` signs in with `GitHubFederated` through the same federated credential.
- Which Power Platform rights the application needs to create environments, and whether registering it as a management application is enough.
- Whether the application becomes a System Administrator in an environment that it creates.
- Whether `Reader` on the subscription is enough for the Azure sign-in, when the configuration has no billing policy.
