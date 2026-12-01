# =============================================================
#  pasta-shader  -  menu launcher for VIctory-family layers
#
#  Profiles are by video-memory class, not by card: 24, 16, 12,
#  8 and 6 GB, plus a diagnostics entry.
#
#  Honest note: the 8 GB profile is the MEASURED one (4 -> 21 fps
#  on an RTX 3060 Ti). The others are derived in proportion and
#  have not been tried: take them as a starting point.
#
#  Usage:
#    PASTA.cmd                          menu
#    PASTA.cmd -Profilo 4               one profile, no menu
#    PASTA.cmd -Profilo 4 -NoStart      print the command, do not launch
#    PASTA.cmd -Prepara                 prepare shaders and pipelines, exit
#    PASTA.cmd -Lingua en               force a language (it / en)
# =============================================================
param(
    [string]$Profilo = '',
    [switch]$NoStart,
    [switch]$Prepara,
    [switch]$Tutto,
    [switch]$SaltaPreparazione,
    [string]$Lingua = ''
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

# ---------------- configuration ----------------
$conf = @{ Victory = ''; Gioco = ''; VictoryHome = ''; Streamline = ''; FidelityFx = ''; Fps = '30'; Autopilot = '1'; Profilo = '4'; Lingua = '' }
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

# ---------------- language ----------------
# English by default: this is the public face of the project. Italian is one key away
# (Lingua = it in pasta.ini, or -Lingua it).
$lang = $Lingua
if (-not $lang) { $lang = $conf.Lingua }
if (-not $lang) { $lang = 'en' }
$lang = $lang.ToLower()
if ($lang -notin @('it', 'en')) { $lang = 'en' }

$S = @{
    titolo        = @{ it = 'pasta-shader  -  launcher'; en = 'pasta-shader  -  launcher' }
    scegliVram    = @{ it = 'Scegli in base alla memoria video della tua scheda:'; en = "Pick by your card's video memory:" }
    stima         = @{ it = '(stima)'; en = '(estimate)' }
    misurato      = @{ it = '<= misurato'; en = '<= measured' }
    strumenti     = @{ it = 'strumenti'; en = 'tools' }
    voceTutto     = @{ it = '0   Prepara TUTTO: shader + tutte le pipeline   << IMPORTANTISSIMO, fallo prima di giocare'; en = '0   Prepare EVERYTHING: shaders + every pipeline   << VERY IMPORTANT, do this before you play' }
    vocePrepara   = @{ it = 'P   Prepara gli shader + le pipeline gia'' usate (la rapida, se hai fretta)'; en = 'P   Prepare shaders + the pipelines already used (the short one, if you are in a hurry)' }
    avvisoImp1    = @{ it = 'IMPORTANTE: prima di giocare la prima volta scegli 0 dal menu.'; en = 'IMPORTANT: before you play for the first time, pick 0 in the menu.' }
    avvisoImp2    = @{ it = 'Senza, il gioco si blocca 100-200 ms ogni volta che incontra un effetto nuovo,'; en = 'Without it the game stalls 100-200 ms every time it meets a new effect:' }
    avvisoImp3    = @{ it = 'e sembra che vada male quando invece sta solo compilando.'; en = 'it looks like it runs badly when it is only compiling.' }
    prepTitoloT   = @{ it = 'Preparazione completa: tutto quello che il layer conosce'; en = 'Full preparation: everything the layer knows' }
    prepTutto1    = @{ it = 'Compila ogni shader e ogni pipeline che il layer conosce: circa'; en = 'Compiles every shader and every pipeline the layer knows: about' }
    prepTutto2    = @{ it = '82.000 pipeline. E'' il modo piu'' sicuro di non vedere mai piu'' uno'; en = '82,000 pipelines. It is the surest way never to see a pipeline stall' }
    prepTutto3    = @{ it = 'scatto da pipeline, ed e'' anche il piu'' lungo: da 25 a 60 minuti,'; en = 'again, and also the longest: 25 to 60 minutes, depending on the card.' }
    prepTutto4    = @{ it = 'secondo la scheda e il processore.'; en = '' }
    prepRapida1   = @{ it = 'Compila gli shader e le pipeline che le run precedenti hanno gia'''; en = 'Compiles the shaders and the pipelines earlier runs already used:' }
    prepRapida2   = @{ it = 'usato. Molto piu'' corta, e per giocare basta questa.'; en = 'much shorter, and enough to play.' }
    prepPrima1    = @{ it = 'Fallo PRIMA di giocare la prima volta: non e'' un consiglio.'; en = 'Do this BEFORE you play the first time: it is not a suggestion.' }
    ultimaScelta  = @{ it = 'Invio = ultima scelta usata'; en = 'Enter = last choice used' }
    scelta        = @{ it = 'Scelta'; en = 'Choice' }
    nonValida     = @{ it = 'Scelta non valida: 1, 2, 3, 4, 5, 6 oppure P.'; en = 'Invalid choice: 1, 2, 3, 4, 5, 6 or P.' }
    profilo       = @{ it = 'Profilo'; en = 'Profile' }
    tetti         = @{ it = 'Tetti'; en = 'Limits' }
    tettiDett     = @{ it = 'texture {0} MB, copie {1} MB, linea {2}%'; en = 'textures {0} MB, host copies {1} MB, line {2}%' }
    giocoLbl      = @{ it = 'Gioco'; en = 'Game' }
    layerLbl      = @{ it = 'Layer'; en = 'Layer' }
    datiLbl       = @{ it = 'Dati'; en = 'Data' }
    comando       = @{ it = 'Comando'; en = 'Command' }
    primaDi       = @{ it = 'Prima di giocare chiudi browser, Discord e OBS.'; en = 'Before playing, close your browser, Discord and OBS.' }
    invioCaric    = @{ it = 'Alla schermata di caricamento premi INVIO.'; en = 'Press ENTER at the loading screen.' }
    tasti         = @{ it = 'In gioco:  F1 menu   F2 cosa limita gli fps   F3 statistiche'; en = 'In game:  F1 menu   F2 what limits the frame rate   F3 statistics' }
    avvio         = @{ it = 'Avvio in corso...'; en = 'Starting...' }
    uscita        = @{ it = "Il gioco e' uscito con codice {0}."; en = 'The game exited with code {0}.' }
    logLbl        = @{ it = 'Log'; en = 'Log' }
    stimaNota     = @{ it = '(stima: non misurato su questa classe di scheda)'; en = '(estimate: not measured on this card class)' }
    primaVolta1   = @{ it = 'Prima volta su questa macchina: conviene la voce P del menu,'; en = 'First time on this machine: use the P entry in the menu,' }
    primaVolta2   = @{ it = 'che prepara shader e pipeline e toglie gli scatti.'; en = 'which prepares shaders and pipelines and removes the stutter.' }
    prepTitolo    = @{ it = 'Preparazione: shader e pipeline'; en = 'Preparation: shaders and pipelines' }
    prep1         = @{ it = 'Serve a togliere gli scatti. Il gioco traduce i suoi programmi'; en = 'This removes the stutter. The title translates its own programs' }
    prep2         = @{ it = 'per la scheda mentre gioca: la prima volta che incontra un'; en = 'for your card while it plays: the first time it meets a new' }
    prep3         = @{ it = 'effetto nuovo si ferma a compilarlo, e si vedono dei blocchi'; en = 'effect it stops to compile it, and you see 100-200 ms stalls.' }
    prep4         = @{ it = 'da 100-200 ms. Qui li compiliamo tutti prima.'; en = 'Here we compile all of them up front.' }
    prepCosa      = @{ it = 'Cosa fa, in due parti:'; en = 'What it does, in two parts:' }
    prepA         = @{ it = '1. traduce gli shader (circa 26.900): 1-2 minuti'; en = '1. translates the shaders (about 26,900): 1-2 minutes' }
    prepB1        = @{ it = '2. costruisce le pipeline usate dalle run precedenti:'; en = '2. builds the pipelines earlier runs used:' }
    prepB2        = @{ it = 'da pochi minuti fino a 25, secondo la scheda'; en = 'from a few minutes up to 25, depending on the card' }
    prepQuando1   = @{ it = 'Va rifatta: dopo un aggiornamento del driver NVIDIA, e dopo'; en = 'Run it again: after an NVIDIA driver update, and after the' }
    prepQuando2   = @{ it = "la prima mezz'ora di gioco (per fissare le pipeline nuove)."; en = 'first half hour of play (to keep the new pipelines).' }
    prepInterr    = @{ it = 'Si puo interrompere con CTRL+C: riprende da dove era.'; en = 'You can stop it with CTRL+C: it resumes where it was.' }
    prepInvio     = @{ it = 'Premi Invio per iniziare (o CTRL+C per annullare)'; en = 'Press Enter to start (or CTRL+C to cancel)' }
    prepFatto     = @{ it = 'Preparazione finita.'; en = 'Preparation finished.' }
    prepKo        = @{ it = 'Preparazione non completata: puoi rilanciarla da qui.'; en = 'Preparation not completed: you can run it again from here.' }
    prepTorna     = @{ it = 'Premi Invio per tornare al menu'; en = 'Press Enter to go back to the menu' }
    firma         = @{ it = 'pasta-shader  -  fatto in Italia'; en = 'pasta-shader  -  made in Italy' }
    rileva        = @{ it = 'rilevato'; en = 'detected' }
    rilevaCons    = @{ it = 'profilo consigliato'; en = 'suggested profile' }
    rilevaNo      = @{ it = 'scheda non riconosciuta: uso il 4 (8 GB, l unico misurato)'; en = 'card not recognised: using 4 (8 GB, the only one measured)' }
    primo1        = @{ it = 'PRIMA ESECUZIONE: il gioco non parte senza questa fase.'; en = 'FIRST RUN: the game does not start without this step.' }
    primo2        = @{ it = 'Le pipeline vanno compilate adesso. Senza, il quadro resta nero e il gioco'; en = 'The pipelines are compiled now. Without them the picture stays black and the' }
    primo3        = @{ it = 'si ferma per secondi ogni volta che incontra un effetto nuovo.'; en = 'game stalls for seconds every time it meets a new effect.' }
    primoKo       = @{ it = 'La preparazione non e andata a buon fine: il gioco non parte.'; en = 'The preparation did not finish: the game does not start.' }
    shaderKo1     = @{ it = 'SHADER NON COMPILATI: avviare adesso darebbe un quadro nero.'; en = 'SHADERS NOT COMPILED: starting now would give a black picture.' }
    shaderKo2     = @{ it = 'Lancio la compilazione, poi si riparte.'; en = 'Running the compilation, then we start again.' }
    shaderOk      = @{ it = 'shader in cache: presenti'; en = 'shaders in cache: present' }
    presetNota    = @{ it = 'Il tuo profilo e il 4 (8 GB, 720p): e l unico misurato su una 3060 Ti.'; en = 'Your profile is 4 (8 GB, 720p): the only one measured on a 3060 Ti.' }
    presetNota2   = @{ it = 'Invio conferma, oppure scrivi il numero di un altro profilo.'; en = 'Enter confirms, or type the number of another profile.' }
    linkChiedi    = @{ it = 'Vuoi il collegamento "Pasta" sul desktop? (S/n)'; en = 'Create a "Pasta" shortcut on the desktop? (Y/n)' }
    linkFatto     = @{ it = 'collegamento creato'; en = 'shortcut created' }
    linkCero      = @{ it = 'collegamento gia presente e valido'; en = 'shortcut already there and valid' }
    linkRifatto   = @{ it = 'collegamento rigenerato: puntava altrove'; en = 'shortcut regenerated: it pointed elsewhere' }
    linkFail      = @{ it = 'collegamento non creato (Desktop non scrivibile): fatto Pasta.url'; en = 'shortcut not created (Desktop not writable): Pasta.url made instead' }
    linkNo        = @{ it = 'collegamento non richiesto'; en = 'shortcut not requested' }
    linkSimula    = @{ it = 'collegamento: simulato (prova a vuoto)'; en = 'shortcut: simulated (dry run)' }
    nonPreparato  = @{ it = 'NON PREPARATO: finche'' non scegli 0 il quadro resta NERO e a scatti.'; en = 'NOT PREPARED: until you pick 0 the picture stays BLACK and stutters.' }
    nonPreparato2 = @{ it = 'Senza le pipeline compilate il gioco non disegna: non e'' un difetto, e'' compilazione.'; en = 'Without the pipelines compiled the game does not draw: that is compilation, not a defect.' }
    forzo1        = @{ it = 'Avvio forzato senza preparazione: il quadro restera'' nero per un pezzo.'; en = 'Starting without preparation: the picture will be black for a while.' }
    forzo2        = @{ it = 'Parto fra 5 secondi. CTRL+C per tornare al menu.'; en = 'Starting in 5 seconds. CTRL+C to go back to the menu.' }
    maiPreparato  = @{ it = 'PRIMA VOLTA: shader e pipeline non sono ancora stati preparati.'; en = 'FIRST TIME: shaders and pipelines have not been prepared yet.' }
    maiPrep2      = @{ it = 'Se parti adesso il quadro resta nero e il gioco si blocca per secondi:'; en = 'If you start now the picture stays black and the game stalls for seconds:' }
    maiPrep3      = @{ it = 'sta compilando mentre gioca. Scegli 0 dal menu (o P se hai fretta).'; en = 'it is compiling while it plays. Pick 0 in the menu (or P if you are in a hurry).' }
    maiPrepSalta  = @{ it = 'Per forzare comunque l avvio: PASTA.cmd -SaltaPreparazione'; en = 'To force the start anyway: PASTA.cmd -SaltaPreparazione' }
    prepSegna     = @{ it = 'Preparazione registrata: dal prossimo avvio il launcher parte diretto.'; en = 'Preparation recorded: from the next start the launcher goes straight in.' }
    guardiaT      = @{ it = 'ATTENZIONE: il gioco risulta gia'' aperto (PID {0}).'; en = 'WARNING: the game is already running (PID {0}).' }
    guardia1      = @{ it = 'Due copie insieme esauriscono RAM e memoria video: il quadro diventa'; en = 'Two copies at once exhaust RAM and video memory: the picture goes' }
    guardia2      = @{ it = 'nero e gli fps crollano.  Chiudi il gioco dal suo menu, poi rilancia.'; en = 'black and the frame rate collapses. Close the game, then run this again.' }
    mancaGioco    = @{ it = "MANCA l'eseguibile del gioco."; en = 'The game executable is missing.' }
    mancaGioco2   = @{ it = 'Metti questo launcher nella cartella che contiene l''eseguibile del'; en = 'Put this launcher in the folder that holds the game executable,' }
    mancaGioco3   = @{ it = 'titolo, oppure indica il percorso in pasta.ini:'; en = 'or name the path in pasta.ini:' }
    mancaLayer    = @{ it = 'MANCA victory.exe.'; en = 'victory.exe is missing.' }
    mancaLayer2   = @{ it = 'O lo metti accanto a questo launcher (pacchetto pronto), oppure lo'; en = 'Either put it next to this launcher (ready-made package), or build it' }
    mancaLayer3   = @{ it = 'compili da Broadside-RT:'; en = 'from Broadside-RT:' }
    mancaLayer4   = @{ it = 'e poi in pasta.ini:'; en = 'then in pasta.ini:' }
}
function T([string]$k) { return $S[$k][$lang] }

function RunWithHeartbeat([string]$exe, [string[]]$arguments, [string]$label) {
    # The layer's preload prints its own counter, but between updates the console looks
    # dead for minutes and people close it. A line every 15 seconds says it is alive.
    # System.Diagnostics is used instead of Start-Process: a -PassThru object has no
    # exit code here, even after WaitForExit, and the caller needs it.
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.UseShellExecute = $false
    $psi.Arguments = (($arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' ')
    $proc = [System.Diagnostics.Process]::Start($psi)
    $start = Get-Date
    while (-not $proc.HasExited) {
        Start-Sleep -Seconds 15
        if ($proc.HasExited) { break }
        $elapsed = [int]((Get-Date) - $start).TotalSeconds
        Write-Host ("   {0}: {1} s elapsed, still working - do not close this window" -f $label, $elapsed) -ForegroundColor DarkGray
    }
    $proc.WaitForExit()
    return $proc.ExitCode
}

# ---------------- paths ----------------
function Primo([string[]]$c) { foreach ($x in $c) { if ($x -and (Test-Path $x)) { return $x } } return $null }

$gioco = Primo @($conf.Gioco, (Join-Path $here 'game_scarlett_master.exe'),
    (Get-ChildItem $here -Filter '*_scarlett_master.exe' -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName))
$vic = Primo @($conf.Victory, (Join-Path $here 'victory.exe'),
    (Join-Path $here '..\Broadside-RT\target\release\victory.exe'))
$streamline = Primo @($conf.Streamline, (Join-Path $here 'nvidia-sdk\Streamline\bin\x64'),
    (Join-Path $here '..\Broadside-RT\nvidia-sdk\Streamline\bin\x64'))
$fidelityfx = Primo @($conf.FidelityFx, (Join-Path $here 'amd-sdk\FidelityFX\bin'), (Join-Path $here 'fidelityfx'))
$dati = Primo @($conf.VictoryHome, (Join-Path $here 'victory-data'), (Join-Path $env:LOCALAPPDATA 'victory'))

# ---------------- protections ----------------
function Esci([string]$t) { Write-Host ''; Write-Host $t; Write-Host ''; exit 1 }

$gia = Get-Process victory -ErrorAction SilentlyContinue
if ($gia) {
    $msg = ((T 'guardiaT') -f $gia[0].Id) + "`n`n" + (T 'guardia1') + "`n" + (T 'guardia2')
    Esci $msg
}
if (-not $gioco) {
    $msg = (T 'mancaGioco') + "`n`n" + (T 'mancaGioco2') + "`n" + (T 'mancaGioco3') + "`n`n    Gioco = D:\Games\MiaCopia\game_scarlett_master.exe"
    Esci $msg
}
if (-not $vic) {
    $msg = (T 'mancaLayer') + "`n`n" + (T 'mancaLayer2') + "`n" + (T 'mancaLayer3') + "`n`n" +
        "    git clone https://github.com/Kemerd/Broadside-RT`n    cd Broadside-RT`n    cargo build --release`n`n" +
        (T 'mancaLayer4') + "   Victory = ...\Broadside-RT\target\release\victory.exe"
    Esci $msg
}

# ---------------- profiles ----------------
# Limits in MB: textures on the card, host copies in RAM, percent of the budget.
$profili = [ordered]@{
    '1' = @{ Vram='24 GB'; Nome='1440p + DLSS Quality';      Scen=@('--res','1440','--dlss','quality', '--set','VICTORY_MENU_CONSOLE=series-x','--set','VICTORY_MENU_RES=1440');                 Budget='14000'; Soft='6000'; Room='88'; Misura='stimato' }
    '2' = @{ Vram='16 GB'; Nome='1440p + DLSS Balanced';     Scen=@('--res','1440','--dlss','balanced', '--set','VICTORY_MENU_CONSOLE=series-x','--set','VICTORY_MENU_RES=1440');                Budget='9000';  Soft='4000'; Room='86'; Misura='stimato' }
    '3' = @{ Vram='12 GB'; Nome='1440p + DLSS Performance';  Scen=@('--res','1440','--dlss','performance', '--set','VICTORY_MENU_CONSOLE=series-x','--set','VICTORY_MENU_RES=1440');             Budget='6500';  Soft='3000'; Room='84'; Misura='stimato' }
    '4' = @{ Vram=' 8 GB'; Nome='720p + DLSS Performance';       Scen=@('--series-s','--dlss','performance', '--set','VICTORY_MENU_CONSOLE=series-s','--set','VICTORY_MENU_S_RES=720');                   Budget='4200';  Soft='1500'; Room='84'; Misura='MISURATO' }
    '5' = @{ Vram=' 6 GB'; Nome='540p + DLSS Performance';   Scen=@('--series-s','--dlss','performance','--set','VICTORY_MENU_CONSOLE=series-s','--set','VICTORY_MENU_S_RES=540'); Budget='2400'; Soft='1200'; Room='70'; Misura='stimato' }
    '6' = @{ Vram='   -  '; Nome='Diagnostics (720p + F2/F3)'; Scen=@('--series-s','--dlss','quality', '--set','VICTORY_MENU_CONSOLE=series-s','--set','VICTORY_MENU_S_RES=720');                 Budget='4200';  Soft='2000'; Room='78'; Misura='strumenti' }
}

$ultima = Join-Path $here 'pasta-ultima.txt'
$prec = if ($profili.Contains($conf.Profilo)) { $conf.Profilo } else { '4' }
if (Test-Path $ultima) { $l = (Get-Content $ultima -Raw).Trim(); if ($profili.Contains($l)) { $prec = $l } }

function MostraMenu {
    Clear-Host
    $preparato = Test-Path (Join-Path $here 'pasta-preparato.txt')
    if (-not $preparato) {
        Write-Host ''
        Write-Host ('  ' + (T 'nonPreparato')) -ForegroundColor Yellow
        Write-Host ('  ' + (T 'nonPreparato2')) -ForegroundColor Yellow
    }
    Write-Host '=============================================================='
    Write-Host ('    ' + (T 'titolo'))
    Write-Host '=============================================================='
    Write-Host ''
    Write-Host ('    ' + (T 'scegliVram'))
    Write-Host ''
    foreach ($k in $profili.Keys) {
        $p = $profili[$k]
        $marca = if ($p.Misura -eq 'MISURATO') { T 'misurato' } elseif ($p.Misura -eq 'stimato') { T 'stima' } else { '' }
        Write-Host ("   {0}   {1}   {2,-30}{3}" -f $k, $p.Vram, $p.Nome, $marca)
    }
    Write-Host ''
    Write-Host ('   ' + (T 'voceTutto'))
    Write-Host ('   ' + (T 'vocePrepara'))
    Write-Host ''
    Write-Host ('   ' + (T 'ultimaScelta') + " [$prec]")
    Write-Host ''
    Write-Host ('   ' + (T 'firma')) -ForegroundColor DarkGray
    Write-Host ''
}

# ---------------- preparation ----------------
function Prepara([bool]$tutto) {
    Clear-Host
    Write-Host '=============================================================='
    Write-Host ('    ' + (T $(if ($tutto) { 'prepTitoloT' } else { 'prepTitolo' })))
    Write-Host '=============================================================='
    Write-Host ''
    Write-Host ('  ' + (T 'prepPrima1')) -ForegroundColor Yellow
    Write-Host ''
    if ($tutto) {
        foreach ($k in 'prepTutto1', 'prepTutto2', 'prepTutto3', 'prepTutto4') {
            $x = T $k
            if ($x) { Write-Host ('  ' + $x) }
        }
    } else {
        foreach ($k in 'prepRapida1', 'prepRapida2') { Write-Host ('  ' + (T $k)) }
    }
    Write-Host ''
    foreach ($k in 'prep1', 'prep2', 'prep3', 'prep4') { Write-Host ('  ' + (T $k)) }
    Write-Host ''
    Write-Host ('  ' + (T 'prepCosa'))
    Write-Host ('    ' + (T 'prepA'))
    Write-Host ('    ' + (T 'prepB1'))
    Write-Host ('       ' + (T 'prepB2'))
    Write-Host ''
    Write-Host ('  ' + (T 'prepQuando1'))
    Write-Host ('  ' + (T 'prepQuando2'))
    Write-Host ('  ' + (T 'prepInterr'))
    Write-Host ''
    $jobs = [Math]::Max(2, [Environment]::ProcessorCount - 4)
    $argList = @('preload', '--jobs', $jobs)
    if ($tutto) { $argList += '--all' }
    $argList += (Split-Path -Parent $gioco)
    if ($NoStart) {
        Write-Host ('  ' + (T 'comando') + ': "' + $vic + '" ' + ($argList -join ' '))
        Write-Host ''
        return
    }
    Read-Host ('  ' + (T 'prepInvio'))
    Write-Host ''
    if ($dati) { $env:VICTORY_HOME = $dati }
    if ($streamline) { $env:VICTORY_STREAMLINE_DIR = $streamline }
    $code = RunWithHeartbeat $vic $argList (T 'prepTitolo')
    Write-Host ''
    if ($code -eq 0) {
        Write-Host ('  ' + (T 'prepFatto')) -ForegroundColor Green
        Set-Content -Path (Join-Path $here 'pasta-preparato.txt') -Value (Get-Date -Format 'yyyy-MM-dd HH:mm') -Encoding ASCII
        Write-Host ('  ' + (T 'prepSegna')) -ForegroundColor Green
    }
    else { Write-Host ('  ' + (T 'prepKo')) -ForegroundColor Yellow }
    Write-Host ''
    Read-Host ('  ' + (T 'prepTorna'))
}

# ---------------- state, cache check, shortcut ----------------
$statoFile = Join-Path $here 'pasta-stato.txt'

function Stato([string]$chiave) {
    if (-not (Test-Path $statoFile)) { return '' }
    $riga = @(Get-Content $statoFile -ErrorAction SilentlyContinue | Where-Object { $_ -like ($chiave + '=*') })
    if ($riga.Count -eq 0) { return '' }
    return ($riga[0].Split('=', 2)[1]).Trim()
}

function SalvaStato([string]$chiave, [string]$valore) {
    $righe = @()
    if (Test-Path $statoFile) { $righe = @(Get-Content $statoFile | Where-Object { $_ -notlike ($chiave + '=*') }) }
    $righe += ($chiave + '=' + $valore)
    Set-Content -Path $statoFile -Value $righe -Encoding ASCII
}

function CacheShaderOk {
    # The preparation writes into the layer's cache: next to this launcher (victory-data), or
    # wherever a victory.toml points. Both are checked; one of them must hold shaders and a
    # pipeline library, or the title would draw nothing.
    $posti = @()
    if ($dati) { $posti += $dati }
    if ($gioco) {
        $toml = Join-Path (Split-Path -Parent $gioco) 'victory.toml'
        if (Test-Path $toml) {
            $riga = @(Get-Content $toml -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\s*cache_dir\s*=' })
            if ($riga.Count -gt 0) {
                $val = ($riga[0].Split('=', 2)[1]).Trim()
                $posti += $val.Trim("'").Trim('"')
            }
        }
    }
    foreach ($base in $posti) {
        if (-not $base) { continue }
        # A victory.toml names the cache folder itself; the launcher data folder holds it one
        # level down. Both spellings are tried instead of guessing which one this is.
        $radici = @($base)
        if ((Split-Path $base -Leaf) -ne 'cache') { $radici += (Join-Path $base 'cache') }
        foreach ($radice in $radici) {
            $sh = Join-Path $radice 'shaders'
            if (-not (Test-Path $sh)) { continue }
            $quanti = @(Get-ChildItem $sh -Recurse -File -ErrorAction SilentlyContinue).Count
            $lib = Join-Path $radice 'pipelines\host-pipelines.bin'
            $dim = 0
            if (Test-Path $lib) { $dim = (Get-Item $lib).Length }
            if ($quanti -gt 0 -and $dim -gt 0) { return $true }
        }
    }
    return $false
}

function Collegamento {
    $dest = [Environment]::GetFolderPath('Desktop')
    if ($NoStart) { Write-Host ('  ' + (T 'linkSimula') + ': ' + (Join-Path $dest 'Pasta.lnk')) -ForegroundColor DarkGray; return }
    $target = Join-Path $here 'PASTA.cmd'
    if (-not (Test-Path $target)) { return }
    $lnk = Join-Path $dest 'Pasta.lnk'

    $sceltaLink = Stato 'scorciatoia'
    if (-not $sceltaLink) {
        $r = Read-Host ('  ' + (T 'linkChiedi'))
        if ($r -and $r.Trim().ToLower() -eq 'n') { SalvaStato 'scorciatoia' 'no'; Write-Host ('  ' + (T 'linkNo')) -ForegroundColor DarkGray; return }
        SalvaStato 'scorciatoia' 'si'
    }
    if ((Stato 'scorciatoia') -eq 'no') { return }

    if ($NoStart) { Write-Host ('  ' + (T 'linkSimula') + ': ' + $lnk) -ForegroundColor DarkGray; return }

    if (Test-Path $lnk) {
        try {
            $esistente = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
            if ($esistente.TargetPath -eq $target) { Write-Host ('  ' + (T 'linkCero')) -ForegroundColor DarkGray; return }
        } catch { }
    }
    try {
        $sh = New-Object -ComObject WScript.Shell
        $l = $sh.CreateShortcut($lnk)
        $l.TargetPath = $target
        $l.WorkingDirectory = $here
        $icona = Join-Path $here 'assets\avvio.ico'
        if (Test-Path $icona) { $l.IconLocation = "$icona,0" }
        $l.Description = 'pasta-shader'
        $l.Save()
        if (Test-Path $lnk) { Write-Host ('  ' + (T 'linkRifatto')) -ForegroundColor Green } 
    } catch {
        try {
            $url = Join-Path $dest 'Pasta.url'
            Set-Content -Path $url -Value @('[InternetShortcut]', "URL=file:///$($target -replace '\\','/')", 'IconIndex=0') -Encoding ASCII
            Write-Host ('  ' + (T 'linkFail')) -ForegroundColor Yellow
        } catch { Write-Host ('  ' + (T 'linkFail')) -ForegroundColor Yellow }
    }
}
if ($Prepara) { Prepara $Tutto; exit 0 }

# ---------------- what this machine has ----------------
function RilevaSistema {
    # The profile is chosen by video memory, so read it rather than ask. WMI's AdapterRAM
    # saturates at 4 GB on most drivers, so the 64-bit size is taken from the display
    # class registry key when the WMI number looks small.
    $gpu = ''
    $vram = [int64]0
    $ram = [int64]0
    try {
        $schede = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match 'NVIDIA|GeForce|AMD|Radeon|Arc|Intel' })
        $v = $schede | Sort-Object { $_.AdapterRAM } -Descending | Select-Object -First 1
        if ($v) {
            $gpu = $v.Name
            $vram = [int64]$v.AdapterRAM
            if ($vram -lt 6GB) {
                $reg = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
                foreach ($k in @(Get-ChildItem $reg -ErrorAction SilentlyContinue)) {
                    $q = Get-ItemProperty -Path $k.PSPath -Name 'HardwareInformation.qwMemorySize' -ErrorAction SilentlyContinue
                    if ($q) {
                        $val = [int64]$q.'HardwareInformation.qwMemorySize'
                        if ($val -gt $vram) { $vram = $val }
                    }
                }
            }
        }
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
        if ($cs) { $ram = [int64]$cs.TotalPhysicalMemory }
    } catch { }

    $mb = [int]([math]::Round($vram / 1MB))
    $gb = [int]([math]::Round($ram / 1GB))
    $profilo = '5'
    if ($mb -ge 20000) { $profilo = '1' }
    elseif ($mb -ge 14000) { $profilo = '2' }
    elseif ($mb -ge 10000) { $profilo = '3' }
    elseif ($mb -ge 7000) { $profilo = '4' }
    return @{ Gpu = $gpu; VramMb = $mb; RamGb = $gb; Profilo = $profilo }
}

$hw = RilevaSistema
# ---------------- first run: the pipelines before the menu ----------------
$pronto = (Test-Path (Join-Path $here 'pasta-preparato.txt')) -or ((Stato 'pipeline') -ne '')
if (-not $pronto -and -not $SaltaPreparazione -and -not $NoStart) {
    Clear-Host
    Write-Host ''
    Write-Host ('  ' + (T 'primo1')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'primo2')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'primo3')) -ForegroundColor Yellow
    Write-Host ''
    Prepara $true
    if (-not (Test-Path (Join-Path $here 'pasta-preparato.txt'))) {
        Write-Host ''
        Write-Host ('  ' + (T 'primoKo')) -ForegroundColor Red
        if ($dati) { Write-Host ('  ' + (T 'logLbl') + ': ' + (Join-Path $dati 'logs')) }
        Write-Host ''
        exit 4
    }
    SalvaStato 'pipeline' (Get-Date -Format 'yyyy-MM-dd HH:mm')
}

