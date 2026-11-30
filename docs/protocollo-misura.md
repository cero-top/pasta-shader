# Protocollo di prova — Broadside-RT su una GPU da 8 GB (RTX 3060 Ti)

Scopo: produrre **una misura riproducibile** invece di un'impressione. È esattamente
il dato che manca al progetto: nel loro documento sulle pull request, quasi tutte le
correzioni pensate per le schede da 8 GB sono state scartate con la motivazione
"nessuno l'ha misurata su una 8 GB".

Regola d'oro: **una modifica per run, stesso percorso, stesso tempo**. Due modifiche
insieme = zero informazione.

---

## 0. Preparazione (una volta sola)

- [ ] File di paging **attivo** (Gestione automatica). Senza, il caricamento della
      prima scena muore di *commit*, non di VRAM: è il caso documentato su una 3060 Ti.
- [ ] Driver NVIDIA aggiornato.
- [ ] **Nessun overclock o undervolt** (MSI Afterburner, auto-tune NVIDIA app): le
      impostazioni stabili altrove qui producono `DXGI_ERROR_*` e device removed.
- [ ] Chiudi browser, launcher, Discord, OBS: il collo di bottiglia è anche la RAM/commit.
- [ ] `TdrDelay = 10` (DWORD) in `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers`,
      poi riavvio. Serve perché i lavori lunghi su shader e BVH superano il limite di 2 s.
- [ ] Non avviare il gioco mentre gira `PRECOMPILE.cmd`: scrivono la stessa cache.

## 1. Run A — baseline

```powershell
cd C:\percorso\Broadside-RT

powershell -ExecutionPolicy Bypass -File scripts\play-nvidia.ps1 `
  -Exe 'D:\Games\MyDump\game_scarlett_master.exe' `
  -SeriesS -Dlss performance -NoFrameGenReady -Fps 30 -NoMenu
```

`-NoMenu` è obbligatorio per misurare: senza, le scelte salvate in F1 sovrascrivono
i parametri e la run non è quella che hai chiesto.

Segna subito, a mano:

| Cosa | Valore |
|---|---|
| Arriva al menu? | |
| Arriva alla cutscene? | |
| Il 3D si vede? (sì / nero / a chiazze) | |
| Texture a bassa risoluzione? | |
| FPS in mondo aperto (F3) | |
| Crash? (codice, se lo dà) | |

## 2. Run B — la configurazione che su una 3060 Ti ha mostrato la scena

```powershell
powershell -ExecutionPolicy Bypass -File scripts\play-nvidia.ps1 `
  -Exe 'D:\Games\MyDump\game_scarlett_master.exe' `
  -SeriesS -Dlss performance -NoFrameGenReady -Fps 30 -NoMenu `
  -More @{VICTORY_THIN='0'; VICTORY_JOIN_PARTS='1'}
```

Nel loro test è l'unica in cui il 3D è comparso (con zone scure). Se qui vedi
qualcosa e in A no, **quella è già una scoperta da riportare**.

## 3. Run C — liberare la riserva per i render target

Sulla stessa base della run che ha funzionato, aggiungi:

```powershell
  -More @{VICTORY_THIN='0'; VICTORY_JOIN_PARTS='1';
          VICTORY_CARD_ROOM_FOR_TARGETS_MB='1024';
          VICTORY_CARD_ROOM_FOR_TARGETS_SETTLE_MS='5000'}
```

Sulle schede con budget ≤ 8 GiB la riserva di default è 2.560 MB: abbassarla a 1.024
restituisce ~1,5 GB alle texture. Il rischio è l'opposto: se i target crescono davvero,
la coda texture torna a essere rifiutata. Per questo si misura.

## 4. Run D — solo se C è stabile

```powershell
  -More @{...come C...; VICTORY_TEXTURE_ROOM_PERCENT='92'}
```

Default 90, il launcher mette 86. Alzarlo dà più spazio alle texture e lo toglie ai
target: è l'altro piatto della stessa bilancia.

---

## 5. Cosa estrarre dal log

Il log della run più recente:

```powershell
$log = Get-ChildItem "$env:LOCALAPPDATA\victory\logs\*.log" |
       Sort-Object LastWriteTime | Select-Object -Last 1
$log.FullName

Select-String -Path $log.FullName -Pattern `
  'console','switches','memory sample','texture memory kept','memory in blocks',`
  'windows outside buffers','no room','refused','FRAME GEN','budget' |
  Select-Object -ExpandProperty Line
```

Numeri da confrontare fra A / B / C / D:

- `in use` della scheda contro il suo budget (dalla riga `memory sample`);
- quanti MB di texture e quanti di staging (`memory in blocks`);
- quanti MB **rifiutati** alla coda texture ("no room" / "refused");
- fps mediani e frame time.

Per i numeri aggregati, invece di leggere a occhio:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\play-rig.ps1 -Summary
```

## 6. Template per la issue (in inglese: il progetto è in inglese)

Titolo: `8 GB (RTX 3060 Ti): <una frase su cosa succede>`

```markdown
**Card:** GeForce RTX 3060 Ti, <VRAM> MB, driver <version>
**System:** Windows <10/11 build>, <RAM> GB, page file: <automatic / size>
**Build:** <release tag or commit>, shader cache: <cold / warm>
**Command:**
<the exact play-nvidia.ps1 line>

**What happens:** <menu / cutscene / world; black 3D? low-res textures? crash code?>

**Log lines:**
```
<paste: console, switches, memory sample, texture memory kept,
memory in blocks, windows outside buffers, and any 'no room'/'refused' counts>
```

**Tried:** <the switches you changed, one per run, with what changed>

**Note:** no title is named here, as the repository requires.
```

### Regole da rispettare nel report

- **Mai il nome del titolo**, né il publisher, né personaggi o luoghi: è una regola
  del repository, senza eccezioni. Si scrive "the title".
- Un log per configurazione, ognuna con il suo comando esatto.
- Allegare `.dmp` e `.log` se c'è un crash.

## 7. Cosa NON serve

- Non aprire issue senza log: verrebbe chiusa.
- Non confrontare run fatte in scene diverse: il numero non significa nulla.
- Non mischiare due modifiche nella stessa run.
- Non aspettarti tempi rapidi: il progetto ha un solo PC di riferimento e 28 issue aperte.

---

## Il contributo, in una frase

Non "ho provato e non va", ma: **"su 8 GB, con questo comando, la scena si vede solo
con `THIN=0` e `JOIN_PARTS=1`, e liberando 1,5 GB di riserva target gli fps passano da
X a Y e i rifiuti della coda texture da N a M"**. Quella frase vale più di dieci
segnalazioni, ed è esattamente quella che a loro manca.
