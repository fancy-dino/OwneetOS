---
title: Guida completa
subtitle: Tutto quello che la tua console sa fare, passo dopo passo
contents: Indice
version: Per OwneetOS 0.1
back: owneetos.org
backtext: OwneetOS trasforma un PC in una console da usare con il controller, dal divano: i tuoi giochi Steam e GOG, i tuoi giochi per altre console con il programma di emulazione, i tuoi video e la tua musica, e le app di streaming che scegli tu.
licence: OwneetOS è software libero, sotto la GNU General Public License 3.0 o successiva. Steam, GOG e gli altri nomi in questa guida sono marchi dei rispettivi proprietari e indicano solo ciò che funziona con OwneetOS; OwneetOS non è affiliato a loro.
---

## Benvenuto

Questa guida mostra tutto quello che OwneetOS sa fare: come installarlo, come muoversi nella console e come giocare,
guardare e ascoltare. Ogni schermata è una vera schermata della console.

### Basta un controller

Usi tutta la console con un controller, dal primo avvio all'ultima partita. I pulsanti sono disegnati come li disegna la
console in fondo a ogni schermata: {A} sceglie, {B} torna indietro, {LB} e {RB} passano da una sezione all'altra, e
{Home} (il pulsante centrale del controller) ti riporta sempre alla console.

> Con un controller PlayStation o Nintendo la console disegna i pulsanti di quel controller: questa guida usa quelli Xbox.

### Com'è fatta la console

La console ha quattro sezioni, una accanto all'altra nella barra in alto: **Home**, **Libreria**, **App** e
**Impostazioni**. {LB} e {RB} passano dall'una all'altra. In fondo a ogni schermata la console ti dice cosa fa lì ogni
pulsante.

## Prima di cominciare

### Requisiti

| | Minimi | Consigliati |
|---|---|---|
| Processore | 64 bit (x86-64) | 64 bit (x86-64) |
| Firmware | UEFI | UEFI |
| Memoria | 4 GB di RAM | 8 GB di RAM |
| Grafica | qualsiasi scheda | con supporto Vulkan |
| Disco | 32 GB | 32 GB + lo spazio necessario per i giochi |
| Per installare | una chiavetta USB da 4 GB o più | una chiavetta USB da 4 GB o più |
| Controller | Bluetooth o con il cavo | Bluetooth o con il cavo |

> Senza Vulkan la console funziona in **modalità ridotta**: la Home non può aprirsi sopra un gioco in corso, quindi una
> pressione breve di {Home} non fa nulla e tenerlo premuto per 2 secondi chiude il gioco; i giochi che richiedono Vulkan
> non partono.

Scrivendo OwneetOS sulla chiavetta USB tutto quello che contiene viene cancellato: assicurati che sia vuota.

### Il tuo PC si avvia in modalità UEFI?

