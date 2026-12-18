# Targino FightCade Overlay - servidor local (PowerShell 5.1, sem administrador)
# Le os arquivos .txt que o FightCade salva para streamers e serve a overlay
# em http://localhost:8765/ para adicionar no OBS como fonte de navegador.

$ErrorActionPreference = 'Continue'
$PastaScript = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $PastaScript) { $PastaScript = (Get-Location).Path }

$Porta = 8765
$PastaConfigurada = ''
$ArquivoConfig = Join-Path $PastaScript 'config.json'
if (Test-Path $ArquivoConfig) {
    try {
        $cfg = Get-Content $ArquivoConfig -Raw | ConvertFrom-Json
        if ($cfg.porta) { $Porta = [int]$cfg.porta }
        if ($cfg.pastaFightcade) { $PastaConfigurada = [string]$cfg.pastaFightcade }
    } catch {
        Write-Host 'Aviso: config.json invalido, usando padroes.' -ForegroundColor Yellow
    }
}

function Ler-Imagem {
    param([string]$Caminho)
    $brutos = [System.IO.File]::ReadAllBytes($Caminho)
    # Imagem de verdade comeca com a assinatura do formato (JPEG ou PNG).
    if ($brutos.Length -ge 2 -and $brutos[0] -eq 0xFF -and $brutos[1] -eq 0xD8) { return $brutos }
    if ($brutos.Length -ge 4 -and $brutos[0] -eq 0x89 -and $brutos[1] -eq 0x50 -and $brutos[2] -eq 0x4E -and $brutos[3] -eq 0x47) { return $brutos }
    # Copias baixadas do GitHub podem vir como texto base64 da imagem.
    # Nesse caso decodifica antes de entregar, para a arte abrir no OBS.
    try {
        $texto = [System.Text.Encoding]::ASCII.GetString($brutos).Trim()
        return [System.Convert]::FromBase64String($texto)
    } catch {
        return $brutos
    }
}

function Encontrar-PastaOverlay {
    $bases = @()
    if ($PastaConfigurada) { $bases += $PastaConfigurada }
    foreach ($letra in @('C','D','E','F')) {
        $bases += ($letra + ':\Fightcade')
        $bases += ($letra + ':\FightCade2')
        $bases += ($letra + ':\Games\Fightcade')
    }
    $bases += (Join-Path $env:USERPROFILE 'Fightcade')
    $bases += (Join-Path $env:USERPROFILE 'Desktop\Fightcade')
    $bases += (Join-Path $env:USERPROFILE 'Documents\Fightcade')
    $bases += (Join-Path $env:LOCALAPPDATA 'Programs\Fightcade')
    $bases += 'C:\Program Files\Fightcade'
    $bases += 'C:\Program Files (x86)\Fightcade'

    foreach ($base in $bases) {
        if (-not $base) { continue }
        $candidatas = @(
            (Join-Path $base 'emulator\fbneo\fightcade'),
            (Join-Path $base 'emulator\flycast\fightcade'),
            $base
        )
        foreach ($pasta in $candidatas) {
            if ((Test-Path (Join-Path $pasta 'p1name.txt')) -or
                (Test-Path (Join-Path $pasta 'p2name.txt'))) {
                return $pasta
            }
        }
    }
    # Instalacao existe mas a primeira partida ainda nao gerou os arquivos
    foreach ($base in $bases) {
        if (-not $base) { continue }
        $pasta = Join-Path $base 'emulator\fbneo\fightcade'
        if (Test-Path $pasta) { return $pasta }
        if (Test-Path (Join-Path $base 'emulator\fbneo')) { return $pasta }
    }
    return ''
}

function Ler-Primeiro($Pasta, $Nomes) {
    if (-not $Pasta) { return '' }
    foreach ($nome in $Nomes) {
        $caminho = Join-Path $Pasta $nome
        if (Test-Path $caminho) {
            try {
                $texto = (Get-Content $caminho -Raw -ErrorAction Stop)
                if ($null -ne $texto) {
                    $texto = $texto.Trim()
                    if ($texto) { return $texto }
                }
            } catch { }
        }
    }
    return ''
}

function Emulador-Aberto {
    $proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'fcade|fbneo|flycast|snes9x|ggpofba' } | Select-Object -First 1
    return [bool]$proc
}

