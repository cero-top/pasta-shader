# =============================================================
#  pasta-shader  -  installer
#
#  Automates everything that can be automated:
#    1. locate the game folder (or ask for it);
#    2. read the latest Broadside-RT release and download its archive;
#    3. verify the archive's SHA-256 against the digest GitHub publishes;
#    4. install victory.exe next to the game;
#    5. fetch NVIDIA's DLSS files from NVIDIA;
#    6. precompile shaders and pipelines;
#    7. create a desktop shortcut;
#    8. launch the game (only if asked).
#
#  What it cannot do: obtain the game. Your own copy is required.
#
#  Usage:
#    INSTALLA.cmd                        everything, asking as needed
#    INSTALLA.cmd -Folder D:\MyDump      the game folder, no questions
#    INSTALLA.cmd -Test                  download, verify, extract; change nothing
#    INSTALLA.cmd -SkipPreload           skip step 6
#    INSTALLA.cmd -Launch                start the game at the end
# =============================================================
param(
    [Alias('Cartella')][string]$Folder = '',
    [Alias('Prova')][switch]$Test,
    [Alias('SenzaPreload')][switch]$SkipPreload,
    [Alias('Avvia')][switch]$Launch
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = 'Kemerd/Broadside-RT'
$api = "https://api.github.com/repos/$repo/releases/latest"

function Step([string]$t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Ok([string]$t) { Write-Host "   $t" -ForegroundColor Green }
function Warn([string]$t) { Write-Host "   $t" -ForegroundColor Yellow }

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

Write-Host ''
Write-Host '  pasta-shader  -  installer' -ForegroundColor White
Write-Host '  =========================='
Write-Host ''
Write-Host '  This program does not contain the game: your own copy is required.'
Write-Host ''

# ---------------- 1. game folder ----------------
Step '1/7  game folder'

function FindGame([string]$where) {
    if (-not $where -or -not (Test-Path $where)) { return $null }
    # The layer looks for this name first; the wildcard covers the same build.
    $c = Get-ChildItem $where -Filter '*_scarlett_master.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return $c.FullName }
    # Otherwise: the largest executable that is not the layer itself.
    $c = Get-ChildItem $where -Filter '*.exe' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notin @('victory.exe', 'victory-win10.exe') } |
        Sort-Object Length -Descending | Select-Object -First 1
    if ($c) { return $c.FullName }
    return $null
}

$game = $null
foreach ($candidate in @($Folder, $here)) {
    $game = FindGame $candidate
    if ($game) { break }
}

if (-not $game) {
    Warn 'No game executable found in this folder.'
    Write-Host ''
    Write-Host '  Name the folder that holds your dump (the one with the game'
    Write-Host '  executable), or press Enter to stop.'
    Write-Host ''
    $answer = Read-Host 'Game folder'
    if ([string]::IsNullOrWhiteSpace($answer)) { Write-Host 'Cancelled.'; exit 1 }
    $game = FindGame $answer.Trim('"')
    if (-not $game) { Write-Host 'No executable found in that folder.'; exit 1 }
}

$gameDir = Split-Path -Parent $game
Ok "game: $game"

# ---------------- 2. latest layer release ----------------
Step '2/7  latest layer release (Broadside-RT)'

try {
    $release = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'pasta-shader-installer' } -TimeoutSec 30
} catch {
    Write-Host "   cannot read the releases: $($_.Exception.Message)"
    Write-Host '   download it by hand from https://github.com/Kemerd/Broadside-RT/releases'
    exit 1
}

$asset = $release.assets | Where-Object { $_.name -like '*.zip' } | Select-Object -First 1
if (-not $asset) { Write-Host '   the release has no zip: download it by hand.'; exit 1 }
Ok "release $($release.tag_name): $($asset.name)  ($([math]::Round($asset.size / 1MB, 1)) MB)"