# ---------------- choice ----------------
$scelta = $Profilo
while ($true) {
    if (-not $scelta) {
        MostraMenu
        if ($hw.Gpu) { Write-Host ('  ' + (T 'rileva') + ': ' + $hw.Gpu + ', ' + $hw.VramMb + ' MB, RAM ' + $hw.RamGb + ' GB  ->  ' + (T 'rilevaCons') + ' ' + $hw.Profilo) -ForegroundColor Cyan } else { Write-Host ('  ' + (T 'rilevaNo')) -ForegroundColor DarkYellow }
        if (-not $prec) { Write-Host ('  ' + (T 'presetNota')) -ForegroundColor Cyan; Write-Host ('  ' + (T 'presetNota2')) -ForegroundColor DarkGray; Write-Host '' }
        $r = Read-Host ('   ' + (T 'scelta'))
        if ([string]::IsNullOrWhiteSpace($r)) { if ($prec) { $r = $prec } else { $r = $hw.Profilo } }
        $scelta = $r.Trim().ToUpper()
    }
    if ($scelta -eq '0') { Prepara $true; $scelta = ''; continue }
    if ($scelta -eq 'P') { Prepara $false; $scelta = ''; continue }
    if ($profili.Contains($scelta)) { break }
    Write-Host ''; Write-Host ('  ' + (T 'nonValida'))
    Start-Sleep -Seconds 2
    $scelta = ''
}
$p = $profili[$scelta]
if (-not $NoStart) { Set-Content -Path $ultima -Value $scelta -Encoding ASCII }

