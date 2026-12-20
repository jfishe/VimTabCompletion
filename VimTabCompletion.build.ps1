<#
.SYNOPSIS
InvokeBuild script. Run it through ./build.ps1, which installs the dependencies.
#>
[CmdletBinding()]
param (
    # The repository used to find the previous release and to publish to.
    [string]
    $Repository = 'PSGallery',

    # The minimum version step when the public interface is unchanged.
    [ValidateSet('Major', 'Minor', 'Patch')]
    [string]
    $VersionIncrement = 'Patch'
)

#region Helpers

function Get-PublicInterface {
    <#
    .SYNOPSIS
    Lists 'Function', 'Function:Parameter' and 'Function:Alias' entries for the
    exported functions of a module, by parsing its files instead of importing it.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory)]
        [string]
        $ManifestPath
    )

    $exported = @((Import-PowerShellDataFile -Path $ManifestPath).FunctionsToExport)
    $moduleDir = Split-Path -Path $ManifestPath -Parent
    $files = Get-ChildItem -Path $moduleDir -Include '*.ps1', '*.psm1' -File -Recurse

    foreach ($file in $files) {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null)
        $functions = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)
        foreach ($function in $functions) {
            if ($function.Name -notin $exported) {
                continue
            }
            $function.Name

            $parameters = if ($function.Body.ParamBlock) { $function.Body.ParamBlock.Parameters } else { $function.Parameters }
            foreach ($parameter in $parameters) {
                '{0}:{1}' -f $function.Name, $parameter.Name.VariablePath.UserPath
                foreach ($attribute in $parameter.Attributes) {
                    if ($attribute.TypeName.Name -ne 'Alias') {
                        continue
                    }
                    foreach ($alias in $attribute.PositionalArguments) {
                        '{0}:{1}' -f $function.Name, $alias.Value
                    }
                }
            }
        }
    }
}

function Get-PreviousRelease {
    <#
    .SYNOPSIS
    Saves the latest release of the module from the repository and returns its
    version and manifest path, or $null when there is none or the repository
    cannot be reached.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [string]
        $Name,

        [Parameter(Mandatory)]
        [string]
        $Repository,

        [Parameter(Mandatory)]
        [string]
        $Path
    )

    try {
        $found = Find-PSResource -Name $Name -Repository $Repository -ErrorAction 'Stop' |
            Sort-Object -Property 'Version' -Descending |
            Select-Object -First 1
    }
    catch {
        # Not published yet, or the repository is unreachable: build from the source version.
        Write-Information -MessageData "  $($_.Exception.Message)" -InformationAction 'Continue'
        return $null
    }
    if (-not $found) {
        return $null
    }

    $null = New-Item -Path $Path -ItemType 'Directory' -Force
    Save-PSResource -Name $Name -Version $found.Version.ToString() -Repository $Repository -Path $Path `
        -TrustRepository -SkipDependencyCheck -ErrorAction 'Stop'

    $manifest = Get-ChildItem -Path (Join-Path -Path $Path -ChildPath $Name) -Filter "$Name.psd1" -File -Recurse |
        Select-Object -First 1

    [PSCustomObject]@{
        Version      = [version]$found.Version.ToString()
        ManifestPath = $manifest.FullName
    }
}

function Step-Version {
    [CmdletBinding()]
    [OutputType([version])]
    param (
        [Parameter(Mandatory)]
        [version]
        $Version,

        [Parameter(Mandatory)]
        [ValidateSet('Major', 'Minor', 'Patch')]
        [string]
        $By
    )

    switch ($By) {
        'Major' { [version]::new($Version.Major + 1, 0, 0) }
        'Minor' { [version]::new($Version.Major, $Version.Minor + 1, 0) }
        'Patch' { [version]::new($Version.Major, $Version.Minor, [Math]::Max($Version.Build, 0) + 1) }
    }
}

function Sync-HelpPage {
    <#
    .SYNOPSIS
    Copies a generated help page over its counterpart in docs, unless the two
    differ only in line endings, trailing white space, or the ms.date that platyPS
    stamps on each run.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [string]
        $Path,

        [Parameter(Mandatory)]
        [string]
        $Destination
    )

    $target = Join-Path -Path $Destination -ChildPath (Split-Path -Path $Path -Leaf)
    if (Test-Path -Path $target) {
        $normalize = { param($file) ((Get-Content -Path $file -Raw) -replace '\r\n', "`n" -replace '(?m)^ms\.date:.*$', '').TrimEnd() }
        if ((& $normalize $Path) -ceq (& $normalize $target)) {
            return
        }
    }
    Copy-Item -Path $Path -Destination $target -Force
    Write-Output "  Updated $target"
}

