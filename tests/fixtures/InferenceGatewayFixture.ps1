#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateRange(1,65535)][int]$Port,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$ApiKey,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Model,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$LogPath,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$StopFile,
    [ValidateRange(0,1000)][int]$MaxRequests = 0,
    [int]$MaxBodyBytes = 1048576
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# This process is deliberately a contract fixture. It never calls a provider,
# executes a command, reads a user file, or writes request content to disk.
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add(('http://127.0.0.1:{0}/' -f $Port))
$listener.IgnoreWriteExceptions = $true

function Write-FixtureLog {
    param([int]$Status, [string]$Method, [string]$Path, [string]$ModelName = '', [int]$ToolCount = 0, [int]$Bytes = 0, [string]$ErrorType = '')
    $line = [ordered]@{
        utc = [DateTime]::UtcNow.ToString('o')
        status = $Status
        method = $Method
        path = $Path
        model = $ModelName
        toolCount = $ToolCount
        bytes = $Bytes
        errorType = $ErrorType
    } | ConvertTo-Json -Compress
    [IO.File]::AppendAllText($LogPath, $line + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
}

function Write-JsonResponse {
    param($Context, [int]$Status, [object]$Payload)
    $bytes = [Text.Encoding]::UTF8.GetBytes(($Payload | ConvertTo-Json -Depth 12 -Compress))
    $Context.Response.StatusCode = $Status
    $Context.Response.ContentType = 'application/json; charset=utf-8'
    $Context.Response.ContentLength64 = $bytes.Length
    $Context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $Context.Response.Close()
}

function Write-SseEvent {
    param($Context, [string]$Event, [object]$Payload)
    $text = Get-SseEventText $Event $Payload
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    $Context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $Context.Response.OutputStream.Flush()
}

function Get-SseEventText {
    param([string]$Event, [object]$Payload)
    $text = "event: $Event`n"
    $text += "data: $(($Payload | ConvertTo-Json -Depth 12 -Compress))`n`n"
    return $text
}

function Get-BearerToken($Request) {
    $header = [string]$Request.Headers['x-api-key']
    if ([string]::IsNullOrWhiteSpace($header)) {
        $authorization = [string]$Request.Headers['Authorization']
        if ($authorization -match '^(?i)Bearer\s+(.+)$') { $header = $Matches[1] }
    }
    return $header
}

function Read-RequestBody($Request) {
    if ($Request.ContentLength64 -lt 0 -or $Request.ContentLength64 -gt $MaxBodyBytes) { throw 'request-too-large' }
    $reader = New-Object IO.StreamReader($Request.InputStream, [Text.Encoding]::UTF8)
    try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
}

try {
    $parent = Split-Path -Parent $LogPath
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    if (Test-Path -LiteralPath $StopFile) { Remove-Item -LiteralPath $StopFile -Force -ErrorAction SilentlyContinue }
    $listener.Start()
    [IO.File]::AppendAllText($LogPath, (([ordered]@{ utc=[DateTime]::UtcNow.ToString('o'); event='started'; bind='127.0.0.1'; port=$Port; model=$Model } | ConvertTo-Json -Compress) + [Environment]::NewLine), (New-Object Text.UTF8Encoding($false)))

    $requestsHandled = 0
    while (($MaxRequests -eq 0 -or $requestsHandled -lt $MaxRequests) -and -not (Test-Path -LiteralPath $StopFile -PathType Leaf)) {
        # GetContext is intentionally synchronous here. The fixture is one
        # request at a time and avoids accumulating uncancelled async waits in
        # Windows PowerShell 5.1. The test cleanup wakes it with /health.
        $context = $listener.GetContext()
        $request = $context.Request
        $path = $request.Url.AbsolutePath
        $method = $request.HttpMethod.ToUpperInvariant()
        $status = 500
        $bodyBytes = 0
        $modelName = ''
        $toolCount = 0
        $errorType = ''
        try {
            if ((Get-BearerToken $request) -ne $ApiKey) {
                $status = 401
                Write-JsonResponse $context $status ([ordered]@{ type='error'; error=[ordered]@{ type='authentication_error'; message='Invalid profile key.' } })
                continue
            }
            if ($method -eq 'GET' -and $path -eq '/health') {
                $status = 200
                Write-JsonResponse $context $status ([ordered]@{ status='ok'; fixture=$true; bind='127.0.0.1' })
                continue
            }
            if ($method -eq 'GET' -and $path -eq '/v1/models') {
                $status = 200
                Write-JsonResponse $context $status ([ordered]@{ data=@([ordered]@{ id=$Model; object='model'; owned_by='fixture' }); object='list' })
                continue
            }
            if ($method -ne 'POST' -or $path -ne '/v1/messages') {
                $status = 404
                Write-JsonResponse $context $status ([ordered]@{ type='error'; error=[ordered]@{ type='not_found_error'; message='Route is not available.' } })
                continue
            }
            $raw = Read-RequestBody $request
            $bodyBytes = [Text.Encoding]::UTF8.GetByteCount($raw)
            $message = $raw | ConvertFrom-Json
            $modelName = [string]$message.model
            if ($modelName -ne $Model) { throw 'model-not-allowed' }
            $toolCount = if ($message.PSObject.Properties.Name -contains 'tools') { @($message.tools).Count } else { 0 }

            $context.Response.StatusCode = 200
            $context.Response.ContentType = 'text/event-stream'
            $context.Response.Headers['Cache-Control'] = 'no-cache'
            $context.Response.KeepAlive = $false
            $events = @(
                (Get-SseEventText 'message_start' ([ordered]@{ type='message_start'; message=[ordered]@{ id='msg_fixture'; type='message'; role='assistant'; model=$Model; content=@(); stop_reason=$null } }))
                (Get-SseEventText 'content_block_start' ([ordered]@{ type='content_block_start'; index=0; content_block=[ordered]@{ type='text'; text='' } }))
                (Get-SseEventText 'content_block_delta' ([ordered]@{ type='content_block_delta'; index=0; delta=[ordered]@{ type='text_delta'; text='fixture-response' } }))
                (Get-SseEventText 'content_block_stop' ([ordered]@{ type='content_block_stop'; index=0 }))
                (Get-SseEventText 'message_delta' ([ordered]@{ type='message_delta'; delta=[ordered]@{ stop_reason='end_turn'; stop_sequence=$null }; usage=[ordered]@{ input_tokens=0; output_tokens=1 } }))
                (Get-SseEventText 'message_stop' ([ordered]@{ type='message_stop' }))
            )
            $allBytes = [Text.Encoding]::UTF8.GetBytes(($events -join ''))
            $context.Response.SendChunked = $false
            $context.Response.ContentLength64 = $allBytes.Length
            foreach ($eventText in $events) {
                $eventBytes = [Text.Encoding]::UTF8.GetBytes($eventText)
                $context.Response.OutputStream.Write($eventBytes, 0, $eventBytes.Length)
                $context.Response.OutputStream.Flush()
            }
            $context.Response.Close()
            $status = 200
        } catch {
            $errorType = $_.Exception.GetType().Name
            $status = if ($_.Exception.Message -eq 'request-too-large') { 413 } elseif ($_.Exception.Message -eq 'model-not-allowed') { 403 } else { 400 }
            try { Write-JsonResponse $context $status ([ordered]@{ type='error'; error=[ordered]@{ type='invalid_request_error'; message='Fixture request rejected.' } }) } catch { }
        } finally {
            Write-FixtureLog $status $method $path $modelName $toolCount $bodyBytes $errorType
            $requestsHandled++
        }
    }
} finally {
    if ($listener.IsListening) { $listener.Stop() }
    $listener.Close()
}
