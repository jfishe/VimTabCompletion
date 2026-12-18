# Build and test dependencies, read by build.ps1 -Bootstrap through
# Install-PSResource -RequiredResourceFile. Versions use NuGet range syntax.
@{
    InvokeBuild      = @{
        version    = '[5.14.0,6.0.0)'
        repository = 'PSGallery'
    }
    Pester           = @{
        version    = '[5.7.1,7.0.0)'
        repository = 'PSGallery'
    }
    PSScriptAnalyzer = @{
        version    = '[1.24.0,2.0.0)'
        repository = 'PSGallery'
    }
}
