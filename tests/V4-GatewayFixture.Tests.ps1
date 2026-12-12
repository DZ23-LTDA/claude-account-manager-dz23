$ErrorActionPreference = 'Stop'

Describe 'V4 local inference gateway contract fixture' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:Fixture = Join-Path $script:Root 'tests\fixtures\InferenceGatewayFixture.ps1'
        $script:WindowsPowerShell = (Get-Command powershell.exe -ErrorAction Stop).Source
    }

    It 'accepts only the profile key and exact model on loopback' {
        $isolated = Join-Path ([IO.Path]::GetTempPath()) ('dz23-v4-gateway-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $isolated -Force | Out-Null
        $log = Join-Path $isolated 'gateway.log'
        $stop = Join-Path $isolated 'stop.flag'
        $port = Get-Random -Minimum 18000 -Maximum 48000
        $key = 'fixture-profile-key-' + [guid]::NewGuid().ToString('N')
        $model = 'fixture-model-exact'
        $process = $null
        try {
            $arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Port {1} -ApiKey "{2}" -Model "{3}" -LogPath "{4}" -StopFile "{5}" -MaxRequests 4' -f $script:Fixture,$port,$key,$model,$log,$stop
            $process = Start-Process -FilePath $script:WindowsPowerShell -ArgumentList $arguments -PassThru -WindowStyle Hidden
            $base = 'http://127.0.0.1:{0}' -f $port
            $ready = $false
            for ($i = 0; $i -lt 40; $i++) {
                Start-Sleep -Milliseconds 100
                try { $health = Invoke-RestMethod -Uri ($base + '/health') -Headers @{ 'x-api-key' = $key }; if ($health.status -eq 'ok') { $ready = $true; break } } catch { }
            }
            $ready | Should -BeTrue
            { Invoke-RestMethod -Uri ($base + '/health') -Headers @{ 'x-api-key' = 'wrong-key' } } | Should -Throw
            $models = Invoke-RestMethod -Uri ($base + '/v1/models') -Headers @{ 'x-api-key' = $key }
            $models.data[0].id | Should -Be $model
            $payload = @{ model=$model; max_tokens=16; messages=@(@{ role='user'; content='fixture-marker-do-not-log' }) } | ConvertTo-Json -Depth 8
            $responsePath = Join-Path $isolated 'response.sse'
            $payloadPath = Join-Path $isolated 'request.json'
            [IO.File]::WriteAllText($payloadPath, $payload, (New-Object Text.UTF8Encoding($false)))
            & curl.exe --silent --show-error --fail --max-time 10 --header ("x-api-key: {0}" -f $key) --header 'Content-Type: application/json' --data-binary ('@' + $payloadPath) --output $responsePath ($base + '/v1/messages')
            $LASTEXITCODE | Should -Be 0
            (Get-Content -LiteralPath $responsePath -Raw) | Should -Match 'fixture-response'
            $logText = Get-Content -LiteralPath $log -Raw
            $logText | Should -Not -Match 'fixture-marker-do-not-log'
            $logText | Should -Not -Match ([regex]::Escape($key))
            $logText | Should -Match '127\.0\.0\.1'
        } finally {
            New-Item -ItemType File -Path $stop -Force | Out-Null
            try { Invoke-RestMethod -Uri ($base + '/health') -Headers @{ 'x-api-key' = $key } -TimeoutSec 2 | Out-Null } catch { }
            if ($process) { Wait-Process -Id $process.Id -Timeout 5 -ErrorAction SilentlyContinue; if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } }
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'rejects unknown routes and oversized requests without provider calls' {
        $isolated = Join-Path ([IO.Path]::GetTempPath()) ('dz23-v4-gateway-negative-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $isolated -Force | Out-Null
        $log = Join-Path $isolated 'gateway.log'; $stop = Join-Path $isolated 'stop.flag'
        $port = Get-Random -Minimum 18000 -Maximum 48000; $key = 'fixture-key-' + [guid]::NewGuid().ToString('N')
        $process = $null
        try {
            $arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Port {1} -ApiKey "{2}" -Model "fixture-model" -LogPath "{3}" -StopFile "{4}" -MaxRequests 3 -MaxBodyBytes 32' -f $script:Fixture,$port,$key,$log,$stop
            $process = Start-Process -FilePath $script:WindowsPowerShell -ArgumentList $arguments -PassThru -WindowStyle Hidden
            $base = 'http://127.0.0.1:{0}' -f $port
            for ($i = 0; $i -lt 40; $i++) { Start-Sleep -Milliseconds 100; try { Invoke-RestMethod -Uri ($base + '/health') -Headers @{ 'x-api-key'=$key } | Out-Null; break } catch { } }
            { Invoke-RestMethod -Uri ($base + '/not-allowed') -Headers @{ 'x-api-key'=$key } } | Should -Throw
            $large = @{ model='fixture-model'; messages=@(@{ role='user'; content=('x' * 100) }) } | ConvertTo-Json -Depth 8
            { Invoke-WebRequest -Uri ($base + '/v1/messages') -Method Post -Headers @{ 'x-api-key'=$key } -ContentType 'application/json' -Body $large } | Should -Throw
            (Get-Content -LiteralPath $log -Raw) | Should -Not -Match 'provider'
        } finally {
            New-Item -ItemType File -Path $stop -Force | Out-Null
            try { Invoke-RestMethod -Uri ($base + '/health') -Headers @{ 'x-api-key' = $key } -TimeoutSec 2 | Out-Null } catch { }
            if ($process) { Wait-Process -Id $process.Id -Timeout 5 -ErrorAction SilentlyContinue; if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } }
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
