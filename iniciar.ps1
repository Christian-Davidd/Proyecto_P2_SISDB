$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

if (-not (Test-Path -LiteralPath .env)) {
    $generador = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $claves = foreach ($variable in 'MYSQL_ROOT_PASSWORD', 'REPLICA_PASSWORD', 'CATALOGO_PASSWORD') {
            $bytes = New-Object byte[] 16
            $generador.GetBytes($bytes)
            $valor = [BitConverter]::ToString($bytes).Replace('-', '')
            "$variable=$valor"
        }
        New-Item -Path .env -ItemType File -Value ($claves -join "`n") | Out-Null
        Write-Host 'Claves generadas en .env para esta copia del laboratorio.'
    } finally {
        $generador.Dispose()
    }
}

docker compose up -d --wait --wait-timeout 120
if ($LASTEXITCODE -ne 0) { throw 'Revisa los mensajes de Docker Compose.' }
docker compose ps
