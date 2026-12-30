# Canovaccio — bozza 1 (28/11/2026)

**Bozza di partenza, approvata come base: cambierà strada facendo.** Tutto si può spostare, riscrivere o buttare.
**[c'è]** = esiste già nel gioco · **[nuovo]** = da fare. Le durate sono obiettivi, nessuna è misurata.

---

## Deciso il 19/12/2026 — Il Signore è Kilgore (vale più di tutto il resto, dove non coincide)
- **Il Signore è Kilgore**, il Kilgore che ha pagato troppo debito: l'ultimo anello dell'anello (UFO senza inizio, Cronotone
  senza origine, figura incappucciata). «Il Signore conosceva il tuo nome prima che nascessi» e la voce della cella sono
  vere alla lettera. In Cripta usa gli oggetti del Cronotone che il giocatore ha usato di più: si combatte contro il proprio stile.
- **Kurt non è il Signore: è il primo debito.** Alla svolta dell'Atto II chiede «Allora si può non morire?» e Kilgore, distratto,
  gli dà le parole giuste. Il suo errore è il primo morto che si rialza (da qui «Il primo debito»). La scena non si rifà:
  cambia solo come la si rilegge. Il Signore ripete al giocatore la stessa frase, con la stessa voce.
- **I messaggi nel sonno non esistono più** (sostituiti l'8/12 dal televisore e dalla stanza rossa della Loggia, con l'omino
  che balla). Niente più «chi trasmette» né sagoma finale: restano solo televisore, Loggia, Kilgore in poltrona e statua.
  La Loggia è il luogo dove va il debito non pagato: il finale alto mostra Kilgore in quella poltrona (in `a5_sogno`
  lo dice già: «In quella poltrona c'ero io»).
- **[c'è, 30/12] Finali: il debito pesa davvero, tre esiti.** Decide quanti morti si sono rialzati, nessun menu
  (`finali_cine.gd`, regia in `scenes/finali/`). Inizio comune: il Signore cade in ginocchio, il cappuccio scivola, è Kilgore
  vecchissimo e chiede «Allora si può non morire?».
  *0–5*, l'anello si rompe: gli sfila il Cronotone, il vecchio respira e diventa cenere; all'alba lo lascia sulla tomba di Kurt.
  *6–23*, l'anello continua: colpisce, il Cronotone resta; alla festa di Vespra una bambina gli fa la stessa domanda.
  *24 o più*, Kilgore diventa il Signore: i morti si inginocchiano, siede sul trono, dal corridoio entra un Kilgore giovane;
  ultimo stacco sulla stanza rossa.
- **Da preparare con indizi** (altrimenti la rivelazione sembra uno scherzo): specchi/riflessi, voce, mano che usa il
  Cronotone, stessa frase di Kurt. Il boss «vampiro» deve sembrare Kilgore invecchiato dal debito.
  **[c'è, 30/12, `indizi_signore.gd`]** Atto III e IV: un adepto si ferma, lo scambia per il Signore («Siete già tornato?»);
  ultima cartella del Sanatorio (uno solo non è mai andato dal Falciatore, e porta il cappuccio); pagina bruciata (scriveva il
  tuo nome come lo scrivi tu); saluto dell'Anziano (non si toglieva mai il cappuccio); nella Cripta due specchi e il libro dei
  debiti; tre battute del Signore mentre combatte. Nessuno lo spiega. Prova: `--kittest --indizi --solo=...`.
- **Ancora da decidere:** il ruolo di Marty 1985 e della sua videocamera (la «seconda legge: è successo solo ciò che
  qualcuno ha visto») ora che i messaggi non ci sono; chi detta le parole giuste a Kurt nell'Atto V (Gigowatt?); come si
  spezza la Loggia in puntate.

## Deciso il 25/12/2026 — Castel Malora agganciato alla trama (resta facoltativo)
- **Il perché:** il barone Ansaldo ha avuto la risposta alla domanda di Kurt («Allora si può non morire?») e si vede quanto è costata.
- **[c'è] L'invito:** nell'Atto III, dopo i tre sigilli, l'anziano ne parla da sé. Chi ci è già stato non se lo sente dire.
- **[c'è] L'indizio:** nello studio, la «Memoria del barone»: un viaggiatore col cappuccio gli ha insegnato a fermare l'ora («Pagherà
  qualcun altro»). La scrittura è quella di Kilgore: è il Signore. Nessuno lo spiega.
- **[c'è] Il minuto di Ottavia** (`minuto_ottavia.gd`): una volta sola, quando Kilgore cadrebbe, si sceglie. Fermare l'ora lo lascia in
  piedi ma aggiunge quattro morti al debito; lasciarla andare lo fa cadere come sempre, e il minuto resta.
- **[c'è, 30/12]** Minuto intatto: prima del Signore appare Ottavia («Adesso è domani») e otto morti si cancellano dal debito.
  Minuto speso (`minuto_usato`): nella cripta c'è una poltrona con la vestaglia rossa del barone. Missione non fatta: niente cambia.

## Deciso il 29/11/2026 (vale più di quanto scritto sotto, dove non coincide)
La mappa completa, con i diagrammi dei paradossi, è in `TRAMA_diagramma.html`.

- ~~Il Signore è Kurt~~ (SUPERATO il 19/12: il Signore è Kilgore, Kurt è il primo debito), lo speziale di Vespra (in onore di Kurt Vonnegut). Nell'Atto V Kilgore gli appare, gli dice il
  suo nome e gli mostra il Cronotone: Kilgore crea il suo nemico senza esserlo.
- ~~I messaggi nel sonno li trasmette Marty~~ (SUPERATO: via i messaggi, vedi 19/12), un ragazzo della Vespra del **1985** con la videocamera (richiamo a
  *Ritorno al futuro*: nome e gesto, non il personaggio). La sagoma è il Signore che esce nel suo mondo.
- **Seconda legge del tempo, l'unica eccezione:** è «successo» solo ciò che qualcuno ha visto. Quando la batteria di
  Marty muore, il dopo è libero. Nel finale si tiene la camera in prima persona.
- **L'UFO non ha un inizio:** il relitto del rapimento viene riparato, guidato (fine Atto IV) e infine rimandato
  indietro con il Cronotone dentro: è quello che arriva intatto alla radura.
- **Il rituale sbagliato** (*L'armata delle tenebre*): Kilgore storpia la terza parola, i morti si alzano e si desta il
  mostro del campanile, **Gigowatt**. Nell'Atto V è lui a dettare a Kurt le parole giuste. Le parole saranno nostre, nel suono vicine a
  «Klaatu barada nikto».
- **Generi:** radura (mira in prima persona); Atto II guida auto e Gigowatt; sigillo del cimitero stealth; sigillo della
  cattedrale a scorrimento laterale lungo strade e sentieri veri, con il **Casellante** a metà e il Gargoyle in fondo;
  sigillo delle Forge in prima persona stile *Doom* (al posto del colpo al deposito); fine Atto IV guida UFO.
- **Finali:** il cerchio si chiude sempre; il debito decide quale Vespra resta (intatta, due epoche insieme, 1985).

## Deciso il 06/12/2026 — L'ospite della vetta (omaggio a *La Cosa*)
Sostituisce la Madre delle Melme dell'Atto IV: la Cosa è il cane. Un solo omaggio al film, ma pesante.

**La scena (easter egg con cutscene), alla vetta innevata:**
- Cutscene: un uomo misterioso in cappotto di pelliccia, con occhiali da neve a fessura orizzontale, cerca di sparare a
  un cane husky che fugge.
- Il giocatore passa **in prima persona** e deve sparare all'uomo e ucciderlo (la mira in prima persona c'è già,
  come nella radura).
- Salvato, il cane diventa **alleato per un po'**.

**Il cane:**
- È uscito da una **frattura temporale**. Questo lo lega al Cronotone, al debito e alle tre fratture dell'Atto IV.
- Da alleato può **assimilare qualche nemico** in combattimento.
- Dopo ore di gioco attivo (non tempo reale: l'orologio si ferma in pausa) si trasforma all'improvviso **nella Cosa**.
  Diventa il boss dell'Atto IV al posto della Madre delle Melme. Nella forma finale porta addosso i nemici assimilati.
- **La trasformazione non si può evitare.** Il giocatore non ha modo di fermarla (niente fuoco o prova prima).

**Segnali premonitori: CONFERMATI.** Prima della trasformazione: il cane che fissa il vuoto, un ringhio senza motivo,
i nemici che lo evitano, un messaggio nel sonno che lo mostra. Così il giocatore, dopo, pensa «lo sapevo».

**Il cane non può restare indietro né morire.** Se il giocatore se ne allontana o il cane non si vede più, ricompare
all'improvviso da qualche parte, senza spiegazioni: aggiunge mistero. (Se in combattimento arriva a zero vita, non
muore: sparisce e ricompare allo stesso modo.)

**L'uomo del cappotto:** non importa chi sia. **Può non avere nessun ruolo nella storia**: è solo l'inizio della scena.

**Il boss della Cosa è un COLOSSO**, come Gigowatt (vedi sotto). Porta addosso i nemici assimilati.

**Quando si trasforma: DOPO LA SECONDA FRATTURA** chiusa (deciso il 6/12), non dopo un numero di ore.
Le fratture si chiudono in ordine libero, quindi la Cosa è il boss della **terza**: il cane scappa verso la frattura da
cui è uscito (la palude) e il duello è lì. *(Proposta mia, da confermare.)*

**Fatto il 15/12 (`scripts/cane_alleato.gd`, prova `--canealleatotest`):** finita la scena l'husky segue Kilgore nel
mondo (trotto accanto, galoppo quando recupera o attacca) e morde i nemici. A volte il morso finale **assimila**: il
nemico sparisce senza lasciare niente (annotato in `persist["cane_assimilati"]`, servirà alla Cosa). Segnali: si ferma a
fissare il buio ringhiando, una scossa gli attraversa il corpo; sempre più spessi quanti più nemici ha preso e quante
più fratture sono chiuse. Abbattuto, troppo lontano o al ritorno da un interno sparisce e ricompare dopo 18-55 secondi,
di lato o alle spalle. Chiusa la seconda frattura si scuote un'ultima volta e se ne va (`cane_vetta` = «andato»).
Nel codice il boss della palude è ancora la Melma: **la Cosa è da fare** (forma da approvare prima).

**Ancora aperto:**
- Testi, disegno dell'uomo e forma della Cosa devono essere nostri, non copiati dal film.
- I nemici non lo attaccano mai (lo evitano). Manca il segnale nel sonno: toccherebbe la cutscene del sogno, da decidere.

## Boss colossali previsti (06/12/2026)
Almeno 3-4 come Gigowatt: ora sono **5** con la Cosa.
- Gigowatt (Atto II, campanile): **fatto**.
- **Shai-Hulud della Forgia** (ex Colosso di Brace, ex Debito, Atto III, forge): **forma scelta il 6/12.** Un gigante fatto di tutto ciò che
  Kilgore ha evocato dal futuro e che ha preso fuoco (frigoriferi, televisori, neon, pezzi di auto, insegne), fuso in
  una sagoma umana bruciata e arrugginita. La cenere è tempo bruciato: il debito del Cronotone diventa un corpo. Gli
  oggetti che porta addosso dipendono da quelli che il giocatore ha usato di più. Niente lava né roccia.
- Gigante di Ghiaccio (Atto IV, vetta, da scalare col rampino): **presenza confermata, forma ancora da decidere**.
  Idea in valutazione, non scelta: «il Fermo Immagine», un colosso di ghiaccio con scene di epoche diverse
  congelate dentro, che si muove solo quando non lo si guarda (seconda legge del tempo). Rischio: somiglia agli
  Angeli Piangenti di *Doctor Who*, va tenuto nostro.
- **La Cosa (Atto IV): il cane che si trasforma, confermato colosso il 6/12.**
- Il Signore (Atto V, cripta): da confermare come colosso.
Con cinque colossi si può togliere il colosso al Signore, se serve variare i generi di sfida: da decidere.

## Il cuore della storia

**Il Cronotone** è l'artefatto che altera lo spazio-tempo. Cade dall'ufo **[c'è]** e chi lo usa può tirare nel
presente oggetti di altre epoche. Ogni evocazione però **lascia un debito**: il mondo scivola di un'epoca in avanti
(fantasy → alchimia → vapore → prima industria, **[c'è]** nel gioco).

Il gioco dice già alcune cose, che questa bozza collega:

- Kilgore T. si sveglia in cella e una voce sotto le pietre lo chiama per nome. «I vivi la chiamano magia.
  Lui sa che è un debito.» **[c'è]**
- «Il Signore conosceva il tuo nome prima che nascessi.» **[c'è]**
- «Il Signore non volle morire, e la cenere fu il suo debito.» **[c'è]**

### I messaggi nel sonno (idea tua) — SUPERATO: sostituiti dalla Loggia, vedi 19/12
*Omaggio: Il signore del male, di John Carpenter (1987).*

Quando Kilgore **riposa** (falò o letto), a volte qualcuno dal futuro gli trasmette un messaggio nel sonno. Si apre
con la formula del film, «**Questo non è un sogno. Non è un sogno**»; tutto il seguito lo scriviamo noi, per omaggiare
la scena senza ricopiarne il testo.

**Come sono fatti**
- Intermezzi brevi (20-40 s), **cutscene modificabili con F6**.
- Immagine disturbata, come una ripresa amatoriale: grana, righe, salti, voce spezzata.
- La ripresa è **sempre la stessa**, ma ogni volta si vede un po' di più e un po' meglio: un luogo di Vespra, una
  porta, una sagoma che ne esce.
- Non si scelgono e non si saltano per errore. Non capitano a ogni riposo: sono legati alle tappe della storia.
- Ciò che mostrano **succede davvero** più avanti: il giocatore impara a riconoscere i dettagli.

**Prima traccia delle trasmissioni** (testi e immagini da scrivere insieme)

| N. | Quando | Cosa si vede in più |
|---|---|---|
| 1 | primo riposo dopo il villaggio liberato | solo disturbo, la formula e un rumore di campana |
| 2 | dopo il fienile | un luogo, non ancora riconoscibile |
| 3 | dopo la radura | il quadrante bruciato nel terreno |
| 4 | fine dell'Atto II | il luogo si riconosce: il giocatore può andarci |
| 5 | metà dell'Atto III | la porta si apre, c'è una sagoma |
| 6 | prima dell'Atto V | la sagoma si vede: la rivelazione |

**Aperto, lo decideremo strada facendo:** chi trasmette, da quale epoca e chi è la sagoma.

**Un nodo utile:** chi trasmette vuole che Kilgore **cambi** ciò che vede, ma la nostra regola dice che ciò che è
successo succede comunque. Può diventare il motore del finale: o chi trasmette si sbaglia, oppure esiste **una sola**
eccezione, e va guadagnata.

---

## I paradossi temporali (pilastro della storia)

**Regola approvata:** nella storia principale ciò che è successo **succede comunque**. Non si cambia il passato: si
scopre di esserne stati la causa. *(Omaggi: Dark, L'esercito delle 12 scimmie, Ritorno al futuro - Parte II.)*
Così ogni paradosso si prepara molto prima di essere spiegato.

### Il paradosso dell'ufo (idea tua)
**L'ufo della radura è lo stesso che abbiamo abbattuto.** Per Kilgore le due notti sono in un ordine, per l'ufo in
quello opposto:

| | Ordine vissuto da Kilgore | Ordine vissuto dall'ufo |
|---|---|---|
| 1 | rapimento: l'ufo cade e perde il Cronotone | **radura:** arriva dal suo tempo, intatto |
| 2 | radura: Kilgore lo sconfigge | sconfitto, il tempo si riavvolge e lo scaglia indietro |
| 3 | | **rapimento:** arriva già ferito, cade e perde il Cronotone |

Quindi **è Kilgore ad abbattere l'ufo**, con un colpo che per lui non ha ancora dato, e si procura da solo il
Cronotone che gli serve per darlo. Il Cronotone non ha un'origine: gira in tondo.

Agganci:
- l'uscita dalla radura **mostra già il tempo che si riavvolge [c'è]**;
- dopo il rapimento il relitto resta ai margini del villaggio **[c'è]**: si può vedere a terra l'ufo che si andrà a
  combattere. Dopo la radura, esaminandolo si trovano i segni **delle proprie armi** **[nuovo]**;
- perché il pubblico possa capirlo a posteriori: nel rapimento l'ufo dovrebbe uscire dal vortice **già
  danneggiato** (fumo e bruciature) **[c'è]**;
- perché il rapimento? L'ufo riconosce Kilgore: **per lui** è quello che lo ha appena sconfitto.

### La figura incappucciata (da tenere)
Nell'Atto I una figura incappucciata salva Kilgore **con un rampino** e sparisce: il giocatore il rampino non lo
conosce ancora. Nell'Atto III si **rigioca la stessa scena dall'altra parte** e si scopre che la figura era lui.

- La prima volta la scena va giocata in modo che la seconda sia **identica**: stessi nemici, stessi movimenti.
- La seconda volta bisogna salvare sé stessi **senza farsi riconoscere** (cappuccio, distanza, tempi giusti).
- Il rampino, ottenuto nell'Atto II, qui è indispensabile.

---

## Il futuro sostituisce il presente (costante del gioco)

**Non è un evento di un atto: succede per tutta la partita.** Pezzi del futuro prendono il posto di pezzi del
presente: edifici con **insegne al neon**, **oggetti e arredi urbani moderni**, **mezzi di trasporto** che entrano a
far parte del mondo, **nemici con armi sempre più moderne**.

**Cosa c'è già:** quattro ere (fantasy, alchimia, vapore, prima industria) legate a quanto si usa il Cronotone;
disturbi dello schermo; oggetti fuori posto aggiunti al mondo (antenne, terminali, alambicchi, tubi, ciminiere);
nemici più forti, con altri colori e con tratti come esplosivo o corazzato.
**Cosa manca:** insegne al neon, edifici che cambiano, arredo urbano e mezzi moderni, nemici con armi moderne. La
scala di oggi si ferma alla prima industria.

**Scala proposta** (da discutere)

| Stadio | Il mondo | I mezzi | I nemici |
|---|---|---|---|
| 0. Fantasy | intatto, qualche crepa nel tempo | carri | lame, archi |
| 1. Vapore e industria | tubi, ciminiere, lampioni a gas | carri a vapore, binari | polvere da sparo, bombe, corazze |
| 2. Novecento | fili elettrici, cabine telefoniche, distributori | vecchie auto, motociclette | pistole, fucili, elmetti |
| 3. Anni Ottanta | **neon**, sale giochi, videonoleggi, tv accese in vetrina | auto dell'epoca, skateboard | mitragliette, motoseghe, giubbotti |
| 4. Domani | schermi giganti, droni, luci fredde | veicoli sospesi | laser, plasma, droni di scorta |

**Come dovrebbe succedere**
- **Sostituzione, non solo aggiunta:** il pozzo diventa un distributore di bibite, la torcia un lampione, la bottega
  del fabbro prende un'insegna al neon, il carro abbandonato diventa un'auto.
- **A chiazze e per gradi:** convivono medievale e moderno. Il villaggio resta ricco e riconoscibile.
- **Visibile mentre accade:** ogni tanto un pezzo cambia sotto gli occhi, con un disturbo nel tempo.
- **Resta:** ciò che è cambiato rimane nel salvataggio.
- **Conta nel gioco:** le novità si usano. I mezzi si guidano, un lampione si fa cadere, un distributore dà qualcosa,
  le armi dei nemici cambiano il modo di combattere e si possono raccogliere.
- **Spinta:** la storia fissa uno **stadio minimo** per ogni atto, così tutti vedono la trasformazione; usare il
  Cronotone la **accelera**.
- **Zone di partenza:** il cambiamento si allarga da alcuni punti (il relitto, la radura, le fratture).

**Legami con la storia:** il Carro d'Argento è il primo mezzo del futuro; i luoghi dei messaggi nel sonno si
riconoscono a mano a mano che il mondo diventa quello della ripresa.

---

## La prima persona (da obbligare e da incentivare)

**Indicazione approvata:** la prima persona **[c'è, con F7, solo nel mondo aperto]** va **obbligata in alcune missioni** e
**incentivata quando possibile**. È anche il modo in cui il futuro si vede meglio: dall'alto un'insegna verticale è solo
una striscia di luce.

**Prerequisiti [nuovo]:** portarla nei dungeon e negli interni, e nella Radura, dove oggi viene disattivata.

**Restano viste dall'alto (deciso):** la missione dell'auto e quella furtiva.

**Dove obbligarla** (proposte da discutere)
- i messaggi nel sonno: ciò che si vede è lo sguardo di chi riprende;
- la prima volta che il villaggio cambia: si cammina tra le insegne;
- la porta della ripresa dei messaggi, quando finalmente si apre.

**Come incentivarla (approvato)**
- **Suggerimenti, ogni tanto:** un invito discreto a passare in prima persona per guardare un dettaglio, o quando serve il
  rampino. Non deve comparire di continuo: poche volte, solo dove c'è davvero qualcosa, e non si ripete dopo che il
  giocatore l'ha seguito.
- Cose che si trovano solo guardando in prima persona: scritte, numeri sulle porte, dettagli delle trasmissioni.
- Oggetti del Cronotone che rendono di più, come la macchina fotografica e il rampino sui punti alti.

**Mirare in prima persona: solo in scontri speciali (approvato come direzione)**
Niente punti deboli sui nemici normali. La mira serve in pochi scontri costruiti apposta:
- **scontro con l'ufo (Radura):** dall'alto si schiva e si raccoglie l'arma; **con l'arma in mano un suggerimento invita a
  passare in prima persona** *(approvato)*, dove l'ufo volteggia in cielo e bisogna **centrarlo**. **[c'è]** tre colpi per arma, colpi in 3D dalla punta dell'arma;
- qualche boss ancora da realizzare.

---

## Struttura e durata

| Parte | Titolo | Durata | Oggetto che cambia il gioco |
|---|---|---|---|
| Prologo | La voce eri tu | 5 min | — |
| Atto I | La notte delle luci | 1 h 20 | Cronotone |
| Atto II | Il Carro d'Argento | 1 h 40 | Rampino |
| Atto III | I tre sigilli | 3 h | Riavvolgimento + 1 |
| Atto IV | Le terre sbagliate | 2 h | a scelta |
| Atto V | Il primo debito | 1 h | tutti |
| Secondarie | paesani, diari, luoghi | 40 min o più | varianti |
| **Totale** | | **circa 10 h** | |

---

### Prologo — La voce eri tu (circa 5 min) [c'è, rifatto il 28 dic]
Kilgore si sveglia in cella: un'ombra oltre le sbarre lo chiama per nome, la porta si apre da sola, qualcuno abbatte la
guardia per lui. Il Carceriere dice «Siete in due» e lo uccide. Il tempo torna indietro e Kilgore si sveglia nel
corridoio accanto: oltre le sbarre c'è lui stesso che rifà le mosse appena giocate, e la voce, la leva e il colpo
devono essere i suoi. Quando l'altro sparisce, il Carceriere resta di spalle e comincia lo scontro vero.
Vinto lo scontro, qualcuno lo chiama ancora dal buio e se ne va: è il primo indizio che il Signore è Kilgore.
Le vecchie Celle restano come sotterraneo in cui si può tornare.

### Atto I — La notte delle luci (1 h 20) [in gran parte c'è]
1. Le luci in lontananza (cutscene, al posto del fuggiasco, che non poteva sapere dell'uscita): Kilgore segue la freccia e per strada lo rapisce l'ufo. **[modificato 13 dic]**
2. L'ufo rapisce Kilgore, viene abbattuto, il Cronotone cade. **[c'è]**
3. Singolarità: potere assoluto per liberare il villaggio. **[c'è]**
   È un assaggio di ciò che diventerà il Signore.
4. Anziano, primi diari, esplorazione, assalto al fienile. **[c'è]**
   Durante l'assalto al fienile, quando Kilgore e' accerchiato, la figura incappucciata lo salva
   con il rampino (**[c'è]**, `scenes/rampino/cutscene.tscn`). Al primo riposo dopo il villaggio liberato arriva il primo messaggio nel sonno. **[nuovo]**
5. La radura: Kilgore affronta «un altro» ufo, e il tempo lo riprende. **[c'è]**

**Gancio:** nel punto in cui sparisce resta un quadrante bruciato, e l'anziano lo riconosce da una profezia. Tornando
al relitto, Kilgore capisce che quell'ufo e questo sono **lo stesso**.

### Atto II — Il Carro d'Argento (1 h 40) [nuovo]
*Omaggi: L'armata delle tenebre, Ritorno al futuro.*

1. L'anziano chiede di recuperare il **Carro d'Argento della profezia**, «che corre senza cavalli e torna da dove
   è partito». È un'automobile.
2. Per svegliarlo servono tre parole rituali. Kilgore ne sbaglia una: i morti si alzano e marciano sul villaggio.
   *(difesa a ondate, riusa il fienile)*
3. **Il fulmine, dal campanile:** si sale la torre, si allineano gli specchi e dalla cella scende una lunga scala. In
   cima si desta **Gigowatt** («hai preso 1,21 gigowatt», da *Ritorno al futuro*): duello, poi si prende il fulmine. **[c'è]**
4. **La ruota, nella palude**, e **il cuore del motore, nelle fonderie**. Qui arriva il **rampino**, che apre i percorsi.
5. Viaggio di ritorno al volante: inseguimento, con le Furie e Lampo. **[c'è]**

**Perché Kilgore vuole il Carro (deciso il 18/12):** la profezia dell'Anziano è solo la conferma. Il motivo di Kilgore è
suo: quel carro è **l'unico mezzo per tornare indietro**, la sua via di casa. Per questo ricostruisce i tre pezzi
(ruota, cuore del motore, fulmine di Gigowatt, il «1,21 gigowatt» di *Ritorno al futuro*) e non si fida di nessun altro
per farlo. Lo dice Kilgore, non l'Anziano, in due punti: davanti al carro che non si muove («l'unica strada per casa»)
e quando ha in mano il cuore («se corre, torno a casa»). Il desiderio di partire resta il filo fino all'Atto IV, dove il
relitto riparato e rimandato indietro chiude il cerchio dell'UFO. **[fatto il 18/12 in atti.json e en.json]**

**Incantesimo del libro (fatto l'11/12, `scripts/necro.gd`):** dalla fine dell'Atto II i nemici abbattuti restano a terra;
tenendo premuto Interagisci si rialzano come alleati. Da 2 a 5 secondo il livello, deboli, per 20 secondi, poi 30 di attesa.
Ogni morto rialzato aumenta il debito, e quei morti si ritrovano contro nell'Atto V **[c'è dal 15/12,
`scripts/debito.gd`, prova `--debitotest`: mentre il Signore combatte tornano a ondate di 4 ogni 22 s, col velo viola,
ognuno una volta sola, fino a 24; oltre, il debito si paga in forza]**.

**Svolta (fatta l'11/12, `scenes/svolta/cutscene.tscn`): nasce il Signore.**
1. Kilgore legge il nuovo incantesimo per rimediare al disastro, e i caduti si rialzano.
2. Kurt, lo speziale, ha visto tutto e chiede soltanto: «Allora si può non morire?»
3. Kilgore, distratto, risponde: «Con le parole giuste.» E se ne va con il Carro.

(Dal 19/12: Kurt non diventa il Signore ma il primo debito; il giocatore intuisce il Signore solo alla fine.) Nessuno muore e niente del futuro viene fissato in anticipo.
Kurt va fatto incontrare prima, anche solo con due battute al villaggio, perché il giocatore lo riconosca.


### Atto III — I tre sigilli (3 h)
I tre custodi **[ci sono come boss]**, ognuno raggiunto con un genere diverso. L'ordine è libero.

| Sigillo | Come ci si arriva | Ricompensa |
|---|---|---|
| Cimitero, il Falciatore | **Furtività** *(alla Metal Gear)* nel Sanatorio di Vetro **[c'è, 11/12]**: ronde, coni visivi, allarmi, una cassa di cartone in cui nascondersi. Dentro, le cartelle di chi ha già usato il Cronotone | **Riavvolgimento** |
| Cattedrale sommersa, il Gargoyle | **Scorrimento laterale** *(alla Ghosts'n Goblins)* **[base c'è]**: zombi dalla terra, un boss a metà strada (il Casellante, derby in auto: vedi sotto); in fondo lo scontro con **il Barone Aracron** (il Gargoyle colossale: voto spezzato, otto tubi-zampa, occhio-telecamera; cammina come un ragno). Niente armatura che salta via (deciso l'11/12) | oggetto a scelta |
| Forge profonde, Shai-Hulud della Forgia (ex Colosso di Brace, ex Debito) | **Colpo al deposito:** con rampino e riavvolgimento si ruba il carburante del tempo | potenziamento del Cronotone |

**Primo sigillo, fatto l'11/12** (`scripts/sigillo_falciatore.gd`, `scripts/furtivo.gd`, `scripts/riavvolgimento.gd`;
prova `--sigillotest`, menu debug «FURTIVITA AL SANATORIO»):
1. L'Anziano manda al Sanatorio di Vetro: lì ci sono le cartelle di chi ha usato un apparecchio come il Cronotone.
2. **Il visore notturno.** Alla prima evocazione della tappa il Cronotone porta da solo una maschera da sub. I cristalli
   luminosi sono nelle cripte del cimitero, le lenti nell'Archivio dei Sigilli (aperto per l'occasione). Al falò:
   forgia, ANACRONISMI. Al buio il visore si accende da solo e fa tutto verde.
3. **La notte del Sanatorio.** Senza luna. Quattro medici della peste di ronda con la lanterna e il suo cono; il
   sospetto li fa fermare e girare, l'allarme riporta al cancello. Cassa di cartone: ferma non ti vedono, muovendoti
   nel cono il sospetto sale forte. Nel parco la prima persona è concessa (si vede molto più lontano) e il gioco la
   suggerisce ogni tanto. Si scavalca il cancello col rampino; dentro, una ronda per stanza e tre cartelle (fra queste
   Kurt). L'ultima, firmata dal Falciatore, manda nella sua cripta.
4. **Il Falciatore** regala il **riavvolgimento**: agisce da solo, come gli altri oggetti del Cronotone. Quando Kilgore
   cadrebbe, o le ronde danno l'allarme, torna indietro di 5 secondi; poi si ricarica in 90 secondi. *(Scelta mia: sul
   pad non c'era un tasto libero. Da confermare.)*

**Il Casellante e il Carro d'Argento (deciso il 25/12/2026).** Lo scontro non è più di lato: è un **derby in auto** in
un'arena che sta già nel mondo, sulla Via della Cenere. Il motivo è nella storia:
1. Kilgore prova ad andarsene col Carro, ma la profezia è alla lettera: «torna da dove è partito», e si ritrova a Vespra.
2. Dopo il primo sigillo il Carro non c'è più: restano i segni delle ruote, verso la Via della Cenere.
3. Al vecchio piazzale del pedaggio lo ritrova dietro la sbarra, **sequestrato**: chi attraversa il tempo deve pagare. Il
   Casellante dice solo: «Lei è già passato. Non ha pagato.» (indizio: il Signore è Kilgore).
4. Il casello si fonde **col Carro**: per questo è su ruote, e il motore che gli si strappa è quello dell'Atto II.
5. Kilgore guida le auto sequestrate a chi è passato prima; i dannati al volante sono quelli che non hanno mai pagato.
6. Lo scontro non ha fasi: si smontano sbarre, motore, cannone e cabina, a sportellate e col rottame agganciato al rampino.
   I pezzi strappati restano a terra e si usano come munizioni.
7. **Il Carro va perso per sempre.** Le monete che rotolano a Kilgore sono il resto: il pedaggio era il Carro. Nell'Atto IV
   il relitto è quindi l'unica via rimasta.

Il piazzale c'è prima dello scontro (medievale, in rovina); durante la trasformazione il futuro lo sostituisce
(carri → auto; la terra resta quella vera del piazzale); dopo torna com'era, con i segni della battaglia.
**Kilgore tiene il cuore del motore (deciso il 26/12/2026).** Il resto del Carro è perso, ma il cuore resta a terra fra le
monete e batte ancora. Kilgore lo tiene perché non riesce a lasciarlo, **non perché sappia a cosa serve**: era la sua strada
per casa («Il resto se lo tenga. Questo batte ancora»). Lo scopre nell'Atto IV: il relitto è l'UFO che lui stesso rimanderà
indietro, quindi dentro c'è **il suo stesso cuore, spento**: non una copia, ma quello che ha in mano, dopo il viaggio nel tempo.
Il giro: Fonderie → Carro → Kilgore → UFO → indietro nel tempo → si spegne nella caduta → relitto. Il cuore ha un inizio e
una fine; è l'UFO a non averne. Quello spento Kilgore lo toglie e lo lascia lì. I pezzi delle fratture riparano lo scafo, il cuore lo riaccende.
Indizio nell'Atto I: tornando al relitto dopo la radura, dentro qualcosa batte piano. **[c'è: `scripts/cuore_carro.gd`]**
Mockup: `tools/mockup_casellante.html`, numero 4.
**La scena d'inizio è una sola ripresa (27/12):** si arriva di lato, il Casellante dice la sua frase, la visuale sale
senza stacchi. Lui si trasforma fermo sulla Via, fa qualche passo pesante, salta a mazza alzata e sfonda il tetto del
Carro: così si fondono. Alla fine lo scoppio lo sbalza sulla Via mentre la visuale ridiscende, e lì muore. Niente più tratto di autostrada visto di lato. Si combatte sulla terra vera del piazzale: niente asfalto né guardrail.
**Nel gioco c'è** lo scontro (`godot/scripts/casellante_derby.gd`): il Carro sequestrato, la trasformazione del piazzale, il
derby, le monete. **Manca:** i punti 1 e 2 (la partenza col Carro, i segni delle ruote), i segni della battaglia sul
piazzale dopo lo scontro, il rumore dei motori.

**Qui si rigioca la scena della figura incappucciata**, dall'altra parte.

**Svolta di metà gioco (deciso il 16/12):** è proprio questa: la figura incappucciata è Kilgore.

**Il dente di ferro (approvato il 16/12):** la scena si arriva a orologeria.
- Atto I: il rampino dello sconosciuto si scheggia e lascia un dente di ferro, che Kilgore raccoglie e tiene; un colpo
  raggiunge l'incappucciato, che non sanguina (suono di pietra).
- Atto II: Kilgore riceve il rampino, intero.
- Atto III, subito dopo il Barone: l'ultimo colpo di Aracron scheggia il rampino, e il dente combacia con quello in tasca.
  Ha appena avuto la Pelle di pietra e ha il riavvolgimento: sono i tre strumenti dello sconosciuto. Il dente a terra
  al fienile non c'è ancora: se non va, nessuno lo salva. Punta il Cronotone su quella notte e alza il cappuccio.
- Sul tetto: avvicinarsi senza essere visto, lanciare al momento giusto, sparire (se sbaglia, il tempo si riavvolge);
  poi la scena dell'Atto I, identica, vista da dietro, con il cappuccio che cade alla fine.

**Deciso il 16/12:** il Barone Aracron lascia la **Pelle di pietra** (agisce da sola, come gli altri doni del Cronotone). Forge:
da definire; proposta: dall'alto con rampino e furto del carburante, prima persona solo in pochi momenti (manometri,
tubo da seguire, punto debole del Debito).

### Atto IV — Le terre sbagliate (2 h)
Il mondo è cambiato in base a **quanto hai evocato**. Tre fratture, con i boss **[ci sono]** che diventano tre
omaggi:

- **L'Impiccato**, nella foresta: la stessa notte si ripete *(Ricomincio da capo)*. Si esce usando ciò che si è
  imparato nei giri precedenti.
- ~~La Madre delle Melme~~ → **la Cosa**, nella palude: il cane husky della vetta trasformato in colosso, che porta addosso i nemici assimilati (deciso il 06/12, vedi sopra).
- **Il Gigante di Ghiaccio**: un colosso da scalare con il rampino *(Shadow of the Colossus)*.

**Gancio:** ogni frattura disturba le trasmissioni e ne rivela un frammento.

### Atto V — Il primo debito (1 h)
La Cripta del Signore **[c'è]**. *Il Signore è Kilgore (deciso il 19/12).* In combattimento usa oggetti del Cronotone, a partire
da quelli che il giocatore ha usato di più.

**Finali** (da definire quando sarà deciso chi trasmette): l'ultima trasmissione e il «debito» accumulato dovrebbero
contare.

---

## Missione «Fuori»: rompere la quarta parete (idea salvata, da provare)
L'eroe esce dal gioco e invade il desktop di chi gioca. **Preferenza tua: il desktop vero**, con i suoi oggetti usati
nel gameplay. Una sola volta, verso metà storia e senza annunciarla (posizione negli atti da decidere).

**Traccia:** il rapimento dell'ufo va storto, il gioco finge di chiudersi, compare il desktop, l'eroe cade dall'alto,
si guarda intorno e poi guarda chi gioca. I nemici lo seguono e trasformano il desktop. Al ritorno resta una traccia
(una crepa nel menu, un personaggio che ricorda).

**Come si fa (non ancora provato):** il gioco ricostruisce una copia con lo sfondo e le icone vere nelle stesse
posizioni, così si possono spingere e distruggere senza toccare niente. Icone: interfaccia Shell di Windows
(`IFolderView`); finestre aperte: `EnumWindows`; barra delle applicazioni: area libera dello schermo in Godot.
In prototipo con uno script PowerShell, nella versione finale con un modulo GDExtension.

**Oggetti nel gameplay:** cestino (arma contro il boss: ci finiscono i nemici), cartelle (nascondigli e passaggi),
collegamenti (portali), immagini (scudi o specchi), documenti (lame di carta), programmi (casse con potenziamenti),
barra delle applicazioni e finestre (pavimento, muri, piattaforme). **Boss: il cursore**, che trascina l'eroe nel cestino.

**Regole:** consenso senza anticipare la sorpresa (senza consenso, desktop inventato); dati solo in memoria, mai
salvati o inviati; dei file solo nome, tipo e icona, mai il contenuto; non si modifica nulla di vero; niente finti
errori di Windows troppo credibili. Con poche icone se ne aggiungono di finte, con troppe solo alcune sono
interattive, il cestino c'è sempre. Controllare la reazione dell'antivirus. Regia modificabile con l'editor F6,
senza scritte a schermo.

**Passi:** 1) test di sola lettura che ricostruisce il desktop, da confrontare con quello vero (punto più incerto:
scalatura e più schermi); 2) prototipo in Godot con icone solide da lanciare; 3) missione completa.

---

## Oggetti del Cronotone

La bolla resta la sorpresa che fa scoprire. Un oggetto importante, una volta ottenuto, resta tuo.

| Oggetto | In combattimento | Nel mondo | Stato |
|---|---|---|---|
| Rampino | tira i nemici, strappa gli scudi | supera vuoti, raggiunge i punti alti | approvato |
| Riavvolgimento | annulla un colpo subito, rilancia i proiettili | ricompone ponti, ripete un meccanismo | approvato |
| Trappola per spettri | cattura un nemico e lo libera come alleato | apre sigilli abitati | proposta |
| Walkman | immunità ad attacchi sonori | si passa fra le voci che fanno impazzire | proposta |
| Macchina fotografica istantanea | blocca un nemico per un attimo | rivela ciò che esiste in un'altra epoca | proposta |

---

## Regole per le citazioni
- La citazione deve **diventare gioco**, non restare una battuta.
- Meglio un omaggio riconoscibile, con nomi nostri, che marchi, personaggi o musiche originali: se il gioco venisse
  pubblicato, quelli sarebbero un problema.

## Da decidere strada facendo
1. (chiuso il 19/12: niente messaggi; il Signore è Kilgore)
2. Le svolte degli atti II e III (Kurt = primo debito).
3. Il «debito» deve avere effetti veri (finali, nemici, villaggio) o restare solo racconto?
4. L'ordine degli atti II e III va bene?

---

## Idee messe da parte
Non approvate: restano qui nel caso tornassero utili.
- La cenere è tempo bruciato; il Signore della Cripta è un Kilgore del futuro che usa il Cronotone per non morire, e la
  voce che chiama il protagonista è la sua. *(Ha convinto poco.)*
- La voce è il pilota dell'ufo; oppure il Cronotone è vivo e si nutre delle epoche.
- Paradossi in sospeso: diari con la grafia di Kilgore; un biglietto nel cruscotto («Non portarlo a casa»); una
  cianfrusaglia evocata all'inizio che ricompare vecchia di secoli; il Carceriere che teneva Kilgore in cella su sua
  richiesta; nelle secondarie, cambiare qualcosa pagando un prezzo.
- Nota sul nome: Kilgore Trout è lo scrittore dei romanzi di Kurt Vonnegut, e in *Mattatoio n. 5* il tema è un uomo
  «sganciato nel tempo».

---

## Come si realizzerà
Le missioni andranno in **file di dati** (tappe, dialoghi, condizioni, ricompense, cutscene collegate), così un
capitolo si sposta o si riscrive senza toccare il resto. Oggi la sequenza è in una tabella (`missions.gd`), ma testi
e logica sono in buona parte nel codice. Non ancora iniziato.

---

## I messaggi nel sonno: fatti (30/11/2026) — SOSTITUITI dalla Loggia e dal televisore (8/12), tolti del tutto il 19/12
Cutscene `sogno` in `cutscenes.json`, modificabile con **F6**. Scenografia, filtro del nastro e regole: `w3d_dream.gd`.
- **Niente voce** (scelta tua): il messaggio si legge nei sottotitoli. Restano fruscio del nastro e campana.
- La sagoma è **a cubi**, come gli altri personaggi.
- La ripresa è girata alla **cappella del Cimitero Piangente** (413, 528), con lo stesso codice che la costruisce nel mondo.
- **Rari:** al massimo 6 in tutta la partita, solo riposando nel mondo aperto, e fra due passano almeno 25 minuti di
  gioco (`sogni.minuti_fra_due` in `atti.json`). Si salta solo tenendo premuto INVIO, ESC o A.
- **Prima dell'ultima missione** vanno completati: la tappa `a5_sogno` chiede di riposare e la Cripta resta chiusa.
  Chi ha messaggi arretrati riceve in quel riposo la ripresa completa.
- La ripresa è una sola; ogni messaggio ne mostra di più:

| N. | Quando | Dura | Cosa si aggiunge |
|---|---|---|---|
| 1 | villaggio libero | 10 s | disturbo, la formula, la campana |
| 2 | dopo la radura | 17 s | un fianco della cappella, a malapena |
| 3 | finito l'Atto II | 21 s | la facciata e il portone, che comincia ad aprirsi |
| 4 | finito l'Atto III | 29 s | il portone aperto e la luce |
| 5 | chiuse le tre fratture | 31 s | una sagoma sulla porta |
| 6 | prima dell'Atto V | 44 s | la sagoma riempie lo schermo |

I testi sono una **bozza** (righe `sottotitolo` in `cutscenes.json`): riprendono l'idea del film con parole nostre.
**Manca:** il quadrante non compare nel terzo messaggio; a Vespra non c'è una chiesa visibile.
Prova: `-- --sognotest`. Dal menu debug: «MESSAGGIO NEL SONNO 1–6».

**Titoli delle fasi** (schermata a tutto schermo): 1 «PLAN 9 FROM OUTER TIME», uscendo dalle celle; 2 «ARMY OF DUMBNESS», quando parte l'Atto II (scelto il 30/11).

**Cielo e meteo (30/11):** `w3d_weather.gd` + `w3d_sky.gdshader`: cielo cupo con stelle e luna; pioggia, temporale, neve (solo in Vetta) e nebbia in 3D. Prova `-- --meteotest`; dal menu debug le voci «METEO». Dal 30/11 le ore cambiano luce e cielo (sempre cupo anche di giorno; valori in cima a `w3d_weather.gd`) e i biomi hanno la loro foschia con banchi che scorrono.

### Il volo in UFO (deciso il 19/12, Atto IV, tappa `a4_volo`)
Kilgore e' **sempre Kilgore**: pilota l'ufo solo nell'Atto IV, nel presente, sul relitto che ha riparato (e' la sua unica via
per tornare a casa, e le tre radici della Cenere stanno oltre le fratture, dove a piedi non si passa). Niente scene della
Radura giocate dall'ufo: la Radura e il rapimento restano come sono (tempo lineare, niente versioni alternative).
- Nemici a terra: creature delle epoche sbagliate con armi moderne; si abbattono col laser e con gli oggetti del Cronotone.
- Lo scafo si danneggia; se cede si ricomincia la tappa.
- Bruciata l'ultima radice si apre il vortice: Kilgore **scende a terra** e guarda l'ufo, riparato dal riavvolgimento, venire
  risucchiato nel tempo. E' lo stesso ufo che arrivera' intatto alla Radura (e arrivera' ferito al rapimento: la ferita e'
  quella della Radura, non un colpo del Kilgore del rapimento).
- Scafo: si ripara solo con un **pezzo di ricambio** (oggetto di gioco, non del Cronotone: quelli restano sempre a caso), che cade dai
  nemici piu' duri e dalle casse del villaggio.
- Nemici a terra: una parte con armi moderne (anni '80), una parte con armi dal futuro (plasma).
- Il villaggio si puo' distruggere durante il volo (divertimento): nelle case si nascondono nemici armati, dalle macerie cadono
  pezzi di ricambio e anime. Gli abitanti sono fuori scena (notte, paura): niente morti civili. Quando il vortice risucchia l'ufo
  il tempo si riavvolge **per tutto cio' che l'ufo ha toccato**: scafo riparato e case che si rialzano (nella scena del vortice, senza
  testi). Solo Kilgore ricorda. Le case NON restano distrutte (tempo lineare).

## Eventi a sorpresa, squarci e futuro che resta (30 dicembre)

Nel mondo aperto un regista (`scripts/sorprese.gd`) aspetta un momento quieto e fa succedere qualcosa, senza annunciarlo:
un evento ogni 2-5 minuti di esplorazione. Mai durante combattimenti, assalti, missioni a scorrimento o notti furtive.

- **Squarci di futuro (tornano, e lasciano pezzi moderni):** autostrada con le auto che travolgono, incrocio col semaforo (col
  rosso i nemici si fermano), palazzo, distributore che esplode, treno senza binari, giostra, piscina accesa, aereo basso,
  elicottero col faro.
- **Una volta sola in tutta la partita:** la tomba col nome di Kilgore, il tempo che si ferma (si muovono solo lui e una figura
  incappucciata), gli impiccati che si voltano, la processione il cui ultimo porta il suo mantello, l'esercito dei morti, il
  branco in fuga e il viandante alto come un campanile, chi rifa' i suoi passi, un giorno in dodici secondi, i televisori nel
  bosco, la cabina che squilla (risponde la sua voce), il cerchio di corvi, la pioggia che risale, qualcosa che cade dal cielo,
  la porta nel prato, il fuoco dove c'e' gia' qualcuno.
- **Il futuro che resta** (`scripts/futuro_mondo.gd`): dall'Atto II lampioni, semafori, cabine, auto morte, insegne, antenne e
  palazzine compaiono lungo le strade, sempre di piu'. Anche Vespra e i paesani cambiano con gli atti.
- **Nemici e armi del futuro:** chi non sa usarle puo' farle scoppiare, colpire un compagno, spararsi addosso o perderle col
  rinculo. Se gli va bene, impara.
