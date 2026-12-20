# Unit tests for the private functions. They need no Vim, readtags or git: the
# commands that would start Vim are mocked.
BeforeAll {
    # The build sets MODULE_MANIFEST_PATH; fall back to ./output for direct Invoke-Pester runs.
    $manifestPath = $env:MODULE_MANIFEST_PATH
    if (-not $manifestPath) {
        $manifestPath = (Get-ChildItem -Path "$PSScriptRoot/../output/*/*.psd1" | Select-Object -First 1).FullName
    }
    $moduleName = [System.IO.Path]::GetFileNameWithoutExtension($manifestPath)
    Import-Module -Name $manifestPath -Force
}

Describe 'New-TabItem' {
    It 'defaults ListItemText and ToolTip to CompletionText' {
        InModuleScope $moduleName {
            $result = [PSCustomObject]@{ CompletionText = '-b' } | New-TabItem -Line 'vim -'
            $result.CompletionText | Should -BeExactly '-b'
            $result.ListItemText | Should -BeExactly '-b'
            $result.ToolTip | Should -BeExactly '-b'
            $result.ResultType | Should -Be 'Text'
        }
    }

    It 'prefixes CompletionText with -VimOption' {
        InModuleScope $moduleName {
            $result = [PSCustomObject]@{ CompletionText = '10'; ToolTip = 'tip' } |
                New-TabItem -Line 'vim -V' -VimOption '-V' -ResultType 'ParameterName'
            $result.CompletionText | Should -BeExactly '-V10'
            $result.ListItemText | Should -BeExactly '-V10'
            $result.ToolTip | Should -BeExactly 'tip'
            $result.ResultType | Should -Be 'ParameterName'
        }
    }

    It 'drops an item whose ExcludeArgument matches -Line' {
        InModuleScope $moduleName {
            $items = @(
                [PSCustomObject]@{ CompletionText = '-A'; ExcludeArgument = '-H' }
                [PSCustomObject]@{ CompletionText = '-b' }
            )
            ($items | New-TabItem -Line 'vim -H -').CompletionText | Should -BeExactly '-b'
            ($items | New-TabItem -Line 'vim -').CompletionText | Should -BeExactly '-A', '-b'
        }
    }

    It 'adds a space to ListItemText of items that differ only by case' {
        InModuleScope $moduleName {
            $result = @(
                [PSCustomObject]@{ CompletionText = '-c' }
                [PSCustomObject]@{ CompletionText = '-C' }
            ) | New-TabItem -Line 'vim -'
            $result.CompletionText | Should -BeExactly '-c', '-C'
            $result.ListItemText | Should -BeExactly '-c', '-C '
        }
    }
}

Describe 'Write-DependencyWarning' {
    It 'writes nothing when every program is on PATH' {
        InModuleScope $moduleName {
            Mock Get-Command { [PSCustomObject]@{ Name = $Name } }
            Write-DependencyWarning -Verbose 3>&1 4>&1 | Should -BeNullOrEmpty
            Should -Invoke Get-Command -Times 3 -Exactly
        }
    }

    It 'warns when vim is missing' {
        InModuleScope $moduleName {
            Mock Get-Command { [PSCustomObject]@{ Name = $Name } }
            Mock Get-Command { $null } -ParameterFilter { $Name -eq 'vim' }
            Write-DependencyWarning -WarningVariable w -WarningAction SilentlyContinue
            @($w).Count | Should -Be 1
            "$w" | Should -BeLike "*'vim' was not found on PATH. Vim option*"
        }
    }

    It 'reports a missing optional program only on the verbose stream' {
        InModuleScope $moduleName {
            Mock Get-Command { [PSCustomObject]@{ Name = $Name } }
            Mock Get-Command { $null } -ParameterFilter { $Name -eq 'readtags' }
            $records = @(Write-DependencyWarning -Verbose 3>&1 4>&1)
            $records.Where({ $_ -is [System.Management.Automation.WarningRecord] }) |
                Should -BeNullOrEmpty
            $verbose = $records.Where({ $_ -is [System.Management.Automation.VerboseRecord] })
            @($verbose).Count | Should -Be 1
            "$verbose" | Should -BeLike "*'readtags' was not found on PATH. Tag completion*"
        }
    }
}

Describe 'Get-VimOption' {
    BeforeAll {
        $options = InModuleScope $moduleName { Get-VimOption }
    }

    It 'has unique CompletionText (case-sensitive)' {
        $duplicates = $options.CompletionText | Group-Object -CaseSensitive |
            Where-Object -Property Count -GT 1
        $duplicates | Should -BeNullOrEmpty
    }

    It 'gives every option a ToolTip' {
        $options | Where-Object { -not $_.ToolTip } | Should -BeNullOrEmpty
    }

    It 'gives every ExcludeArgument a valid regex' {
        foreach ($option in $options | Where-Object { $_.PSObject.Properties['ExcludeArgument'] }) {
            { [regex]::new($option.ExcludeArgument) } | Should -Not -Throw
        }
    }

    It 'includes the Windows GUI options only on Windows' {
        # The module defines $IsWindows on Windows PowerShell 5.1; read it there.
        $onWindows = InModuleScope $moduleName { [bool]$IsWindows }
        $windowsOnly = '-P', '--windowid', '-register', '-unregister'
        foreach ($name in $windowsOnly) {
            ($options.CompletionText -ccontains $name) | Should -Be $onWindows -Because $name
        }
    }
}