# ---------------- common switches ----------------
$comune = @(
    '--fps', ($conf.Fps), '--no-framegen-ready', '--no-ray-reconstruction'
    '--set', ('VICTORY_TEXTURE_BUDGET_MB=' + $p.Budget)
    '--set', ('VICTORY_TEXTURE_SOFT_MB=' + $p.Soft)
    '--set', ('VICTORY_TEXTURE_ROOM_PERCENT=' + $p.Room)
    '--set', 'VICTORY_TEXTURE_KEEP=0'
    '--set', 'VICTORY_FRAMEGEN=0', '--set', 'VICTORY_MFG_UNLOCKER=0'
    '--set', 'VICTORY_DLSS_RR=0', '--set', 'VICTORY_HDR=0'
    '--set', 'VICTORY_BVH_BUILDER=0', '--set', 'VICTORY_RT_NATIVE=0', '--set', 'VICTORY_RT_HW=0'
    '--set', 'VICTORY_SUBMIT_SPLIT=1', '--set', 'VICTORY_ASK_FIRST=1', '--set', 'VICTORY_OFF_LINE=1'
    '--set', 'VICTORY_STORE_BESIDE=1', '--set', 'VICTORY_FAULT_UNLOCKED=1', '--set', 'VICTORY_GUARD_HOT=50'
)
$extra = if ($scelta -eq '6') { @('--set','VICTORY_ADVISOR=1','--set','VICTORY_STAGE_TIMES=2','--set','VICTORY_RELAY_TIMING=1','--set','VICTORY_PANEL=1') } else { @() }