function Montar-Estado {
    $pasta = Encontrar-PastaOverlay
    $nome1 = Ler-Primeiro $pasta @('p1name.txt','player1name.txt','p1.txt')
    $nome2 = Ler-Primeiro $pasta @('p2name.txt','player2name.txt','p2.txt')
    $score1 = Ler-Primeiro $pasta @('p1score.txt','player1score.txt','score1.txt')
    $score2 = Ler-Primeiro $pasta @('p2score.txt','player2score.txt','score2.txt')
    $rank1 = Ler-Primeiro $pasta @('p1rank.txt','rank1.txt','p1_rank.txt','player1rank.txt','rankp1.txt')
    $rank2 = Ler-Primeiro $pasta @('p2rank.txt','rank2.txt','p2_rank.txt','player2rank.txt','rankp2.txt')
    $formato = Ler-Primeiro $pasta @('vs.txt','format.txt','formato.txt')
    $jogo = Ler-Primeiro $pasta @('game.txt')
    $personagem1 = Ler-Primeiro $pasta @('p1character.txt')
    $personagem2 = Ler-Primeiro $pasta @('p2character.txt')
    if ($pasta) {
        foreach ($lado in @(@('p1name.txt','p1character.txt','personagem1'), @('p2name.txt','p2character.txt','personagem2'))) {
            $arqNome = Join-Path $pasta $lado[0]
            $arqPers = Join-Path $pasta $lado[1]
            if ((Test-Path $arqNome) -and (Test-Path $arqPers)) {
                $dif = ((Get-Item $arqNome).LastWriteTime - (Get-Item $arqPers).LastWriteTime).TotalSeconds
                if ($dif -gt 10) { Set-Variable -Name $lado[2] -Value '' }
            }
        }
    }
    $pais1 = Ler-Primeiro $pasta @('p1country.txt')
    $pais2 = Ler-Primeiro $pasta @('p2country.txt')
    $bandeira1 = ''
    $bandeira2 = ''
    if ($pasta) {
        $arqBand1 = Join-Path $pasta 'p1country.png'
        $arqBand2 = Join-Path $pasta 'p2country.png'
        if (Test-Path $arqBand1) { $bandeira1 = [string](Get-Item $arqBand1).LastWriteTime.Ticks }
        if (Test-Path $arqBand2) { $bandeira2 = [string](Get-Item $arqBand2).LastWriteTime.Ticks }
    }
    $partidaId = Ler-Primeiro $pasta @('gamequark.txt')
    $iniciada = Ler-Primeiro $pasta @('started.inf')
    $emPartida = ($nome1 -or $nome2) -and ($iniciada -ne '0') -and (Emulador-Aberto)
    if (-not $score1) { $score1 = '0' }
    if (-not $score2) { $score2 = '0' }
    if (-not $formato) { $formato = 'FightCade' }

    if (-not $pasta) {
        $status = 'Pasta do FightCade nao encontrada. Veja o LEIA-ME (config.json).'
    } elseif (-not $nome1 -and -not $nome2) {
        $status = 'Aguardando partida... Ative Video > Fightcade > salvar overlay no emulador.'
    } elseif (-not $rank1 -and -not $rank2) {
        $status = 'Partida detectada. Rank ainda nao veio nos arquivos - abra /diagnostico.'
    } else {
        $status = 'Overlay ligada ao FightCade.'
    }

    return [ordered]@{
        nome1 = $nome1; nome2 = $nome2
        score1 = $score1; score2 = $score2
        rank1 = $rank1; rank2 = $rank2
        personagem1 = $personagem1; personagem2 = $personagem2
        pais1 = $pais1; pais2 = $pais2
        bandeira1 = $bandeira1; bandeira2 = $bandeira2
        formato = $formato; jogo = $jogo; status = $status; pasta = $pasta
        emPartida = [bool]$emPartida; partidaId = $partidaId
    }
}

function Montar-Diagnostico {
    $pasta = Encontrar-PastaOverlay
    $linhas = @()
    $linhas += 'TARGINO FIGHTCADE OVERLAY - DIAGNOSTICO'
    $linhas += ''
    if (-not $pasta) {
        $linhas += 'Pasta do FightCade NAO encontrada nos locais comuns.'
        $linhas += 'Abra config.json e coloque em "pastaFightcade" o caminho da sua instalacao,'
        $linhas += 'exemplo: "D:\\Fightcade"  (use duas barras invertidas).'
        $linhas += 'Depois feche e abra o servidor de novo.'
        return ($linhas -join "`r`n")
    }
    $linhas += ('Pasta dos arquivos da overlay: ' + $pasta)
    $linhas += ''
    $arquivos = Get-ChildItem $pasta -Filter '*.txt' -ErrorAction SilentlyContinue | Sort-Object Name
    if (-not $arquivos) {
        $linhas += 'Nenhum arquivo .txt aqui ainda.'
        $linhas += 'Entre numa partida online com a opcao de salvar overlay ativada'
        $linhas += '(menu Video > Fightcade do emulador) e recarregue esta pagina.'
    } else {
        foreach ($arq in $arquivos) {
            $conteudo = ''
            try { $conteudo = ((Get-Content $arq.FullName -Raw).Trim()) } catch { }
            if ($conteudo.Length -gt 120) { $conteudo = $conteudo.Substring(0,120) + '...' }
            $linhas += ($arq.Name + ' = ' + $conteudo)
        }
    }
    $linhas += ''
    $linhas += 'Se o rank nao aparecer na overlay, copie esta pagina inteira e mande pro Targino.'
    return ($linhas -join "`r`n")
}

