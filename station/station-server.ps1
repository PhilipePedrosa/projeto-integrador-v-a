param(
    [string] $KeyPath = (Join-Path $PSScriptRoot 'station.key'),
    [string] $Prefix = 'http://+:80/'
)

$NoncePattern = '^\d{13}\.[A-Za-z0-9_-]{43}$'

function Get-Signature {
    param([string] $Nonce, [byte[]] $Key)

    $hmac = [System.Security.Cryptography.HMACSHA256]::new($Key)

    try {
        $hash = $hmac.ComputeHash([Text.Encoding]::UTF8.GetBytes($Nonce))

        return -join ($hash | ForEach-Object { $_.ToString('x2') })
    } finally {
        $hmac.Dispose()
    }
}

function Get-StationResponse {
    param([string] $Method, [string] $Path, [string] $Nonce, [byte[]] $Key)

    if ($Method -ne 'GET' -or $Path -ne '/challenge') {
        return @{ Status = 404; Body = '' }
    }

    if ($Nonce -cnotmatch $NoncePattern) {
        return @{ Status = 400; Body = '' }
    }

    return @{ Status = 200; Body = Get-Signature -Nonce $Nonce -Key $Key }
}

function Read-StationKey {
    param([string] $Path)

    return [Text.Encoding]::UTF8.GetBytes((Get-Content -Path $Path -Raw).Trim())
}

function Start-StationServer {
    param([string] $Prefix, [byte[]] $Key)

    $listener = [System.Net.HttpListener]::new()
    $listener.Prefixes.Add($Prefix)
    $listener.Start()

    try {
        while ($listener.IsListening) {
            $pending = $listener.GetContextAsync()

            while (-not $pending.AsyncWaitHandle.WaitOne(200)) { }

            $context = $pending.GetAwaiter().GetResult()
            $request = $context.Request
            $response = Get-StationResponse -Method $request.HttpMethod `
                -Path $request.Url.AbsolutePath -Nonce $request.QueryString['nonce'] -Key $Key
            $body = [Text.Encoding]::UTF8.GetBytes($response.Body)

            $context.Response.StatusCode = $response.Status
            $context.Response.ContentType = 'text/plain; charset=utf-8'
            $context.Response.OutputStream.Write($body, 0, $body.Length)
            $context.Response.Close()
        }
    } finally {
        $listener.Close()
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    Start-StationServer -Prefix $Prefix -Key (Read-StationKey -Path $KeyPath)
}
