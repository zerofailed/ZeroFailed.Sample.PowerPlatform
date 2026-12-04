<#
The deployment process for the sample solution, using the 'ZeroFailed.Deploy.PowerPlatform' extension.
The settings for each environment are in the 'config' folder.

By default, the extension is installed from the 'main' branch of its GitHub repository. To use a
local clone instead, for example while changing the extension, set ZF_SAMPLE_LOCAL_EXTENSIONS_PATH
to the folder that holds the clone (such as '/workspaces' in the dev container).
#>

$extensionName = "ZeroFailed.Deploy.PowerPlatform"
if ($env:ZF_SAMPLE_LOCAL_EXTENSIONS_PATH) {
    $zerofailedExtensions = @(
        @{
            Name = $extensionName
            Path = Join-Path $env:ZF_SAMPLE_LOCAL_EXTENSIONS_PATH $extensionName "module" -Resolve
        }
    )
    # A local extension is a working copy, so don't record it in the lock file
    $zerofailedExtensionsLockMode = "Off"
    if ($env:ZF_EXTENSIONS_LOCK_MODE) {
        Write-Warning "ZF_EXTENSIONS_LOCK_MODE is set to '$env:ZF_EXTENSIONS_LOCK_MODE', which overrides the lock mode 'Off' for local extensions. Don't commit a lock file that records local extensions."
    }
}
else {
    $zerofailedExtensions = @(
        @{
            Name = $extensionName
            GitRepository = "https://github.com/zerofailed/$extensionName"
            GitRef = "main"
        }
    )
}

# Load the tasks and process
. ZeroFailed.tasks -ZfPath $here/.zf/deploy

#
# Deployment process configuration
#

# Customise the deployment process
task . FullDeployment

# Until the sample has a tenant to deploy to, it has no tenant or subscription ID. Without both, skip
# signing in to Azure, so that the deployment process can still run offline. This is set when the
# configuration loads, rather than in a task, so that it also applies when 'connectAzure' runs on its own.
# It reads only the two environment variables, which 'config/common.ps1' uses. If an environment's own
# config file sets the IDs, change this check too.
if (!$env:ZF_SAMPLE_AZURE_TENANT_ID -or !$env:ZF_SAMPLE_AZURE_SUBSCRIPTION_ID) {
    Write-Warning "ZF_SAMPLE_AZURE_TENANT_ID or ZF_SAMPLE_AZURE_SUBSCRIPTION_ID isn't set, so the deployment won't sign in to Azure."
    $SkipConnectAzure = $true
}

#
# Deployment process extensibility points - uncomment and implement as required
#

# task RunFirst {}
# task PreInit {}
# task PostInit {}
# task PreProvision {}
# task PostProvision {}
# task PreDeploy {}
# task PostDeploy {}
# task PreTest {}
# task PostTest {}
# task RunLast {}
