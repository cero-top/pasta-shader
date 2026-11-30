# =============================================================
#  pasta-shader - launcher con menu per layer VIctory / Broadside-RT
#
#  Perche' esiste: su una scheda da 8 GB i layer di questa famiglia
#  hanno bisogno di quattro tetti di memoria e di un profilo a bassa
#  risoluzione, altrimenti il quadro diventa nero e gli fps crollano.
#  E soprattutto: due istanze insieme rovinano la sessione. Questo
#  launcher mette insieme le due cose, con un menu.
#
#  Uso:
#    PASTA.cmd                    menu
#    PASTA.cmd -Profilo 1         un profilo senza menu
#    PASTA.cmd -Profilo 4 -NoStart  mostra cosa lancerebbe, senza lanciarlo
#
#  Configurazione: pasta.ini accanto a questo file (vedi pasta.ini.example).
# =============================================================
param(
    [string]$Profilo = '',
    [switch]$NoStart
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

# ---------------- configurazione ----------------
$conf = @{
    Victory        = ''
    Gioco          = ''
    VictoryHome    = ''
    Streamline     = ''
    FidelityFx     = ''
    TextureBudget  = '4200'   # MB di texture sulla scheda
    TextureSoft    = '2000'   # MB di copie in RAM
    RoomPercent    = '78'     # margine sotto il budget della scheda
    Fps            = '30'
    Autopilot      = '1'
    Profilo        = '1'
}

$ini = Join-Path $here 'pasta.ini'
if (Test-Path $ini) {
    foreach ($riga in Get-Content $ini) {
        $r = $riga.Trim()
        if (-not $r -or $r.StartsWith('#') -or $r.StartsWith(';')) { continue }
        if ($r -match '^\s*([^=]+?)\s*=\s*(.*)$') {
            $chiave = $Matches[1].Trim()
            $valore = $Matches[2].Trim().Trim('"')
            if ($conf.ContainsKey($chiave)) { $conf[$chiave] = $valore }
        }
    }
}

# ---------------- percorsi ----------------
function Primo([string[]]$candidati) {
    foreach ($c in $candidati) { if ($c -and (Test-Path $c)) { return $c } }
    return $null
}

$gioco = Primo @(
    $conf.Gioco,
    (Join-Path $here 'game_scarlett_master.exe'),
    (Get-ChildItem $here -Filter '*_scarlett_master.exe' -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName)
)
$vic = Primo @(
    $conf.Victory,
    (Join-Path $here 'victory.exe'),
    (Join-Path  '..\Broadside-RT\target\release\victory.exe')
)
$streamline = Primo @(
    $conf.Streamline,
    (Join-Path $here 'nvidia-sdk\Streamline\bin\x64'),
    (Join-Path  '..\Broadside-RT\nvidia-sdk\Streamline\bin\x64')
)
$fidelityfx = Primo @(
    $conf.FidelityFx,
    (Join-Path $here 'amd-sdk\FidelityFX\bin'),
    (Join-Path $here 'fidelityfx')
)
$dati = Primo @(
    $conf.VictoryHome,
    (Join-Path $here 'victory-data'),
    (Join-Path C:\Users\CERO\AppData\Local 'victory')
)

# ---------------- protezioni ----------------
function Esci([string]$testo) { Write-Host ''; Write-Host $testo; Write-Host ''; exit 1 }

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

# ---------------- profili ----------------
$profili = [ordered]@{
    '1' = @{ Nome = 'NORMALE       720p + DLSS Quality';     Scena = @('--series-s','--dlss','quality');                                           Extra = @() }
    '2' = @{ Nome = 'ZONE PESANTI  540p + DLSS Performance'; Scena = @('--series-s','--dlss','performance','--set','VICTORY_MENU_S_RES=540');     Extra = @() }
    '3' = @{ Nome = 'LEGGERO       360p + Ultra Performance'; Scena = @('--series-s','--dlss','ultraperformance','--set','VICTORY_MENU_S_RES=360'); Extra = @() }
    '4' = @{ Nome = 'DIAGNOSTICA   720p + strumenti accesi'; Scena = @('--series-s','--dlss','quality');                                           Extra = @('--set','VICTORY_ADVISOR=1','--set','VICTORY_STAGE_TIMES=2','--set','VICTORY_RELAY_TIMING=1','--set','VICTORY_PANEL=1') }
}

$ultimaFile = Join-Path $here 'pasta-ultima.txt'
$prec = if ($conf.Profilo -and $profili.Contains($conf.Profilo)) { $conf.Profilo } else { '1' }
if (Test-Path $ultimaFile) {
    $l = (Get-Content $ultimaFile -Raw).Trim()
    if ($profili.Contains($l)) { $prec = $l }
}

if (-not $Profilo) {
    while (-not $profili.Contains($Profilo)) {
        Clear-Host
        Write-Host '============================================================'
        Write-Host '    pasta-shader  -  launcher'
        Write-Host '============================================================'
        Write-Host ''
        foreach ($k in $profili.Keys) { Write-Host ("   {0}   {1}" -f $k, $profili[$k].Nome) }
        Write-Host ''
        Write-Host "   Invio = ultima scelta usata [$prec]"
        Write-Host ''
        $r = Read-Host 'Scelta'
        if ([string]::IsNullOrWhiteSpace($r)) { $r = $prec }
        $Profilo = $r.Trim()
        if (-not $profili.Contains($Profilo)) {
            Write-Host ''; Write-Host 'Scelta non valida: usa 1, 2, 3 o 4.'
            Start-Sleep -Seconds 2
        }
    }
}
$p = $profili[$Profilo]
if (-not $NoStart) { Set-Content -Path $ultimaFile -Value $Profilo -Encoding ASCII }

# ---------------- switch comuni ----------------
$comune = @(
    '--fps', ($conf.Fps), '--no-framegen-ready', '--no-ray-reconstruction'
    '--set', ('VICTORY_TEXTURE_BUDGET_MB=' + $conf.TextureBudget)
    '--set', ('VICTORY_TEXTURE_SOFT_MB=' + $conf.TextureSoft)
    '--set', ('VICTORY_TEXTURE_ROOM_PERCENT=' + $conf.RoomPercent)
    '--set', 'VICTORY_TEXTURE_KEEP=0'
    # cio' che su 8 GB occupa memoria video senza dare nulla
    '--set', 'VICTORY_FRAMEGEN=0', '--set', 'VICTORY_MFG_UNLOCKER=0'
    '--set', 'VICTORY_DLSS_RR=0', '--set', 'VICTORY_HDR=0'
    '--set', 'VICTORY_BVH_BUILDER=0', '--set', 'VICTORY_RT_NATIVE=0', '--set', 'VICTORY_RT_HW=0'
    # sottomissione: preset preso da foxhound v0.8.2 (commit 56a3241)
    '--set', 'VICTORY_SUBMIT_SPLIT=1', '--set', 'VICTORY_ASK_FIRST=1', '--set', 'VICTORY_OFF_LINE=1'
    '--set', 'VICTORY_STORE_BESIDE=1', '--set', 'VICTORY_FAULT_UNLOCKED=1', '--set', 'VICTORY_GUARD_HOT=50'
)

if ($dati)       { $env:VICTORY_HOME           = $dati }
if ($streamline) { $env:VICTORY_STREAMLINE_DIR = $streamline }
if ($fidelityfx) { $env:VICTORY_FIDELITYFX_DIR = $fidelityfx }
if ($conf.Autopilot -eq '1') { $env:VICTORY_AUTOPILOT = '1' }

$argomenti = @('play', $gioco) + $p.Scena + $comune + $p.Extra

if ($NoStart) {
    Write-Host ''
    Write-Host "Profilo: $($p.Nome)"
    Write-Host "Gioco:   $gioco"
    Write-Host "Layer:   $vic"
    Write-Host "Dati:    $dati"
    Write-Host ''
    Write-Host ("Comando: `"$vic`" " + ($argomenti -join ' '))
    Write-Host ''
    exit 0
}

# ---------------- avvio ----------------
Clear-Host
Write-Host ''
Write-Host "  Profilo: $($p.Nome)"
Write-Host ''
Write-Host '  Prima di giocare chiudi browser, Discord e OBS.'
Write-Host '  Alla schermata di caricamento premi INVIO.'
Write-Host '  In gioco:  F1 menu   F2 cosa limita gli fps   F3 statistiche'
Write-Host ''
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
