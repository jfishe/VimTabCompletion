Describe "Vim TabExpansion Tests $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)" {
    BeforeAll {
        . $PSScriptRoot/Shared.ps1
    }

    Context "Vim OPTIONS TabExpansion Tests" {
        It "Tab completes all long options" {
            $BeExactly = @(
                '--',
                '--clean',
                '--clientserver',
                '--cmd',
                '--help',
                '--literal',
                '--log',
                '--nofork',
                '--noplugin',
                '--not-a-term',
                '--remote',
                '--remote-expr',
                '--remote-send',
                '--remote-silent',
                '--remote-tab',
                '--remote-tab-silent',
                '--remote-tab-wait',
                '--remote-tab-wait-silent',
                '--remote-wait',
                '--remote-wait-silent',
                '--serverlist',
                '--servername',
                '--startuptime',
                '--stdio-channel',
                '--ttyfail',
                '--version'
            )
            if ($IsWindows) {
                $BeExactly += '--windowid'
            }
            $result = & $module TabExpansion 'vim --' ' '
            $result.CompletionText | Should -BeExactly $BeExactly
        }
        It "Tab completes all short options" {
            # TODO Decide whether to include long options with short.
            $BeExactly = @(
                '-',
                '--',
                '-A',
                '-b',
                '-c',
                '-C',
                '--clean',
                '--clientserver',
                '--cmd',
                '-D',
                '-d',
                '-g',
                '-R',
                '-Z',
                '-e',
                '-E',
                '-f',
                '-h',
                '-H',
                '--help',
                '-i',
                '-l',
                '-L',
                '--literal',
                '--log',
                '-m',
                '-M',
                '-n',
                '-N',
                '--nofork',
                '--noplugin',
                '--not-a-term',
                '-o',
                '-O',
                '-p',
                '-P',
                '-q',
                '-r',
                '--remote',
                '--remote-expr',
                '--remote-send',
                '--remote-silent',
                '--remote-tab',
                '--remote-tab-silent',
                '--remote-tab-wait',
                '--remote-tab-wait-silent',
                '--remote-wait',
                '--remote-wait-silent',
                '-s',
                '-S',
                '--serverlist',
                '--servername',
                '--startuptime',
                '--stdio-channel',
                '-t',
                '--ttyfail',
                '-u',
                '-U',
                '-v',
                '-V',
                '--version',
                '-w',
                '-W',
                '-register',
                '-unregister'
            )
            if ($IsWindows) {
                $BeExactly += '--windowid'
            }
            $BeExactly += @(
                '-x',
                '-y'
            )
            $result = & $module TabExpansion 'vim -' ' '
            $result.CompletionText |
            Should -BeExactly ($BeExactly | Sort-Object -Unique -CaseSensitive)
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
                'Destination'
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
