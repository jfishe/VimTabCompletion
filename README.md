# VimTabCompletion

Powershell Tab Completion for Vim

Author: John D. Fisher

[![CI](https://github.com/jfishe/VimTabCompletion/actions/workflows/ci.yml/badge.svg)](https://github.com/jfishe/VimTabCompletion/actions/workflows/ci.yml)

VimTabCompletion is tested against Windows PowerShell 5.1 and PowerShell 7 on
Windows. Refer to
[about_VimTabCompletion](VimTabCompletion/en-US/about_VimTabCompletion.help.txt)
for features and limitations.

## Installation

### Vim

VimTabCompletion requires Vim in `$Env:PATH` or `$Env:VIMRUNTIME` and recommends
[vim / vim-win32-installer](https://github.com/vim/vim-win32-installer).

To install with [winget](https://learn.microsoft.com/windows/package-manager/winget/):

```PowerShell
winget install --id vim.vim --exact
```

### Ctags

VimTabCompletion requires `readtags` for tag completion and recommends
[universal-ctags / ctags](https://github.com/universal-ctags/ctags).

To install with winget:

```PowerShell
winget install --id UniversalCtags.Ctags --exact
```

### Git

VimTabCompletion requires [`git`](https://git-scm.com/) to locate the project
root for use by [ctags](#ctags).

To install with winget:

```PowerShell
winget install --id Git.Git --exact
```

### VimTabCompletion Module

VimTabCompletion exports PowerShell function TabExpansion but does not
interfere with existing TabExpansion functions.

To install from [PowerShell Gallery](https://www.powershellgallery.com/packages/VimTabCompletion):

```PowerShell
Find-PSResource -Name VimTabCompletion

# Use Install-Module -AllowClobber instead to replace an existing TabExpansion.
Install-PSResource -Name VimTabCompletion
```

On import, VimTabCompletion warns if `vim` is not on PATH. `readtags` and
`git` are needed only for tag completion. To check for them too, run
`$VerbosePreference = 'Continue'; Import-Module VimTabCompletion -Force`.
Install them as described above.

Add `Import-Module VimTabCompletion` to `$PROFILE`, because PowerShell does
not activate completion until a module member is called in a session. Native
commands like Vim are not module members. Or use
[jfishe / powershell-completions](https://github.com/jfishe/powershell-completions)
to load VimTabCompletion the first time a vim command is completed.

## Building

The build requires PowerShell 7 (`pwsh`). The built module supports Windows
PowerShell 5.1 and PowerShell 7.

```PowerShell
./build.ps1 -Bootstrap # Install the build dependencies in requirements.psd1
./build.ps1            # Clean, Build, Analyze and Test into ./output
```

Other tasks: `./build.ps1 -Task Clean`, `Build`, `Analyze`, `Test`, `Publish`
or `PublishModule`.

## Testing

VimTabCompletion requires Vim, readtags and git.

```PowerShell
./build.ps1 -Task Test
# Test the same build with Windows PowerShell 5.1
powershell -NoProfile -File ./build.ps1 -Task Test
```

The `Invoke-Vim` tests read `vim.bat`, which vim-win32-installer can create.
They are skipped when `vim.bat` is not on `$Env:PATH`.

## Publish to LocalRepo1

To publish to a `PSResourceRepository` other than `PSGallery`, e.g.,
`LocalRepo1`:

```PowerShell
Register-PSResourceRepository -Name LocalRepo1 -Uri C:\LocalRepo1 -Trusted
./build.ps1 -Task Publish -Repository LocalRepo1
```

## Releasing

1. Update `ModuleVersion` in
   [VimTabCompletion.psd1](VimTabCompletion/VimTabCompletion.psd1), or let the
   build step the released version, and move the `[Unreleased]` entries in
   [CHANGELOG.md](CHANGELOG.md) to the new version.
2. Create a GitHub release with a tag for the version. CI builds, tests and
   publishes it to PowerShell Gallery from the `psgallery` environment with
   the `PSGALLERY_API_KEY` secret.

## Change Log

[CHANGELOG.md](CHANGELOG.md) is written by hand and follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## License

- MIT License: [LICENSE](LICENSE)
- [RamblingCookieMonster / BuildHelpers](https://github.com/RamblingCookieMonster/BuildHelpers)
  created `Invoke-Git` under the MIT License:
  [ThirdPartyNotice](ThirdPartyNotice.md#invoke-git)
- The build and CI derive from
  [jfishe / PlasterModuleTemplate](https://github.com/jfishe/PlasterModuleTemplate).