$temp = Join-Path $env:TEMP ('pasta-shader-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force $temp | Out-Null
$zip = Join-Path $temp $asset.name

Write-Host '   downloading...'
$ProgressPreference = 'SilentlyContinue'
Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip `
    -Headers @{ 'User-Agent' = 'pasta-shader-installer' } -TimeoutSec 600

# ---------------- 3. verify the download ----------------
Step '3/7  verify the downloaded file'
$expected = $null
if ($asset.digest -and $asset.digest -match '^sha256:([0-9a-f]{64})$') { $expected = $Matches[1] }
$actual = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if ($expected) {
    if ($actual -ne $expected) {
        Write-Host '   SHA-256 mismatch: this is not the published file. Stopping.' -ForegroundColor Red
        Write-Host "   expected: $expected"
        Write-Host "   actual:   $actual"
        exit 1
    }
    Ok "SHA-256 verified ($($actual.Substring(0, 16))...)"
} else {
    Warn "the release publishes no SHA-256; file hash: $actual"
}

# ---------------- 4. install the layer ----------------
Step '4/7  install the layer'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$extracted = Join-Path $temp 'extracted'
[IO.Compression.ZipFile]::ExtractToDirectory($zip, $extracted)

$layer = Get-ChildItem $extracted -Recurse -Filter 'victory.exe' -File | Select-Object -First 1
if (-not $layer) { Write-Host '   the archive holds no victory.exe.'; exit 1 }
if ($Test) {
    Ok "TEST: victory.exe found in the archive ($([math]::Round($layer.Length / 1MB, 1)) MB), not copied"
} else {
    Copy-Item $layer.FullName (Join-Path $gameDir 'victory.exe') -Force
    Ok "victory.exe installed ($([math]::Round($layer.Length / 1MB, 1)) MB)"
    foreach ($name in 'victory-win10.exe', 'PLAY.cmd', 'PRECOMPILE.cmd', 'LaunchAMD.bat') {
        $f = Get-ChildItem $extracted -Recurse -Filter $name -File | Select-Object -First 1
        if ($f) { Copy-Item $f.FullName (Join-Path $gameDir $name) -Force }
    }
}

# The launcher itself, next to the game (unless it is already there).
foreach ($name in 'PASTA.cmd', 'pasta-shader.ps1') {
    $source = Join-Path $here $name
    if ((Test-Path $source) -and ((Split-Path $source -Parent) -ne $gameDir) -and -not $Test) {
        Copy-Item $source $gameDir -Force
    }
}

if ($Test) {
    Write-Host ''
    Ok 'Test finished: nothing on this PC was changed.'
    Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
    exit 0
}

# ---------------- 5. NVIDIA files ----------------
Step '5/7  NVIDIA files (DLSS, about 113 MB from NVIDIA)'
$env:VICTORY_HOME = Join-Path $gameDir 'victory-data'
Push-Location $gameDir
try {
    & (Join-Path $gameDir 'victory.exe') get-dlss --ray-reconstruction
    if ($LASTEXITCODE -eq 0) { Ok 'NVIDIA files in place' }
    else { Warn 'NVIDIA files did not arrive: the game still runs, with its own upscaling' }
} catch {
    Warn "NVIDIA download failed: $($_.Exception.Message)"
}

# ---------------- 6. precompile ----------------
if (-not $SkipPreload) {
    Step '6/7  precompile shaders and pipelines (5-25 minutes, do not close this window)'
    $jobs = [Math]::Max(2, [Environment]::ProcessorCount - 4)
    & (Join-Path $gameDir 'victory.exe') preload --jobs $jobs $gameDir
    if ($LASTEXITCODE -eq 0) { Ok 'precompile finished' }
    else { Warn 'precompile did not finish: you can run it again from the menu, entry 0 or P' }
} else {
    Step '6/7  precompile skipped (-SkipPreload)'
}
Pop-Location

# ---------------- 7. desktop shortcut ----------------
Step '7/7  desktop shortcut'
$shortcut = Join-Path ([Environment]::GetFolderPath('Desktop')) 'pasta-shader.lnk'
$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($shortcut)
$link.TargetPath = Join-Path $gameDir 'PASTA.cmd'
$link.WorkingDirectory = $gameDir
$icon = Join-Path $gameDir 'assets\avvio.ico'
if (Test-Path $icon) { $link.IconLocation = "$icon,0" }
$link.Description = 'pasta-shader: launch menu'
$link.Save()
Ok "shortcut created: $shortcut"

Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ''
Write-Host '  Done.' -ForegroundColor Green
Write-Host ''
Write-Host '  From now on: double-click the "pasta-shader" shortcut.'
Write-Host '  First time: pick 0 in the menu and let it prepare shaders and pipelines.'
Write-Host '  Pick the profile that matches your card''s video memory.'
Write-Host '  Press ENTER at the loading screen.'
Write-Host '  In game: F1 menu, F2 what limits the frame rate, F3 statistics.'
Write-Host ''
Write-Host '  Before playing, close your browser, Discord and OBS.'
Write-Host ''

if ($Launch) {
    Set-Location $gameDir
    & (Join-Path $gameDir 'PASTA.cmd')
}
