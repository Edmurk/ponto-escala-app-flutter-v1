# Prepara as pastas de componentes do Flutter usando juncoes locais do Windows.
# Isso permite compilar sem alterar configuracoes do sistema operacional.
$ErrorActionPreference = 'Stop'
$raizProjeto = Split-Path -Parent $PSScriptRoot
$arquivoComponentes = Join-Path $raizProjeto '.flutter-plugins-dependencies'
if (Test-Path -LiteralPath $arquivoComponentes) {
    $componentes = Get-Content -LiteralPath $arquivoComponentes -Raw | ConvertFrom-Json
    $pastaVinculos = Join-Path $raizProjeto 'windows\flutter\ephemeral\.plugin_symlinks'
    New-Item -ItemType Directory -Path $pastaVinculos -Force | Out-Null
    foreach ($componente in $componentes.plugins.windows) {
        $caminhoVinculo = Join-Path $pastaVinculos $componente.name
        $destino = [IO.Path]::GetFullPath($componente.path)
        if (-not (Test-Path -LiteralPath $caminhoVinculo)) {
            New-Item -ItemType Junction -Path $caminhoVinculo -Target $destino | Out-Null
        }
    }
}
