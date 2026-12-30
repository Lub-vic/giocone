# Piano attività e bugfix

Aggiornato il 27/11/2026. I numeri fra parentesi sono quelli della lista originale.
"Verificato" = visto nel codice o provato nel gioco. "Da accertare" = ipotesi.

## Ordine e stato

| Fase | Contenuto | Stato |
|---|---|---|
| A | Bug visibili (1, 2, 3) | fatta |
| B | Missioni, freccia, luoghi (4, 4.1, 4.2) e falò (8) | fatta, prova automatica dell'intera sequenza |
| C | Ritmo ed economia (9, 5, 6, 7) | prima taratura fatta; **da regolare sulle partite vere** |
| D | Boss (10) e oggetti dal futuro necessari (11) | fatta una prima versione; **difficoltà da provare in partita** |
| E | Coda tecnica | in parte |

---

## Fase A — fatta

- **(1) Casa del villaggio che scompare** e **(2) porta invisibile**: stessa causa. La posizione del giocatore veniva
  tenuta "libera" dal 3D: uscendo da una casa, quando il blocco veniva rigenerato la casa non veniva ricostruita ma la
  porta restava. Prova: prima 6 scomparse su 6 visite, dopo 0 su 6.
- **(3) Pagine di diario invisibili**: erano create come arredo, che il 3D non disegna.
- Trovati e corretti con la stessa verifica:
  - anche il **bottino a terra** era invisibile;
  - i **cancelli sigillati** erano invisibili e si attraversavano;
  - il **fiume** si attraversava a nuoto, quindi i cancelli si potevano aggirare. Ora si passa solo sui ponti
    (i 4 attraversamenti delle vie principali risultano percorribili).

Da controllare in partita: un salvataggio esistente, soprattutto se ti trovavi oltre un cancello ancora chiuso.

---

## Fase B — fatta

Le tappe sono in un'unica tabella, `godot/scripts/missions.gd`:

1. anziano · 2. pagina nel villaggio · 3. scoprire 4 luoghi · 4. livello 4 · 5. 18 provviste · **6. fienile** ·
7. scoprire 6 luoghi · 8. 5 pagine · 9. livello 6 · **10. radura dell'ufo** · 11. campana.

Le tre missioni principali sono: liberare il villaggio, fienile, radura.

- Il fienile è fuori dalla cinta; l'assalto parte solo lì e il tempo si ferma se ti allontani.
- La radura è scelta lontano dal villaggio, nel punto più pianeggiante fra quelli adatti.
- Prima della liberazione niente falò, letti o accampamenti; se muori rinasci accanto al falò del villaggio
  (nelle celle, nelle celle).
- I salvataggi con la vecchia numerazione vengono convertiti.
- Prova: `Godot_console --headless --path godot -- --sequencetest`.

## Fase C — prima taratura

Obiettivo: **circa 1 ora** per le prime 3 missioni, **circa 10 ore** per la storia.
**Nessuna delle due durate è stata misurata**: serve una partita vera.

- Livelli più cari: livello 3 = 552 anime in totale (prima 323), livello 6 = 4.770 (prima 2.570).
- Tappe di esplorazione e raccolta fra fienile e radura.
- Grado di storia (0 prima del fienile, 1 dopo, 2 dopo la radura, 3 dopo il primo custode) che limita armi, alleati
  e ricette del futuro. Durante la singolarità escono solo cose a tempo.
- Registro di partita: `%APPDATA%\Godot\app_userdata\Crypt of Embers\registro_partita.csv`.
  Dopo una partita, con quel file si correggono costi e quantità.
- Ancora da fare: per arrivare a 10 ore servono quasi certamente **contenuti nuovi dopo la campana**, non solo
  numeri più alti.
- Prova: `--balancetest`.

## Fase D — prima versione

- Boss: più vita e danno, meno pause, onda d'urto annunciata e rinforzi a ogni cambio di fase.
- Lucchetto 1: sigillo sulla porta della cripta del cimitero, si spezza evocando lì accanto.
- Lucchetto 2: scudo del primo custode, cade per 18 secondi a ogni evocazione vicina.
- La carica necessaria è garantita. Vale qualunque oggetto evocato.
- Da provare in partita: difficoltà (obiettivo 3–6 tentativi per boss). Il Campanaro non è stato toccato.

## Fase E — coda tecnica

