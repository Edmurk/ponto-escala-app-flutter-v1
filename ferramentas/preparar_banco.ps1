[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$raizProjeto = Split-Path -Parent $PSScriptRoot
& (Join-Path $PSScriptRoot 'preparar_componentes_windows.ps1')
$arquivoConfiguracao = Join-Path $raizProjeto 'Credenciais\banco.local.json'
if (-not (Test-Path -LiteralPath $arquivoConfiguracao)) {
    throw 'Crie Credenciais/banco.local.json usando configuracao/banco.exemplo.json.'
}
$configuracao = Get-Content -LiteralPath $arquivoConfiguracao -Raw | ConvertFrom-Json

function Testar-Porta {
    $cliente = New-Object Net.Sockets.TcpClient
    try {
        $tentativa = $cliente.BeginConnect($configuracao.BANCO_SERVIDOR, [int]$configuracao.BANCO_PORTA, $null, $null)
        if (-not $tentativa.AsyncWaitHandle.WaitOne(500)) { return $false }
        $cliente.EndConnect($tentativa)
        return $true
    } catch { return $false }
    finally { $cliente.Dispose() }
}

$executavelBanco = @('D:\xampp\mysql\bin\mysqld.exe', 'C:\xampp\mysql\bin\mysqld.exe') |
    Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not (Testar-Porta)) {
    if (-not $executavelBanco -or $configuracao.BANCO_SERVIDOR -notin @('127.0.0.1','localhost')) {
        throw 'Inicie o MySQL no computador configurado antes de executar o aplicativo.'
    }
    $pastaBanco = Split-Path -Parent $executavelBanco
    $arquivoIni = Join-Path $pastaBanco 'my.ini'
    Write-Host 'Iniciando MySQL...'
    $processo = Start-Process -FilePath $executavelBanco -ArgumentList @("--defaults-file=`"$arquivoIni`"", '--standalone') `
        -WorkingDirectory $pastaBanco -WindowStyle Hidden -PassThru
    $limite = [DateTime]::UtcNow.AddSeconds(40)
    while (-not (Testar-Porta)) {
        if ($processo.HasExited -or [DateTime]::UtcNow -gt $limite) { throw 'O MySQL nao iniciou. Confira o painel do XAMPP.' }
        Start-Sleep -Milliseconds 300
    }
}

if ($executavelBanco) {
    $clienteMysql = Join-Path (Split-Path -Parent $executavelBanco) 'mysql.exe'
    $senhaAnterior = $env:MYSQL_PWD
    try {
        $env:MYSQL_PWD = $configuracao.BANCO_SENHA
        & $clienteMysql --no-defaults --protocol=TCP "--host=$($configuracao.BANCO_SERVIDOR)" `
            "--port=$($configuracao.BANCO_PORTA)" "--user=$($configuracao.BANCO_USUARIO)" `
            "--database=$($configuracao.BANCO_NOME)" --connect-timeout=5 `
            --execute='SELECT id,nome,perfil FROM usuarios LIMIT 0; SELECT id,registrado_em FROM pontos LIMIT 0; SELECT id,inicio_intervalo,fim_intervalo FROM escalas LIMIT 0;'
        if ($LASTEXITCODE -ne 0) { throw 'Falha no acesso ao banco. Confira Credenciais/banco.local.json e o esquema em banco/.' }
    } finally { $env:MYSQL_PWD = $senhaAnterior }
}
$configuracaoVsCode = Get-Content -LiteralPath (Join-Path $raizProjeto '.vscode\settings.json') -Raw | ConvertFrom-Json
$executavelDart = Join-Path $configuracaoVsCode.'dart.sdkPath' 'bin\dart.exe'
if (-not (Test-Path -LiteralPath $executavelDart)) {
    $comandoDart = Get-Command dart -ErrorAction SilentlyContinue
    if (-not $comandoDart) { throw 'Configure o SDK Dart no VS Code antes de migrar as senhas.' }
    $executavelDart = $comandoDart.Source
}
Push-Location -LiteralPath $raizProjeto
try {
    & $executavelDart run ferramentas/migrar_senhas.dart $arquivoConfiguracao
    if ($LASTEXITCODE -ne 0) { throw 'A migração das senhas falhou. O aplicativo não foi iniciado.' }
} finally { Pop-Location }
Write-Host 'Banco pronto. O aplicativo acessa o MySQL diretamente, com senhas bcrypt.'
