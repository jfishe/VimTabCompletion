---
reference-links: true
---

# Changelog

<!-- markdownlint-disable MD024 -->

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog], and this project adheres to
[Semantic Versioning].

## [Unreleased]

<!-- ### Added -->

<!-- ### Changed -->

<!-- ### Deprecated -->

<!-- ### Removed -->

<!-- ### Security -->

## [1.4.1] - 2026-12-20

### Added

- Add a project-local `Coc.nvim` configuration
  so Vim matches the VS Code settings and `PSScriptAnalyzer`.

### Fixed

- Install and update no longer warn that `vim`, `ctags` and `git` are missing
  modules. Instead, importing the module warns if `vim` is not on PATH.
  A missing `readtags` or `git`, needed only for tag completion,
  is reported only when `$VerbosePreference` is `Continue`.

## [1.4.0] - 2026-12-19

### Added

- Complete `-g` ([#4]), `-d`, `-R`, `-Z`, `--log`, `--stdio-channel` and
  `--clientserver`, and on Windows `-register` and `-unregister`, per
  `vim --help` for Vim 9.2. The `-s` tooltip also describes silent mode.

### Changed

- README and about_VimTabCompletion point to
  [jfishe / powershell-completions] for lazy-loading completion in new
  sessions ([#2]).

- Build, test and publish per [PlasterModuleTemplate] 0.2.0:
  - GitHub Actions replaces AppVeyor. CI builds once with PowerShell 7, then
    tests that build on Windows PowerShell 5.1 and PowerShell 7 on Windows.
  - A GitHub release publishes the tested build to PowerShell Gallery with
    `Publish-PSResource`, instead of a `!deploy` commit message.
  - `./build.ps1 -Bootstrap` installs the build dependencies in
    `requirements.psd1` with PSResourceGet.
  - Tests use Pester 5 syntax and run on Pester 5 and 6.
  - The `Test` task fails when code coverage is below 90%. New unit tests
    need no Vim, and one table of completion cases runs through both
    `TabExpansion` and `TabExpansion2`.
  - New `Analyze` task runs PSScriptAnalyzer with
    `PSScriptAnalyzerSettings.psd1`.
  - The build compiles one `.psm1`.
- The manifest lists exported functions instead of `*`, and sets
  `CompatiblePSEditions` and `PowerShellVersion = '5.1'`.
- README installs Vim, Universal Ctags and Git with winget.
- CHANGELOG follows [Keep a Changelog], written by hand.
- Default branch is `main`.

### Removed

- `-F` completion. Vim no longer has Farsi mode.
- Remove AppVeyor, PSDepend, BuildHelpers, PSDeploy and git-chglog.
- Remove the unused `sthArgumentCompleter` build dependency.

### Fixed

- `Get-Help Invoke-Vim` shows the comment-based help: `.PARAMETER NoWindow`
  did not match `-CreateNoWindow`, which hid the help.
- `Invoke-Vim -CreateNoWindow` sets `ProcessStartInfo.CreateNoWindow`.
- `Invoke-Vim` finds `vim.exe` on `$Env:PATH` without `vim.bat`, and uses the
  first `vim` when several are on `$Env:PATH`, e.g., Git for Windows.
- `vim -r` and `vim -L` completion no longer hangs when a plugin, e.g.,
  coc.nvim, starts a process that keeps Vim's output open: `Get-VimSwapFile`
  runs `vim --noplugin -L`.
- `Invoke-Vim` no longer hangs on Windows PowerShell 5.1 when Vim writes more
  than 4 KB to a redirected stream, e.g., `--version` or many swap files for
  `vim -L`: it reads stdout and stderr before waiting for Vim to exit. The
  internal `Invoke-Git` does the same.
- `vim -t` completes tags from the repository root in a subfolder on Windows
  PowerShell 5.1, which passed `readtags` the bare name `tags`.
- `vim -t` completes tag names that contain spaces, e.g., Markdown section
  titles, and tag names with `[`, `*` or `?`.

## [1.3.2] - 2020-09-22

### Changed

- CI published the 1.3.1 source to PowerShell Gallery again as 1.3.2. There is
  no 1.3.2 tag.

## [1.3.1] - 2020-09-22

### Changed

- `about_VimTabCompletion`: troubleshoot lazy loading of completions and
  `vim -V10C:\`.
- README: add Git requirement and CHANGELOG.
- `Get-VimChildItem` uses `CompletionCompleters`.

### Fixed

- `vim -V[N]'C:\` completes paths.
- `Get-VimChildItem` works on Windows PowerShell 5 `CompletionResult`.
- `Get-VimChildItem` no longer needs `using namespace`.

## [1.3.0] - 2020-09-20

### Fixed

- `vim -r`, `-L` and `-t` no longer complete file names.

## [1.2.1] - 2020-09-19

### Changed

- README: add the ctags dependency and fix the ctags warning.

## [1.2.0] - 2020-09-19

### Added

- `vim -r` completes swap files on Windows PowerShell 5 and later.
- `Invoke-Vim` starts Vim with `System.Diagnostics.Process`.
- `about_VimTabCompletion` documents `Invoke-Vim`.

### Changed

- `Invoke-Vim` orders parameters by parameter set.

### Fixed

- `TabExpansion` no longer calls `Invoke-Vim`.

## [1.1.0] - 2020-09-05

### Added

- `TabExpansion` completes Vim on Windows PowerShell.

### Changed

- `about_VimTabCompletion`: list features not implemented on PowerShell 5 and
  remove `$PSVersionTable.Platform`.

### Fixed

- `Get-VimOption` and the tests define `$IsWindows`, `$IsLinux` and `$IsMacOS`
  on Windows PowerShell 5.
- `Get-VimSwapFile` adds the missing path separator.
- `TabExpansion2` loads the module files in order.

## [1.0.0] - 2020-08-08

### Added

- `--servername` completes servers from `vim --serverlist`.
- `-r` and `-L` complete swap files, with swap file details in the ToolTip.
- `-t` completes tags with `readtags`.
- `-V[N][fname]`, `-u`, `-U`, `-T` and `-[oOp][N]` complete their arguments.
- `--remote` completes files, as do the arguments that take a file.
- GUI options, and `evim` as a command.

### Changed

- ToolTips come from `Get-VimOption`.
- Comment-based help for each function.
- `Invoke-Git` license in [ThirdPartyNotice](ThirdPartyNotice.md).

### Fixed

- Add the missing `--` and `+` options, and remove trailing spaces from
  options.
- Split the AST extent for `-r` and `-L`, and find the previous word for
  parameter values.

## [0.0.1] - 2020-06-28

### Added

- Argument completer for Vim.

[0.0.1]: https://github.com/jfishe/VimTabCompletion/releases/tag/0.0.1
[1.0.0]: https://github.com/jfishe/VimTabCompletion/compare/0.0.1...1.0.0
[1.1.0]: https://github.com/jfishe/VimTabCompletion/compare/1.0.0...1.1.0
[1.2.0]: https://github.com/jfishe/VimTabCompletion/compare/1.1.0...1.2.0
[1.2.1]: https://github.com/jfishe/VimTabCompletion/compare/1.2.0...1.2.1
[1.3.0]: https://github.com/jfishe/VimTabCompletion/compare/1.2.1...1.3.0
[1.3.1]: https://github.com/jfishe/VimTabCompletion/compare/1.3.0...1.3.1
[1.3.2]: https://www.powershellgallery.com/packages/VimTabCompletion/1.3.2
[1.4.0]: https://github.com/jfishe/VimTabCompletion/compare/1.3.1...1.4.0
[1.4.1]: https://github.com/jfishe/VimTabCompletion/compare/1.4.0...1.4.1
[#2]: https://github.com/jfishe/VimTabCompletion/issues/2
[#4]: https://github.com/jfishe/VimTabCompletion/issues/4
[jfishe / powershell-completions]: https://github.com/jfishe/powershell-completions
[keep a changelog]: https://keepachangelog.com/en/1.1.0/
[plastermoduletemplate]: https://github.com/jfishe/PlasterModuleTemplate
[semantic versioning]: https://semver.org/spec/v2.0.0.html
[unreleased]: https://github.com/jfishe/VimTabCompletion/compare/1.4.1...HEAD