Fatto:
- corretti i due errori noti dei test;
- gli oggetti 3D sulle strade vengono spostati (163) invece che tolti (4 tolti);
- pagine, bottino, risorse, oggetti di missione, scavi e santuari finiti dentro un oggetto 3D vengono portati fuori.

## Mondo unico — fatto il 28/11

- Strutture, luoghi, rovine, accampamenti ed edifici della mappa sono disegnati in 3D, con collisioni e porte.
- Villaggio, collina della prigione e oggetti sparsi a caso: comanda il 3D e la logica si adegua.
- Campione di 17 luoghi: ostacoli invisibili da 1.547 a 0, oggetti noti solo al 3D da 1.476 a 0, porte raggiungibili
  42 su 43 (resta chiusa una fucina nel quartiere delle fonderie).
- Passaggi sotterranei riparati (le due scale erano lo stesso oggetto): da provare in partita.
- Strade: selciato rotto sulle vie principali, terra battuta irregolare per sentieri e vie fuori dal villaggio.

Da controllare:
1. Scatti mentre si cammina vicino a luoghi grandi: non misurati dopo il mondo unico.
2. Le due vie che terminano nella cappella del cimitero si aggirano con un giro largo.
3. **Tempi di caricamento** (rimandati su tua richiesta; uscita dalle celle circa 8,8 s).

---

# Piano «mondo credibile» (29/11/2026)

**Stato: approvato il 29/11. Fasi 1 e 2 fatte. Da prendere: la decisione sulla dimensione.**

Deciso: 4 abitati e 3 punti abitati; cimiteri ridotti a 4–6; la partita salvata si può perdere (quella attiva è stata
eliminata, restano le due vecchie copie di riserva); dimensione del mondo decisa dopo la fase 2.

## Fase 2 — fatta
**Regola tua (29/11): le grandi strutture si vedono tutte; sono le strade ad adattarsi.**

Il piano del mondo sta in `world_plan.gd`. Censimento dopo la pulizia: **0 violazioni** delle regole 1, 3, 4, 5, 7.

| | Prima | Dopo |
|---|---|---|
| Edifici censiti | circa 490 | 175 |
| Edifici in pendio | 333 | 0 |
| Cappelle o mausolei fuori posto | 228 | 0 |
| Luoghi con un nome ripetuto | 60 (94 luoghi) | 0 (41 luoghi) |
| Grandi strutture visibili | 6 su 14 | 14 su 14, tutti gli 8 tipi, al massimo 2 per tipo |
| Porte ostruite, sovrapposizioni, acqua | 29 | 0 |

- Grandi strutture: scelte prima di luoghi e sentieri; vie principali e sentieri girano attorno al loro ingombro vero
  (misurato: il monastero arriva più lontano del raggio che dichiarava). Prima non comparivano mai castello,
  monastero, anfiteatro e tempio nel ghiaccio.
- Cimiteri: quello della storia, 3 nuovi e 2 luoghi di famiglia. Altrove solo tombe sparse.
- Terrazzamenti: abitati, luoghi della storia, grandi strutture, cimiteri, luoghi con un nome. Gli altri edifici
  nascono solo in piano; ciò che ostruisce una porta si toglie.
- Nella regola 4 il limite è cambiato: con 14 strutture e 8 tipi ne restano al massimo due uguali.

**Vuoti:** sulle 8 vie principali (circa 6 minuti di cammino in tutto) il tratto più lungo senza niente in vista dura
circa 4 secondi. Limiti della misura: solo le vie principali, i luoghi nascono lungo le strade, e «in vista» è
calcolato per distanza. Fuori strada non è misurato.

Da controllare in partita: con meno luoghi ci sono anche meno forzieri e nemici (ritmo della progressione da
rimisurare); attorno ad alcune grandi strutture resta un anello spoglio.

## Censimento prima della pulizia (fase 1)
Prova `-- --worldaudit` (`world_audit.gd`, circa 5 minuti): genera tutta la mappa e costruisce ogni blocco 3D. Rapporto
con ogni violazione e la sua posizione in `user://censimento/rapporto.txt`, mappa in `user://censimento/mappa.png`.
Finché le regole sono violate esce con codice 1. Mondo con seme 1; fra due giri i totali possono differire di 1.

