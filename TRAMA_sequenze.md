# Temporama — sequenze e logica della trama (06/12/2026)

Riassunto ordinato di STORIA.md, MISSIONI.md e `godot/data/atti.json`. Dove non coincidono vale STORIA.md.
**[c'è]** = nel gioco · **[da fare]** = non ancora realizzato · **[da decidere]** = aperto.
I diagrammi sono in Mermaid: si vedono nell'anteprima Markdown di VS Code (con estensione Mermaid) o su GitHub.

---

## 1. Le sequenze, dall'inizio alla fine

```mermaid
flowchart TD
  P["PROLOGO · Le Celle<br/>risveglio, il Carceriere [c'è]"] --> A1
  subgraph A1["ATTO I · La notte delle luci (3 missioni a orari fissi)"]
    direction TB
    a1a["Villaggio invaso, fuggiasco"] --> a1b["UFO rapisce Kilgore<br/>CRONOTONE cade (~min 4)"]
    a1b --> a1c["Singolarità: potere assoluto<br/>libera il villaggio"]
    a1c --> a1d["Anziano, diari, assalto al fienile<br/>+ figura incappucciata (rampino)"]
    a1d --> a1e["1° messaggio nel sonno"]
    a1e --> a1f["RADURA (min 60+): scontro con l'UFO<br/>mira in prima persona"]
  end
  A1 --> BELL["Campana dei Condannati<br/>'qualcosa si è svegliato'"]
  BELL --> A2
  subgraph A2["ATTO II · Il Carro d'Argento"]
    direction TB
    a2a["Anziano: recuperare il Carro"] --> a2b["Rituale a 3 parole:<br/>Kilgore sbaglia la 3ª, i morti si alzano"]
    a2b --> a2c["Difesa a ondate · cimitero stealth"]
    a2c --> a2d["Pezzi: fulmine, ruota (palude), motore (fonderie)<br/>arriva il RAMPINO"]
    a2d --> a2e["Guida auto, inseguimento con catapulte"]
    a2e --> a2f["GIGOWATT in cima al campanile<br/>COLOSSO #1 [c'è]"]
  end
  A2 --> A3
  subgraph A3["ATTO III · I tre sigilli (ordine libero)"]
    direction TB
    s1["Cimitero: FALCIATORE<br/>furtività, visore"]
    s2["Cattedrale: GARGOYLE<br/>scorrimento laterale, Casellante a metà"]
    s3["Forge: IL DEBITO<br/>prima persona stile Doom<br/>COLOSSO #2"]
  end
  A3 --> A4
  subgraph A4["ATTO IV · Le terre sbagliate"]
    direction TB
    v["VETTA innevata: scena del cane husky<br/>(easter egg, prima persona)"] --> f1["3 fratture, ordine libero"]
    f1 --> f2["Foresta: L'IMPICCATO<br/>la notte si ripete"]
    f1 --> f3["Palude: LA COSA (il cane)<br/>COLOSSO #3 · terza frattura"]
    f1 --> f4["Vetta: GIGANTE DI GHIACCIO<br/>COLOSSO #4 · si scala col rampino"]
    f2 --> rel["Relitto UFO riparato → volo UFO"]
    f3 --> rel
    f4 --> rel
  end
  A4 --> A5
  subgraph A5["ATTO V · Il primo debito"]
    direction TB
    q1["Sogno finale: Marty, la ripresa"] --> q2["Cripta: il SIGNORE = Kurt<br/>Kilgore gli rivela il nome e il Cronotone"]
    q2 --> q3["Gigowatt detta le parole giuste"]
  end
  A5 --> FIN["FINALE: il cerchio si chiude<br/>il debito decide quale Vespra resta"]
```

Tempi indicativi: Prologo 20 min, Atto I 1h20, II 1h40, III 3h, IV 2h, V 1h. Totale circa 10 ore.

### Boss e generi di gioco

| Atto | Boss | Genere di sfida | Stato |
|---|---|---|---|
| Prologo | Carceriere | combattimento dall'alto | c'è |
| I | Capo degli invasori, Capobranco, UFO | dall'alto; radura in prima persona | c'è |
| II | **Gigowatt** (colosso) | duello sul campanile | c'è |
| III | Falciatore | furtività col visore | da fare |
| III | Gargoyle | scorrimento laterale | da fare |
| III | **Shai-Hulud della Forgia** (colosso, ex Colosso di Brace) | prima persona stile *Doom* | da fare |
| IV | Impiccato | la notte si ripete | da fare |
| IV | **La Cosa** (colosso, il cane) | duello contro il colosso | da fare |
| IV | **Gigante di Ghiaccio** (colosso, forma da decidere) | scalata col rampino | da fare |
| V | Signore (Kurt) | usa gli oggetti più usati dal giocatore | c'è la cripta |

---

## 2. La logica: il tempo e il debito

```mermaid
flowchart LR
  K["Kilgore usa il Cronotone"] --> E["evoca cose dal futuro"]
  E --> S["il futuro SOSTITUISCE il presente<br/>neon, mezzi, armi moderne"]
  E --> D["DEBITO del tempo si accumula"]
  D --> FR["le fratture dell'Atto IV<br/>dipendono da quanto hai evocato"]
  D --> FI["il debito decide il finale"]
  S --> SIG["Kilgore crea il suo nemico:<br/>il SIGNORE è Kurt, senza che Kilgore lo sappia"]
  SIG --> CER["il cerchio si chiude<br/>UFO riparato → rimanda Cronotone → radura"]
```

**Pilastri**
1. **Cronotone sempre a caso:** mai scelta né equipaggiamento. Gli enigmi chiedono una *qualità*, l'oggetto agisce da solo.
2. **Il futuro sostituisce il presente** a chiazze e per gradi (medievale → anni 80 → domani). Ogni atto ha uno stadio minimo.
3. **Seconda legge del tempo:** è «successo» solo ciò che qualcuno ha visto. Unica eccezione: Marty, con la videocamera. Quando muore, il dopo è libero. Nel finale si tiene la camera in prima persona.
4. **Il rituale sbagliato** (omaggio a *L'armata delle tenebre*): Kilgore storpia la terza parola, i morti si alzano, si sveglia Gigowatt. Nell'Atto V è Gigowatt a dettare le parole giuste a Kurt («Klaatu barada nikto»).
5. **L'UFO non ha un inizio:** il relitto è riparato e guidato (fine Atto IV), poi rimanda indietro il Cronotone: è quello che arriva intatto alla radura.

## 3. Il filo dei messaggi nel sonno

```mermaid
flowchart LR
  M["MARTY, Vespra 1985, videocamera"] -->|trasmette| SO["messaggi nel sonno di Kilgore"]
  SO --> SA["sagoma = il Signore<br/>che esce nel suo mondo"]
  SA --> R["ogni frattura disturba la trasmissione<br/>e ne rivela un frammento"]
  R --> FS["Atto V: la ripresa completa<br/>Kurt = Signore"]
```

## 4. Il cane e la Cosa (deciso il 06/12)

```mermaid
flowchart TD
  V["Vetta innevata: cutscene<br/>uomo in pelliccia, occhiali a fessura<br/>spara a un husky"] --> FP["prima persona: Kilgore spara all'uomo"]
  FP --> AL["cane ALLEATO<br/>(uscito da una frattura temporale)"]
  AL --> AS["assimila qualche nemico"]
  AL --> SEG["segnali premonitori:<br/>fissa il vuoto · ringhio · nemici lo evitano · messaggio nel sonno"]
  AS --> T
  SEG --> T["DOPO LA 2ª FRATTURA chiusa:<br/>si trasforma, inevitabile"]
  T --> COSA["LA COSA, colosso con i nemici addosso<br/>boss della 3ª frattura (palude)<br/>sostituisce la Madre delle Melme"]
  AL -. "se lontano o a zero vita" .-> RI["non muore, ricompare all'improvviso"]
```

Da confermare: la Cosa come boss della terza frattura (palude).

---

## 5. Cosa resta aperto

- **Campana dei Condannati:** chiude l'Atto I e apre il II, ma il significato non è deciso (ipotesi: legata a Gigowatt).
- **Gigante di Ghiaccio:** forma da scegliere. Idea in valutazione: «Fermo Immagine», si muove solo quando non lo si guarda.
- **Il Signore:** colosso o no. Con cinque colossi si può togliere il colosso al Signore per variare i generi.
- **Svolte** dopo l'Atto II e a metà gioco: da decidere.
- **Atto III:** le meccaniche speciali (stealth, scorrimento, Doom) sono ancora da realizzare.
- **Testi, disegno dell'uomo del cappotto e forma della Cosa** devono essere nostri, non copiati dal film.
