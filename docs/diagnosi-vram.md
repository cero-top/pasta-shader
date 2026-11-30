# Diagnosi dai log — dove stanno i 7,7 GB, e cosa provare in che ordine

Dalla run `victory-nvidia-play-20261130-114118-6376.log` (2,6 fps, 384 ms/frame).
Tutti i numeri vengono dalle righe `memory sample`, `texture queue's room` e
`textures picked by index` di quella run.

## La scomposizione

| Voce | Valore | Dove |
|---|---|---|
| texture caricate sulla scheda | **27.943 texture = 6.170 MB** | `textures picked by index` |
| texture ancora in attesa | 13.310 | idem |
| texture ferme su scheda piena | 49.476 | idem |
| copie host delle texture (in RAM) | 4.527 MB | `memory sample` |
| "windows" (in RAM) | 3.656 MB | idem |
| memoria della scheda riversata nella RAM di sistema | **5.563 MB** | idem |
| processo committato | 23.394 MB su 32 GB | idem |
| RAM libera | **321-662 MB — "room critical"** | idem |

Cartello: `the card 7.677 MB in use of a budget of 4.669 MB, 5.563 MB of the PC's shared
with it in use`. Cioè: la scheda è 3 GB oltre, e Windows ha messo **5,5 GB di roba della
scheda nella RAM di sistema**. Da lì i 121 ms di GPU e i 95 ms di copie di ritorno: quelle
texture si leggono attraverso il bus PCIe.

## Perché il budget crolla

Non è una causa sola. Il budget DXGI scende quando **altri processi occupano la GPU**, e
scende anche quando **Windows è sotto pressione di RAM**. In questa run ci sono entrambe:
la RAM è a 321 MB liberi mentre la scheda usa 5,5 GB di RAM condivisa. Le due pressioni si
alimentano: più spill → meno RAM → budget più basso → più spill.

## Le leve, ordinate per byte che liberano

Il tetto va messo **sotto il budget minimo osservato** (4,1-4,7 GB), non sotto quello
iniziale di 7,2: è il minimo che conta, ed è quello che arriva a metà run.

```bat
:: 1. LA PIÙ GROSSA. Le texture occupano 6.170 MB: mettine un tetto esplicito.
::    (resource.rs:2041; il tetto si applica alle copie delle texture, non ai target)
--set VICTORY_TEXTURE_BUDGET_MB=3800

:: 2. Le copie host sono 4.527 MB di RAM, e la RAM è critica: metti un tetto anche lì.
--set VICTORY_TEXTURE_SOFT_MB=2000

:: 3. Margine sotto un budget che si restringe (86 % oggi, applicato al budget del momento)
--set VICTORY_TEXTURE_ROOM_PERCENT=72

:: 4. Sfratto più rapido di quello che non si vede
--set VICTORY_TEXTURE_KEEP=0
--set VICTORY_TEXTURE_AWAY_MS=1000

:: 5. Solo se nei log compare una riga grossa "kept for card copies of title buffers"
::    (in una run erano 850 MB, in questa 0)
--set VICTORY_CARD_BUFFERS=0
```

Fuori dagli switch, due cose che liberano altrettanto:

- **chiudere tutto il resto che tocca la GPU e la RAM** (browser con accelerazione
  hardware, Discord, OBS, e la UI dell'agente stesso): la RAM libera era 321 MB;
- **Series S a 540p invece di 720p**: a risoluzione interna più bassa il titolo chiede mip
  più piccoli, quindi le stesse texture occupano meno. È l'unica leva che riduce la
  *domanda*, non l'offerta.

## Come si legge il risultato

Nella riga `memory sample`:

- `the card X MB in use of a budget of Y MB` → **X deve stare sotto Y**, sempre, non solo
  all'inizio;
- `Z MB of the PC's shared with it in use` → **deve scendere verso 0**: se resta a migliaia
  di MB, la scheda sta ancora leggendo dalla RAM e il frame time non scenderà;
- `room critical` sulla RAM → va eliminato, altrimenti il budget ricrollerà.

Nella riga `texture queue's room`: `no room, new textures wait` deve diventare raro. Se
resta, il tetto è ancora troppo alto per il budget minimo.

## Il rischio da non pagare

Un tetto troppo basso non fa crashare: fa **texture mancanti** (oggetti neri, superfici
lisce, volti senza faccia). Si riconosce da `passed over unmapped` e `held on a full card`
che salgono, e dal quadro. Se succede, alza il tetto di 500 MB e ripeti — è una scala, non
un interruttore.

## Perché questa è la strada giusta e non la riserva target

Nella stessa run la riserva per i render target tiene **613-621 MB**. Le texture ne
occupano **6.170**. Il rapporto è dieci a uno: qualunque esperimento sulla riserva può
spostare al massimo il 10 % del problema, e non è quello che manda la scheda 3 GB oltre il
budget.