$ArquivoModelo = Join-Path $PastaScript 'overlay-modelo.txt'
$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $Porta)
try {
    $listener.Start()
} catch {
    Write-Host ('ERRO: nao consegui abrir a porta ' + $Porta + '. Outro programa usando? Mude "porta" no config.json.') -ForegroundColor Red
    Write-Host $_.Exception.Message
    return
}

Write-Host ''
Write-Host '=== Targino FightCade Overlay ===' -ForegroundColor Cyan
Write-Host ('Overlay (OBS):  http://localhost:' + $Porta + '/')
Write-Host ('Demonstracao:   http://localhost:' + $Porta + '/?demo=1')
Write-Host ('Diagnostico:    http://localhost:' + $Porta + '/diagnostico')
$pastaInicial = Encontrar-PastaOverlay
if ($pastaInicial) {
    Write-Host ('FightCade:      ' + $pastaInicial) -ForegroundColor Green
} else {
    Write-Host 'FightCade:      pasta ainda nao encontrada (veja o LEIA-ME)' -ForegroundColor Yellow
}
Write-Host 'Deixe esta janela aberta durante a live. Ctrl+C para parar.'
Write-Host ''

while ($true) {
    $cliente = $null
    try {
        $cliente = $listener.AcceptTcpClient()
        $cliente.ReceiveTimeout = 3000
        $cliente.SendTimeout = 15000
        $stream = $cliente.GetStream()
        $leitor = New-Object System.IO.StreamReader($stream)
        $linha = $leitor.ReadLine()
        if (-not $linha) { $cliente.Close(); continue }
        while ($true) {
            $cab = $leitor.ReadLine()
            if (-not $cab) { break }
        }
        $partes = $linha.Split(' ')
        $caminho = '/'
        if ($partes.Length -ge 2) { $caminho = $partes[1] }
        $rota = ($caminho -split '\?')[0]

        $bytes = $null
        if ($rota -eq '/estado.json') {
            $corpo = (Montar-Estado | ConvertTo-Json -Compress)
            $tipo = 'application/json; charset=utf-8'
        } elseif ($rota -eq '/diagnostico') {
            $corpo = Montar-Diagnostico
            $tipo = 'text/plain; charset=utf-8'
        } elseif ($rota -match '^/tema-(sf3|mk|kof|samsho|sf2|garou|vsav|mvc|jojo|sfa|lastblade|realbout)\.jpg$') {
            $caminhoTema = Join-Path $PastaScript ($rota.TrimStart('/'))
            if (Test-Path $caminhoTema) {
                $bytes = Ler-Imagem $caminhoTema
                $tipo = 'image/jpeg'
            } else {
                $corpo = 'sem tema'
                $tipo = 'text/plain; charset=utf-8'
            }
        } elseif ($rota -match '^/rank-[EDCBAS]\.png$') {
            $caminhoRank = Join-Path $PastaScript ($rota.TrimStart('/'))
            if (Test-Path $caminhoRank) {
                $bytes = Ler-Imagem $caminhoRank
                $tipo = 'image/png'
            } else {
                $corpo = 'sem rank'
                $tipo = 'text/plain; charset=utf-8'
            }
        } elseif ($rota -eq '/bandeira1.png' -or $rota -eq '/bandeira2.png') {
            $pastaBand = Encontrar-PastaOverlay
            $nomeBand = 'p1country.png'
            if ($rota -eq '/bandeira2.png') { $nomeBand = 'p2country.png' }
            $caminhoBand = ''
            if ($pastaBand) { $caminhoBand = Join-Path $pastaBand $nomeBand }
            if ($caminhoBand -and (Test-Path $caminhoBand)) {
                $bytes = [System.IO.File]::ReadAllBytes($caminhoBand)
                $tipo = 'image/png'
            } else {
                $corpo = 'sem bandeira'
                $tipo = 'text/plain; charset=utf-8'
            }
        } else {
            $corpo = Get-Content $ArquivoModelo -Raw -Encoding UTF8
            $tipo = 'text/html; charset=utf-8'
        }

        if ($null -eq $bytes) { $bytes = [System.Text.Encoding]::UTF8.GetBytes($corpo) }
        $cabecalho = "HTTP/1.1 200 OK`r`nContent-Type: $tipo`r`nContent-Length: $($bytes.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
        $bytesCab = [System.Text.Encoding]::ASCII.GetBytes($cabecalho)
        $stream.Write($bytesCab, 0, $bytesCab.Length)
        $pos = 0
        while ($pos -lt $bytes.Length) {
            $pedaco = [Math]::Min(16384, $bytes.Length - $pos)
            $stream.Write($bytes, $pos, $pedaco)
            $pos += $pedaco
        }
        $stream.Flush()
        $stream.Close()
    } catch {
        # conexao caiu no meio: segue o jogo
    } finally {
        if ($cliente) { try { $cliente.Close() } catch { } }
    }
}
