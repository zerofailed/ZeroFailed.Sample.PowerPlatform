<#
The build process for the sample solution, using the 'ZeroFailed.Build.PowerPlatform' extension.

By default, the extension is installed from the 'main' branch of its GitHub repository. To use a
local clone instead, for example while changing the extension, set ZF_SAMPLE_LOCAL_EXTENSIONS_PATH
to the folder that holds the clone (such as '/workspaces' in the dev container).
#>

$extensionName = "ZeroFailed.Build.PowerPlatform"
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
. ZeroFailed.tasks -ZfPath $here/.zf/build

#
# Build process configuration
#

# The solutions to build. 'SourcePath' is the folder that 'pac solution init' created.
$PowerPlatformSolutions = @(
    @{
        Name = "ZfSampleProducts"
        SourcePath = "solutions/ZfSampleProducts"
    }
)

# The Power Platform CLI version to install when 'pac' is missing, as it is on a new CI runner. Pinning it
# means a new 'pac' release can't change the build. Version 2.16.1 needs .NET 10.
$PacCliVersion = "2.16.1"

# Customise the build process
task . FullBuild

#
# Build process extensibility points - uncomment and implement as required
#

# task RunFirst {}
# task PreInit {}
# task PostInit {}
# task PreVersion {}
# task PostVersion {}
# task PreBuild {}
# task PostBuild {}
# task PreTest {}
# task PostTest {}
# task PreAnalysis {}
# task PostAnalysis {}
# task PrePackage {}
# task PostPackage {}
# task RunLast {}
