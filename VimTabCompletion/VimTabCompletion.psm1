# Development-time loader. The build replaces this file with a single compiled .psm1.
# Exports are controlled by FunctionsToExport in the module manifest.

foreach ($folder in @('private', 'public')) {
    $folderPath = Join-Path -Path $PSScriptRoot -ChildPath $folder
    if (-not (Test-Path -Path $folderPath)) {
        continue
    }

    Write-Verbose -Message "Importing from [$folderPath]"
    foreach ($file in Get-ChildItem -Path $folderPath -Filter '*.ps1' -File -Recurse) {
        try {
            Write-Verbose -Message "  Importing [$($file.Name)]"
            . $file.FullName
        }
        catch {
            Write-Error -Message "Failed to import [$($file.FullName)]: $_"
        }
    }
}

# The build appends this same call to the compiled .psm1.
Write-DependencyWarning
