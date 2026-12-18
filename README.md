# Targino FightCade Overlay para OBS

## Instalacao em 1 comando (recomendado)

Abra o PowerShell e cole:

```powershell
irm https://raw.githubusercontent.com/timtompel/TarginoFightcadeOverlay/main/instalar.ps1 | iex
```

O instalador baixa tudo, pergunta onde instalar (Enter = `D:\TarginoFightcadeOverlay`),
acha seu FightCade, configura e copia o script pro OBS. Depois: no OBS,
Ferramentas > Scripts > + escolha `targino-fightcade-overlay-obs.lua` e clique
em "Criar fonte na cena atual". No FightCade, ligue
Video > Fightcade > Save overlay data to files antes da partida.


Overlay que mostra, durante a partida online no FightCade 2:
**nome dos dois jogadores, bandeira do país, rank de cada um (E até S),
personagem (quando o jogo grava) e o placar de vitórias da série (FT)**,
atualizando sozinha, com arte de fundo conforme o jogo (Street Fighter III, Street Fighter II, Street Fighter Alpha, Mortal Kombat,
KOF, Samurai Shodown, Garou, Real Bout, The Last Blade, Vampire Savior,
Marvel vs Capcom e JoJo) e plaquinha temporária de vitória a cada ponto.
Roda só no seu PC, sem instalar nada e sem administrador.

## Instalacao rapida (um comando)

Abra o **PowerShell** e cole:

```powershell
irm https://raw.githubusercontent.com/timtompel/TarginoFightcadeOverlay/main/instalar.ps1 | iex
```

O instalador pergunta onde instalar, procura o FightCade sozinho (e pergunta
o caminho se nao achar), baixa o projeto, grava a configuracao e copia o
script para a pasta de scripts do OBS.

## Como usar (primeira vez)

1. Baixe o projeto: no GitHub, botão verde **Code → Download ZIP**
   (ou baixe o ZIP da versão mais recente em **Releases**, se houver).
   Extraia numa pasta fixa (ex.: `D:\TarginoFightcadeOverlay`).
   Se a pasta extraída tiver outro nome (ex.: `TarginoFightcadeOverlay-main`),
   renomeie para `TarginoFightcadeOverlay`. Não deixe em Downloads.
2. Abra o **PowerShell** e cole este bloco (troque a pasta se extraiu em outro lugar):

   ```powershell
   cd D:\TarginoFightcadeOverlay; powershell -NoProfile -ExecutionPolicy Bypass -File .\servidor.ps1
   ```

   Vai aparecer o endereço da overlay. **Deixe essa janela aberta** durante a live.
   Nas próximas vezes, pode só dar dois cliques em `iniciar-overlay.bat`.
3. Veja a demonstração no navegador: `http://localhost:8765/?demo=1`
4. No **OBS**, o jeito fácil é o script: **Ferramentas → Scripts → +** e escolha
   `targino-fightcade-overlay-obs.lua` desta pasta. Ele liga o servidor sozinho
   junto com o OBS (sem janela do PowerShell) e o botão **"Criar fonte na cena
   atual"** coloca a overlay na cena já configurada (1920×220, no topo).
   Sem o script, o jeito manual é: Fontes → **+** → **Navegador** →
   URL `http://localhost:8765/`, largura **1920**, altura **220**, no topo da cena.
5. No **FightCade**, entre numa partida online. No emulador, abra o menu
   **Video → Fightcade** e ative a opção de **salvar as informações da overlay em arquivos**
   (é a opção feita para streamers). A overlay pega nome e placar automaticamente.

## Se algo não aparecer

- Abra `http://localhost:8765/diagnostico` no navegador. Ele mostra a pasta encontrada
  e todos os arquivos que o FightCade gerou, com o conteúdo de cada um.
- **Pasta não encontrada:** abra `config.json` no Bloco de Notas e coloque o caminho da
  sua instalação do FightCade, por exemplo:
  `"pastaFightcade": "D:\\Fightcade"` (com duas barras). Salve e reinicie o servidor.
- **Nome/placar ok, mas sem rank ou sem personagem:** nem sempre é defeito. O rank
  pode vir como `?` (FightCade sem rank pra mostrar) e o personagem só é gravado
  quando começa uma nova luta dentro da série — em alguns jogos (ex.: KOF98) ele
  nem é gravado. A overlay esconde o campo em vez de mostrar dado da partida
  anterior. Se desconfiar de defeito, copie a página de diagnóstico e mande pro Targino.
- **Porta ocupada:** mude `"porta"` no `config.json` (ex.: 8766) e use a mesma porta no OBS.

## Observações

- O placar é o **da série atual** (ex.: 6 × 4 numa FT10), que é o que o FightCade exporta.
  Total histórico de vitórias da conta não é exposto pelo FightCade.
- A overlay fica invisível fora de partida e aparece quando os nomes chegam.
- Para ver mensagens de status na tela (teste), use `http://localhost:8765/?status=1` no OBS
  temporariamente; na live, use o endereço normal, sem status.