Describe 'Get-VimVerbose' {
    BeforeAll {
        $verbose = InModuleScope $moduleName { Get-VimVerbose }
        $vToolTip = (InModuleScope $moduleName { Get-VimOption } |
                Where-Object { $_.CompletionText -ceq '-V' }).ToolTip
    }

    It 'lists the verbose levels Vim documents' {
        $verbose.CompletionText | Should -Be 0, 1, 2, 4, 5, 8, 9, 11, 12, 13, 14, 15
    }

    It 'starts each ToolTip with the -V ToolTip' {
        foreach ($level in $verbose) {
            $level.ToolTip.StartsWith($vToolTip) | Should -BeTrue -Because "level $($level.CompletionText)"
        }
    }
}

Describe 'Get-VimChildItem' {
    BeforeAll {
        $null = New-Item -Path 'TestDrive:\dir' -ItemType Directory
        $null = New-Item -Path 'TestDrive:\dir\file.log' -ItemType File
        $root = (Get-Item -Path 'TestDrive:\dir').FullName
    }

    It 'completes matching files' {
        $result = InModuleScope $moduleName -Parameters @{ Root = $root } {
            param($Root)
            Get-VimChildItem -Path "$Root\fi*"
        }
        $result.CompletionText | Should -BeExactly (Join-Path $root 'file.log')
        $result.ResultType | Should -Be 'ProviderItem'
    }

    It '-Quote wraps the path in single quotes' {
        $result = InModuleScope $moduleName -Parameters @{ Root = $root } {
            param($Root)
            Get-VimChildItem -Path "$Root\fi*" -Quote
        }
        $result.CompletionText | Should -BeExactly "'$(Join-Path $root 'file.log')'"
    }

    It '-Quote does not quote a path that is already quoted' {
        $null = New-Item -Path 'TestDrive:\dir\with space.log' -ItemType File
        $result = InModuleScope $moduleName -Parameters @{ Root = $root } {
            param($Root)
            Get-VimChildItem -Path "$Root\with*" -Quote
        }
        # CompleteFilename quotes paths with spaces itself.
        $result.CompletionText | Should -BeExactly "'$(Join-Path $root 'with space.log')'"
    }

    It '-ToolTip replaces the ToolTip' {
        $result = InModuleScope $moduleName -Parameters @{ Root = $root } {
            param($Root)
            Get-VimChildItem -Path "$Root\fi*" -ToolTip 'my tip'
        }
        $result.ToolTip | Should -BeExactly 'my tip'
    }
}

Describe 'VimCompletion with Vim mocked' {
    Context '--servername' {
        BeforeAll {
            Mock -ModuleName $moduleName -CommandName vim -MockWith { 'BETA', 'ALPHA', 'ALPHA', 'GAMMA' }
        }

        It 'completes running server names, sorted and unique' {
            $result = InModuleScope $moduleName { TabExpansion 'vim --servername ' ' ' }
            $result.CompletionText | Should -BeExactly 'ALPHA', 'BETA', 'GAMMA'
            $result.ResultType | Should -Be 'ParameterValue', 'ParameterValue', 'ParameterValue'
        }

        It 'filters server names by the word to complete' {
            $result = InModuleScope $moduleName { TabExpansion 'vim --servername AL' ' ' }
            $result.CompletionText | Should -BeExactly 'ALPHA'
        }
    }

    Context '-r and -L' {
        BeforeAll {
            Mock -ModuleName $moduleName -CommandName Get-VimSwapFile -MockWith {
                [PSCustomObject]@{ CompletionText = 'C:\swap\a.txt.swp'; ToolTip = 'a' }
                [PSCustomObject]@{ CompletionText = 'C:\swap\b.txt.swp'; ToolTip = 'b' }
            }
        }

        It '<Option> completes swap files' -ForEach @(@{ Option = '-r' }, @{ Option = '-L' }) {
            $result = InModuleScope $moduleName -Parameters @{ Option = $Option } {
                param($Option)
                TabExpansion "vim $Option " ' '
            }
            $result.CompletionText | Should -BeExactly 'C:\swap\a.txt.swp', 'C:\swap\b.txt.swp'
            $result.ResultType | Should -Be 'ProviderItem', 'ProviderItem'
        }

        It 'filters swap files by the word to complete' {
            $result = InModuleScope $moduleName {
                TabExpansion2 -inputScript 'vim -r b.txt' -cursorColumn 12
            }
            $result.CompletionMatches.CompletionText | Should -BeExactly 'C:\swap\b.txt.swp'
        }

        It 'returns the empty result when no swap file matches' {
            $result = InModuleScope $moduleName {
                TabExpansion2 -inputScript 'vim -r nothing' -cursorColumn 14
            }
            $result.CompletionMatches.CompletionText | Should -BeExactly ' '
        }
    }
}