| Regola | Violazioni |
|---|---|
| 1. Edifici in pendio (oltre 0,25) | 333 su circa 490 edifici; 274 oltre 0,5; 210 oltre 1; 144 oltre 2 |
| 3. Luogo con lo stesso nome ripetuto | 60 (94 luoghi, 34 nomi) |
| 4. Grande struttura ripetuta | 3 |
| 5. Cappella o mausoleo fuori da un cimitero vero | 228, sparsi in circa 187 zone di 24 × 24 celle |
| 7. Porta ostruita o rivolta male, sovrapposizioni, acqua | 29 |

- Le cappelle e i mausolei sono quasi la metà di tutti gli edifici.
- Delle 14 grandi strutture pianificate ne compaiono 6, più il fienile: 7 il gioco le scarta perché coprirebbero una
  strada.
- La regola 7 controlla il punto davanti alla porta, non che si possa arrivare fin lì camminando.
- Non sono controllate: regola 2 (motivo di ogni edificio) e regole 6, 8.

## Prima misura, a campione (superata dal censimento)
Un solo mondo di prova; sonda temporanea, poi rimossa.

- Mappa 960 × 704 celle. A piedi, dal villaggio alla Vetta in linea d'aria: circa 2 minuti e mezzo (il percorso vero è
  più lungo, non misurato).
- **Cimiteri:** 1.376 lotti su circa 9.200 sono di tipo cimitero, circa 150 recinti. Il generatore mette al centro di ognuno
  una cappella o un mausoleo (un modello per tipo). Stima dal piano dei lotti: qualcuno viene poi scartato.
- **Case generate:** 59 contate, 58 nella regione del villaggio, tutte dallo stesso generatore.
- **Pendenza** (dislivello su 6 celle): 35 in piano, 16 in lieve pendio, 8 in pendio evidente. Il terreno solleva ogni
  vertice, quindi su un pendio la casa si deforma.
- **Grandi strutture:** 14, di cui 5 forti di palizzata e 5 villaggi abbandonati.
- **Luoghi di interesse:** 94 piazzati usando 34 modelli (ne esistono 45); fino a 6 copie dello stesso. 9 sono borgate:
  con i 5 villaggi abbandonati fanno 14 abitati vuoti.
- **Non contate:** strutture minori sparse (mulini, torri, rifugi...) ed edifici della mappa in zone non ancora generate.

## Regole del mondo (valgono per tutto ciò che si costruisce)
1. **Mai un edificio in pendio.** Sotto l'ingombro, più 1 cella di margine, il dislivello massimo è 0,25 (soglia da
   confermare a vista). Se non è in piano non si costruisce. Solo villaggi e luoghi unici possono spianare un
   terrazzamento, con un raccordo morbido.
2. Un edificio ha un motivo: sta in un abitato, su una strada, oppure è un luogo con un nome.
3. Un luogo con un nome compare una volta sola.
4. Grandi strutture: nessun tipo ripetuto, salvo motivo di storia.
5. Cappelle e mausolei solo in cimiteri veri, pochi. Altrove al massimo poche tombe isolate.
6. Ogni abitato ha la propria architettura, secondo il bioma.
7. Porta rivolta alla strada e raggiungibile; niente edifici sovrapposti o sul fiume.
8. Il vuoto è ammesso: fra due luoghi ci sono natura e piccoli dettagli, non altri edifici.
9. Una prova automatica controlla le regole 1, 3, 4, 5 e 7 su tutta la mappa e fallisce se una è violata.

## Abitati (4 proposti)
| Bioma | Abitato | Oggi | Carattere | Ruolo nella storia |
|---|---|---|---|---|
| Villaggio di cenere | Vespra | c'è | da diradare e variare | centro; assalto, fienile, trasformazione nel futuro |
| Vetta gelata | villaggio di montagna (obbligatorio) | borgata di 3 case prevista | pietra e legno, tetti ripidi, su terrazze | porta al Gigante di Ghiaccio |
| Palude | villaggio su palafitte | borgata di 4 case prevista | passerelle, barche, lanterne | ruota del Carro d'Argento |
| Fonderie | borgo operaio | quartiere esistente | mattoni, ciminiere, binari | cuore del motore, colpo al deposito |

## Gli altri biomi: un punto abitato e i luoghi della storia
| Bioma | Punto abitato | Luoghi unici legati alla storia |
|---|---|---|
| Cimitero | casa del custode | cripta del Falciatore, Sanatorio di Vetro, Campanile caduto |
| Foresta | capanno dei boscaioli | covo dell'Impiccato (la notte che si ripete) |
| Cattedrale | rifugio dei pellegrini | cattedrale sommersa del Gargoyle |

