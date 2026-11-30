# =============================================================
#  pasta-shader  -  INSTALLA
#
#  Fa tutto quello che si puo' automatizzare:
#   1. trova la cartella del gioco (o la chiede);
#   2. scarica l'ultima release di Broadside-RT e ne verifica lo SHA-256;
#   3. mette victory.exe accanto al gioco;
#   4. scarica i file NVIDIA (DLSS) dalla fonte ufficiale;
#   5. precompila shader e pipeline (una volta, 5-10 minuti);
#   6. crea l'icona sul desktop;
#   7. avvia il gioco (se lo chiedi).
#
#  Quello che NON puo' fare: procurarti il gioco. Serve la tua copia.
#
#  Uso:
#    INSTALLA.cmd                       tutto, con domande
#    INSTALLA.cmd -Cartella D:\MioDump  cartella data, senza chiedere
#    INSTALLA.cmd -Prova                solo scarica e verifica, non installa
#    INSTALLA.cmd -SenzaPreload         salta la precompilazione
#    INSTALLA.cmd -Avvia                avvia il gioco alla fine
# =============================================================
param(
    [string]$Cartella = '',
    [switch]$Prova,
    [switch]$SenzaPreload,
    [switch]$Avvia
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = 'Kemerd/Broadside-RT'
$api  = "https://api.github.com/repos/$repo/releases/latest"

function Passo([string]$t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Fatto([string]$t) { Write-Host "   $t" -ForegroundColor Green }
function Guaio([string]$t) { Write-Host "   $t" -ForegroundColor Yellow }

Write-Host ''
Write-Host '  pasta-shader  -  installazione' -ForegroundColor White
Write-Host '  =============================='
Write-Host ''
Write-Host '  Questo programma non contiene il gioco: serve la tua copia.'
Write-Host ''

# ---------------- 1. cartella del gioco ----------------
Passo '1/7  cartella del gioco'

function TrovaGioco([string]$dove) {
    if (-not $dove -or -not (Test-Path $dove)) { return $null }
    $c = Get-ChildItem $dove -Filter '*_scarlett_master.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return $c.FullName }
    $c = Get-ChildItem $dove -Filter '*.exe' -File -ErrorAction SilentlyContinue |
         Where-Object { $_.Name -notin @('victory.exe','victory-win10.exe') } |
         Sort-Object Length -Descending | Select-Object -First 1
    if ($c) { return $c.FullName }
    return $null
}

$gioco = $null
foreach ($cand in @($Cartella, $here)) {
    $gioco = TrovaGioco $cand
    if ($gioco) { break }
}

if (-not $gioco) {
    Guaio 'Non trovo l eseguibile del gioco in questa cartella.'
    Write-Host ''
    Write-Host '  Indica la cartella che contiene il tuo dump (quella con'
    Write-Host '  l eseguibile del titolo), oppure premi Invio per uscire.'
    Write-Host ''
    $risposta = Read-Host 'Cartella del gioco'
    if ([string]::IsNullOrWhiteSpace($risposta)) { Write-Host 'Annullato.'; exit 1 }
    $gioco = TrovaGioco $risposta.Trim('"')
    if (-not $gioco) { Write-Host 'Non trovo nessun eseguibile in quella cartella.'; exit 1 }
}

$cartellaGioco = Split-Path -Parent $gioco
Fatto "gioco: $gioco"

# ---------------- 2. release del layer ----------------
Passo '2/7  ultima release del layer (Broadside-RT)'

try {
    $rel = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'pasta-shader-installer' } -TimeoutSec 30
} catch {
    Write-Host "   non riesco a leggere le release: $($_.Exception.Message)"
    Write-Host '   scaricala a mano da https://github.com/Kemerd/Broadside-RT/releases'
    exit 1
}

$asset = $rel.assets | Where-Object { $_.name -like '*.zip' } | Select-Object -First 1
if (-not $asset) { Write-Host '   la release non ha uno zip: scaricala a mano.'; exit 1 }
Fatto "release $($rel.tag_name): $($asset.name)  ($([math]::Round($asset.size/1MB,1)) MB)"

$temp = Join-Path $env:TEMP ('pasta-shader-' + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Force $temp | Out-Null
$zip = Join-Path $temp $asset.name

Write-Host '   scarico...'
$ProgressPreference = 'SilentlyContinue'
Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -Headers @{ 'User-Agent' = 'pasta-shader-installer' } -TimeoutSec 600

# ---------------- 3. verifica SHA-256 ----------------
Passo '3/7  verifica del file scaricato'
$atteso = $null
if ($asset.digest -and $asset.digest -match '^sha256:([0-9a-f]{64})$') { $atteso = $Matches[1] }
$reale = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if ($atteso) {
    if ($reale -ne $atteso) {
        Write-Host "   SHA-256 diverso: il file non e' quello pubblicato. Mi fermo." -ForegroundColor Red
        Write-Host "   atteso: $atteso"
        Write-Host "   reale : $reale"
        exit 1
    }
    Fatto "SHA-256 verificato ($($reale.Substring(0,16))...)"
} else {
    Guaio "la release non pubblica lo SHA-256; hash del file: $reale"
}

# ---------------- 4. estrazione di victory.exe ----------------
Passo '4/7  estrazione del layer'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$estratto = Join-Path $temp 'estratto'
[IO.Compression.ZipFile]::ExtractToDirectory($zip, $estratto)

$layer = Get-ChildItem $estratto -Recurse -Filter 'victory.exe' -File | Select-Object -First 1
if (-not $layer) { Write-Host '   lo zip non contiene victory.exe.'; exit 1 }
$destinazione = Join-Path $cartellaGioco 'victory.exe'
if ($Prova) {
    Fatto "PROVA: victory.exe trovato nello zip ($([math]::Round($layer.Length/1MB,1)) MB), non copiato"
} else {
    Copy-Item $layer.FullName $destinazione -Force
    Fatto "victory.exe installato ($([math]::Round($layer.Length/1MB,1)) MB)"
    # gli altri file della release, se ci sono
    foreach ($n in 'victory-win10.exe','PLAY.cmd','PRECOMPILE.cmd','LaunchAMD.bat') {
        $f = Get-ChildItem $estratto -Recurse -Filter $n -File | Select-Object -First 1
        if ($f) { Copy-Item $f.FullName (Join-Path $cartellaGioco $n) -Force }
    }
}

# il launcher di pasta-shader accanto al gioco
foreach ($n in 'PASTA.cmd','pasta-shader.ps1') {
    $sorgente = Join-Path $here $n
    if ((Test-Path $sorgente) -and ((Split-Path $sorgente -Parent) -ne $cartellaGioco) -and -not $Prova) {
        Copy-Item $sorgente $cartellaGioco -Force
    }
}

if ($Prova) {
    Write-Host ''
    Fatto 'Prova finita: nessuna modifica fatta al PC.'
    Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
    exit 0
}

# ---------------- 5. file NVIDIA ----------------
Passo '5/7  file NVIDIA (DLSS, circa 113 MB dalla fonte ufficiale)'
$env:VICTORY_HOME = if (Test-Path (Join-Path $cartellaGioco 'victory-data')) { Join-Path $cartellaGioco 'victory-data' } else { Join-Path $cartellaGioco 'victory-data' }
Push-Location $cartellaGioco
try {
    & (Join-Path $cartellaGioco 'victory.exe') get-dlss --ray-reconstruction
    if ($LASTEXITCODE -eq 0) { Fatto 'file NVIDIA a posto' } else { Guaio 'i file NVIDIA non sono arrivati: il gioco parte lo stesso, con upscaling interno' }
} catch { Guaio "download NVIDIA non riuscito: $($_.Exception.Message)" }

# ---------------- 6. precompilazione ----------------
if (-not $SenzaPreload) {
    Passo '6/7  precompilazione di shader e pipeline (5-10 minuti, non chiudere)'
    $jobs = [Math]::Max(2, [Environment]::ProcessorCount - 4)
    & (Join-Path $cartellaGioco 'victory.exe') preload --jobs $jobs $cartellaGioco
    if ($LASTEXITCODE -eq 0) { Fatto 'precompilazione fatta' } else { Guaio 'precompilazione non completata: puoi rifarla con 1-prepara o PASTA.cmd' }
} else {
    Passo '6/7  precompilazione saltata (-SenzaPreload)'
}
Pop-Location

# ---------------- 7. icona ----------------
Passo '7/7  icona sul desktop'
$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'pasta-shader.lnk'
$sh = New-Object -ComObject WScript.Shell
$s = $sh.CreateShortcut($lnk)
$s.TargetPath = Join-Path $cartellaGioco 'PASTA.cmd'
$s.WorkingDirectory = $cartellaGioco
$ico = Join-Path $cartellaGioco 'assets\avvio.ico'
if (Test-Path $ico) { $s.IconLocation = "$ico,0" }
$s.Description = 'pasta-shader: menu di avvio'
$s.Save()
Fatto "icona creata: $lnk"

Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ''
Write-Host '  Fatto.' -ForegroundColor Green
Write-Host ''
Write-Host '  D ora in poi: doppio clic sull icona "pasta-shader".'
Write-Host '  Alla schermata di caricamento premi INVIO.'
Write-Host '  In gioco: F1 menu, F2 cosa limita gli fps, F3 statistiche.'
Write-Host ''
Write-Host '  Prima di giocare chiudi browser, Discord e OBS.'
Write-Host ''

if ($Avvia) {
    Set-Location $cartellaGioco
    & (Join-Path $cartellaGioco 'PASTA.cmd')
}
