# =============================================================
#  pasta-shader  -  launcher con menu
#
#  I profili sono per memoria video: 24, 16, 12, 8 e 6 GB.
#  Ogni profilo imposta i tetti di memoria giusti per quella
#  scheda e la risoluzione interna che ci sta sopra.
#
#  ATTENZIONE, onesta': il profilo 8 GB e' quello MISURATO
#  (4 -> 21 fps su una RTX 3060 Ti). Gli altri sono derivati in
#  proporzione e non sono stati provati: prendili come punto di
#  partenza da correggere, non come numeri verificati.
#
#  Uso:
#    PASTA.cmd                      menu
#    PASTA.cmd -Profilo 4           un profilo, senza menu
#    PASTA.cmd -Profilo 4 -NoStart  mostra il comando, non lancia
#    PASTA.cmd -Prepara             prepara shader e pipeline ed esce
# =============================================================
param(
    [string]$Profilo = '',
    [switch]$NoStart,
    [switch]$Prepara
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

# ---------------- configurazione ----------------
$conf = @{ Victory = ''; Gioco = ''; VictoryHome = ''; Streamline = ''; FidelityFx = ''; Fps = '30'; Autopilot = '1'; Profilo = '4' }
$ini = Join-Path $here 'pasta.ini'
if (Test-Path $ini) {
    foreach ($riga in Get-Content $ini) {
        $r = $riga.Trim()
        if (-not $r -or $r.StartsWith('#') -or $r.StartsWith(';')) { continue }
        if ($r -match '^\s*([^=]+?)\s*=\s*(.*)$') {
            $k = $Matches[1].Trim(); $v = $Matches[2].Trim().Trim('"')
            if ($conf.ContainsKey($k)) { $conf[$k] = $v }
        }
    }
}

# ---------------- percorsi ----------------
function Primo([string[]]$c) { foreach ($x in $c) { if ($x -and (Test-Path $x)) { return $x } } return $null }

$gioco = Primo @($conf.Gioco, (Join-Path $here 'game_scarlett_master.exe'),
    (Get-ChildItem $here -Filter '*_scarlett_master.exe' -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName))
$vic = Primo @($conf.Victory, (Join-Path $here 'victory.exe'),
    (Join-Path $here '..\Broadside-RT\target\release\victory.exe'))
$streamline = Primo @($conf.Streamline, (Join-Path $here 'nvidia-sdk\Streamline\bin\x64'),
    (Join-Path $here '..\Broadside-RT\nvidia-sdk\Streamline\bin\x64'))
$fidelityfx = Primo @($conf.FidelityFx, (Join-Path $here 'amd-sdk\FidelityFX\bin'), (Join-Path $here 'fidelityfx'))
$dati = Primo @($conf.VictoryHome, (Join-Path $here 'victory-data'), (Join-Path $env:LOCALAPPDATA 'victory'))

# ---------------- protezioni ----------------
function Esci([string]$t) { Write-Host ''; Write-Host $t; Write-Host ''; exit 1 }

$gia = Get-Process victory -ErrorAction SilentlyContinue
if ($gia) {
    Esci @"
ATTENZIONE: il gioco risulta gia' aperto (PID $($gia[0].Id)).

Due copie insieme esauriscono RAM e memoria video: il quadro diventa
nero e gli fps crollano.  Chiudi il gioco dal suo menu, poi rilancia.
"@
}
if (-not $gioco) { Esci @"
MANCA l'eseguibile del gioco.

Metti questo launcher nella cartella che contiene l'eseguibile del
titolo, oppure indica il percorso in pasta.ini:

    Gioco = D:\Games\MiaCopia\game_scarlett_master.exe
"@ }
if (-not $vic) { Esci @"
MANCA victory.exe.

O lo metti accanto a questo launcher (pacchetto pronto), oppure lo
compili da Broadside-RT:

    git clone https://github.com/Kemerd/Broadside-RT
    cd Broadside-RT
    cargo build --release

e poi in pasta.ini:   Victory = ...\Broadside-RT\target\release\victory.exe
"@ }

# ---------------- i profili ----------------
# Tetti in MB: texture sulla scheda, copie in RAM, percentuale del budget.
# Risoluzione: --series-s (720p interno) o --series-x (1440p), con il modo DLSS.
$profili = [ordered]@{
    '1' = @{ Vram='24 GB'; Nome='1440p + DLSS Quality';      Scena=@('--res','1440','--dlss','quality');                 Budget='14000'; Soft='6000'; Room='88'; Misura='stimato' }
    '2' = @{ Vram='16 GB'; Nome='1440p + DLSS Balanced';     Scena=@('--res','1440','--dlss','balanced');                Budget='9000';  Soft='4000'; Room='86'; Misura='stimato' }
    '3' = @{ Vram='12 GB'; Nome='1440p + DLSS Performance';  Scena=@('--res','1440','--dlss','performance');             Budget='6500';  Soft='3000'; Room='84'; Misura='stimato' }
    '4' = @{ Vram=' 8 GB'; Nome='720p + DLSS Quality';       Scena=@('--series-s','--dlss','quality');                   Budget='4200';  Soft='2000'; Room='78'; Misura='MISURATO' }
    '5' = @{ Vram=' 6 GB'; Nome='540p + DLSS Performance';   Scena=@('--series-s','--dlss','performance','--set','VICTORY_MENU_S_RES=540'); Budget='2400'; Soft='1200'; Room='70'; Misura='stimato' }
    '6' = @{ Vram='   -  '; Nome='Diagnostica (720p + F2/F3)'; Scena=@('--series-s','--dlss','quality');                 Budget='4200';  Soft='2000'; Room='78'; Misura='strumenti' }
}

$ultima = Join-Path $here 'pasta-ultima.txt'
$prec = if ($profili.Contains($conf.Profilo)) { $conf.Profilo } else { '4' }
if (Test-Path $ultima) { $l = (Get-Content $ultima -Raw).Trim(); if ($profili.Contains($l)) { $prec = $l } }

function MostraMenu {
    Clear-Host
    Write-Host '=============================================================='
    Write-Host '    pasta-shader  -  launcher'
    Write-Host '=============================================================='
    Write-Host ''
    Write-Host '    Scegli in base alla memoria video della tua scheda:'
    Write-Host ''
    foreach ($k in $profili.Keys) {
        $p = $profili[$k]
        $marca = if ($p.Misura -eq 'MISURATO') { ' <= misurato' } elseif ($p.Misura -eq 'stimato') { '    (stima)' } else { '' }
        Write-Host ("   {0}   {1}   {2,-30}{3}" -f $k, $p.Vram, $p.Nome, $marca)
    }
    Write-Host ''
    Write-Host '   P   Prepara shader e pipeline (5-25 minuti, una volta)'
    Write-Host ''
    Write-Host "   Invio = ultima scelta usata [$prec]"
    Write-Host ''
}

# ---------------- preparazione ----------------
function Prepara {
    Clear-Host
    Write-Host '=============================================================='
    Write-Host '    Preparazione: shader e pipeline'
    Write-Host '=============================================================='
    Write-Host ''
    Write-Host '  Serve a togliere gli scatti. Il gioco traduce i suoi programmi'
    Write-Host '  per la scheda mentre gioca: la prima volta che incontra un'
    Write-Host '  effetto nuovo si ferma a compilarlo, e si vedono dei blocchi'
    Write-Host '  da 100-200 ms. Qui li compiliamo tutti prima.'
    Write-Host ''
    Write-Host '  Cosa fa, in due parti:'
    Write-Host '   1. traduce gli shader (circa 26.900): 1-2 minuti'
    Write-Host '   2. costruisce le pipeline usate dalle run precedenti:'
    Write-Host '      da pochi minuti fino a 25, secondo la scheda'
    Write-Host ''
    Write-Host '  Va rifatta: dopo un aggiornamento del driver NVIDIA, e dopo'
    Write-Host '  la prima mezz''ora di gioco (per fissare le pipeline nuove).'
    Write-Host '  Si puo interrompere con CTRL+C: riprende da dove era.'
    Write-Host ''
    Read-Host '  Premi Invio per iniziare (o CTRL+C per annullare)'
    Write-Host ''
    $jobs = [Math]::Max(2, [Environment]::ProcessorCount - 4)
    if ($NoStart) {
        Write-Host ''
        Write-Host ("Comando: `"" + $vic + "`" preload --jobs $jobs " + (Split-Path -Parent $gioco))
        Write-Host ''
        return
    }
    if ($dati) { $env:VICTORY_HOME = $dati }
    if ($streamline) { $env:VICTORY_STREAMLINE_DIR = $streamline }
    & $vic preload --jobs $jobs (Split-Path -Parent $gioco)
    Write-Host ''
    if ($LASTEXITCODE -eq 0) { Write-Host '  Preparazione finita.' -ForegroundColor Green } else { Write-Host '  Preparazione non completata: puoi rilanciarla da qui.' -ForegroundColor Yellow }
    Write-Host ''
    Read-Host '  Premi Invio per tornare al menu'
}

if ($Prepara) { Prepara; exit 0 }

# ---------------- scelta ----------------
$scelta = $Profilo
while ($true) {
    if (-not $scelta) {
        MostraMenu
        $r = Read-Host 'Scelta'
        if ([string]::IsNullOrWhiteSpace($r)) { $r = $prec }
        $scelta = $r.Trim().ToUpper()
    }
    if ($scelta -eq 'P') { Prepara; $scelta = ''; continue }
    if ($profili.Contains($scelta)) { break }
    Write-Host ''; Write-Host 'Scelta non valida: 1, 2, 3, 4, 5, 6 oppure P.'
    Start-Sleep -Seconds 2
    $scelta = ''
}
$p = $profili[$scelta]
if (-not $NoStart) { Set-Content -Path $ultima -Value $scelta -Encoding ASCII }

# ---------------- switch comuni ----------------
$comune = @(
    '--fps', ($conf.Fps), '--no-framegen-ready', '--no-ray-reconstruction'
    '--set', ('VICTORY_TEXTURE_BUDGET_MB=' + $p.Budget)
    '--set', ('VICTORY_TEXTURE_SOFT_MB=' + $p.Soft)
    '--set', ('VICTORY_TEXTURE_ROOM_PERCENT=' + $p.Room)
    '--set', 'VICTORY_TEXTURE_KEEP=0'
    # su ogni scheda: cio' che costa memoria video e non serve a niente qui
    '--set', 'VICTORY_FRAMEGEN=0', '--set', 'VICTORY_MFG_UNLOCKER=0'
    '--set', 'VICTORY_DLSS_RR=0', '--set', 'VICTORY_HDR=0'
    '--set', 'VICTORY_BVH_BUILDER=0', '--set', 'VICTORY_RT_NATIVE=0', '--set', 'VICTORY_RT_HW=0'
    # sottomissione: preset da foxhound v0.8.2 (commit 56a3241)
    '--set', 'VICTORY_SUBMIT_SPLIT=1', '--set', 'VICTORY_ASK_FIRST=1', '--set', 'VICTORY_OFF_LINE=1'
    '--set', 'VICTORY_STORE_BESIDE=1', '--set', 'VICTORY_FAULT_UNLOCKED=1', '--set', 'VICTORY_GUARD_HOT=50'
)
$extra = if ($scelta -eq '6') { @('--set','VICTORY_ADVISOR=1','--set','VICTORY_STAGE_TIMES=2','--set','VICTORY_RELAY_TIMING=1','--set','VICTORY_PANEL=1') } else { @() }

if ($dati)       { $env:VICTORY_HOME = $dati }
if ($streamline) { $env:VICTORY_STREAMLINE_DIR = $streamline }
if ($fidelityfx) { $env:VICTORY_FIDELITYFX_DIR = $fidelityfx }
if ($conf.Autopilot -eq '1') { $env:VICTORY_AUTOPILOT = '1' }

$argomenti = @('play', $gioco) + $p.Scena + $comune + $extra

if ($NoStart) {
    Write-Host ''
    Write-Host "Profilo: $($p.Vram)  $($p.Nome)  [$($p.Misura)]"
    Write-Host "Tetti:   texture $($p.Budget) MB, copie $($p.Soft) MB, linea $($p.Room)%"
    Write-Host "Gioco:   $gioco"
    Write-Host "Layer:   $vic"
    Write-Host "Dati:    $dati"
    Write-Host ''
    Write-Host ('Comando: "' + $vic + '" ' + ($argomenti -join ' '))
    Write-Host ''
    exit 0
}

# ---------------- avvio ----------------
Clear-Host
Write-Host ''
Write-Host "  Profilo: $($p.Vram)  $($p.Nome)"
if ($p.Misura -eq 'stimato') { Write-Host '  (stima: non misurato su questa classe di scheda)' -ForegroundColor Yellow }
Write-Host ''
Write-Host '  Prima di giocare chiudi browser, Discord e OBS.'
Write-Host '  Alla schermata di caricamento premi INVIO.'
Write-Host '  In gioco:  F1 menu   F2 cosa limita gli fps   F3 statistiche'
Write-Host ''
if (-not (Test-Path (Join-Path $dati 'cache'))) {
    Write-Host '  Prima volta su questa macchina: conviene la voce P del menu,' -ForegroundColor Yellow
    Write-Host '  che prepara shader e pipeline e toglie gli scatti.' -ForegroundColor Yellow
    Write-Host ''
}
Write-Host '  Avvio in corso...'
Write-Host ''

Set-Location (Split-Path -Parent $gioco)
& $vic @argomenti
$codice = $LASTEXITCODE
if ($codice -ne 0) {
    Write-Host ''
    Write-Host "  Il gioco e' uscito con codice $codice."
    if ($dati) { Write-Host "  Log: $(Join-Path $dati 'logs')" }
    Write-Host ''
}
exit $codice
