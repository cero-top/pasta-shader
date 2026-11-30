# Note per chi mette mano a questo repository

Vale per persona o agente. Corto di proposito: leggilo prima della prima modifica.

## Che cos'è, e che cosa non è

Qui c'è **solo il launcher**: menu, guardia sulle istanze, tetti di memoria, installer, e le
misure che li giustificano. Il layer (il programma che fa girare il gioco) sta altrove:
[Kemerd/Broadside-RT](https://github.com/Kemerd/Broadside-RT), GPL-3.0-or-later.

Non aggiungere qui codice del layer, binari del layer, né file del gioco.

## Regole che non si trattano

- **Niente file del gioco**, in nessuna forma: eseguibili, asset, dump, log con percorsi che
  nominano il titolo.
- **Niente DLL di NVIDIA o di AMD.** Le loro licenze non permettono la ridistribuzione: si
  scaricano con `victory.exe get-dlss` e `get-fsr`. Per questo sono in `.gitignore`.
- **Nessun nome di titolo**, da nessuna parte: né in codice, né in commenti, documentazione,
  messaggi di commit, nomi di file o cartelle. La famiglia di progetti a monte lo vieta
  senza eccezioni. Si scrive "il titolo".
- **Nessun percorso personale** nel codice o negli esempi: i ripieghi sono relativi a
  `$here` oppure standard (`%LOCALAPPDATA%\victory`).
- **GPL-3.0-or-later** per tutto quello che c'è qui.

## La piattaforma: Windows PowerShell 5.1

Il launcher deve girare sul PowerShell che Windows ha già, non sull'ultimo. Quindi:

- **niente** `??`, `?.`, operatore ternario `x ? a : b`, `ForEach-Object -Parallel`,
  `Join-String`, `Get-Content -AsByteStream`;
- `$home`, `$host`, `$args`, `$input`, `$error` sono **variabili riservate o di sola
  lettura**: una variabile che si chiama `$home` fa fallire lo script a ogni avvio (è
  successo, ed è il primo bug che questo repository ha avuto);
- `Set-StrictMode` no: il codice usa valori facoltativi della configurazione;
- per i parametri facoltativi, `if ($valore) { ... }`, non l'operatore di coalescenza.

Verifica sempre con `powershell.exe` (5.1), non solo con `pwsh` (7):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\pasta-shader.ps1 -Profilo 1 -NoStart
```

## Costruire comandi: la trappola numero due

In PowerShell `'--set', 'NOME=' + $valore` **non** produce un solo argomento: la virgola ha
precedenza più alta della somma, quindi l'array diventa `'--set'`, `'NOME='`, `$valore` e la
riga di comando esce `--set NOME= 4200` — uno switch **vuoto** e un argomento vagante. I
tetti non vengono applicati, e non si vede nessun errore.

Sempre fra parentesi:

```powershell
'--set', ('VICTORY_TEXTURE_BUDGET_MB=' + $conf.TextureBudget)
```

Corollario: quando generi codice o configurazione con `.Replace()`, usa **stringhe a
virgolette singole**. Con le doppie, `$here` e `$env:LOCALAPPDATA` vengono espansi *adesso* e
nel file finisce il percorso di chi ha eseguito lo script.

## Fine riga e codifica

| File | Fine riga | Codifica |
|---|---|---|
| `*.ps1`, `*.cmd` | CRLF | ASCII o UTF-8 **senza** BOM |
| `*.txt` | CRLF | UTF-8 **con** BOM (Notepad) |
| `*.md`, `.gitignore` | LF | UTF-8 |

Nelle righe `echo` dei `.cmd` **niente accenti**: la console usa la codepage OEM e li mostra
come caratteri strani. Scrivi "e'", "piu'", "perche'".

## La guardia sulle istanze

`pasta-shader.ps1` si rifiuta di partire se esiste **qualsiasi** processo `victory.exe`.
Non è una gentilezza: due copie insieme esauriscono RAM e memoria video, il quadro diventa
nero e il frame rate crolla. Non indebolirla, non aggiungere eccezioni "solo se è la stessa
cartella".

## Come si prova, senza giocare

Quattro prove che non avviano niente:

```powershell
# 1. costruzione del comando: stampa profilo, percorsi e comando, senza lanciare
.\pasta-shader.ps1 -Profilo 4 -NoStart

# 2. installer: scarica la release, verifica lo SHA-256, estrae, non modifica il PC
.\INSTALLA.ps1 -Prova -Cartella 'D:\percorso\del\dump'

# 3. la guardia: un finto victory.exe (una copia di ping.exe) deve farla scattare
Copy-Item C:\Windows\System32\ping.exe "$env:TEMP\victory.exe"
Start-Process "$env:TEMP\victory.exe" -ArgumentList '-n','60','127.0.0.1'
.\pasta-shader.ps1 -Profilo 1 -NoStart   # deve uscire con codice 1

# 4. la prova da utente sconosciuto: copia pulita dei soli file tracciati
git archive --format=zip -o "$env:TEMP\repo.zip" HEAD
Expand-Archive "$env:TEMP\repo.zip" "$env:TEMP\prova" -Force
```

**Mai** `git archive | tar -x`: passando dallo standard output di PowerShell il flusso
binario si corrompe e l'archivio esce "damaged tar archive".

## I profili

I profili sono per **classe di memoria video**, non per scheda: 24, 16, 12, 8 e 6 GB, più
una voce di diagnostica. Ognuno porta i suoi tre tetti (`Budget`, `Soft`, `Room`) e la sua
scena. Quando ne tocchi uno:

- **aggiorna la tabella nel README** nello stesso commit: due tabelle che divergono sono
  peggio di nessuna tabella;
- **non presentare come misurato ciò che non lo è.** Solo il profilo 8 GB è stato misurato
  (4 → 21 fps su una RTX 3060 Ti); gli altri sono derivati in proporzione e la parola
  "stima" resta nel menu e nel README finché qualcuno non li prova;
- il pavimento dei tetti è **4.200 MB** sul profilo 8 GB: sotto, il layer rifiuta le texture
  e il quadro diventa scuro (25.000 rifiuti contati in una run). Gli altri profili scendono
  in proporzione, mai sotto i 2.400 MB.

## La preparazione (voce P)

Due voci, di proposito: **0** (preload --all, tutte le ~82.000 pipeline, 25-60 minuti) e **P**
(preload, solo quelle delle run precedenti, 5-25 minuti). `preload` traduce gli shader e costruisce le pipeline che le run precedenti hanno usato. È
l'unica cosa che toglie gli stalli da 100-200 ms, e va rifatta dopo ogni cambio di driver o
di traduttore. Non toglierla dal menu e non nascondere il tempo che ci vuole: un utente che
la interrompe a metà deve sapere che riprende da dove era.

## Mappa dei file

| File | Cosa ci sta dentro |
|---|---|
| `pasta-shader.ps1` | il launcher: configurazione, percorsi, guardia, menu, profili, avvio |
| `PASTA.cmd` | doppio clic: chiama lo script, tiene la finestra aperta se fallisce |
| `INSTALLA.ps1` | i sette passi dell'installazione |
| `INSTALLA.cmd` | doppio clic sull'installer |
| `pasta.ini.example` | le voci di configurazione, con i valori misurati |
| `README.md` | cosa fa, i numeri, come si usa |
| `ISTRUZIONI.txt` | la versione semplice, per chi non è tecnico |
| `docs/diagnosi-vram.md` | perché quei quattro tetti, con i numeri dei log |
| `docs/protocollo-misura.md` | come rifare le misure |

## Cosa non toccare

- `pasta.ini`, `pasta-ultima.txt`, `victory-data/`: roba dell'utente, è in `.gitignore`;
- la cartella del gioco: il launcher ci scrive solo `victory.exe` e i suoi file, e solo su
  richiesta esplicita dell'installer;
- i file di NVIDIA e AMD già scaricati.

## Commit

Prosa semplice, minuscola, che dice il perché. Niente punti esclamativi, niente linguaggio
di vendita. Un commit, una cosa. Se una modifica cambia il comportamento, il messaggio dice
cosa cambiava prima.
