Describe "Vim TabExpansion Tests $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)" {
    BeforeAll {
        . $PSScriptRoot/Shared.ps1
    }

    Context "Vim OPTIONS TabExpansion Tests" {
        BeforeAll {
            $Options = (& $module { Get-VimOption }).CompletionText
        }
        It "Tab completes all long options" {
            $BeExactly = $Options | Where-Object { $_ -clike '--*' } |
            Sort-Object -Unique -CaseSensitive
            $result = & $module TabExpansion 'vim --' ' '
            $result.CompletionText | Should -BeExactly $BeExactly
            # Spot checks, so an option dropped from Get-VimOption fails here.
            $result.CompletionText | Should -Contain '--clientserver'
            $result.CompletionText | Should -Contain '--log'
            $result.CompletionText | Should -Contain '--stdio-channel'
            $result.CompletionText | Should -Contain '--servername'
        }
        It "Tab completes all short options" {
            # TODO Decide whether to include long options with short.
            $BeExactly = $Options | Where-Object { $_ -clike '-*' } |
            Sort-Object -Unique -CaseSensitive
            $result = & $module TabExpansion 'vim -' ' '
            $result.CompletionText | Should -BeExactly $BeExactly
            foreach ($Option in '-', '-g', '-f', '-U', '-V', '-x', '-y') {
                $result.CompletionText -ccontains $Option | Should -BeTrue -Because $Option
            }
        }
    }
    Context "Vim --servername TabExpansion Tests" {
        BeforeAll {
            # Start Vim server
            $ArgumentList = @('--clean', '--servername', 'VIMTABEXP')
            [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssigments', '')]
            $VimProcess = Start-Process -FilePath $StartVim `
                -ArgumentList $ArgumentList  -PassThru -WindowStyle Minimized `
                -Verbose
            while (-not ((& $StartVim --serverlist) -contains 'VIMTABEXP')) {
                Start-Sleep -Milliseconds 500 -Verbose
            }
        }

        It "Tab --servername VIMTAB completes VIMTABEXP" {
            $result = & $module TabExpansion 'vim --servername VIMTAB' ' '
            $result.CompletionText |
            Should -BeExactly 'VIMTABEXP'
        }
        It "Tab does not complete --servername" {
            $result = & $module TabExpansion 'vim --servername' ' '
            $result |
            Should -BeNullOrEmpty
        }

        AfterAll {
            # Shutdown Vim server
            $ArgumentList = @( $ArgumentList[1], $ArgumentList[2],
                '--remote-send', '''<C-\><C-N>:qa!<CR>'''
            )
            Start-Process -FilePath $StartVim `
                -ArgumentList $ArgumentList  `
                -WindowStyle Minimized -Verbose
            while (-not ($VimProcess.HasExited)) {
                Start-Sleep -Milliseconds 500 -Verbose
            }
        }
    }
    Context "Vim -rL without swapfile TabExpansion2 Tests" {
        It "-r Tab completes nothing" {
            & $module TabExpansion 'vim -r ' ' ' |
            Select-Object -ExpandProperty CompletionText |
            Should -BeExactly ' '
        }
        It "-L Tab completes nothing" {
            & $module TabExpansion 'vim -L ' ' ' |
            Select-Object -ExpandProperty CompletionText |
            Should -BeExactly ' '
        }
    }
    Context "Vim -rL TabExpansion Tests" {
        BeforeAll {
            $TestFile = "$(Get-Random).txt"
            $TestPath = "TestDrive:\$TestFile"
            # Start Vim server
            $ArgumentList = @('--clean', '--servername', 'VIMTABEXP',
                "$TestPath"
            )
            [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssigments', '')]
            $VimProcess = Start-Process -FilePath $StartVim `
                -ArgumentList $ArgumentList  -PassThru -WindowStyle Minimized `
                -Verbose
            while (-not ((& $StartVim --serverlist) -contains 'VIMTABEXP')) {
                Start-Sleep -Milliseconds 500 -Verbose
            }
        }

        It "-r Tab completes the test file swap file" {
            $result = & $module TabExpansion 'vim -r ' ' ' |
            Select-Object -ExpandProperty CompletionText |
            ForEach-Object -Process {
                $_ -match "$TestFile.swp"
            }
            $result -contains $true |
            Should -BeTrue
        }
        It "-L Tab completes the test file swap file" {
            $result = & $module TabExpansion 'vim -L ' ' ' |
            Select-Object -ExpandProperty CompletionText |
            ForEach-Object -Process {
                $_ -match "$TestFile.swp"
            }
            $result -contains $true |
            Should -BeTrue
        }

        AfterAll {
            # Shutdown Vim server
            $ArgumentList = @( $ArgumentList[1], $ArgumentList[2],
                '--remote-send', '''<C-\><C-N>:qa!<CR>'''
            )
            Start-Process -FilePath $StartVim `
                -ArgumentList $ArgumentList  `
                -WindowStyle Minimized -Verbose
            while (-not ($VimProcess.HasExited)) {
                Start-Sleep -Milliseconds 500 -Verbose
            }
        }
    }

    Context "Vim -t without tags TabExpansion Tests" {
        BeforeAll {
            $TestPath = "TestDrive:\"
            Push-Location $TestPath
        }
        It "Vim -t completes nothing" {
            & $module TabExpansion 'vim -t ' ' ' |
            Select-Object -ExpandProperty CompletionText |
            Should -BeExactly ' '
        }
        It "Vim -t Argument only completes nothing" {
            & $module TabExpansion 'vim -t Argument' ' ' |
            Select-Object -ExpandProperty CompletionText |
            Should -BeExactly ' '
        }
        AfterAll {
            Pop-Location
        }
    }
    Context "Vim -t tag TabExpansion Tests" {
        BeforeAll {
            $TestPath = "TestDrive:\tags"
            Copy-Item $PSScriptRoot\VimTags $TestPath
            Push-Location ((Get-Item $TestPath).DirectoryName)
        }
        It "Vim -t completes tags" {
            $result = & $module TabExpansion 'vim -t ' ' '
            $CompletionText = @(
                'ArgumentList' ,
                'Building' ,
                'ConfirmPreference' ,
                'DeployParams' ,
                'Destination' ,
                "'Vim Tab Completion'"
            )
            $result.CompletionText |
            Should -BeExactly $CompletionText
        }
        It "Vim -t Argument only completes ArgumentList" {
            $result = & $module TabExpansion 'vim -t Argument' ' '
            $CompletionText = 'ArgumentList'
            $result.CompletionText |
            Should -BeExactly $CompletionText
        }
        It "Vim -t Vim completes a tag with spaces, quoted" {
            $result = & $module TabExpansion 'vim -t Vim' ' '
            $result.CompletionText |
            Should -BeExactly "'Vim Tab Completion'"
            $result.ListItemText |
            Should -BeExactly 'Vim Tab Completion'
        }
        AfterAll {
            Pop-Location
        }
    }
    Context "Vim -t tag in git root TabExpansion Tests" {
        BeforeAll {
            # A real path: git cannot start in a TestDrive: PSDrive path.
            $Repo = Join-Path (Get-Item 'TestDrive:\').FullName 'repo'
            $null = New-Item -Path "$Repo\sub\deep" -ItemType Directory
            git -C $Repo init --quiet
            Copy-Item $PSScriptRoot\VimTags "$Repo\tags"
            Push-Location "$Repo\sub\deep"
        }
        It "Vim -t in a subfolder completes tags from the repository root" {
            $result = & $module TabExpansion 'vim -t ' ' '
            $result.CompletionText |
            Should -BeExactly 'ArgumentList', 'Building', 'ConfirmPreference', 'DeployParams', 'Destination', "'Vim Tab Completion'"
        }
        It "Vim -t in a folder outside any repository completes nothing" {
            $NoRepo = Join-Path (Get-Item 'TestDrive:\').FullName 'norepo'
            $null = New-Item -Path $NoRepo -ItemType Directory -Force
            Push-Location $NoRepo
            try {
                & $module TabExpansion 'vim -t ' ' ' |
                Select-Object -ExpandProperty CompletionText |
                Should -BeExactly ' '
            }
            finally {
                Pop-Location
            }
        }
        It "Vim -t Dep in a subfolder completes DeployParams" {
            $result = & $module TabExpansion 'vim -t Dep' ' '
            $result.CompletionText | Should -BeExactly 'DeployParams'
        }
        AfterAll {
            Pop-Location
        }
    }
    Context "Vim -uU TabExpansion Tests" {
        It "Vim -u completes NONE NORC DEFAULTS ProviderItem ProviderContainer" {
            $result = & $module TabExpansion 'vim -u ' ' '
            $result.CompletionText -ccontains 'NONE' |
            Should -BeTrue
            $result.CompletionText -ccontains 'NORC' |
            Should -BeTrue
            $result.CompletionText -ccontains 'DEFAULTS' |
            Should -BeTrue
            $result.ResultType -contains 'ProviderItem' |
            Should -BeTrue
            $result.ResultType -contains 'ProviderContainer' |
            Should -BeTrue
        }
        It "Vim -U completes NONE NORC ProviderItem ProviderContainer" {
            $result = & $module TabExpansion 'vim -U ' ' '
            $result.CompletionText -ccontains 'NONE' |
            Should -BeTrue
            $result.CompletionText -ccontains 'NORC' |
            Should -BeTrue
            $result.CompletionText -ccontains 'DEFAULTS' |
            Should -BeFalse
            $result.ResultType -contains 'ProviderItem' |
            Should -BeTrue
            $result.ResultType -contains 'ProviderContainer' |
            Should -BeTrue
        }
    }
    Context "Vim -oOp TabExpansion Tests" {
        It "Vim -o[N] completes N=1..4" {
            $result = & $module TabExpansion 'vim -o' ' '
            $BeExactly = (1..4).ForEach( { "-o$_" }) + '-o'
            $result.CompletionText | Should -BeExactly $BeExactly
        }
        It "Vim -O[N] completes N=1..4" {
            $result = & $module TabExpansion 'vim -O' ' '
            $BeExactly = (1..4).ForEach( { "-O$_" }) + '-O'
            $result.CompletionText | Should -BeExactly $BeExactly
        }
        It "Vim -p[N] completes N=1..4" {
            $result = & $module TabExpansion 'vim -p' ' '
            $BeExactly = (1..4).ForEach( { "-p$_" }) + '-p'
            $result.CompletionText | Should -BeExactly $BeExactly
        }
    }
    Context "Vim -V TabExpansion Tests" {
        It "Vim -V[N] completes N=0 1 2 4 5 8 9 11 12 13 14 15" {
            $result = & $module TabExpansion 'vim -V' ' '
            $BeExactly = @(0, 1, 2, 4, 5, 8, 9, 11, 12, 13, 14, 15)
            $BeExactly = $BeExactly.ForEach( { "-V$_" }) + '-V'
            $result.CompletionText | Should -BeExactly $BeExactly
        }
        It "Vim -V10 completes ProviderItem ProviderContainer" {
            $result = & $module TabExpansion 'vim -V10' ' '
            $result.ResultType -contains 'ProviderItem' |
            Should -BeTrue
            $result.ResultType -contains 'ProviderContainer' |
            Should -BeTrue
        }
        It "Vim -V0 completes ProviderItem ProviderContainer" {
            $result = & $module TabExpansion 'vim -V0' ' '
            $result.ResultType -contains 'ProviderItem' |
            Should -BeTrue
            $result.ResultType -contains 'ProviderContainer' |
            Should -BeTrue
        }
    }
}
