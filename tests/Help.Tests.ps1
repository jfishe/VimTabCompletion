BeforeDiscovery {
    # The build sets MODULE_MANIFEST_PATH; fall back to ./output for direct Invoke-Pester runs.
    $manifestPath = $env:MODULE_MANIFEST_PATH
    if (-not $manifestPath) {
        $manifestPath = (Get-ChildItem -Path "$PSScriptRoot/../output/*/*.psd1" | Select-Object -First 1).FullName
    }
    $module = Import-Module -Name $manifestPath -Force -PassThru
    $common = [System.Management.Automation.Cmdlet]::CommonParameters +
        [System.Management.Automation.Cmdlet]::OptionalCommonParameters

    $commands = foreach ($command in Get-Command -Module $module.Name -CommandType 'Function', 'Cmdlet') {
        @{
            Name       = $command.Name
            Parameters = @($command.Parameters.Keys | Where-Object { $_ -notin $common })
        }
    }
}

BeforeAll {
    $manifestPath = $env:MODULE_MANIFEST_PATH
    if (-not $manifestPath) {
        $manifestPath = (Get-ChildItem -Path "$PSScriptRoot/../output/*/*.psd1" | Select-Object -First 1).FullName
    }
    Import-Module -Name $manifestPath -Force
}

Describe 'Help for <Name>' -ForEach $commands {
    BeforeAll {
        $help = Get-Help -Name $Name -Full
        # platyPS writes '{{ Fill ... }}' into new Markdown help pages.
        $placeholder = '\{\{.*\}\}'
    }

    It 'has a synopsis' {
        $help.Synopsis | Should -Not -BeNullOrEmpty
        $help.Synopsis | Should -Not -Match $placeholder
    }

    It 'has a description' {
        $description = ($help.Description | Out-String).Trim()
        $description | Should -Not -BeNullOrEmpty
        $description | Should -Not -Match $placeholder
    }

    It 'has at least one example' {
        @($help.Examples.Example).Count | Should -BeGreaterThan 0
    }

    It 'documents parameter <_>' -ForEach $Parameters {
        $parameterHelp = $help.Parameters.Parameter | Where-Object -Property 'Name' -EQ $_
        $description = ($parameterHelp.Description | Out-String).Trim()
        $description | Should -Not -BeNullOrEmpty
        $description | Should -Not -Match $placeholder
    }
}
