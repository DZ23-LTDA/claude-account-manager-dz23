$ErrorActionPreference = 'Stop'
Describe 'UPD-03..07 offline update contracts' {
    BeforeAll { $root=Split-Path $PSScriptRoot -Parent; . (Join-Path $root 'tools\DZ23.Update.ps1') }
    It 'accepts the chosen stable channel and rejects expired, downgrade, revoked and mix-and-match manifests' {
        $m=[pscustomobject]@{schema='DZ23-UPDATE-1';channel='stable';version='2.6.0';issuedUtc='2026-12-11T00:00:00Z';expiresUtc='2026-12-20T00:00:00Z';keyId='prod-fixture';signature='fixture';artifacts=@([pscustomobject]@{path='app.exe';size=1;sha256=('00'*32)})}
        (Test-Dz23UpdateManifest $m @('prod-fixture') '2.5.0' ([datetime]'2026-12-12Z') -SignatureValidator { $true }).Valid | Should -BeTrue
        { Test-Dz23UpdateManifest $m @('prod-fixture') '2.6.0' ([datetime]'2026-12-12Z') } | Should -Throw
        $m.expiresUtc='2026-12-11T00:00:00Z'; { Test-Dz23UpdateManifest $m @('prod-fixture') '2.5.0' ([datetime]'2026-12-12Z') } | Should -Throw
        $m.expiresUtc='2026-12-20T00:00:00Z'; { Test-Dz23UpdateManifest $m @('prod-fixture') '2.5.0' ([datetime]'2026-12-12Z') -RevokedKeyIds @('prod-fixture') } | Should -Throw
        $m.artifacts=@($m.artifacts + [pscustomobject]@{path='app.exe';size=1;sha256=('00'*32)}); { Test-Dz23UpdateManifest $m @('prod-fixture') '2.5.0' ([datetime]'2026-12-12Z') } | Should -Throw
    }
    It 'rejects hash, size and Authenticode policy failures without network access' {
        $file=Join-Path $TestDrive 'app.exe'; [IO.File]::WriteAllBytes($file,[byte[]](1,2,3)); $hash=(Get-FileHash $file -Algorithm SHA256).Hash
        $meta=[pscustomobject]@{size=3;sha256=$hash}
        (Test-Dz23UpdateArtifact $file $meta -AuthenticodeValidator { [pscustomobject]@{Valid=$true;ChainTrusted=$true;CodeSigningEku=$true;TimestampValid=$true} }) | Should -BeTrue
        $meta.size=4; { Test-Dz23UpdateArtifact $file $meta } | Should -Throw; $meta.size=3; $meta.sha256=('ff'*32); { Test-Dz23UpdateArtifact $file $meta } | Should -Throw
        $meta.sha256=$hash; { Test-Dz23UpdateArtifact $file $meta -AuthenticodeValidator { [pscustomobject]@{Valid=$false;ChainTrusted=$false;CodeSigningEku=$false;TimestampValid=$false} } } | Should -Throw
    }
    It 'rolls back when health check fails after staging and rejects test-key markers in production source' {
        $pkg=Join-Path $TestDrive 'pkg';$dst=Join-Path $TestDrive 'installed';New-Item $pkg,$dst -ItemType Directory|Out-Null;Set-Content (Join-Path $pkg 'app.exe') 'new';Set-Content (Join-Path $dst 'old.txt') 'old'
        $new=Join-Path $pkg 'app.exe';$meta=[pscustomobject]@{path='app.exe';size=(Get-Item $new).Length;sha256=(Get-FileHash $new -Algorithm SHA256).Hash};$m=[pscustomobject]@{schema='DZ23-UPDATE-1';channel='stable';version='2.6.0';issuedUtc='2026-12-11Z';expiresUtc='2026-12-20Z';keyId='fixture';artifacts=@($meta)}
        { Invoke-Dz23TransactionalUpdate $pkg $dst $m '2.5.0' ([datetime]'2026-12-12Z') -PostSwapHealthCheck { $false } } | Should -Throw
        Test-Path (Join-Path $dst 'old.txt') | Should -BeTrue
        $bad=Join-Path $TestDrive 'bad.ps1';Set-Content $bad 'DZ23-TEST-KEY';{ Assert-Dz23ProductionSource $TestDrive }|Should -Throw
    }
}