if ($dati)       { $env:VICTORY_HOME = $dati }
if ($streamline) { $env:VICTORY_STREAMLINE_DIR = $streamline }
if ($fidelityfx) { $env:VICTORY_FIDELITYFX_DIR = $fidelityfx }
if ($conf.Autopilot -eq '1') { $env:VICTORY_AUTOPILOT = '1' }

$argomenti = @('play', $gioco) + $p.Scen + $comune + $extra

# The shaders must be in the cache before anything is started: without them the title draws nothing.
$shaderOk = CacheShaderOk

if ($NoStart) {
    Write-Host ''
    if ($shaderOk) { Write-Host ('  ' + (T 'shaderOk')) -ForegroundColor DarkGray }
    else { Write-Host ('  ' + (T 'shaderKo1')) -ForegroundColor Yellow; Write-Host ('  ' + (T 'shaderKo2')) -ForegroundColor Yellow }
    Collegamento
    Write-Host ''
    Write-Host ((T 'profilo') + ": $($p.Vram)  $($p.Nome)  [$($p.Misura)]")
    Write-Host ((T 'tetti') + ':   ' + ((T 'tettiDett') -f $p.Budget, $p.Soft, $p.Room))
    Write-Host ((T 'giocoLbl') + ':   ' + $gioco)
    Write-Host ((T 'layerLbl') + ':   ' + $vic)
    Write-Host ((T 'datiLbl') + ':    ' + $dati)
    Write-Host ''
    Write-Host ((T 'comando') + ': "' + $vic + '" ' + ($argomenti -join ' '))
    Write-Host ''
    exit 0
}