#endregion

Enter-Build {
    $Script:ModuleName = (Split-Path -Path $BuildFile -Leaf) -replace '\.build\.ps1$', ''
    $Script:Source = Join-Path -Path $BuildRoot -ChildPath $Script:ModuleName
    $Script:SourceManifest = Join-Path -Path $Script:Source -ChildPath "$Script:ModuleName.psd1"
    $Script:Output = Join-Path -Path $BuildRoot -ChildPath 'output'
    $Script:Destination = Join-Path -Path $Script:Output -ChildPath $Script:ModuleName
    $Script:ModulePath = Join-Path -Path $Script:Destination -ChildPath "$Script:ModuleName.psm1"
    $Script:ManifestPath = Join-Path -Path $Script:Destination -ChildPath "$Script:ModuleName.psd1"
    $Script:Tests = Join-Path -Path $BuildRoot -ChildPath 'tests'
    $Script:AnalyzerSettings = Join-Path -Path $BuildRoot -ChildPath 'PSScriptAnalyzerSettings.psd1'
    $Script:Imports = @('private', 'public')
    $Script:Edition = '{0}{1}.{2}' -f $PSVersionTable.PSEdition, $PSVersionTable.PSVersion.Major, $PSVersionTable.PSVersion.Minor

    # Where command help comes from, chosen when the project was created:
    #   Comment            - comment-based help in each function
    #   Markdown           - ./docs is the source; BuildHelp compiles it to MAML help
    #   CommentAndMarkdown - comment-based help; UpdateHelp generates ./docs from it
    $Script:HelpSource = 'Comment'
    $Script:Docs = Join-Path -Path $BuildRoot -ChildPath 'docs'

    # Tests find the built module through this variable.
    $env:MODULE_MANIFEST_PATH = $Script:ManifestPath
}

# Synopsis: Run the full local pipeline.
Task Default AssertBuildEdition, Clean, Build, Analyze, Test

# Synopsis: Build the module into ./output.
Task Build AssertBuildEdition, CopyOutput, BuildPSM1, BuildPSD1, BuildHelp

# Synopsis: Stop early when Build runs under Windows PowerShell.
Task AssertBuildEdition {
    # Update-PSModuleManifest (PSResourceGet 1.3.1) fails on Windows PowerShell 5.1 with
    # "Value cannot be null. Parameter name: source". Build under PowerShell 7; the built
    # module still supports 5.1, and Test and Analyze still run there. Remove this task
    # once a PSResourceGet release fixes Update-PSModuleManifest on Windows PowerShell.
    assert ($PSVersionTable.PSEdition -eq 'Core') (
        'Build requires PowerShell 7 (pwsh). Windows PowerShell 5.1 can run: ' +
        './build.ps1 -Task Test (after building with pwsh).')
}

# Synopsis: Remove build output.
Task Clean {
    if (Test-Path -Path $Script:Output) {
        Remove-Item -Path $Script:Output -Recurse -Force
    }
}

# Synopsis: Copy every source file except the code folders, which are compiled.
Task CopyOutput {
    $null = New-Item -Path $Script:Destination -ItemType 'Directory' -Force

    Get-ChildItem -Path $Script:Source -File |
        Where-Object -Property 'Name' -NotIn "$Script:ModuleName.psm1", "$Script:ModuleName.psd1" |
        Copy-Item -Destination $Script:Destination -Force

    Get-ChildItem -Path $Script:Source -Directory |
        Where-Object -Property 'Name' -NotIn $Script:Imports |
        Copy-Item -Destination $Script:Destination -Recurse -Force
}

