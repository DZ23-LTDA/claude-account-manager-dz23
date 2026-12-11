BeforeAll {
    $projectRoot = Split-Path $PSScriptRoot -Parent
    $corePath = Join-Path $projectRoot 'claude-contas.ps1'
    $probePath = Join-Path $PSScriptRoot 'fixtures/LockProbe.ps1'

    function Quote-ProcessArgument([string]$Value) {
        return '"' + $Value.Replace('"', '\"') + '"'
    }

    function Get-ProbeHost {
        if ($PSVersionTable.PSEdition -eq 'Core') {
            $command = Get-Command pwsh.exe -ErrorAction Stop
        } else {
            $command = Get-Command powershell.exe -ErrorAction Stop
        }
        return $command.Source
    }

    function Start-LockProbe {
        param(
            [string]$Root,
            [string]$Lock,
            [string]$Signal,
            [ValidateSet('hold', 'try', 'profile-hold', 'profile-try')]
            [string]$Action,
            [string]$Profile,
            [int]$HoldMilliseconds = 3000
        )

        $arguments = @(
            '-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
            '-File', (Quote-ProcessArgument $probePath),
            '-Action', $Action,
            '-MainScriptPath', (Quote-ProcessArgument $corePath),
            '-DataRoot', (Quote-ProcessArgument $Root),
            '-LockPath', (Quote-ProcessArgument $Lock),
            '-SignalPath', (Quote-ProcessArgument $Signal),
            '-HoldMilliseconds', $HoldMilliseconds
        )
        if ($Profile) {
            $arguments += @('-ProfilePath', (Quote-ProcessArgument $Profile))
        }
        return Start-Process -FilePath (Get-ProbeHost) -ArgumentList ($arguments -join ' ') -PassThru -WindowStyle Hidden
    }

    function Wait-ForProbeSignal([string]$Path, [int]$TimeoutMilliseconds = 5000) {
        $deadline = [DateTime]::UtcNow.AddMilliseconds($TimeoutMilliseconds)
        while (-not (Test-Path -LiteralPath $Path -PathType Leaf) -and [DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 25
        }
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
            throw "Probe did not signal within ${TimeoutMilliseconds}ms: $Path"
        }
        return [IO.File]::ReadAllText($Path).Trim()
    }

    function Wait-ProbeExit($Process, [int]$TimeoutMilliseconds = 10000) {
        if (-not $Process.WaitForExit($TimeoutMilliseconds)) {
            try { Stop-Process -Id $Process.Id -Force -ErrorAction SilentlyContinue } catch { }
            throw "Probe process did not exit within ${TimeoutMilliseconds}ms: PID $($Process.Id)"
        }
        return $Process.ExitCode
    }
}

Describe 'NUC-05 lock concurrency' {
    It 'rejects a competing global lock quickly and releases it after the owner exits' {
        $isolated = Join-Path $env:TEMP ('dz23-nuc05-global-' + [guid]::NewGuid().ToString('N'))
        $lockPath = Join-Path $isolated 'locks/contas.lock'
        $contenderSignal = Join-Path $isolated 'signals/contender.txt'
        $afterSignal = Join-Path $isolated 'signals/after.txt'
        $ownerStream = $null
        $contender = $null
        $after = $null
        try {
            New-Item -ItemType Directory -Path (Split-Path -Parent $lockPath) -Force | Out-Null
            $ownerStream = [IO.File]::Open($lockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)

            $started = [DateTime]::UtcNow
            $contender = Start-LockProbe -Root $isolated -Lock $lockPath -Signal $contenderSignal -Action 'try'
            $contenderExit = Wait-ProbeExit $contender
            $elapsed = ([DateTime]::UtcNow - $started).TotalSeconds
            $contenderExit | Should -Be 2
            (Wait-ForProbeSignal $contenderSignal) | Should -Be 'busy'
            # Process startup on Windows CI can exceed five seconds; the lock
            # result itself is the assertion, with a bounded ten-second wait.
            $elapsed | Should -BeLessThan 10

            $ownerStream.Dispose()
            $ownerStream = $null

            $after = Start-LockProbe -Root $isolated -Lock $lockPath -Signal $afterSignal -Action 'try'
            (Wait-ProbeExit $after) | Should -Be 0
            (Wait-ForProbeSignal $afterSignal) | Should -Be 'acquired'
        } finally {
            if ($ownerStream) { $ownerStream.Dispose() }
            foreach ($process in @($contender, $after)) {
                if ($process -and -not $process.HasExited) {
                    try { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } catch { }
                }
            }
            if (Test-Path -LiteralPath $isolated) {
                Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'serializes the same profile while allowing a different profile to proceed' {
        $isolated = Join-Path $env:TEMP ('dz23-nuc05-profile-' + [guid]::NewGuid().ToString('N'))
        $profileA = Join-Path $isolated 'profiles/alpha'
        $profileB = Join-Path $isolated 'profiles/beta'
        $sameSignal = Join-Path $isolated 'signals/same.txt'
        $differentSignal = Join-Path $isolated 'signals/different.txt'
        $ownerStream = $null
        $same = $null
        $different = $null
        try {
            New-Item -ItemType Directory -Path $profileA, $profileB -Force | Out-Null
            $canonical = [IO.Path]::GetFullPath($profileA).TrimEnd([char]'\')
            $sha = [Security.Cryptography.SHA256]::Create()
            try {
                $hash = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($canonical.ToUpperInvariant()))).Replace('-', '')
            } finally { $sha.Dispose() }
            $profileLockPath = Join-Path (Join-Path $isolated 'locks') ($hash + '.profile.lock')
            New-Item -ItemType Directory -Path (Split-Path -Parent $profileLockPath) -Force | Out-Null
            $ownerStream = [IO.File]::Open($profileLockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)

            $same = Start-LockProbe -Root $isolated -Lock (Join-Path $isolated 'locks/profile-probe.lock') -Signal $sameSignal -Action 'profile-try' -Profile $profileA
            (Wait-ProbeExit $same) | Should -Be 2
            (Wait-ForProbeSignal $sameSignal) | Should -Be 'busy'

            $different = Start-LockProbe -Root $isolated -Lock (Join-Path $isolated 'locks/profile-probe-different.lock') -Signal $differentSignal -Action 'profile-try' -Profile $profileB
            (Wait-ProbeExit $different) | Should -Be 0
            (Wait-ForProbeSignal $differentSignal) | Should -Be 'acquired'

            $ownerStream.Dispose()
            $ownerStream = $null
        } finally {
            if ($ownerStream) { $ownerStream.Dispose() }
            foreach ($process in @($same, $different)) {
                if ($process -and -not $process.HasExited) {
                    try { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } catch { }
                }
            }
            if (Test-Path -LiteralPath $isolated) {
                Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }
}
