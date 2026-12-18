@{
    RootModule           = 'VimTabCompletion.psm1'
    ModuleVersion        = '1.3.1'
    CompatiblePSEditions = @('Desktop', 'Core')
    GUID                 = 'aba6ecb5-eac2-4e5c-bd9c-ff310c66af49'
    Author               = 'John D. Fisher'
    CompanyName          = 'John D. Fisher'
    Copyright            = '(c) 2020 John D. Fisher. All rights reserved.'
    Description          = 'Powershell Tab Completion for Vim'
    PowerShellVersion    = '5.1'

    # The build writes the real export list from the public folder. Never use '*'.
    FunctionsToExport    = @('Invoke-Vim', 'TabExpansion', 'VimCompletion')
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()

    PrivateData          = @{
        PSData = @{
            Tags                       = @('powershell-module', 'argumentcompleter', 'vim', 'TabExpansion', 'TabExpansion2')
            ProjectUri                 = 'https://github.com/jfishe/VimTabCompletion'
            LicenseUri                 = 'https://github.com/jfishe/VimTabCompletion/blob/main/LICENSE'
            ReleaseNotes               = 'https://github.com/jfishe/VimTabCompletion/blob/main/CHANGELOG.md'
            ExternalModuleDependencies = @('vim', 'ctags', 'git')
        }
    }
}
