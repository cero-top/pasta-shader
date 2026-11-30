# Quickstart

From the GitHub release page to the first launch, in six steps.

> **No game files are in this package**: bring your own copy. No NVIDIA or AMD DLLs either:
> the installer fetches them from their official sources.

## 1. Download

From the **Releases** page → `v1.0` → the asset **`pasta-shader-v1.0.zip`** (about 7 MB).
It holds the launcher, the installer and the documentation. Nothing else.

## 2. Unzip into the game folder

Not into a subfolder: into the folder that holds your dump's executable. If Windows asks to
merge, **merge**: nothing of the game is overwritten.

```
D:\Games\MyDump\
├── <game executable>.exe
├── PASTA.cmd                 <- double-click to play
├── INSTALLA.cmd              <- double-click the first time
├── pasta-shader.ps1
├── README.md
└── docs\
```

## 3. Double-click `INSTALLA.cmd`

It does everything that can be automated:

| Step | What it does |
|---|---|
| 1/7 | finds the game folder (or asks for it) |
| 2/7 | reads the **latest** layer release (Broadside-RT) and downloads it, about 14 MB |
| 3/7 | **verifies the SHA-256** against the digest GitHub publishes |
| 4/7 | puts `victory.exe` next to the game |
| 5/7 | fetches NVIDIA's DLSS files from NVIDIA, about 113 MB |
| 6/7 | precompiles shaders and pipelines |
| 7/7 | creates the **pasta-shader** desktop shortcut |

It needs internet and takes **10-15 minutes**. If Windows warns that the script is unsigned:
*More info* → *Run anyway*.

To see what it would do without changing anything:

```powershell
powershell -ExecutionPolicy Bypass -File .\INSTALLA.ps1 -Test
```

## 4. Open the shortcut and choose

```
   0   Prepare EVERYTHING: shaders + every pipeline   << VERY IMPORTANT, do this before you play
   P   Prepare shaders + the pipelines already used (the short one, if you are in a hurry)

   1   24 GB      2   16 GB      3   12 GB
   4    8 GB      5    6 GB      6   diagnostics
```

- **`0` the first time**: compiles everything, and afterwards you should see no pipeline
  stalls at all. It is the most important thing to do before playing; it can be interrupted
  and resumes where it was.
- **then the profile for your card**, chosen by **video memory**, not by model. Only the
  8 GB profile is measured; the others are estimates and the menu says so.
- **Enter** repeats the last choice.

The very first start does not show this menu: the launcher says the pipelines must be compiled
first and runs the preparation itself, then offers the profiles with the one matching your card
already selected. Every later start comes straight here.

## 5. In game

- **press ENTER** at the loading screen — without it the game waits there forever;
- **F1** settings menu, **F2** what limits the frame rate, **F3** statistics;
- **close your browser, Discord and OBS** first: on an 8 GB card that is the difference
  between 20 fps and 4;
- **one copy only**: the launcher refuses to start while the game is already running, and
  says why. Two copies at once turn the picture black.

## 6. Afterwards

| When | What to do |
|---|---|
| after an NVIDIA driver update | `0` or `P` again |
| after the first half hour of play | `P`, to keep the new pipelines |
| something looks wrong | `PASTA.cmd -Profilo 4 -NoStart` prints the command it would run, without launching |

## When something goes wrong

| Symptom | Meaning |
|---|---|
| "the game is already running" | another copy is open: close it from its own menu |
| the black window closes at once | `victory.exe` is missing: run `INSTALLA.cmd` again |
| black picture on entering an area | textures are still loading: wait 30 seconds; if it stays black, close and reopen once |
| stutter in the first minutes | you did not run `0`: that is compilation, not a defect |
| the launcher says the executable is missing | it is not in the game folder: move it there, or name the path in `pasta.ini` |

## What is deliberately not in this package

- **the game**: your own legally obtained copy is required;
- **NVIDIA and AMD DLLs**: their licences forbid redistribution, and the installer takes
  them from their official sources;
- **third-party binaries**: the layer is downloaded from its own release and checked by hash.