# Synopsis: Compile private and public functions into one .psm1.
Task BuildPSM1 {
    $builder = [System.Text.StringBuilder]::new()
    foreach ($folder in $Script:Imports) {
        $folderPath = Join-Path -Path $Script:Source -ChildPath $folder
        if (-not (Test-Path -Path $folderPath)) {
            continue
        }
        foreach ($file in Get-ChildItem -Path $folderPath -Filter '*.ps1' -File -Recurse | Sort-Object -Property 'FullName') {
            Write-Output "  Adding $folder/$($file.Name)"
            $null = $builder.AppendLine("#region $folder/$($file.Name)")
            # A blank line keeps #region out of comment-based help placed before a function.
            $null = $builder.AppendLine()
            $null = $builder.AppendLine((Get-Content -Path $file.FullName -Raw).TrimEnd())
            $null = $builder.AppendLine("#endregion")
            $null = $builder.AppendLine()
        }
    }

    # Runs at import, as in the development loader, VimTabCompletion.psm1.
    $null = $builder.AppendLine('#region Initialization')
    $null = $builder.AppendLine()
    $null = $builder.AppendLine('Write-DependencyWarning')
    $null = $builder.AppendLine('#endregion')

    Write-Output "  Creating module [$Script:ModulePath]"
    Set-Content -Path $Script:ModulePath -Value $builder.ToString() -Encoding 'UTF8'
}

# Synopsis: Write the manifest: exported functions and the next version.
Task BuildPSD1 {
    Copy-Item -Path $Script:SourceManifest -Destination $Script:ManifestPath -Force

    $publicPath = Join-Path -Path $Script:Source -ChildPath 'public'
    $publicFunctions = @(
        foreach ($file in Get-ChildItem -Path $publicPath -Filter '*.ps1' -File -Recurse) {
            $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null)
            $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false).Name
        }
    ) | Sort-Object -Unique
    Write-Output "  Exporting: $($publicFunctions -join ', ')"
    # Update-PSModuleManifest rewrites the whole file: an export list it is not given
    # explicitly is dropped when empty, and a later rewrite then defaults it to '*'.
    # Pass every list on every call. (An empty string writes @().)
    $manifestExports = @{
        Path              = $Script:ManifestPath
        FunctionsToExport = $(if ($publicFunctions) { $publicFunctions } else { '' })
        CmdletsToExport   = ''
        VariablesToExport = ''
        AliasesToExport   = ''
    }
    # Export first, so the new interface can be read from the built files.
    Update-PSModuleManifest @manifestExports

    $version = [version](Import-PowerShellDataFile -Path $Script:SourceManifest).ModuleVersion
    $increment = $VersionIncrement
    $releasePath = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath "$Script:ModuleName-release-$([guid]::NewGuid())"
    try {
        $release = Get-PreviousRelease -Name $Script:ModuleName -Repository $Repository -Path $releasePath
        if ($release) {
            $newInterface = @(Get-PublicInterface -ManifestPath $Script:ManifestPath)
            $oldInterface = @(Get-PublicInterface -ManifestPath $release.ManifestPath)

            $added = @($newInterface | Where-Object { $_ -notin $oldInterface })
            $removed = @($oldInterface | Where-Object { $_ -notin $newInterface })
            if ($added) {
                Write-Output "  New features: $($added -join ', ')"
                $increment = 'Minor'
            }
            if ($removed) {
                Write-Output "  Breaking changes: $($removed -join ', ')"
                $increment = 'Major'
            }

            # Before 1.0.0, breaking changes step Minor and everything else steps Patch.
            if ($release.Version -lt [version]'1.0.0') {
                $increment = if ($increment -eq 'Major') { 'Minor' } else { 'Patch' }
            }

            if ($version -gt $release.Version) {
                Write-Output "  Using version [$version] from the source manifest"
            }
            else {
                $version = Step-Version -Version $release.Version -By $increment
                Write-Output "  Stepping from released version [$($release.Version)] to [$version] by [$increment]"
            }
        }
        else {
            Write-Output "  No previous release; using version [$version] from the source manifest"
        }
    }
    finally {
        if (Test-Path -Path $releasePath) {
            Remove-Item -Path $releasePath -Recurse -Force
        }
    }

    Update-PSModuleManifest @manifestExports -ModuleVersion $version
}

