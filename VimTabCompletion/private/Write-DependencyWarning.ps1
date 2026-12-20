<#
.SYNOPSIS
    Warn about each program VimTabCompletion needs that is not on PATH.
.DESCRIPTION
    VimTabCompletion runs vim, readtags and git. They are programs, not
    PowerShell modules, so the module manifest cannot declare them. The module
    calls this function when it is imported, and it writes one warning for
    each program that Get-Command cannot find.
.PARAMETER Name
    The programs to look for. Defaults to vim, readtags and git.
.EXAMPLE
    Write-DependencyWarning

    Writes nothing when vim, readtags and git are all on PATH.
.INPUTS
    None
.OUTPUTS
    None. Missing programs are reported with Write-Warning.
#>
function Write-DependencyWarning {
    [CmdletBinding()]
    param (
        [string[]]$Name = @('vim', 'readtags', 'git')
    )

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
            Write-Warning -Message "$message See https://github.com/jfishe/VimTabCompletion#readme."
        }
    }
}
