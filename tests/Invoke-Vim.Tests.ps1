BeforeDiscovery {
    # These tests read vim.bat, which vim-win32-installer (and Chocolatey) can create.
    $NoVimBat = -not (Get-Command -CommandType Application -Name vim.bat -ErrorAction Ignore)
    $NoVim = -not (Get-Command -CommandType Application -Name vim -ErrorAction Ignore)
}

Describe "Invoke-Vim output Tests" -Skip:$NoVim {
    BeforeAll {
        . $PSScriptRoot/Shared.ps1
        # Shared.ps1 resolves vim.bat to vim.exe; pass vim.exe itself as -VimPath.
        $VimExe = "$StartVim"
    }
    AfterAll {
        Remove-Item Env:\VIM_EXE_DIR -Force -ErrorAction Ignore
    }

    It "-VimPath vim.exe starts that vim.exe" {
        $result = & $module Invoke-Vim -VimPath $VimExe -Raw -RedirectStandardOutput --version
        $result.Command | Should -BeExactly "$VimExe --version"
        $result.Output[0] | Should -Match '^VIM - Vi IMproved'
    }
    It "without -Raw writes stdout lines to the pipeline" {
        $result = & $module Invoke-Vim -VimPath $VimExe -RedirectStandardOutput --version
        @($result).Count | Should -BeGreaterThan 1
        $result[0] | Should -Match '^VIM - Vi IMproved'
    }
    It "without -Raw writes stderr lines as errors" {
        # vim -L lists swap files on stderr.
        $result = & $module Invoke-Vim -VimPath $VimExe -RedirectStandardError `
            -RedirectStandardOutput --noplugin -L -ErrorAction Continue 2>&1
        $result | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] } |
        Should -Not -BeNullOrEmpty
    }
    It "-Quiet returns nothing" {
        & $module Invoke-Vim -VimPath $VimExe -RedirectStandardOutput -Quiet --version |
        Should -BeNullOrEmpty
    }
    It "-Split '' returns stdout as one string" {
        $result = & $module Invoke-Vim -VimPath $VimExe -RedirectStandardOutput -Split '' --version
        @($result).Count | Should -Be 1
        $result | Should -Match "`n"
    }
}

Describe "Invoke-Vim Tests" -Skip:$NoVimBat {
    BeforeAll {
        . $PSScriptRoot/Shared.ps1

        # Get a value for $Env:VIMRUNTIME
        $VimRunTime = Get-Command -CommandType Application -Name 'vim.bat'
        $Pattern = @( '^set VIM_EXE_DIR=', '^"%VIM_EXE_DIR%\\[a-zA-Z].*\.exe')
        $VimRunTime = $VimRunTime | Get-Content |
        Select-String -Pattern $Pattern
        $VimRunTime = ($VimRunTime -split '=')[1]
        $VimVersion = Split-Path $VimRunTime -Leaf
        $VIM = Split-Path $VimRunTime -Parent
    }
    AfterAll {
        #Remove environment variables
        Remove-Item Env:\VIMRUNTIME -Force -ErrorAction Ignore
        Remove-Item Env:\VIM_EXE_DIR -Force -ErrorAction Ignore
        Remove-Item Env:\VIM  -Force -ErrorAction Ignore
    }
    BeforeEach {
        #Remove environment variables
        Remove-Item Env:\VIMRUNTIME -Force -ErrorAction Ignore
        Remove-Item Env:\VIM_EXE_DIR -Force -ErrorAction Ignore
        Remove-Item Env:\VIM  -Force -ErrorAction Ignore
    }
    Context "Invoke-Vim -VimPath" {
        It "Invoke-Vim -VimPath 'Nowhere' throws RuntimeException" {
            $ExpectedMessage = 'Could not find Vim at VimPath [Nowhere] '
            $ExpectedMessage += 'or in $Env:VIMRUNTIME.'

            { & $module Invoke-Vim -VimPath 'Nowhere' } |
            Should -Throw -ExpectedMessage ([WildcardPattern]::Escape($ExpectedMessage)) `
                -ExceptionType ([System.Management.Automation.RuntimeException])
        }
        It '$Env:VIMRUNTIME; Invoke-Vim -VimPath ''Nowhere'' should not throw' {
            $Env:VIMRUNTIME = "$VimRunTime"

            { & $module Invoke-Vim -VimPath 'Nowhere' --cmd 'qa!' } |
            Should -Not -Throw
        }
        It '$Env:VIM; Invoke-Vim -VimPath ''vim.bat'' should not throw' {
            $Env:VIM = "$VIM"

            { & $module Invoke-Vim -VimPath 'vim.bat' --cmd 'qa!' } |
            Should -Not -Throw
        }
        It '$Env:VIM=Nowhere; Invoke-Vim -VimPath ''vim.bat'' should throw MethodInvocationException' {
            # Empty vim.exe where vim.bat looks: "%VIM%\<version>\vim.exe".
            $VimLocation = "TestDrive:\vim\$VimVersion\"
            $null = New-Item -Path $VimLocation -ItemType Directory
            $null = New-Item -Path $VimLocation -Name 'vim.exe' -ItemType File
            $Env:VIM = Split-Path $VimLocation

            { & $module Invoke-Vim -VimPath 'vim.bat' --cmd 'qa!'} |
            Should -Throw `
                -ExceptionType ([System.Management.Automation.MethodInvocationException])
        }
    }
    Context "Invoke-Vim -g Tests" {
        It "Invoke-Vim -g should not throw" {
            { & $module Invoke-Vim -g --cmd 'qa!' } |
            Should -Not -Throw
        }
    }
}

