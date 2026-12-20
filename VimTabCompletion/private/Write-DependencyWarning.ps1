<#
.SYNOPSIS
    Report each program VimTabCompletion uses that is not on PATH.
.DESCRIPTION
    VimTabCompletion runs vim, readtags and git. They are programs, not
    PowerShell modules, so the module manifest cannot declare them. The module
    calls this function when it is imported.

    vim is required: a missing vim gets a warning. readtags and git are
    optional, because only tag completion (vim -t) needs them: a missing one is
    reported on the verbose stream. Import-Module -Verbose does not reach module
    code, so set $VerbosePreference = 'Continue' before importing to see it.
.PARAMETER Name
    The programs to look for. Defaults to vim, readtags and git.
.EXAMPLE
    Write-DependencyWarning

    Writes nothing when vim is on PATH.
.EXAMPLE
    Write-DependencyWarning -Verbose

    Also reports readtags or git when either is not on PATH.
.INPUTS
    None
.OUTPUTS
    None. A missing vim is reported with Write-Warning, a missing readtags or
    git with Write-Verbose.
#>
function Write-DependencyWarning {
    [CmdletBinding()]
    param (
        [string[]]$Name = @('vim', 'readtags', 'git')
    )

    $required = @('vim')
    $impact = @{
        vim      = 'Vim option and swap file completion will not work'
        readtags = 'Tag completion will not work'
        git      = 'Tags files at the project root will not be found'
    }

    foreach ($command in $Name) {
        if (-not (Get-Command -Name $command -CommandType Application -ErrorAction Ignore)) {
            $message = "VimTabCompletion: '$command' was not found on PATH."
            if ($impact.ContainsKey($command)) {
                $message += " $($impact[$command])."
            }
            $message += ' See https://github.com/jfishe/VimTabCompletion#readme.'
            if ($required -contains $command) {
                Write-Warning -Message $message
            }
            else {
                Write-Verbose -Message $message
            }
        }
    }
}
