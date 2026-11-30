# Notes for anyone changing this repository

For a person or an agent. Deliberately short: read it before the first edit.

## Scope

This repository holds **the launcher only**: menu, single-instance guard, memory limits,
profile table, installer, and the measurements that justify them. The layer that runs the
title lives elsewhere: [Kemerd/Broadside-RT](https://github.com/Kemerd/Broadside-RT),
GPL-3.0-or-later. Do not add layer code, layer binaries or game files here.

## Rules that are not negotiable

- **No game files**, in any form: executables, assets, dumps, or logs whose paths name the
  title.
- **No NVIDIA or AMD DLLs.** Their licences forbid redistribution; the layer fetches them
  with `victory.exe get-dlss` and `get-fsr`. They are in `.gitignore` for that reason.
- **No title name anywhere**: not in code, comments, documentation, commit messages, file
  or folder names. The upstream family of projects forbids it with no exceptions. Write
  "the title".
- **No personal paths** in code or examples. Fallbacks are either relative to `$here` or
  standard (`%LOCALAPPDATA%\victory`).
- **GPL-3.0-or-later** for everything in here.

## Language of the product

English is the default in the UI (en), Italian is a configuration choice (Lingua = it).
Code, comments, the installer and this file are English. ISTRUZIONI.txt stays Italian on
purpose: it is the guide for a non-technical Italian user, and translating it loses them.

## Target platform: Windows PowerShell 5.1

The launcher must run on the PowerShell Windows already has, not the newest. Therefore:

- no `??`, `?.`, ternary `x ? a : b`, `ForEach-Object -Parallel`, `Join-String`,
  `Get-Content -AsByteStream`;
- `$home`, `$host`, `$args`, `$input`, `$error` are **reserved or read-only**: a variable
  named `$home` breaks the script on every start (this was the repository's first bug);
- no `Set-StrictMode`: the code relies on optional configuration values;
- for optional values use `if ($value) { ... }`, not a null-coalescing operator.

Always verify with `powershell.exe` (5.1), not only with `pwsh` (7):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\pasta-shader.ps1 -Profilo 4 -NoStart
```

## Building command lines: the second trap

In PowerShell, `'--set', 'NAME=' + $value` does **not** produce one argument: the comma binds
tighter than the addition, so the array becomes `'--set'`, `'NAME='`, `$value` and the command
line comes out as `--set NAME= 4200` — an **empty** switch plus a stray argument. The limits
are never applied and nothing is logged.

Always parenthesise:

```powershell
'--set', ('VICTORY_TEXTURE_BUDGET_MB=' + $conf.TextureBudget)
```

Corollary: when generating code or configuration with `.Replace()`, use **single-quoted**
strings. With double quotes, `$here` and `$env:LOCALAPPDATA` expand at generation time and
the executing machine's path ends up inside the file.

## Line endings and encoding

| Files | Line endings | Encoding |
|---|---|---|
| `*.ps1`, `*.cmd` | CRLF | ASCII or UTF-8 **without** BOM |
| `*.txt` | CRLF | UTF-8 **with** BOM (Notepad) |
| `*.md`, `.gitignore`, `*.yml` | LF | UTF-8 |

Inside `.cmd` `echo` lines use no accented characters: the console runs on the OEM code page
and renders them as garbage.

## The single-instance guard

`pasta-shader.ps1` refuses to start if **any** `victory.exe` process exists. This is not
politeness: two copies at once exhaust RAM and video memory, the picture goes black and the
frame rate collapses. Do not weaken it and do not add "same folder only" exceptions.

## Testing without launching anything

Four checks that start no game:

```powershell
# 1. command construction: prints profile, paths and the exact command
.\pasta-shader.ps1 -Profilo 4 -NoStart

# 2. installer: downloads the release, verifies the SHA-256, extracts, changes nothing
.\INSTALLA.ps1 -Test -Folder 'D:\path\to\dump'

# 3. the guard: a fake victory.exe (a copy of ping.exe) must trip it
Copy-Item C:\Windows\System32\ping.exe "$env:TEMP\victory.exe"
Start-Process "$env:TEMP\victory.exe" -ArgumentList '-n','60','127.0.0.1'
.\pasta-shader.ps1 -Profilo 1 -NoStart   # must exit 1

# 4. the stranger test: a clean copy of the tracked files only
git archive --format=zip -o "$env:TEMP\repo.zip" HEAD
Expand-Archive "$env:TEMP\repo.zip" "$env:TEMP\prova" -Force
```

**Never** `git archive | tar -x`: piping through PowerShell's stdout corrupts the binary
stream and the archive comes out as "damaged tar archive".

## The first start

Without `pasta-preparato.txt` or `pasta-stato.txt` the launcher does not show the menu: it
runs the full preparation, writes both files, and only then offers the profiles. The state
file also records the desktop shortcut answer and whether it was created. A cache check before
every start blocks the launch when `cache\shaders` and `cache\pipelines\host-pipelines.bin` are
missing or empty, and runs the preparation instead. `-SaltaPreparazione` forces a start; use it
in tests rather than weakening the guard. `-NoStart` prints the profile, the limits, the cache
verdict and the simulated shortcut without touching anything.

## Profiles

Profiles are keyed by **video-memory class**, not by card: 24, 16, 12, 8 and 6 GB, plus a
diagnostics entry. Each carries its own three limits (`Budget`, `Soft`, `Room`) and its own
scene arguments. When you touch one:

- **update the table in `README.md` in the same commit**: two tables that disagree are worse
  than no table;
- **never present an estimate as a measurement.** Only the 8 GB profile has been measured
  (4 → 21 fps on an RTX 3060 Ti); the rest are derived in proportion and the word "estimate"
  stays in the menu and the README until someone runs them;
- the floor is **4,200 MB** on the 8 GB profile: below it the layer refuses textures and the
  picture goes dark (25,000 refusals counted in one run). The other profiles scale down in
  proportion and never go below 2,400 MB.

## Preparation (entries 0 and P)

Two entries, on purpose: **0** (`preload --all`, every known pipeline, ~82,000, 25-60
minutes) and **P** (`preload`, only the pipelines earlier runs used, 5-25 minutes).
`preload` translates the title's shaders and builds its pipelines; it is the only thing that
removes the 100-200 ms stalls, and it must be run again after a driver or translator change.

Keep both entries visible, and keep saying that preparing first is important, not optional:
a first session without it stutters and looks like the launcher is broken. Never hide the
time it takes, and always say that interrupting it keeps the work done so far.

## File map

| File | Contents |
|---|---|
| `pasta-shader.ps1` | the launcher: configuration, path resolution, guard, menu, profiles, launch |
| `PASTA.cmd` | double-click entry: calls the script, keeps the window open on failure |
| `INSTALLA.ps1` | the seven installation steps |
| `INSTALLA.cmd` | double-click entry for the installer |
| `pasta.ini.example` | configuration keys with the measured values |
| `README.md` | English: what it does, the numbers, how to use it |
| `ISTRUZIONI.txt` | Italian quick guide for non-technical users |
| `AGENTS.md` | this file |
| `docs/quickstart.md` | English quickstart: release page to first launch |
| `docs/quickstart.it.md` | the same in Italian |
| `docs/diagnosi-vram.md` | why those four limits, with the numbers from the logs |
| `docs/protocollo-misura.md` | how to reproduce the measurements |
| `.github/workflows/checks.yml` | CI: syntax on 5.1 and 7, CRLF, no binaries, no title names |

## Do not touch

- `pasta.ini`, `pasta-ultima.txt`, `victory-data/`: user state, all in `.gitignore`;
- the game folder: the launcher writes `victory.exe` and its own files there only when the
  installer is explicitly run;
- NVIDIA and AMD files already downloaded.

## Commits

Plain lowercase prose that says why. No exclamation marks, no sales language. One commit,
one change. If behaviour changes, the message says what it was before.