Restano da collocare: radura, relitto dell'ufo, quadrante bruciato, il luogo delle trasmissioni nel sonno (STORIA.md).
I luoghi di interesse esistenti si riusano: se ne tiene al massimo una copia ciascuno, nel bioma in cui ha senso, e si
legano alla storia o a una ricompensa quelli che si possono.

## Dimensione del mondo
Si decide **dopo la fase 2 e prima della fase 3**: spostare i luoghi dopo averli costruiti costa di più.
Si percorrono le strade principali, a piedi, misurando il tempo fra un luogo notevole e il successivo. Se restano
spesso tratti oltre circa 60 secondi senza niente (soglia proposta), si valuta di ridurre i lati del 20–25%.
Ridurre comporta rifare strade, fiumi, centri regione, ingressi, cancelli e passaggi, e controllare cutscene,
modifiche dell'editor e salvataggi.

## Fasi (una o più sessioni ciascuna)
| Fase | Contenuto | Si considera fatta quando |
|---|---|---|
| 1 | Censimento completo e prova automatica delle regole | la prova elenca ogni violazione con la posizione |
| 2 | Pulizia: pendii, cimiteri, grandi strutture, doppioni dei luoghi | la prova passa; immagini prima e dopo; misura dei tratti vuoti |
| — | **Decisione sulla dimensione** | scelta tua, sui dati della fase 2 |
| 3 | Architettura: varianti di casa per Vespra e stili degli altri abitati | campioni visti e approvati prima di usarli |
| 4 | Villaggio della Vetta (fa da modello) | visto e provato in gioco |
| 5 | Palude e Fonderie | idem |
| 6 | Luoghi unici e punti abitati degli altri biomi, un bioma per volta | ogni luogo ha un nome, un motivo e un aggancio alla storia |

Rischi: togliendo o spostando edifici cambiano porte di case, oggetti di missione e modifiche fatte con l'editor
(legate alla posizione); i salvataggi esistenti vanno controllati a ogni fase.

## Per la sessione del 20/12
1. **Volo in UFO nell'Atto IV** (`a4_volo`, vedi STORIA.md «Il volo in UFO»): scafo con danni e pezzo di ricambio; nemici a terra con armi
   moderne e dal futuro; radici difese da gruppi; case distruggibili (nemici dentro, macerie con pezzi); vortice finale con
   riavvolgimento (case che si rialzano) e Kilgore che scende a terra. Prova rapida solo di questa tappa.
2. **Nemici con armi moderne/dal futuro ovunque nelle fasi avanzate:** oggi `arm_modern` e' solo 30% x `Chrono.eighties()` su
   goblin/kobold/scheletri/orchi e `arm_future` solo dai nemici del Cronotone: dall'Atto III la quota deve salire molto e il plasma
   deve comparire anche fuori dal Cronotone.
3. **I paesani ricordano:** registro dei fatti in `persist` (fienile salvato, orda sconfitta, villaggio liberato, boss sconfitti, ...) e frasi
   dei paesani che ne tengono conto (per mestiere: fabbro, guardia, bambino, anziano), piu' piccoli gesti (saluto della guardia).
   Dopo il volo i paesani non ricordano le case distrutte (tempo riavvolto), al massimo un sogno strano.
4. Ancora aperti da oggi: i giudizi di Lampo (scariche attorno e sotto, scatti), del laser con alone, del salto avanti a 88 mph (mondo
   nero dopo il salto nella prova; per prudenza ridotto a 32 celle) e la prova rapida `--inseguimentotest --rapido`, da sistemare.

## Deciso il 19/12 (sera): il Signore è Kilgore
**Fatti il 30/12:** il Signore nuovo nello scontro (con mosse sue) e i tre finali legati al debito, più Ottavia e la poltrona del barone
(`finali_cine.gd`, `scenes/finali/`; prova `--finaliprova=partita0|1|2`; menu debug, CUTSCENE > FINALE).
Vedi STORIA.md (sezione 19/12). Elenco di partenza: indizi della rivelazione (riflessi, voce, mano col Cronotone, frase di Kurt), boss
Signore con l'aspetto di Kilgore invecchiato, tre finali legati al debito, rilettura della scena di Kurt, Loggia in puntate.
Aperto: ruolo di Marty/videocamera, chi detta le parole giuste a Kurt nell'Atto V.
