# Guida rapida (italiano)

Dalla pagina delle release di GitHub al primo avvio, in sei passi.

> **Non c'è il gioco in questo pacchetto**: serve la tua copia. Non ci sono nemmeno le DLL
> di NVIDIA e AMD: le scarica l'installer dalle fonti ufficiali.

## 1. Scarica

Dalla pagina **Releases** → `v1.0` → allegato **`pasta-shader-v1.0.zip`** (circa 7 MB).
Contiene il launcher, l'installer e la documentazione. Nient'altro.

## 2. Scompatta nella cartella del gioco

Non in una sottocartella: dentro la cartella che contiene l'eseguibile del tuo dump. Se
Windows chiede di unire, **unisci**: non sovrascrive niente del gioco.

```
D:\Games\MioDump\
├── <eseguibile del gioco>.exe
├── PASTA.cmd                 <- doppio clic qui per giocare
├── INSTALLA.cmd              <- doppio clic qui la prima volta
├── pasta-shader.ps1
├── README.md
└── docs\
```

## 3. Doppio clic su `INSTALLA.cmd`

Fa tutto quello che si può automatizzare:

| Passo | Cosa fa |
|---|---|
| 1/7 | trova la cartella del gioco (o la chiede) |
| 2/7 | legge l'**ultima** release del layer (Broadside-RT) e la scarica, circa 14 MB |
| 3/7 | **verifica lo SHA-256** del file contro quello pubblicato da GitHub |
| 4/7 | mette `victory.exe` accanto al gioco |
| 5/7 | scarica i file NVIDIA (DLSS) da NVIDIA, circa 113 MB |
| 6/7 | precompila shader e pipeline |
| 7/7 | crea l'icona **pasta-shader** sul desktop |

Serve internet e ci vogliono **10-15 minuti**. Se Windows avvisa che lo script non è
firmato: *Ulteriori informazioni* → *Esegui comunque*.

Se preferisci vedere cosa farebbe senza toccare niente:

```powershell
powershell -ExecutionPolicy Bypass -File .\INSTALLA.ps1 -Test
```

## 4. Apri dall'icona e scegli

```
   0   Prepara TUTTO: shader + tutte le pipeline   << IMPORTANTISSIMO, fallo prima di giocare
   P   Prepara gli shader + le pipeline gia' usate (la rapida, se hai fretta)

   1   24 GB      2   16 GB      3   12 GB
   4    8 GB      5    6 GB      6   diagnostica
```

- **`0` la prima volta**: compila tutto, e dopo non dovresti più vedere scatti da pipeline.
  È la cosa più importante da fare prima di giocare; si può interrompere e riprende.
- **poi il profilo della tua scheda**, scelto dalla **memoria video**, non dal modello.
  Solo l'8 GB è misurato; gli altri sono stime e il menu lo dice.
- **Invio** ripete l'ultima scelta.

Il primissimo avvio non mostra questo menu: il launcher dice che le pipeline vanno compilate
prima e le compila lui, poi propone i profili con quello giusto per la tua scheda gia' scelto.
Gli avvii successivi arrivano direttamente qui.

## 5. Nel gioco

- alla schermata di caricamento **premi Invio** — senza, resta fermo lì;
- **F1** menu delle impostazioni, **F2** cosa limita gli fps, **F3** statistiche;
- **chiudi browser, Discord e OBS** prima di partire: su una scheda da 8 GB è la differenza
  fra 20 fps e 4;
- **una sola copia**: il launcher si rifiuta di partire se il gioco è già aperto, e dice
  perché. Due copie insieme fanno diventare il quadro nero.

## 6. Dopo

| Quando | Cosa fare |
|---|---|
| dopo un aggiornamento del driver NVIDIA | di nuovo `0` o `P` |
| dopo la prima mezz'ora di gioco | `P`, per fissare le pipeline nuove |
| qualcosa non va | `PASTA.cmd -Profilo 4 -NoStart` stampa il comando che userebbe, senza lanciare niente |

## Se qualcosa non va

| Sintomo | Cosa significa |
|---|---|
| «the game is already running» | c'è un'altra copia aperta: chiudila dal suo menu |
| finestra nera che si chiude subito | manca `victory.exe`: rilancia `INSTALLA.cmd` |
| quadro nero entrando in una zona | sta caricando le texture: aspetta 30 secondi; se resta, chiudi e riapri una volta |
| scatti nei primi minuti | non hai fatto `0`: è la compilazione, non un difetto |
| il launcher dice che manca l'eseguibile | non è nella cartella del gioco: spostalo lì, o indica il percorso in `pasta.ini` |

## Cosa non è in questo pacchetto, di proposito

- **il gioco**: serve la tua copia, ottenuta legalmente;
- **le DLL di NVIDIA e AMD**: le loro licenze non permettono la ridistribuzione, e l'installer
  le prende dalle fonti ufficiali;
- **binari di terzi**: il layer si scarica dalla sua release, verificato per hash.
