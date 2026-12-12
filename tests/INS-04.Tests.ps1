$ErrorActionPreference = 'Stop'

Describe 'INS-04 license, upstream attribution and unofficial product notice' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $utf8 = New-Object Text.UTF8Encoding($false)
        $notice = [IO.File]::ReadAllText((Join-Path $root 'NOTICE.md'), $utf8)
        $license = [IO.File]::ReadAllText((Join-Path $root 'LICENSE'), $utf8)
        $gui = [IO.File]::ReadAllText((Join-Path $root 'claude-contas-gui.ps1'), $utf8)
        $installer = [IO.File]::ReadAllText((Join-Path $root 'installer\DZ23.iss'), $utf8)
        $package = Join-Path $root 'release\Claude-Account-Manager-DZ23-2.5.0-source.zip'
    }

    It 'has the legal source artifacts and the installer includes them' {
        if ($license -notmatch '(?i)MIT License') { throw 'LICENSE does not contain the MIT license heading.' }
        if ($notice -notmatch '(?i)VinguardCP/claude-desktop-multi-account-windows') { throw 'Upstream attribution is missing from NOTICE.md.' }
        if ($notice -notmatch '(?i)unofficial community product') { throw 'Unofficial-product notice is missing from NOTICE.md.' }
        foreach ($file in @('LICENSE', 'NOTICE.md', 'README.md', 'README.pt-BR.md')) {
            if ($installer -notmatch [regex]::Escape('Source: "..\' + $file + '"')) { throw "Installer does not include $file." }
        }
    }

    It 'exposes the same license, attribution and unofficial notice in the About screen' {
        foreach ($needle in @('AboutButton', 'Sobre /', 'unofficial community product', 'MIT', 'VinguardCP/claude-desktop-multi-account-windows', 'NOTICE.md')) {
            if ($gui -notmatch [regex]::Escape($needle)) { throw "About screen is missing: $needle" }
        }
    }

    It 'ships the legal artifacts in the source package' {
        if (-not (Test-Path -LiteralPath $package -PathType Leaf)) { throw 'Source package is missing.' }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $package))
        try {
            $entries = @($archive.Entries | ForEach-Object { $_.FullName.Replace('/', '\') })
            foreach ($file in @('LICENSE', 'NOTICE.md', 'README.md', 'README.pt-BR.md')) {
                if ($entries -notcontains $file) { throw "Source package does not contain $file." }
            }
        } finally { $archive.Dispose() }
    }
}
