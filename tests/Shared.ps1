# Dot-sourced in BeforeAll by the test files.
# The build sets MODULE_MANIFEST_PATH; fall back to ./output for direct Invoke-Pester runs.
$Script:moduleManifestPath = $env:MODULE_MANIFEST_PATH
if (-not $Script:moduleManifestPath) {
    $Script:moduleManifestPath = (Get-ChildItem -Path "$PSScriptRoot/../output/*/*.psd1" | Select-Object -First 1).FullName
}
$Script:ModuleRoot = Split-Path -Path $Script:moduleManifestPath -Parent
$Script:ModuleName = Split-Path -Path $Script:ModuleRoot -Leaf
Remove-Module $Script:ModuleName -Force -ErrorAction Ignore

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssigments', '')]
$module = Import-Module $Script:moduleManifestPath -Force -PassThru

# Define these variables since they are not defined in WinPS 5.x
if ($PSVersionTable.PSVersion.Major -lt 6) {
    [System.Diagnostics.CodeAnalysis.SuppressMessage('PSUseDeclaredVarsMoreThanAssigments', '')]
    $IsWindows = $true
    [System.Diagnostics.CodeAnalysis.SuppressMessage('PSUseDeclaredVarsMoreThanAssigments', '')]
    $IsLinux = $false
    [System.Diagnostics.CodeAnalysis.SuppressMessage('PSUseDeclaredVarsMoreThanAssigments', '')]
    $IsMacOS = $false

    [System.Diagnostics.CodeAnalysis.SuppressMessage('PSUseDeclaredVarsMoreThanAssigments', '')]
    $SkipPS5 = $true
    # [System.Diagnostics.CodeAnalysis.SuppressMessage('PSUseDeclaredVarsMoreThanAssigments', '')]
    # $BecausePS5 = 'not implemented'
} else {
    [System.Diagnostics.CodeAnalysis.SuppressMessage('PSUseDeclaredVarsMoreThanAssigments', '')]
    $SkipPS5 = $false
    # [System.Diagnostics.CodeAnalysis.SuppressMessage('PSUseDeclaredVarsMoreThanAssigments', '')]
    # $BecausePS5 = ' '
}

# Pester will use the alias instead of $StartVim with Start-Process.
Remove-Item Alias:\Vim -Force -ErrorAction Ignore

# Locate the Vim executable for Start-Process.
$StartVim = Get-Command -CommandType Application -Name vim | Select-Object -First 1
if ($StartVim.Extension -eq '.bat') {
    $StartVim = $StartVim | Get-Content |
    Select-String -Pattern '^set VIM_EXE_DIR='

    $Env:VIM_EXE_DIR = ($StartVim -split '=')[1]

    $VimVersion = Split-Path $Env:VIM_EXE_DIR -Leaf

    if ($Env:VIM -and (Test-Path "$Env:VIM\$VimVersion\vim.exe")) {
        $Env:VIM_EXE_DIR = "$Env:VIM\$VimVersion"
    }
    if ($Env:VIMRUNTIME -and (Test-Path "$Env:VIMRUNTIME\vim.exe")) {
        $Env:VIM_EXE_DIR = "$Env:VIMRUNTIME"
    }

    $StartVim = Join-Path $Env:VIM_EXE_DIR 'vim.exe'
}
