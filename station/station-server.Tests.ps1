BeforeAll {
    . (Join-Path $PSScriptRoot 'station-server.ps1')

    $Key = [Text.Encoding]::UTF8.GetBytes('shared-station-key')
    $Nonce = '1792630800000.' + ('A' * 43)
}

Describe 'Get-Signature' {
    It 'signs with HMAC-SHA256 in lowercase hexadecimal (RFC 4231, case 2)' {
        $rfcKey = [Text.Encoding]::UTF8.GetBytes('Jefe')

        Get-Signature -Nonce 'what do ya want for nothing?' -Key $rfcKey |
            Should -Be '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843'
    }
}

Describe 'Get-StationResponse' {
    It 'answers the challenge with the signature of the nonce (RN19)' {
        $response = Get-StationResponse -Method 'GET' -Path '/challenge' -Nonce $Nonce -Key $Key

        $response.Status | Should -Be 200
        $response.Body | Should -Be (Get-Signature -Nonce $Nonce -Key $Key)
    }

    It 'refuses a nonce without the timestamp and the 32 random bytes' {
        foreach ($nonce in @($null, '', '123', ('1792630800000.' + ('A' * 42)), ('abc.' + ('A' * 43)))) {
            (Get-StationResponse -Method 'GET' -Path '/challenge' -Nonce $nonce -Key $Key).Status |
                Should -Be 400
        }
    }

    It 'answers 404 to any other request' {
        (Get-StationResponse -Method 'POST' -Path '/challenge' -Nonce $Nonce -Key $Key).Status |
            Should -Be 404
        (Get-StationResponse -Method 'GET' -Path '/' -Nonce $Nonce -Key $Key).Status |
            Should -Be 404
    }
}

Describe 'Read-StationKey' {
    It 'reads the key file without the line break at the end' {
        $path = Join-Path $TestDrive 'station.key'
        Set-Content -Path $path -Value 'shared-station-key'

        Read-StationKey -Path $path | Should -Be $Key
    }
}

Describe 'station-server.ps1' {
    It 'serves the challenge over HTTP' {
        $keyPath = Join-Path $TestDrive 'station.key'
        Set-Content -Path $keyPath -Value 'shared-station-key'
        $port = Get-Random -Minimum 20000 -Maximum 40000
        $script = Join-Path $PSScriptRoot 'station-server.ps1'
        $job = Start-Job -ScriptBlock {
            param($script, $keyPath, $port)

            & $script -KeyPath $keyPath -Prefix "http://localhost:$port/"
        } -ArgumentList $script, $keyPath, $port

        try {
            $body = $null

            foreach ($attempt in 1..50) {
                try {
                    $body = (Invoke-WebRequest -Uri "http://localhost:$port/challenge?nonce=$Nonce" -TimeoutSec 1 -NoProxy).Content

                    break
                } catch {
                    Start-Sleep -Milliseconds 200
                }
            }

            $body | Should -Be (Get-Signature -Nonce $Nonce -Key $Key)
        } finally {
            Stop-Job $job
            Remove-Job $job -Force
        }
    }
}
