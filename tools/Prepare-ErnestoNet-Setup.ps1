#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot "..\installer-output")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function New-CryptoRandomBytes([int]$Length) {
    $bytes = New-Object byte[] $Length
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    return ,$bytes
}

function New-RestPassword {
    $alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
    $bytes = New-CryptoRandomBytes 48
    $chars = New-Object char[] 48
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        $chars[$i] = $alphabet[[int]($bytes[$i] % $alphabet.Length)]
    }
    return -join $chars
}

$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$template10Path = Join-Path $repoRoot "routeros\10-rest-user-template.rsc"
$template18Path = Join-Path $repoRoot "routeros\18-create-local-container-template.rsc"
if (!(Test-Path -LiteralPath $template10Path) -or !(Test-Path -LiteralPath $template18Path)) {
    throw "Templates nao encontrados. Execute este assistente dentro da copia local do repositorio ErnestoNet."
}

Write-Host ""
Write-Host "ERNESTONET — ASSISTENTE LOCAL DE CONFIGURACAO" -ForegroundColor Cyan
Write-Host "Os segredos serao gerados neste computador e gravados somente nos arquivos locais de configuracao."
Write-Host "Nao envie esses arquivos ao GitHub, chat ou terceiros."
Write-Host ""

$phoneInput = Read-Host "Telefone da conta principal (com DDI, somente numeros ou com simbolos)"
$ownerPhone = ($phoneInput -replace "\D", "")
if ($ownerPhone.Length -lt 10 -or $ownerPhone.Length -gt 15) {
    throw "Telefone invalido. Informe o telefone completo com codigo do pais."
}

$imageTag = Read-Host "Tag versionada ja publicada no GHCR (ex.: v1.0.0)"
if ($imageTag -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') {
    throw "Tag invalida. Use vMAJOR.MINOR.PATCH e confirme que a imagem existe no GHCR."
}

$adminCidr = Read-Host "CIDR de administracao WireGuard [10.77.77.0/24]"
if ([string]::IsNullOrWhiteSpace($adminCidr)) { $adminCidr = "10.77.77.0/24" }
$cidrParts = $adminCidr.Split("/")
if ($cidrParts.Count -ne 2 -or $cidrParts[0] -notmatch '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' -or $cidrParts[1] -notmatch '^[0-9]{1,2}$') {
    throw "CIDR IPv4 invalido."
}
$octets = @($cidrParts[0].Split(".") | ForEach-Object { [int]$_ })
$prefixLength = [int]$cidrParts[1]
if ($octets.Count -ne 4 -or ($octets | Where-Object { $_ -lt 0 -or $_ -gt 255 }).Count -gt 0 -or $prefixLength -lt 1 -or $prefixLength -gt 32) {
    throw "Endereco ou prefixo CIDR invalido."
}
$isPrivate = ($octets[0] -eq 10) -or
    ($octets[0] -eq 172 -and $octets[1] -ge 16 -and $octets[1] -le 31) -or
    ($octets[0] -eq 192 -and $octets[1] -eq 168)
if (-not $isPrivate) { throw "Use uma sub-rede privada para a allowlist WireGuard." }

$runtimeApproval = Read-Host "Flash interna com >=64 MiB livres, backup independente verificado e homologacao de desempenho/desgaste concluidas? Digite SIM somente se TODOS forem verdade"
$runtimeEnabled = "NO"
if ($runtimeApproval -ceq "SIM") {
    $confirm = Read-Host "Confirmacao destravadora: digite HABILITAR-CONTAINER-INTERNO para gerar o script com opt-in YES"
    if ($confirm -ceq "HABILITAR-CONTAINER-INTERNO") { $runtimeEnabled = "YES" }
}

$encryptionKey = [Convert]::ToBase64String((New-CryptoRandomBytes 32))
$restPassword = New-RestPassword

$script10 = [System.IO.File]::ReadAllText($template10Path)
$script18 = [System.IO.File]::ReadAllText($template18Path)

$script10 = $script10.Replace("SUBSTITUA-POR-SENHA-ALEATORIA-FORTE", $restPassword)
$script18 = $script18.Replace("ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA", "ghcr.io/nyellenpivettanielsen-dot/ernestonet:$imageTag")
$script18 = $script18.Replace("BASE64_DE_32_BYTES_ALEATORIOS", $encryptionKey)
$script18 = $script18.Replace("TELEFONE_NORMALIZADO_DA_CONTA_OWNER", $ownerPhone)
$script18 = $script18.Replace("SUBSTITUA_POR_SENHA_REST_FORTE", $restPassword)
$script18 = $script18.Replace(':local adminCIDRs "10.77.77.0/24"', ':local adminCIDRs "' + $adminCidr + '"')
$script18 = $script18.Replace(':local enableInternalRuntime "NO"', ':local enableInternalRuntime "' + $runtimeEnabled + '"')

if ($script10.Contains("SUBSTITUA-POR-SENHA-ALEATORIA-FORTE") -or
    $script18.Contains("BASE64_DE_32_BYTES_ALEATORIOS") -or
    $script18.Contains("TELEFONE_NORMALIZADO_DA_CONTA_OWNER") -or
    $script18.Contains("SUBSTITUA_POR_SENHA_REST_FORTE") -or
    $script18.Contains("SUBSTITUA_POR_TAG_PUBLICADA")) {
    throw "Ainda existem placeholders nao substituidos. Nenhum arquivo foi gravado."
}

$fullOutput = [System.IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $fullOutput -Force | Out-Null
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $fullOutput "10-rest-user.local.rsc"), $script10, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $fullOutput "18-create-local-container.local.rsc"), $script18, $utf8NoBom)

Write-Host ""
Write-Host "Arquivos locais criados em: $fullOutput" -ForegroundColor Green
Write-Host "1) Importe 09-rest-certificate-template.rsc somente apos confirmar a rede REST e os diretorios na flash interna."
Write-Host "2) Envie/import 10-rest-user.local.rsc; ele contem a senha REST gerada."
Write-Host "3) Importe 14-export-api-cert-template.rsc para exportar api.crt/api.key."
Write-Host "4) Envie/import 18-create-local-container.local.rsc somente depois de revisar todos os pre-requisitos."
if ($runtimeEnabled -ne "YES") {
    Write-Host "BLOQUEIO mantido: enableInternalRuntime=NO. Nenhum Container sera criado por esse arquivo." -ForegroundColor Yellow
} else {
    Write-Host "Opt-in YES habilitado pelo operador. O script ainda valida espaco, certificados, rede e usuario REST; homologacao fisica continua obrigatoria." -ForegroundColor Yellow
}
Write-Host "Apague os dois arquivos locais com seguranca depois de importados e mantenha os segredos no backup protegido."
Write-Host "A imagem/tag GHCR deve existir e estar publica antes da importacao do script 18."
