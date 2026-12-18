# Liga/desliga a Targino FightCade Overlay (servidor local na porta 8765)
$ouvindo = Get-NetTCPConnection -LocalPort 8765 -State Listen -ErrorAction SilentlyContinue
if ($ouvindo) {
  $ouvindo | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }
  Write-Host 'Overlay DESLIGADA.' -ForegroundColor Yellow
} else {
  Start-Process powershell -WindowStyle Hidden -WorkingDirectory $PSScriptRoot -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','.\servidor.ps1'
  Write-Host 'Overlay LIGADA. Abra o OBS e o FightCade.' -ForegroundColor Green
}
Start-Sleep -Seconds 2