# ---------------- first time: refuse a silent black start ----------------
$marcatore = Join-Path $here 'pasta-preparato.txt'
if (-not (Test-Path $marcatore) -and -not $SaltaPreparazione) {
    Clear-Host
    Write-Host ''
    Write-Host ('  ' + (T 'maiPreparato')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'maiPrep2')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'maiPrep3')) -ForegroundColor Yellow
    Write-Host ''
    Write-Host ('  ' + (T 'maiPrepSalta')) -ForegroundColor DarkGray
    Write-Host ''
    exit 3
}

if ($SaltaPreparazione -and -not (Test-Path (Join-Path $here 'pasta-preparato.txt'))) {
    Write-Host ''
    Write-Host ('  ' + (T 'forzo1')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'forzo2')) -ForegroundColor Yellow
    Start-Sleep -Seconds 5
}

# The layer lets the F1 settings file win over the command line (play.rs: saved(...).map_or(o.series_s, ...)),
# so a stale console in there silently turns an 8 GB profile into Series X at 1440p. Write the three
# picture keys the profile asks for, and leave every other line of the user's file alone.
if ($dati) {
    $file = Join-Path $dati 'victory-settings.txt'
    $righe = @()
    if (Test-Path $file) { $righe = @(Get-Content $file) }
    $chiavi = 'VICTORY_MENU_CONSOLE', 'VICTORY_MENU_S_RES', 'VICTORY_MENU_RES'
    $tenute = @($righe | Where-Object { $k = ($_ -split '=')[0].Trim(); $chiavi -notcontains $k })
    if ($tenute.Count -eq 0) { $tenute = @('# Saved by the F1 menu; applied over the play settings at every start (an empty value: unset).') }
    $console = if ($p.Scen -contains '--series-s') { 'series-s' } else { 'series-x' }
    $tenute += ('VICTORY_MENU_CONSOLE=' + $console)
    if ($console -eq 'series-s') {
        $sres = '720'
        for ($i = 0; $i -lt $p.Scen.Count - 1; $i++) { if ($p.Scen[$i] -eq '--set' -and $p.Scen[$i + 1] -like 'VICTORY_MENU_S_RES=*') { $sres = $p.Scen[$i + 1].Split('=')[1] } }
        $tenute += ('VICTORY_MENU_S_RES=' + $sres)
        $tenute += 'VICTORY_MENU_RES='
    } else {
        $tenute += 'VICTORY_MENU_RES=1440'
    }
    Set-Content -Path $file -Value $tenute -Encoding ASCII
}
if (-not $shaderOk -and -not $SaltaPreparazione) {
    Write-Host ''
    Write-Host ('  ' + (T 'shaderKo1')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'shaderKo2')) -ForegroundColor Yellow
    Prepara $true
    if (-not (CacheShaderOk)) {
        Write-Host ('  ' + (T 'primoKo')) -ForegroundColor Red
        if ($dati) { Write-Host ('  ' + (T 'logLbl') + ': ' + (Join-Path $dati 'logs')) }
        exit 5
    }
}

