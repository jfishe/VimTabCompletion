# Completion cases run through both entry points: the legacy TabExpansion
# function and TabExpansion2 (Register-ArgumentCompleter). Add a case once here
# and both are tested.
BeforeDiscovery {
    $cases = @(
        @{ Line = 'vim +'; Exactly = @('+', '+ ') }
        @{ Line = 'vim -e -'; Contain = @('-e'); NotContain = @('-v', '-E', '-d', '-y') }
        @{ Line = 'vim -E -'; Contain = @('-E'); NotContain = @('-v', '-e', '-d', '-y') }
        @{ Line = 'vim -d -'; Contain = @('-d'); NotContain = @('-v', '-e', '-E', '-y') }
        @{ Line = 'vim -A -'; Contain = @('-A'); NotContain = @('-H') }
        @{ Line = 'vim -H -'; Contain = @('-H'); NotContain = @('-A') }
        @{ Line = 'gvim --ver'; Exactly = @('--version') }
        @{ Line = 'evim --ver'; Exactly = @('--version') }
        @{ Line = 'vimdiff --ver'; Exactly = @('--version') }
        @{ Line = 'gvimdiff --ver'; Exactly = @('--version') }
        @{ Line = 'Get-Content x.txt | vim --ver'; Exactly = @('--version') }
        @{ Line = 'Set-Location ..; vim --ver'; Exactly = @('--version') }
        @{ Line = 'vim --clean -V1'; Contain = @('-V1', '-V11', '-V15'); NotContain = @('-V2') }
    )
    # The build runs under Set-StrictMode, so give every case every key.
    foreach ($case in $cases) {
        foreach ($key in 'Exactly', 'Contain', 'NotContain') {
            if (-not $case.ContainsKey($key)) {
                $case[$key] = @()
            }
        }
    }
    $entryPoints = @('TabExpansion', 'TabExpansion2')
}

BeforeAll {
    . $PSScriptRoot/Shared.ps1

    function Get-Completion {
        param($EntryPoint, $Line, $Cursor = $Line.Length)
        if ($EntryPoint -eq 'TabExpansion') {
            & $module TabExpansion $Line ' '
        }
        else {
            (& $module TabExpansion2 -inputScript $Line -cursorColumn $Cursor).CompletionMatches
        }
    }
}

Describe '<_> completion' -ForEach $entryPoints {
    BeforeAll {
        $EntryPoint = $_
    }

    It '<Line>' -ForEach $cases {
        $result = @(Get-Completion -EntryPoint $EntryPoint -Line $Line).CompletionText
        if ($Exactly) {
            $result | Should -BeExactly $Exactly
        }
        foreach ($text in $Contain) {
            $result -ccontains $text | Should -BeTrue -Because "'$Line' should offer $text"
        }
        foreach ($text in $NotContain) {
            $result -ccontains $text | Should -BeFalse -Because "'$Line' should not offer $text"
        }
    }
}

Describe 'TabExpansion only' {
    BeforeAll {
        $root = (Get-Item -Path 'TestDrive:\').FullName
        $null = New-Item -Path (Join-Path $root 'file.log') -ItemType File
    }

    It 'completes nothing for a word that is not an option' {
        Push-Location -Path $root
        try {
            & $module TabExpansion 'vim fil' ' ' | Should -BeNullOrEmpty
        }
        finally {
            Pop-Location
        }
    }

    It "-V10'<path> does not add a second -V10 or quote (issue #3)" {
        $result = & $module TabExpansion "vim -V10'$root\fi" ' '
        $result.CompletionText | Should -BeExactly "-V10'$(Join-Path $root 'file.log')'"
    }

    Context 'fallback to the previous TabExpansion' {
        BeforeAll {
            function global:VimTabExpansionBackup {
                param($Line, $LastWord)
                "backup: $Line|$LastWord"
            }
        }
        AfterAll {
            Remove-Item -Path Function:\VimTabExpansionBackup -Force -ErrorAction Ignore
        }

        It 'passes a line that is not vim to VimTabExpansionBackup' {
            & $module TabExpansion 'git sta' 'sta' | Should -BeExactly 'backup: git sta|sta'
        }
    }

    Context 'a TabExpansion defined before import' {
        BeforeAll {
            Remove-Module -Name $Script:ModuleName -Force
            function global:TabExpansion {
                param($Line, $LastWord)
                "previous: $Line|$LastWord"
            }
            $reimported = Import-Module -Name $Script:moduleManifestPath -Force -PassThru
        }
        AfterAll {
            Remove-Module -Name $Script:ModuleName -Force
            Remove-Item -Path Function:\TabExpansion -Force -ErrorAction Ignore
            Remove-Item -Path Function:\VimTabExpansionBackup -Force -ErrorAction Ignore
            $module = Import-Module -Name $Script:moduleManifestPath -Force -PassThru
        }

        It 'is kept and called for lines that are not vim' {
            & $reimported TabExpansion 'git sta' 'sta' | Should -BeExactly 'previous: git sta|sta'
        }

        It 'does not replace vim completion' {
            (& $reimported TabExpansion 'vim --ver' ' ').CompletionText | Should -BeExactly '--version'
        }
    }
}

Describe 'TabExpansion2 cursor position' {
    It 'completes -u values with the cursor at the end of a word before another word' {
        $result = (& $module TabExpansion2 -inputScript 'vim -u NO --clean' -cursorColumn 9).CompletionMatches
        $result | Where-Object -Property ResultType -EQ 'ParameterValue' |
            Select-Object -ExpandProperty CompletionText |
            Should -BeExactly 'NONE', 'NORC'
    }

    It 'completes -u values with the cursor in trailing whitespace' {
        $result = (& $module TabExpansion2 -inputScript 'vim -u  ' -cursorColumn 8).CompletionMatches
        $result | Where-Object -Property ResultType -EQ 'ParameterValue' |
            Select-Object -ExpandProperty CompletionText |
            Should -BeExactly 'DEFAULTS', 'NONE', 'NORC'
    }

    It 'completes -u values with the cursor in whitespace before the next word' {
        $result = (& $module TabExpansion2 -inputScript 'vim -u   --clean' -cursorColumn 8).CompletionMatches
        $result | Where-Object -Property ResultType -EQ 'ParameterValue' |
            Select-Object -ExpandProperty CompletionText |
            Should -BeExactly 'DEFAULTS', 'NONE', 'NORC'
    }
}
