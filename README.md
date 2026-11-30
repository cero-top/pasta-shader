# pasta-shader

> A menu launcher for VIctory-family layers (Broadside-RT, foxhound) on an **8 GB** GPU:
> the four memory caps that took one machine from 4 fps to 21, a guard against two
> instances, and a one-command installer. No game files, no NVIDIA or AMD DLLs.
> The menu and the documentation are in Italian.

Un **launcher con menu** per far girare i layer della famiglia VIctory (Broadside-RT,
foxhound) su una scheda da **8 GB di memoria video**.

Nato da una giornata di misure su una RTX 3060 Ti: quattro tetti di memoria e un profilo a
bassa risoluzione portano questa famiglia di layer da **4 fps a 21 fps** nella stessa zona,
e tolgono i crolli a 4 fps. Questo launcher mette insieme quelle impostazioni, un menu e le
protezioni che servono davvero.

> **Non contiene file di gioco.** Nessun eseguibile del titolo, nessun asset, nessun dump:
> serve la tua copia, ottenuta legalmente. Non è affiliato né approvato da alcun publisher,
> da NVIDIA o da AMD.

## Cosa fa, e cosa gli altri launcher non fanno

| | |
|---|---|
| **Una sola istanza** | se il gioco è già aperto si rifiuta di partire e te lo dice. Due copie insieme esauriscono RAM e memoria video: quadro nero, 4 fps, sessioni perse |
| **Menu con profili** | 720p/Quality, 540p/Performance, 360p/Ultra, diagnostica — senza righe di comando |
| **Ricorda la scelta** | Invio ripete l'ultimo profilo |
| **Tetti di memoria** | i quattro `--set` che rendono giocabile una scheda da 8 GB |
| **Spegne lo spreco** | frame generation, mod di terzi, ray reconstruction, HDR e ray tracing: su 8 GB occupano memoria video senza dare nulla |
| **Configurazione fuori dal codice** | `pasta.ini`, con percorsi e tetti; nessun percorso cucito dentro lo script |
| **Percorsi cercati da solo** | `victory.exe`, la cartella del gioco, le DLL NVIDIA e AMD accanto al launcher |

## Le misure che lo giustificano

Su RTX 3060 Ti 8 GB, Windows 11, driver 621.40, layer Broadside-RT (`3c6961e`):

| | prima | dopo |
|---|---|---|
| frame rate nel mondo | 4 fps | **21 fps** |
| frame time | 224 ms | **47 ms** |
| scheda | 8.962 MB su 7.063 → **sopra** | al budget |
| memoria video riversata in RAM | 9.792 MB | ~8.000 MB |
| texture rifiutate | migliaia | 0 |

E con il preset di sottomissione di foxhound v0.8.2 (già nel codice del layer, qui acceso):
**26-31 fps** nelle zone leggere, con il cap di 30 toccato.

Cosa **non** risolve: nelle zone molto affollate (≈10.000 draw) la GPU diventa il collo di
bottiglia e si scende a 9-15 fps. Lì l'unica leva è la risoluzione (profilo 2) o l'hardware.

Il perché tecnico, con i numeri estratti dai log: [docs/diagnosi-vram.md](docs/diagnosi-vram.md).
Il protocollo per rifare le misure: [docs/protocollo-misura.md](docs/protocollo-misura.md).

## Come si usa

