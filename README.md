# pasta-shader

[![checks](https://github.com/cero-top/pasta-shader/actions/workflows/checks.yml/badge.svg)](https://github.com/cero-top/pasta-shader/actions/workflows/checks.yml)

**A menu launcher for VIctory-family layers (Broadside-RT, foxhound) on 6 to 24 GB GPUs.**
Profiles by video memory, a guard against two instances, and a one-command installer.

*Made in Italy, by an Italian.* The UI is bilingual: **English by default**, Italian with
`Lingua = it` in `pasta.ini` (or `-Lingua it`).

> **No game files are included**: no executable, no assets, no dump. Bring your own legally
> obtained copy. Not affiliated with or endorsed by any publisher, NVIDIA or AMD.

## The problem this solves

On an 8 GB card, this family of layers ends up **over the card's budget**: Windows then
moves part of the video memory into system RAM, every texture access crosses PCIe, and the
frame rate collapses. Measured before any of this existed, on an RTX 3060 Ti:

```
card      8,962 MB in use against a 7,063 MB budget
spilled   9,792 MB into system RAM
result    4 fps, 224 ms a frame, "no room, new textures wait" on nearly every line
```

The fix is four memory limits plus turning off everything that costs video memory and gives
nothing back on a card of this size. After:

| | before | after |
|---|---|---|
| frame rate in the world | 4 fps | **21 fps** |
| frame time | 224 ms | **47 ms** |
| card | 8,962 MB of 7,063 (over) | 6,850 MB of 7,168 |
| video memory spilled into RAM | 9,792 MB | ~8,000 MB |

The technical write-up, with the numbers taken from the logs, is in
[docs/diagnosi-vram.md](docs/diagnosi-vram.md).

## The menu

A profile per **memory class**, not per card:

```
==============================================================
    pasta-shader  -  launcher
==============================================================

    Pick by your card's video memory:

    1   24 GB   1440p + DLSS Quality          (estimate)
    2   16 GB   1440p + DLSS Balanced         (estimate)
    3   12 GB   1440p + DLSS Performance      (estimate)
    4    8 GB   720p + DLSS Quality           <= measured
    5    6 GB   540p + DLSS Performance       (estimate)
    6      -     Diagnostics (720p + F2/F3)

   P   Prepare shaders and pipelines (5-25 minutes, once)

   Enter = last choice used [4]

   pasta-shader  -  made in Italy
```

| Profile | Textures on card | Host copies in RAM | Budget line | Scene |
|---|---|---|---|---|
| 1 · 24 GB | 14,000 MB | 6,000 MB | 88 % | 1440p, DLSS Quality |
| 2 · 16 GB | 9,000 MB | 4,000 MB | 86 % | 1440p, DLSS Balanced |
| 3 · 12 GB | 6,500 MB | 3,000 MB | 84 % | 1440p, DLSS Performance |
| **4 · 8 GB** | **4,200 MB** | **1,500 MB** | **84 %** | **720p, DLSS Performance** |
| 5 · 6 GB | 2,400 MB | 1,200 MB | 70 % | 540p, DLSS Performance |
| 6 · diagnostics | as 8 GB | as 8 GB | 78 % | 720p + F2, F3, stage times |

**About the numbers**: the **8 GB profile is the measured one** (4 → 21 fps on an RTX 3060
Ti, Windows 11, driver 621.40, layer `3c6961e`). The others are derived in proportion — the
same shares of the budget, the same structure — and **have not been tried**. They are marked
as estimates in the menu and here. If you run a 12 GB card and find the right values, send
them.

Every profile also turns off what costs video memory and earns nothing here: frame
generation, the third-party MFG unlocker, DLSS Ray Reconstruction, HDR10 and ray tracing.

## `0` and `P` — prepare shaders and pipelines

The title does not ship compiled for your card: the layer translates its programs while you
play. The first time it meets a new effect it stops to compile it, and you see 100-200 ms
stalls. **Do this before you play for the first time.** It is not a suggestion: without it the
first session stutters badly and it looks like the launcher does not work.

Two entries compile them up front:

- **`0` — everything**: every shader and every pipeline the layer knows (about 82,000). 25 to
  60 minutes. The surest way never to see a pipeline stall, and the longest.
- **`P` — the short one**: the shaders and the pipelines earlier runs already used. 5 to 25
  minutes, and enough to play.

| Part | What | Time |
|---|---|---|
| 1 | translate the game's shaders (about 26,900) | 1-2 minutes |
| 2 | build the pipelines earlier runs used | a few minutes, up to 25 |

Run it again **after an NVIDIA driver update** and **after the first half hour of play** (to
keep the pipelines the game created). It can be interrupted with CTRL+C and resumes where it
was. The launcher offers it by itself on a machine where the layer's data folder does not
exist yet.

## Protections

| | |
|---|---|
| **One instance only** | if any `victory.exe` is running it refuses to start and says why. Two copies at once exhaust RAM and video memory: black picture, 4 fps. This was the single biggest cause of "it runs at 4 fps" found while building this |
| **File checks** | a missing `victory.exe` or game executable is reported with the command that fixes it, instead of failing silently |
| **Remembers the choice** | Enter repeats the last profile |
| **Paths found by itself** | `victory.exe`, the game folder, NVIDIA's and AMD's DLLs next to the launcher; otherwise `pasta.ini` |

## Install

Short versions, from the release page to the first launch:
[English](docs/quickstart.md) · [italiano](docs/quickstart.it.md)


**The first start is the preparation.** With no state on this machine the launcher does not
show the profile menu at all: it says the pipelines must be compiled first, runs the full
preparation (0) with the heartbeat, and only then offers the profiles, with the one that
matches your card preselected (it reads the video memory from the registry, because WMI
reports 4 GB for anything larger). Every later start goes straight to the menu.

**Before every start it checks the cache.** If the compiled shaders and the pipeline library
are not where the layer looks for them, it does not start the game: it runs the preparation
and says so. A start without them is a black picture and multi-second stalls, which is what
made people call this broken. `-SaltaPreparazione` forces the start anyway, and the state
lives in `pasta-stato.txt` and `pasta-preparato.txt` next to the launcher.

**The desktop shortcut is created once**, verified on every start (and regenerated when it
points elsewhere), and falls back to a plain `Pasta.url` when the desktop cannot be written,
as happens with some OneDrive redirections.

The archive holds **only this launcher** (about 400 KB): no layer, no DLLs, no game files. The layer comes from its own release, fetched by the installer.

**The automatic way** — `INSTALLA.cmd`, seven steps:

1. finds the game folder (or asks for it);
2. reads the **latest** Broadside-RT release and downloads it;
3. **verifies the SHA-256** against the digest GitHub publishes;
4. puts `victory.exe` next to the game;
5. fetches NVIDIA's DLSS files from NVIDIA;
6. precompiles shaders and pipelines;
7. creates a desktop shortcut.

`INSTALLA.cmd -Test` does all of it **without changing anything**: it downloads, verifies,
extracts and prints what it would do. `-SkipPreload` skips step 6, `-Launch` starts the game at
the end. The Italian names (`-Prova`, `-SenzaPreload`, `-Avvia`, `-Cartella`) still work as aliases.

**By hand**: put `victory.exe` and the `nvidia-sdk\` folder next to the game, run
`PASTA.cmd`, choose your memory class, and press Enter at the loading screen.

## Requirements

- Windows 10 or 11, x64, **32 GB of RAM** (the title uses 22-26 on its own), an SSD;
- a GPU with **6 GB or more** of video memory (8 GB measured; the others are estimates);
- the layer: [Kemerd/Broadside-RT](https://github.com/Kemerd/Broadside-RT), fetched by the
  installer or built by you;
- **your own copy** of the title.

NVIDIA's DLSS files are downloaded from NVIDIA at the first start: their licence does not
allow shipping them. AMD's FidelityFX DLLs only if you want FSR 3 frame generation.

## Configuration

Copy `pasta.ini.example` to `pasta.ini`. All keys are optional.

| Key | Meaning | Default |
|---|---|---|
| `Victory` | path to `victory.exe` | next to the launcher |
| `Gioco` | path to the game executable | next to the launcher |
| `VictoryHome` | layer data, logs and cache | `victory-data\` next to the launcher |
| `Streamline` | NVIDIA DLSS DLLs | `nvidia-sdk\Streamline\bin\x64` |
| `FidelityFx` | AMD FSR 3 DLLs | `amd-sdk\FidelityFX\bin` |
| `Fps` | frame cap | `30` |
| `Autopilot` | press Enter by itself on waiting screens | `1` |
| `Profilo` | starting profile | `4` |
| `Lingua` | `en` (default) or `it` | `en` |

Dry runs, no launch:

```
PASTA.cmd -Profilo 2 -NoStart       # print profile, paths and the exact command
PASTA.cmd -Prepara -NoStart         # print the preload command
PASTA.cmd -Lingua en -NoStart       # same, in English
```

## Tests

Nine cases, all run against the published build:

| Test | Result |
|---|---|
| the six profiles carry their own limits (14,000 / 9,000 / 6,500 / 4,200 / 2,400 / 4,200 MB) and build a valid command | PASS |
| `P` builds the right `preload --jobs N` command | PASS |
| the guard stops a second instance (exit 1, with the reason) | PASS |
| the installer verifies the release SHA-256 and changes nothing with `-Prova` | PASS |
| a clean copy with nothing next to it stops and says what is missing | PASS |

The dry run found two real bugs before they reached anyone: `$home` is read-only in Windows
PowerShell 5.1, and `--set NAME=` concatenated without parentheses produced `--set NAME= 4200`
— an empty switch and a stray argument, so **the limits were never applied and nothing said
so**.

## Lineage: what is ours, and what is not

This repository is a **launcher**. It does not contain the layer that runs the title, and it
does not contain a single line written by the layer's authors copied in here.

The chain, oldest first:

| Project | What it is | Licence |
|---|---|---|
| [Marvisak/VIctory](https://github.com/Marvisak/VIctory) | the original layer: loader, runtime services, the D3D12 back end and the shader recompiler | GPL-3.0 |
| [readmet3xt-lab/foxhound](https://github.com/readmet3xt-lab/foxhound) | a VIctory fork tuned for NVIDIA RTX: DLSS Super Resolution and Frame Generation, Series X at 1440p, fewer stalls | GPL-3.0 |
| [Kemerd/Broadside-RT](https://github.com/Kemerd/Broadside-RT) | a foxhound-based fork: pipelines assembled from loose pieces, the parallel submitting thread, 32:9, HDR10, Reflex, ray tracing | GPL-3.0 |

**What pasta-shader adds**: a PowerShell menu with profiles by video-memory class and their
measured limits, the single-instance guard, the installer that fetches and SHA-256-verifies
the layer, the precompile orchestration, and the measurements behind the numbers — plus the
profile defaults (the submission preset) that foxhound v0.8.2 turned on in its own launcher.

**What it does not claim**: none of the layer's work is ours. `victory.exe` is Broadside-RT's
build, taken unmodified from its own release when the installer fetches it. If a number here
about frame rates looks good, the credit for the machinery is theirs; what we measured and
adjusted is the memory budget it lives inside.

The layer is fetched, never vendored: `INSTALLA.cmd` downloads the release from
`Kemerd/Broadside-RT`, checks its SHA-256 against the digest GitHub publishes, and puts it
where the launcher expects it. The source of that build is in that repository, as GPL-3.0
requires.

## Credits and licence

GPL-3.0-or-later; see [LICENSE](LICENSE).

The layer is [Kemerd/Broadside-RT](https://github.com/Kemerd/Broadside-RT) and, upstream,
[readmet3xt-lab/foxhound](https://github.com/readmet3xt-lab/foxhound) and
[Marvisak/VIctory](https://github.com/Marvisak/VIctory). The submission preset
(`SUBMIT_SPLIT`, `ASK_FIRST`, `OFF_LINE`, `STORE_BESIDE`, `FAULT_UNLOCKED`, `GUARD_HOT`) comes
from foxhound v0.8.2 (commit `56a3241`), which added it to its defaults — the code was already
in the layer.

Here there is only the launcher, the configuration and the measurements.

---

*Italiano*: il menu e il launcher parlano anche italiano (lo scelgono da Windows). Le
istruzioni rapide per chi non è tecnico sono in [ISTRUZIONI.txt](ISTRUZIONI.txt), la guida
passo-passo in [docs/quickstart.it.md](docs/quickstart.it.md), e le regole per chi modifica il codice in
[AGENTS.md](AGENTS.md) — in italiano, come il resto della documentazione interna.