# Synopsis: Compile the Markdown help in ./docs into MAML help in the build (HelpSource Markdown).
Task BuildHelp -If { $Script:HelpSource -eq 'Markdown' } {
    Import-Module -Name 'Microsoft.PowerShell.PlatyPS'
    $pages = @(Get-ChildItem -Path $Script:Docs -Filter '*.md' -File -ErrorAction 'Ignore' |
            Measure-PlatyPSMarkdown | Where-Object { $_.FileType -match 'CommandHelp' })
    assert ($pages) "No command help found in [$Script:Docs]. Run: ./build.ps1 -Task UpdateHelp"

    $staging = Join-Path -Path $Script:Output -ChildPath 'maml'
    $locale = Join-Path -Path $Script:Destination -ChildPath 'en-US'
    try {
        $help = Import-MarkdownCommandHelp -Path $pages.FilePath
        $null = Export-MamlCommandHelp -CommandHelp $help -OutputFolder $staging -Force
        # Export-MamlCommandHelp writes into a folder named after the module.
        $null = New-Item -Path $locale -ItemType 'Directory' -Force
        foreach ($file in Get-ChildItem -Path $staging -Filter '*.xml' -File -Recurse) {
            Write-Output "  Creating help [$(Join-Path -Path $locale -ChildPath $file.Name)]"
            Copy-Item -Path $file.FullName -Destination $locale -Force
        }
    }
    finally {
        if (Test-Path -Path $staging) {
            Remove-Item -Path $staging -Recurse -Force
        }
    }
}

# Synopsis: Update the Markdown help in ./docs from a fresh build; commit the result.
Task UpdateHelp -If { $Script:HelpSource -ne 'Comment' } -Jobs Build, {
    # New- and Update-MarkdownCommandHelp (PlatyPS 1.0.4) fail under strict mode,
    # which build.ps1 sets. This affects this task's scope only.
    Set-StrictMode -Off
    Import-Module -Name 'Microsoft.PowerShell.PlatyPS'
    $module = Import-Module -Name $Script:ManifestPath -Force -PassThru
    $staging = Join-Path -Path $Script:Output -ChildPath 'docs'
    try {
        $null = New-Item -Path $Script:Docs -ItemType 'Directory' -Force
        $null = New-Item -Path $staging -ItemType 'Directory' -Force
        $pages = @(Get-ChildItem -Path $Script:Docs -Filter '*.md' -File |
                Measure-PlatyPSMarkdown | Where-Object { $_.FileType -match 'CommandHelp' })
        $commands = @(Get-Command -Module $module.Name -CommandType 'Function', 'Cmdlet')

        if ($Script:HelpSource -eq 'Markdown') {
            # The Markdown is the source: keep its text, add new parameters and commands.
            foreach ($page in $pages) {
                if ([System.IO.Path]::GetFileNameWithoutExtension($page.FilePath) -in $commands.Name) {
                    Copy-Item -Path $page.FilePath -Destination $staging
                }
                else {
                    Write-Warning "$($page.FilePath) documents a command the module no longer exports. Delete it."
                }
            }
            $staged = @(Get-ChildItem -Path $staging -Filter '*.md' -File)
            if ($staged) {
                $null = Update-MarkdownCommandHelp -Path $staged.FullName -NoBackup
            }
            $missing = @($commands | Where-Object -Property 'Name' -NotIn $staged.BaseName)
        }
        else {
            # The comments are the source: regenerate every page, and remove pages of
            # commands that are no longer exported.
            $missing = $commands
            foreach ($page in $pages) {
                if ([System.IO.Path]::GetFileNameWithoutExtension($page.FilePath) -notin $commands.Name) {
                    Remove-Item -Path $page.FilePath
                    Write-Output "  Removed $($page.FilePath)"
                }
            }
        }

        if ($missing) {
            $null = New-MarkdownCommandHelp -CommandInfo $missing -OutputFolder $staging -Force
        }
        # New-MarkdownCommandHelp writes into a folder named after the module.
        foreach ($file in Get-ChildItem -Path $staging -Filter '*.md' -File -Recurse) {
            Sync-HelpPage -Path $file.FullName -Destination $Script:Docs
        }
        if ($missing -and $Script:HelpSource -eq 'Markdown') {
            Write-Output "  New pages to fill in: $($missing.Name -join ', ')"
        }
    }
    finally {
        Remove-Module -Name $module.Name -Force -ErrorAction 'Ignore'
        if (Test-Path -Path $staging) {
            Remove-Item -Path $staging -Recurse -Force
        }
    }
}

