# Targino FightCade Overlay - instalador
# Baixa o projeto do GitHub, pergunta os caminhos e deixa tudo pronto.
$ErrorActionPreference = 'Stop'
Write-Host ''
Write-Host '=== Instalador Targino FightCade Overlay ===' -ForegroundColor Cyan
Write-Host ''

# 1) Pasta de instalacao
$padrao = 'D:\TarginoFightcadeOverlay'
if (-not (Test-Path 'D:\')) { $padrao = Join-Path $env:USERPROFILE 'TarginoFightcadeOverlay' }
$resposta = Read-Host "Onde instalar? [Enter = $padrao]"
if ([string]::IsNullOrWhiteSpace($resposta)) { $destino = $padrao } else { $destino = $resposta.Trim('"') }

# 2) Pasta do FightCade (tenta achar sozinho)
$candidatos = @('D:\fightcade2','C:\fightcade2','D:\FightCade2','C:\FightCade2',
  (Join-Path $env:USERPROFILE 'fightcade2'), (Join-Path $env:USERPROFILE 'Documents\fightcade2'))
$pastaFC = ''
foreach ($c in $candidatos) { if (Test-Path (Join-Path $c 'emulator\fbneo')) { $pastaFC = $c; break } }
if ($pastaFC) {
  Write-Host "FightCade encontrado em: $pastaFC" -ForegroundColor Green
  $r = Read-Host 'Esta certo? [Enter = sim, ou digite o caminho certo]'
  if (-not [string]::IsNullOrWhiteSpace($r)) { $pastaFC = $r.Trim('"') }
} else {
  $pastaFC = (Read-Host 'Nao achei o FightCade. Digite o caminho da pasta dele (ex.: D:\fightcade2)').Trim('"')
}
if (-not (Test-Path (Join-Path $pastaFC 'emulator\fbneo'))) {
  Write-Host "Aviso: nao achei emulator\fbneo dentro de $pastaFC. Confira o caminho depois no config.json." -ForegroundColor Yellow
}

# 3) Origem dos arquivos: pasta local (ZIP extraido) ou download do GitHub
$origem = $null
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'servidor.ps1'))) {
  $origem = Get-Item $PSScriptRoot
  Write-Host 'Usando os arquivos desta pasta (ZIP extraido).' -ForegroundColor Green
} else {
  $zipUrl = 'https://github.com/timtompel/TarginoFightcadeOverlay/archive/refs/heads/main.zip'
  $zipTmp = Join-Path $env:TEMP 'TarginoFightcadeOverlay-main.zip'
  Write-Host 'Baixando o projeto do GitHub...'
  try {
    Invoke-WebRequest -Uri $zipUrl -OutFile $zipTmp -UseBasicParsing
  } catch {
    Write-Host 'Nao consegui baixar. O repositorio pode estar privado ou sem internet.' -ForegroundColor Red
    Write-Host 'Baixe o ZIP manualmente (Code > Download ZIP), extraia e rode o instalar.ps1 de dentro da pasta extraida.'
    Read-Host 'Pressione Enter para sair'; exit 1
  }
  $extraTmp = Join-Path $env:TEMP 'targino-overlay-instalar'
  if (Test-Path $extraTmp) { Remove-Item $extraTmp -Recurse -Force }
  Expand-Archive -Path $zipTmp -DestinationPath $extraTmp -Force
  $origem = Get-ChildItem $extraTmp -Directory | Select-Object -First 1
}
if (-not (Test-Path $destino)) { New-Item -ItemType Directory -Path $destino -Force | Out-Null }
$configExistente = Join-Path $destino 'config.json'
$temConfig = Test-Path $configExistente
Get-ChildItem $origem.FullName -File | Where-Object { $_.Name -ne 'config.json' -or -not $temConfig } |
  ForEach-Object { Copy-Item $_.FullName (Join-Path $destino $_.Name) -Force }
Write-Host "Arquivos instalados em: $destino" -ForegroundColor Green

# 5) Grava o caminho do FightCade no config.json
$config = @{ porta = 8765; pastaFightcade = $pastaFC }
if ($temConfig) {
  try { $atual = Get-Content $configExistente -Raw | ConvertFrom-Json; $config.porta = $atual.porta } catch {}
}
$config | ConvertTo-Json | Set-Content -Path $configExistente -Encoding ASCII
Write-Host "config.json gravado (FightCade: $pastaFC)"

# 6) OBS: copia o script para a pasta de scripts do OBS, se existir
$scriptsOBS = Join-Path $env:APPDATA 'obs-studio\scripts'
if (Test-Path (Join-Path $env:APPDATA 'obs-studio')) {
  New-Item -ItemType Directory -Force -Path $scriptsOBS | Out-Null
  Copy-Item (Join-Path $destino 'targino-fightcade-overlay-obs.lua') $scriptsOBS -Force
  Write-Host "Script copiado para a pasta de scripts do OBS: $scriptsOBS" -ForegroundColor Green
} else {
  Write-Host 'OBS nao encontrado neste usuario. Instale o OBS e adicione o script manualmente:' -ForegroundColor Yellow
  Write-Host "  Ferramentas > Scripts > + > $destino\targino-fightcade-overlay-obs.lua"
}


# 7) Atalho liga/desliga na area de trabalho
try {
  $ws = New-Object -ComObject WScript.Shell
  $lnk = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Targino FightCade Overlay.lnk'))
  $lnk.TargetPath = 'powershell.exe'
  $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$destino\ligar-desligar.ps1`""
  $lnk.WorkingDirectory = $destino
  $lnk.Description = 'Liga/desliga a Targino FightCade Overlay'
  $lnk.Save()
  Write-Host 'Atalho criado na area de trabalho: Targino FightCade Overlay' -ForegroundColor Green
} catch { Write-Host 'Nao consegui criar o atalho na area de trabalho.' -ForegroundColor Yellow }

Write-Host ''
Write-Host '=== Pronto! ===' -ForegroundColor Cyan
Write-Host 'Falta so ligar no OBS e no FightCade, uma unica vez:'
Write-Host '1) Abra o OBS: Ferramentas > Scripts > + e escolha:'
Write-Host "   $destino\targino-fightcade-overlay-obs.lua"
Write-Host '2) Clique em "Criar fonte na cena atual".'
Write-Host '   Depois disso o OBS liga a overlay sozinho toda vez que abrir.'
Write-Host '3) No FightCade, antes da partida: Video > Fightcade > Save overlay data to files.'
Write-Host ''
Write-Host 'Ligando a overlay e abrindo a demonstracao no navegador...'
Get-NetTCPConnection -LocalPort 8765 -State Listen -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1
Start-Process powershell -WindowStyle Hidden -WorkingDirectory $destino -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','.\servidor.ps1'
Start-Sleep -Seconds 2
Start-Process 'http://localhost:8765/?demo=1'
Read-Host 'Pressione Enter para sair'
