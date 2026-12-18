<#
.SYNOPSIS
Builds, analyzes, tests and publishes VimTabCompletion.

.PARAMETER Task
The InvokeBuild task(s) to run: Default (Clean, Build, Analyze, Test), Clean,
Build, Analyze, Test or Publish.

.PARAMETER Bootstrap
Install the build dependencies listed in requirements.psd1 for the current user.

.PARAMETER Repository
The PSResource repository used to find the previous release and to publish to.

.PARAMETER VersionIncrement
The minimum version step when the public interface is unchanged.

.EXAMPLE
./build.ps1 -Bootstrap

.EXAMPLE
./build.ps1 -Task Publish -Repository LocalRepo1
#>
[CmdletBinding()]
param (
    [string[]]
    $Task = 'Default',

    [switch]
    $Bootstrap,

    [string]
    $Repository = 'PSGallery',

    [ValidateSet('Major', 'Minor', 'Patch')]
    [string]
    $VersionIncrement = 'Patch'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Write-Output 'Starting build of VimTabCompletion'

if ($Bootstrap) {
    if (-not (Get-Module -Name 'Microsoft.PowerShell.PSResourceGet' -ListAvailable)) {
        # Windows PowerShell 5.1 does not ship PSResourceGet; PowerShell 7.4+ does.
        Write-Output 'Installing Microsoft.PowerShell.PSResourceGet...'
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        if (-not (Get-PackageProvider -Name 'NuGet' -ListAvailable -ErrorAction 'SilentlyContinue')) {
            $null = Install-PackageProvider -Name 'NuGet' -MinimumVersion '2.8.5.201' -Force -Scope 'CurrentUser'
        }
        Install-Module -Name 'Microsoft.PowerShell.PSResourceGet' -Scope 'CurrentUser' -Force -AllowClobber -Repository 'PSGallery'
    }
    Import-Module -Name 'Microsoft.PowerShell.PSResourceGet'

    Write-Output 'Installing build dependencies from requirements.psd1...'
    Install-PSResource -RequiredResourceFile (Join-Path -Path $PSScriptRoot -ChildPath 'requirements.psd1') `
        -Scope 'CurrentUser' -TrustRepository -AcceptLicense -Quiet
}

$requirements = Import-PowerShellDataFile -Path (Join-Path -Path $PSScriptRoot -ChildPath 'requirements.psd1')
foreach ($name in $requirements.Keys) {
    if (-not (Get-Module -Name $name -ListAvailable)) {
        throw "Missing build dependency '$name'. Run ./build.ps1 -Bootstrap."
    }
}

Import-Module -Name 'InvokeBuild'
Invoke-Build -Task $Task -File (Join-Path -Path $PSScriptRoot -ChildPath 'VimTabCompletion.build.ps1') `
    -Result 'BuildResult' -Repository $Repository -VersionIncrement $VersionIncrement -Safe

if ($BuildResult.Error) {
    foreach ($t in $BuildResult.Tasks) {
        if ($t.Error) {
            Write-Output "Task '$($t.Name)' at $($t.InvocationInfo.ScriptName):$($t.InvocationInfo.ScriptLineNumber)"
            Write-Output $t.Error
        }
    }
    exit 1
}
exit 0