Collegamento

# ---------------- launch ----------------
Clear-Host
Write-Host ''
Write-Host ('  ' + (T 'profilo') + ": $($p.Vram)  $($p.Nome)")
if ($p.Misura -eq 'stimato') { Write-Host ('  ' + (T 'stimaNota')) -ForegroundColor Yellow }
Write-Host ''
Write-Host ('  ' + (T 'primaDi'))
Write-Host ('  ' + (T 'invioCaric'))
Write-Host ('  ' + (T 'tasti'))
Write-Host ''
if (-not (Test-Path (Join-Path $dati 'cache'))) {
    Write-Host ('  ' + (T 'avvisoImp1')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'avvisoImp2')) -ForegroundColor Yellow
    Write-Host ('  ' + (T 'avvisoImp3')) -ForegroundColor Yellow
    Write-Host ''
} else {
    Write-Host ('  ' + (T 'avvisoImp1')) -ForegroundColor DarkYellow
    Write-Host ''
}
Write-Host ('  ' + (T 'avvio'))
Write-Host ''

Set-Location (Split-Path -Parent $gioco)
& $vic @argomenti
$codice = $LASTEXITCODE
if ($codice -ne 0) {
    Write-Host ''
    Write-Host ('  ' + ((T 'uscita') -f $codice))
    if ($dati) { Write-Host ('  ' + (T 'logLbl') + ': ' + (Join-Path $dati 'logs')) }
    Write-Host ''
}
exit $codice