1. metti il launcher **nella cartella del gioco** (quella dell'eseguibile del titolo), con
   `victory.exe` e le cartelle `nvidia-sdk\` e `amd-sdk\` accanto — oppure indica i percorsi
   in `pasta.ini`;
2. doppio clic su **`PASTA.cmd`**;
3. scegli il profilo (Invio = l'ultimo usato);
4. alla schermata di caricamento **premi Invio**;
5. in gioco: **F1** menu, **F2** cosa limita gli fps, **F3** statistiche.

Prima di giocare chiudi browser, Discord e OBS: su 8 GB è la differenza fra 20 fps e 4.

## Configurazione

Copia `pasta.ini.example` in `pasta.ini` e sistema quello che ti serve. Le voci:

| Voce | Significato | Default |
|---|---|---|
| `Victory` | percorso di `victory.exe` | accanto al launcher |
| `Gioco` | percorso dell'eseguibile del titolo | accanto al launcher |
| `VictoryHome` | dati, log e cache del layer | `victory-data\` accanto |
| `Streamline` | DLL NVIDIA (DLSS) | `nvidia-sdk\Streamline\bin\x64` |
| `FidelityFx` | DLL AMD (FSR 3) | `amd-sdk\FidelityFX\bin` |
| `TextureBudget` | MB di texture sulla scheda | `4200` |
| `TextureSoft` | MB di copie in RAM | `2000` |
| `RoomPercent` | margine sotto il budget | `78` |
| `Fps` | cap del frame rate | `30` |
| `Autopilot` | preme Invio da solo sulle schermate | `1` |
| `Profilo` | profilo iniziale | `1` |

Prova senza lanciare niente:

```
PASTA.cmd -Profilo 2 -NoStart
```

Stampa il profilo e il comando esatto che userebbe.

## Cosa serve

- Windows 10/11 a 64 bit, 32 GB di RAM (il minimo: il titolo da solo ne usa 22-26);
- una scheda con **8 GB** di memoria video (provato su RTX 3060 Ti; su 4 GB i tetti vanno
  abbassati, vedi `docs/diagnosi-vram.md`);
- **il layer**: [Broadside-RT](https://github.com/Kemerd/Broadside-RT) compilato, oppure i
  suoi binari di release. Questo repository **non** li include: sono GPL-3.0 e si prendono
  da lì;
- le DLL di NVIDIA (`victory.exe get-dlss --ray-reconstruction`) e, se vuoi la frame
  generation FSR 3, quelle di AMD (`victory.exe get-fsr`). Non possono stare in un
  repository: le licenze non lo permettono;
- la **tua copia** del titolo.

## Il menu

Quello che si vede al doppio clic (testo vero, non un disegno):

```
============================================================
    pasta-shader  -  launcher
============================================================

   1   NORMALE       720p + DLSS Quality
   2   ZONE PESANTI  540p + DLSS Performance
   3   LEGGERO       360p + Ultra Performance
   4   DIAGNOSTICA   720p + strumenti accesi

   Invio = ultima scelta usata [1]

Scelta:
```

## v1.0 — cosa è stato misurato

Tutto su una macchina: Windows 11 24H2, Ryzen 5 5600X, 32 GB, **RTX 3060 Ti 8 GB**,
driver 621.40, layer Broadside-RT `3c6961e`.

| Cosa | Prima | Dopo |
|---|---|---|
| frame rate nel mondo | 4 fps | 21 fps |
| frame time | 224 ms | 47 ms |
| scheda | 8.962 MB su 7.063 (sopra) | 6.850 MB su 7.168 |
| memoria video riversata in RAM | 9.792 MB | ~8.000 MB |
| istanze fantasma del gioco | 10 insieme | 0 (la guardia) |
| pipeline da creare giocando | ~2.300 per sessione | 0 (82.804 precompilate) |

Con il preset di sottomissione di foxhound v0.8.2 acceso: **26-31 fps** nelle zone leggere,
col cap di 30 toccato.

## Test

Otto casi, tutti eseguiti sulla build pubblicata (`PASTA.cmd -Profilo N -NoStart`):

| Test | Esito |
|---|---|
| i quattro profili costruiscono un comando valido, con i tetti attaccati al nome | PASS |
| profilo 2 = 540p + DLSS Performance | PASS |
| profilo 4 accende advisor e stage times | PASS |
| la guardia blocca la seconda istanza (exit 1, con il perché) | PASS |
| senza la cartella del gioco, il messaggio dice cosa manca | PASS |

Il test a vuoto ha trovato due bug veri prima di arrivare a te: `$home` è di sola lettura in
Windows PowerShell, e `--set NOME=` concatenato senza parentesi produceva `--set NOME= 4200`,
cioè uno switch vuoto e un argomento vagante — i tetti non venivano applicati.

## Crediti e licenza

GPL-3.0-or-later, come il layer da cui dipende (vedi [LICENSE](LICENSE)).

Il layer è di [Kemerd/Broadside-RT](https://github.com/Kemerd/Broadside-RT) e, a monte,
[readmet3xt-lab/foxhound](https://github.com/readmet3xt-lab/foxhound),
[Marvisak/VIctory](https://github.com/Marvisak/VIctory) e i fork che la loro documentazione
nomina. Il preset di sottomissione (`SUBMIT_SPLIT`, `ASK_FIRST`, `OFF_LINE`, `STORE_BESIDE`,
`FAULT_UNLOCKED`, `GUARD_HOT`) viene dal loro v0.8.2 (commit `56a3241`), che lo aggiunge al
preset predefinito; il codice era già nel layer.

Qui c'è solo il launcher, la configurazione e le misure.