# Synopsis: Run PSScriptAnalyzer on the module source.
Task Analyze {
    $results = Invoke-ScriptAnalyzer -Path $Script:Source -Recurse -Settings $Script:AnalyzerSettings
    if ($results) {
        $results | Format-Table -AutoSize -Property 'Severity', 'RuleName', 'ScriptName', 'Line', 'Message' | Out-String -Width 200
    }
    assert (-not $results) "PSScriptAnalyzer reported $(@($results).Count) issue(s)."
}

# Synopsis: Run the Pester tests against the built module.
Task Test {
    assert (Test-Path -Path $Script:ManifestPath) "No build found at [$Script:Destination]. Build with PowerShell 7 first: ./build.ps1 -Task Build"
    Import-Module -Name 'Pester' -MinimumVersion '5.7.1'

    $config = New-PesterConfiguration
    $config.Run.Path = $Script:Tests
    $config.Run.PassThru = $true
    $config.Output.Verbosity = 'Detailed'
    $config.TestResult.Enabled = $true
    $config.TestResult.OutputFormat = 'NUnitXml'
    $config.TestResult.OutputPath = Join-Path -Path $Script:Output -ChildPath "TestResults_$Script:Edition.xml"
    $config.CodeCoverage.Enabled = $true
    $config.CodeCoverage.Path = $Script:ModulePath
    $config.CodeCoverage.OutputPath = Join-Path -Path $Script:Output -ChildPath "Coverage_$Script:Edition.xml"
    # Pester reports the target but does not fail below it; the assert below does.
    # Each edition misses the other's version-specific lines, so the floor is per run.
    $config.CodeCoverage.CoveragePercentTarget = 90

    # The Invoke-Vim tests start Vim, which must not stop to ask for confirmation.
    $confirmPreference = $Global:ConfirmPreference
    $Global:ConfirmPreference = 'None'
    # No test needs node. Locally, vimrc plugins such as coc.nvim start node, which
    # outlives Vim; an invalid option makes node exit at once. CI has no vimrc.
    $nodeOptions = $env:NODE_OPTIONS
    if (-not $env:CI) {
        $env:NODE_OPTIONS = '--invalid-option'
    }
    try {
        $result = Invoke-Pester -Configuration $config
    }
    finally {
        $Global:ConfirmPreference = $confirmPreference
        $env:NODE_OPTIONS = $nodeOptions
    }
    assert ($result.FailedCount -eq 0) "$($result.FailedCount) test(s) failed."
    $coverage = $result.CodeCoverage
    assert ($coverage.CoveragePercent -ge $coverage.CoveragePercentTarget) (
        'Code coverage {0:N2}% is below the {1}% target.' -f $coverage.CoveragePercent, $coverage.CoveragePercentTarget)
}

# Synopsis: Build, test and publish to -Repository.
Task Publish Default, PublishModule

# Synopsis: Publish the existing build in ./output to -Repository. The API key comes from $env:PSGALLERY_API_KEY.
Task PublishModule {
    assert (Test-Path -Path $Script:ManifestPath) "No build found at [$Script:Destination]. Run the Build task first."
    $publishParams = @{
        Path       = $Script:Destination
        Repository = $Repository
    }
    if ($env:PSGALLERY_API_KEY) {
        $publishParams.ApiKey = $env:PSGALLERY_API_KEY
    }
    Publish-PSResource @publishParams
}
