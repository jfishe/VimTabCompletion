BeforeDiscovery {
    # The build sets MODULE_MANIFEST_PATH; fall back to ./output for direct Invoke-Pester runs.
    $manifestPath = $env:MODULE_MANIFEST_PATH
    if (-not $manifestPath) {
        $manifestPath = (Get-ChildItem -Path "$PSScriptRoot/../output/*/*.psd1" | Select-Object -First 1).FullName
    }
    $moduleDir = Split-Path -Path $manifestPath -Parent
    $files = Get-ChildItem -Path $moduleDir -Include '*.ps1', '*.psm1', '*.psd1' -File -Recurse |
        ForEach-Object { @{ File = $_ } }
}

BeforeAll {
    $manifestPath = $env:MODULE_MANIFEST_PATH
    if (-not $manifestPath) {
        $manifestPath = (Get-ChildItem -Path "$PSScriptRoot/../output/*/*.psd1" | Select-Object -First 1).FullName
    }
    $moduleName = [System.IO.Path]::GetFileNameWithoutExtension($manifestPath)
    $sourcePublic = Join-Path -Path (Join-Path -Path "$PSScriptRoot/.." -ChildPath $moduleName) -ChildPath 'public'
}

Describe 'Module manifest' {
    BeforeAll {
        $manifest = Test-ModuleManifest -Path $manifestPath -ErrorAction 'Stop'
        $data = Import-PowerShellDataFile -Path $manifestPath
    }

    It 'is valid' {
        $manifest | Should -Not -BeNullOrEmpty
    }

    It 'has a description and author' {
        $manifest.Description | Should -Not -BeNullOrEmpty
        $manifest.Author | Should -Not -BeNullOrEmpty
    }

    It 'supports Windows PowerShell and PowerShell 7' {
        $data.CompatiblePSEditions | Should -Contain 'Desktop'
        $data.CompatiblePSEditions | Should -Contain 'Core'
    }

    It 'exports exactly the functions in the public folder' {
        $expected = @(Get-ChildItem -Path $sourcePublic -Filter '*.ps1' -File -Recurse).BaseName | Sort-Object
        @($data.FunctionsToExport | Sort-Object) | Should -Be $expected
    }

    It 'does not export with wildcards' {
        foreach ($key in 'FunctionsToExport', 'CmdletsToExport', 'VariablesToExport', 'AliasesToExport') {
            $data[$key] | Should -Not -Contain '*'
        }
    }
}

Describe 'Built files' {
    It '<File.Name> parses without errors' -ForEach $files {
        $errors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$errors)
        $errors | Should -BeNullOrEmpty
    }
}

Describe 'Module import' {
    It 'imports cleanly' {
        { Import-Module -Name $manifestPath -Force -ErrorAction 'Stop' } | Should -Not -Throw
    }

    It 'exports only the manifest functions' {
        $module = Import-Module -Name $manifestPath -Force -PassThru
        @($module.ExportedFunctions.Keys | Sort-Object) |
            Should -Be @((Import-PowerShellDataFile -Path $manifestPath).FunctionsToExport | Sort-Object)
    }

    AfterAll {
        Remove-Module -Name $moduleName -Force -ErrorAction 'Ignore'
    }
}