1. In Windows apri Start, scrivi `msinfo32` e apri **Informazioni di sistema**.
2. Cerca la riga **Modalità BIOS**. **UEFI**: il tuo PC supporta OwneetOS. **Legacy**: il PC si avvia alla vecchia
   maniera; quasi tutti i PC dal 2012 in poi possono passare a UEFI nelle impostazioni del firmware (vedi "Avvia il PC
   dalla chiavetta"). Un PC che non può passare a UEFI non supporta OwneetOS.

> L'installazione cancella tutto il disco che scegli, Windows compreso. Prima copia su un altro disco quello che vuoi
> tenere.

## Installare OwneetOS

### Scarica OwneetOS

OwneetOS è un solo file, un'**immagine ISO** di circa 2 GB. Premi **Scarica** in alto a destra su owneetos.org: il link
porta al sito di SourceForge, dove parte il download. Il nome del file è simile a `owneetos-X.Y.Z-x86_64.iso`, dove X, Y
e Z corrispondono al numero di versione.

### Controlla il download

Due controlli, per chi li vuole fare. Non servono per installare OwneetOS.

**Il file è completo?** Dalla stessa pagina scarica anche `owneetos-X.Y.Z-x86_64.iso.sha256`, nella stessa cartella
dell'ISO, poi calcola il codice del file:

- **Windows**: in quella cartella apri PowerShell e scrivi `Get-FileHash owneetos-X.Y.Z-x86_64.iso`.
- **macOS**: nel Terminale, in quella cartella, scrivi `shasum -a 256 owneetos-X.Y.Z-x86_64.iso`.
- **Linux**: in un terminale, in quella cartella, scrivi `sha256sum -c owneetos-X.Y.Z-x86_64.iso.sha256`: deve dire
  **OK**.

Su Windows e macOS apri il file `.sha256` con un editor di testo: il suo codice lungo deve essere uguale a quello che hai
ottenuto (maiuscole o minuscole non contano). Se non lo è, scarica di nuovo l'ISO.

**È davvero nostro?** Ti serve GnuPG (su Windows, Gpg4win). Scarica anche `owneetos-X.Y.Z-x86_64.iso.sig`, la nostra
firma, e la nostra chiave pubblica `owneetos.asc` da owneetos.org, nella stessa cartella. Importa la chiave una volta sola
con `gpg --import owneetos.asc`, poi controlla la firma con `gpg --verify owneetos-X.Y.Z-x86_64.iso.sig`. Deve dire
**Good signature from "OwneetOS Package Signing"**, con l'impronta della chiave primaria
`B3BD F4E3 E477 2D3F 7E86 1A87 8D02 23BC EE51 456E`.

### Scrivi l'immagine scaricata

Tutto quello che c'è sulla chiavetta viene cancellato. Lo fanno programmi gratuiti come:

- **balenaEtcher** (Windows, macOS, Linux): scegli l'ISO, scegli la chiavetta, poi Flash.
- **Ventoy** (Windows, Linux): installalo sulla chiavetta una volta, poi copia l'ISO sulla chiavetta come un file
  qualsiasi. La chiavetta può tenere anche altre ISO.

### Avvia il PC dalla chiavetta

Inserisci la chiavetta, accendi il PC e premi subito, più volte, il tasto del menu di avvio. Scegli la chiavetta:
compare con il suo nome o con quello del produttore (per esempio "USB HDD"). Se compare due volte, scegli la voce che
contiene "UEFI".

| Marca della scheda madre | Menu di avvio | Impostazioni del firmware |
|---|---|---|
| Acer | F12 (prima attiva "F12 Boot Menu" nel firmware) | F2 (fissi: Canc) |
| ASUS | Esc (portatili), F8 (fissi) | F2 o Canc |
| Dell | F12 | F2 |
| HP | Esc, poi F9 | Esc, poi F10 |
| Lenovo | F12, o il pulsante Novo | F2 (IdeaPad, Yoga), F1 (ThinkPad, fissi) |
| MSI | F11 | Canc |
| Gigabyte | F12 | Canc |
| ASRock | F11 | F2 o Canc |
| Microsoft Surface | tieni Volume giù, premi Accensione | tieni Volume su, premi Accensione |

I tasti possono cambiare da un modello all'altro: spesso il PC li mostra per un attimo all'accensione. Sui portatili può
servire Fn insieme al tasto F.

**Nessun tasto funziona?** Da Windows: Impostazioni → Sistema → Ripristino → Avvio avanzato → Riavvia ora, poi "Usa un
dispositivo" (la chiavetta), oppure Risoluzione dei problemi → Opzioni avanzate → Impostazioni firmware UEFI.

**Nelle impostazioni del firmware**, se la chiavetta non parte o il PC è in Legacy:

- **Secure Boot: disattivato.** Spesso è in Security, Boot o Authentication. Alcuni PC lo lasciano cambiare solo dopo
  aver impostato una password del firmware (supervisor).
- **Legacy o CSM: disattivato**, così il PC parte in UEFI.
- Salva ed esci, spesso con F10.

> Con Secure Boot disattivato, alcuni giochi Windows con anti-cheat non funzionano: richiedono Secure Boot, e su OwneetOS
> non girano.

### Prima provala

La chiavetta avvia OwneetOS così com'è, senza installarlo: dai un'occhiata, prova il controller e la rete. Sui dischi del
PC non viene scritto niente, e allo spegnimento non resta niente.

![Avviata dalla chiavetta: la striscia in alto la installa.](user-guide-stick/01-live-home.png)

### Installa con il controller

Scegli **Installa OwneetOS** nella Home (o in Impostazioni → Sistema) e segui le schermate: niente tastiera, niente
mouse.

1. Scegli il disco. Compaiono solo i dischi interni del PC; quelli con Windows e quelli cifrati sono segnalati.
2. Tutto quello che c'è su quel disco viene cancellato: la console ti chiede di dire che hai capito.
3. Tieni premuto {A} per tre secondi per cominciare.
4. Alla fine togli la chiavetta, poi riavvia.

![La scelta del disco.](user-guide-stick/03-disks.png)

![Tieni premuto A per tre secondi per cominciare.](user-guide-stick/05-confirm-holding.png)

Attualmente, il dual boot non è supportato.

## Il primo avvio

La console trova il controller, poi chiede la lingua, la rete e il fuso orario. Senza internet scegli **Non ora: lo
configuro dopo**: i giochi sui dischi e quelli senza DRM funzionano lo stesso.

![La lingua: la tastiera la segue.](user-guide-first-start/01-language.png)

![La rete, per Steam, lo streaming e gli aggiornamenti.](user-guide-first-start/03-network.png)

![Il fuso orario.](user-guide-first-start/06-time-suggested.png)

Per scrivere una password o un nome la console apre la sua tastiera sullo schermo, da usare con il controller.

## Home

La Home è dove la console si apre e dove {Home} ti riporta.

![La Home.](user-guide-console/01-home.png)

### Il gioco in alto

La scheda grande in alto mostra l'ultimo gioco che hai giocato, pronto a partire: **Gioca** lo avvia, **Dettagli** mostra
quanto ci hai giocato, dov'è e altro. Quando un gioco o un'app sono aperti, la scheda li mostra: **Riprendi** ti riporta
lì, **Chiudi** li chiude.

### Giocati di recente e tutti i tuoi giochi

Sotto la scheda ci sono i giochi che hai giocato per ultimi, Steam e locali insieme. {A} avvia un gioco, {X} mostra i suoi
dettagli, {Menu} le sue opzioni. **Tutti i giochi** in fondo alla fila apre la Libreria.

### App

A destra ci sono le tue app: Video, Musica, Steam e le app di streaming. Con più di sei app l'ultimo posto diventa
**Tutte le app**, che apre la sezione App.

### Notifiche

La campanella nella barra in alto mostra le notifiche: un download pronto, un disco collegato, un aggiornamento. {Y} nella
Home apre il loro elenco.

### Il menu rapido

{B} nella Home (e dovunque non ci sia niente a cui tornare) apre il menu rapido: **Opzioni di spegnimento** (sospendi,
riavvia, spegni) e **Comandi e funzioni**, che mostra cosa fa ogni pulsante.

![Il menu rapido.](user-guide-console/02-quick-menu.png)

## Libreria

La Libreria contiene tutti i giochi della console: i tuoi giochi Steam e i giochi sui tuoi dischi.

![La Libreria.](library/01-library.png)

### Trovare un gioco

- {LT} e {RT} passano tra i filtri: **Tutti**, **Installati**, **Preferiti**, **Steam** e **Locali**.
- {Y} ordina i giochi: **Giocati di recente**, **Nome** o **Più giocati**.
- In alto a destra vedi i dischi e lo spazio libero. Premi su dalla prima riga e {A} per vederli tutti.

![I dischi e il loro spazio libero.](apps-disks-sort/ads-03-disks-window.png)

### Dettagli e opzioni di un gioco

{X} su un gioco mostra i suoi dettagli: da dove viene, quando ci hai giocato l'ultima volta e per quanto, su quale disco
si trova, dove sono i suoi salvataggi. {Menu} mostra le sue opzioni: aggiungerlo ai preferiti, cambiare la sua immagine di
copertina, spostarlo su un altro disco, installarlo o disinstallarlo, e altro, a seconda del gioco.

![Le opzioni di un gioco.](home/06-options.png)

### Aggiungi giochi

**Aggiungi giochi**, l'ultimo posto della Libreria, spiega tutti i modi per portare giochi sulla console: il negozio di
Steam e la cartella dei giochi su un disco.

## Giochi

### I giochi Steam

Ogni gioco che possiedi su Steam è nella Libreria, installato o no. {A} su un gioco non installato chiede prima conferma,
poi Steam lo scarica; la copertina e le notifiche della Home mostrano l'avanzamento, e una notifica ti dice quando è
pronto. La disinstallazione è nelle opzioni del gioco. Prima però va installato Steam (capitolo "App").

Mentre Steam è sullo schermo, una pressione breve di {Home} è di Steam (il suo menu); tienilo premuto per un secondo per
tornare alla console.

![L'installazione di un gioco Steam.](library-steam/06-install-question.png)

### I giochi su un disco

I giochi senza negozio (quelli senza DRM, come quelli di GOG) vanno in una cartella chiamata `Games` nella cartella principale di un disco o
di una chiavetta USB, oppure sul disco della console; la cartella può anche avere il nome nella lingua della console
(`Giochi`, `Spiele`, `Jeux`, `Juegos`). Una cartella per gioco, con il nome del gioco, con dentro qualsiasi cosa.

- **I giochi pronti da giocare** partono così come sono, per Linux o per Windows. Quando la console non capisce quale file
  avvia un gioco, te lo chiede una volta e lo ricorda.
- **I giochi con un installer**: la console li installa da sola, in sottofondo, dopo averti mostrato la licenza del gioco.
- Un `cover.jpg` o `cover.png` nella cartella di un gioco diventa la sua copertina.


### I giochi Windows

I giochi Windows funzionano senza Windows. La prima volta che c'è un gioco Windows nella Libreria, la console scarica una
volta sola quello che serve per farli girare (circa 650 MB), quando è online; Impostazioni → Sistema mostra
l'avanzamento. Fino ad allora, un gioco Windows dice che gli serve quel download.


### I tuoi emulatori

OwneetOS non contiene emulatori né giochi, ma rende semplice usare i tuoi. Nella cartella principale di un disco, accanto alla cartella dei
giochi, crea una cartella chiamata `Emulazione` (o con il suo nome in un'altra lingua della console). Dentro, una
cartella per console, con il nome che vuoi, e in ognuna due cartelle: `Emulatori` con l'emulatore e `Giochi` con i giochi
di quella console. Ogni gioco compare allora nella Libreria e parte con il suo emulatore.

Quando la console non sa come un emulatore avvia un gioco, i dettagli del gioco ti lasciano sceglierlo una volta per
quella console. Usa solo programmi di cui ti fidi e giochi che hai il diritto di giocare.

![Un gioco del tuo emulatore, con i suoi dettagli.](emulators/emu-02-details.png)

### La cartella Altro

Una cartella chiamata `Altro` (o con il suo nome in un'altra lingua della console: `Other`, `Sonstiges`, `Autres`,
`Otro`) nella cartella principale di un disco contiene qualsiasi file tu voglia. OwneetOS non gestisce autonomamente i suoi file. Il
programma di emulazione legge i suoi file di sistema dalla cartella Altro del disco della console.

### Il controller come mouse

Alcune finestre sono fatte per il mouse. Con un gioco aperto, {Home} e poi **Riprendi col puntatore** trasforma il
controller in un mouse: la levetta sinistra muove il puntatore, {A} fa clic, e puoi scrivere con la tastiera sullo
schermo. Si spegne da solo quando un'altra finestra prende lo schermo.

![Riprendi col puntatore.](pointer/02-pointer-button.png)

## App

La sezione App contiene tutte le app della console: Video e Musica, Steam, le app di streaming e il programma di
emulazione. Ci arrivi con {LB} e {RB}, oppure con **Tutte le app** nella schermata Home.

![La sezione App: tutte le app, i filtri, i dischi e l'ordine delle app.](apps-disks-sort/ads-01-section.png)

### Trovare un'app

- {LT} e {RT} passano tra i filtri: **Tutte**, **Giochi**, **Media**, **Locali** (funzionano senza internet) e
  **Online**. Ognuno mostra quante app contiene.
- {Y} ordina le app: **Ordine predefinito**, **Nome** o **Più usate**. La console ricorda la tua scelta.
- In alto a destra vedi i dischi e lo spazio libero. Premi su dalla prima riga e {A} per vederli tutti.

![{Y} ordina le app.](apps-disks-sort/ads-04-sort-window.png)

### Installare un'app

Un'app non ancora installata è più scura, con il segno di download. Sceglila con {A}: la console ti dice quanto spazio
occupa e cosa le serve, poi **Installa**. La tessera mostra l'avanzamento; alla fine l'app è pronta.

![L'installazione di Steam: lo spazio e cosa serve.](steam-optional/so-03-install-window.png)

I video protetti (in alcune app di streaming) richiedono Widevine di Google: la console ti chiede di accettare i termini
di Google la prima volta che apri una di quelle app.

### Aprire e chiudere le app

{A} apre un'app. Un'app aperta ha un pallino verde sulla tessera, e {A} ti riporta lì. Per tornare alla console da
un'app premi {Home}; in Steam e nel programma di emulazione tienilo premuto per un secondo (una pressione breve apre il
loro menu). Dentro le app di streaming, {View} mostra cosa fa lì ogni pulsante.

{Menu} sulla tessera dell'app aperta mostra le sue opzioni: **Riprendi**, **Chiudi** e, per le app che hai installato,
**Rimuovi**. La chiusura chiede prima conferma, con **Annulla** selezionato, perché quello che sta riproducendo si ferma.

![Le opzioni dell'app aperta.](open-app-options/oa-04-tile-options.png)

### Steam

Su una console nuova Steam non c'è: lo installi dalla sua tessera come le altre app. Al primo avvio Steam scarica i suoi
file (circa 2,5 GB), quindi serve internet.

Per rimuoverlo chiudi prima Steam, poi {Menu} sulla sua tessera e **Rimuovi**:

- **Rimuovi, tieni i giochi** conserva i giochi, i salvataggi e il tuo accesso: reinstallando Steam ritrovi tutto.
- **Rimuovi anche i giochi** chiede ancora una volta, con il numero di giochi e lo spazio: cancella i giochi su tutti i
  dischi collegati e i salvataggi che non sono nel cloud di Steam.

![La rimozione di Steam: tenere i giochi o cancellarli.](steam-optional/so-07-remove-window.png)

### Il programma di emulazione

**Emulazione** è un'app con la sua interfaccia, per i tuoi giochi di altre console. Installala dalla sua tessera; trova i
tuoi giochi sui dischi. In un gioco, una pressione breve di {Home} apre il suo menu (salvataggi, opzioni, uscita), e
tenerlo premuto per un secondo ti riporta alla console.

## Video e Musica

**Video** e **Musica** riproducono i file sui tuoi dischi e chiavette USB: mettili in una cartella chiamata `Video` o
`Musica` nella cartella principale di un disco (oppure `Videos`, `Movies`, `Film`, `Music`, `Songs`, `Canzoni`, `Brani` e i loro nomi nelle
altre lingue). Vale tutto quello che c'è dentro, sottocartelle comprese.

### Video

Video mostra le cartelle così come sono, con le loro immagini. **Continua a guardare** in alto riporta i video che hai
iniziato: {A} riprende da dove ti eri fermato, e le opzioni li fanno ripartire dall'inizio.

![Video.](media/02-videos-top.png)

### Musica

Musica ha due viste: **per cartella**, come sul disco, e **per artista e album**, ricavata dai dettagli dei brani.

![La musica per artista.](media/13-artists.png)

### Il lettore

| Pulsante | Nel lettore |
|---|---|
| {A} | Pausa / riproduci |
| Croce sinistra / destra | Indietro / avanti di 10 secondi |
| {LT} {RT} | Video o brano precedente / successivo |
| {X} | La lingua dell'audio successiva |
| {Menu} | Sottotitoli: spenti, poi ogni lingua |
| {Y} | Il video successivo da solo, sì o no |
| {B} | Torna all'elenco (la posizione resta) |
| {View} | Cosa fa ogni pulsante |

L'audio e i sottotitoli che scegli diventano quelli preferiti per tutti i video. {Home} ti porta alla console mentre la
musica continua; la scheda in alto nella Home mostra cosa sta suonando.

![La Home mentre un video è in riproduzione.](media-player/03-home-hero.png)

## Dischi e chiavette

La console usa ogni disco e chiavetta USB che colleghi: i loro giochi, video e musica compaiono da soli.

### Collegare un disco con giochi

Quando colleghi un disco USB con giochi (o video, musica, o una cartella Altro), la console chiede: **Gioca da qui**,
oppure **Copia sulla console**. Copiando scegli cosa copiare e se togliere l'originale dal disco USB dopo aver controllato
la copia; poi scegli il disco su cui copiare. Per i file con lo stesso nome la domanda è una sola: tenere entrambi, o
sostituirli.

![Un disco USB con giochi.](emulators-move/emum-12-plugged.png)

![Cosa copiare, e cosa togliere dal disco USB.](emulators-move/emum-13-what-to-copy.png)

### Spostare un gioco su un altro disco

{Menu} su un gioco, poi **Sposta su un altro disco**: la copia viene controllata prima di togliere l'originale. La copia
continua dietro la sua finestra: {Home} ti lascia usare la console nel frattempo.

![Lo spostamento di un gioco.](emulators-move/emum-02-disks.png)

### Preparare un disco per i giochi

Impostazioni → Dischi → **Prepara per i giochi** trasforma un disco in un disco per la console: tutto quello che contiene
viene cancellato, poi la console lo usa per giochi e media, e Windows e Mac non lo leggono più.

### Gestione file

Impostazioni → Avanzate → **Gestione file** mostra i file sui dischi: le cartelle dei giochi, i loro salvataggi, le
cartelle Altro. Puoi cancellare quello che non serve; la console chiede prima conferma.

![La gestione file.](file-manager/02-places.png)

### Rimuovere un disco in sicurezza

Prima di scollegare un disco o una chiavetta USB, vai in Impostazioni → Avanzate → **Rimuovi un disco in sicurezza** e
sceglilo: una notifica ti dice quando puoi scollegarlo. Un disco con un suo gioco aperto, o con una copia in corso, si può
rimuovere quando finiscono.

![Rimuovi un disco in sicurezza.](remove-disk/rd-02-which-disk.png)

## Impostazioni

Le Impostazioni hanno una pagina per argomento: sceglilo a sinistra, poi le sue impostazioni a destra.

### Rete

Le reti Wi-Fi vicine, con il loro segnale; scegline una e scrivi la password con la tastiera sullo schermo. Un cavo di rete
funziona da solo.

![Rete.](user-guide-settings/01-network.png)

### Controller e Bluetooth

I controller collegati, con la loro batteria. **Abbina un nuovo controller** aggiunge un controller Bluetooth: prima
mettilo in modalità di abbinamento.

![Controller e Bluetooth.](user-guide-settings/02-controllers.png)

### Suono

Dove va il suono, il suo volume, e i suoni della console.

### Schermo

Lo schermo che la console usa quando ce ne sono più di uno, la sua risoluzione, la frequenza di aggiornamento e la
luminosità. Un cambiamento ti chiede se tenerlo: senza risposta torna l'impostazione di prima.

![Schermo.](user-guide-settings/04-display.png)

### Aspetto

La tavolozza dei colori, la dimensione del testo, i pulsanti disegnati nei suggerimenti (Xbox, PlayStation, Nintendo, o
automatici) e meno animazioni.

![Aspetto.](user-guide-settings/05-appearance.png)

### Lingua

La lingua della console, il layout della tastiera, il fuso orario e la data e l'ora.

### Dischi

I dischi della console, e **Prepara per i giochi** (capitolo "Dischi e chiavette").

### Sistema

La versione di OwneetOS, gli aggiornamenti (capitolo "Aggiornamenti"), le opzioni di spegnimento, i giochi Windows, e i
riconoscimenti e le licenze.

### Avanzate

La gestione file e **Rimuovi un disco in sicurezza** (capitolo "Dischi e chiavette").

## Aggiornamenti

### Aggiornare OwneetOS

La console controlla da sola se ci sono aggiornamenti e te lo dice; li installi in Impostazioni → Sistema quando vuoi:
**Scarica e installa**, poi **Riavvia ora**. **Novità** ti dice cosa cambia.

![Un aggiornamento disponibile.](system-update/03-available.png)

### Se un aggiornamento non funziona

Se dopo un aggiornamento la console non parte bene, torna da sola alla versione precedente e te lo dice.

### Tornare indietro

**Torna alla versione precedente** riporta la versione che avevi prima dell'ultimo aggiornamento. **Altre versioni** ti
lascia tornare a qualsiasi versione pubblicata. I tuoi giochi, salvataggi e profili restano come sono: non tornano
indietro.

![La scelta di un'altra versione.](system-update-versions/03-list.png)

## Problemi e soluzioni

### La chiavetta non compare nel menu di avvio

Prova un'altra porta USB (su un PC fisso, una sul retro); disattiva Fast Boot e passa da Legacy / CSM a UEFI nelle
impostazioni del firmware; come ultima cosa, scrivi di nuovo la chiavetta.

### Un messaggio su Secure Boot o una violazione di sicurezza

Secure Boot è ancora attivo: disattivalo nelle impostazioni del firmware (capitolo "Installare OwneetOS").

### Il PC va dritto a Windows

Premi il tasto prima e più volte, oppure usa l'Avvio avanzato di Windows.

### Uno schermo nero dopo il logo

Su un PC fisso con una scheda grafica, collega lo schermo alla scheda, non alla scheda madre; poi aspetta un minuto.

### L'installer non mostra il mio disco

Mostra solo i dischi interni del PC da 32 GB o più: mai i dischi USB.

### Altro

Scrivici su GitHub: github.com/fancy-dino/OwneetOS/issues.
