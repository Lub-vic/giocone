# La notte che si ripete — L'Impiccato (Atto IV)

**Stato: approvato il 25/12. C'è un prototipo grezzo a parte, non ancora collegato al gioco.** Testi, nomi e tempi sono bozze.

**Prototipo:** aprire `godot/scenes/notte/prototipo.tscn` e premere F6. WASD o levetta, E/A interagisce, SPAZIO/X scaccia i
corvi, TAB/Y diario, F9 da capo. Alla fine mostra quante notti e quanti minuti sono serviti. Mancano duello, nemici, grafica,
suoni e uscita. Le regole sono in `scripts/notte_impiccato.gd`, orari e testi in `data/notte.json`.
Prova: `Godot_console --headless --path godot -s res://scripts/notte_test.gd`.

## In breve
In fondo al covo è sempre la notte di un'impiccagione. A mezzanotte la botola si apre e tutto ricomincia. Gli oggetti
tornano al loro posto; resta solo **ciò che Kilgore ha imparato**. Per uscirne non bisogna salvare il condannato:
bisogna far arrivare la mezzanotte.

## Chi è l'Impiccato
È l'**orologiaio di Vespra**, quello della prima cartella del Sanatorio (Atto III): «un apparecchio gli ha restituito
tre secondi. Ora li conta, e non sa a chi ridarli». Condannato per stregoneria, sul patibolo ha usato quei tre secondi.
Da allora l'orologio della radura si ferma tre secondi prima di mezzanotte, e la notte riparte.

È il tema del gioco (non voler morire, il debito) visto prima del finale, su un altro.

## Dove
Il covo (`d4`) resta com'è, come discesa. Al posto della stanza del boss si apre una **radura fissa**, un'area a parte
come quella della Cosa. Cinque luoghi, tutti a meno di 20 secondi l'uno dall'altro:

1. **Il patibolo**, al centro.
2. **La torre dell'orologio**, che si sale solo col rampino.
3. **Il banco del giudice**, con un cassetto a tre simboli.
4. **La gabbia** dell'orologiaio.
5. **La quercia** del boscaiolo, al margine.

## L'orario della notte
Un'ora di storia dura **6 minuti** di gioco. L'orologio della torre si vede da tutta la radura: nessun timer a schermo.
Dialoghi, menu e pausa fermano il tempo.

| Ora | Minuto | Succede sempre |
|---|---|---|
| 23:00 | 0:00 | Kilgore arriva. Giudice al banco, boia sotto la torre, boscaiolo alla quercia |
| 23:10 – 23:20 | 1:00 – 2:00 | Il giudice va al pozzo: **il banco è libero** |
| 23:30 | 3:00 | Un fulmine abbatte la quercia e **uccide il boscaiolo** |
| 23:40 – 23:50 | 4:00 – 5:00 | I lupi attaccano; il boia va a respingerli: **la torre è libera** |
| 23:50 | 5:00 | Corteo dalla gabbia al patibolo |
| 24:00 | 6:00 | La botola. Se l'orologio è fermo, si ricomincia |

## L'enigma
Nella stessa notte servono **la lancetta**, **la chiave di carica** e **la torre libera**.

| Serve | Ostacolo | Cosa bisogna sapere |
|---|---|---|
| Lancetta, nel cassetto del giudice | tre simboli, diversi in ogni partita | li dice l'orologiaio, se gli si parla dei suoi tre secondi |
| Chiave, al collo del boscaiolo | muore alle 23:30 e l'albero la schiaccia | sul corpo c'è una lettera. La notte dopo gliela si ripete: ci crede, si sposta e dà la chiave |
| Torre | il boia la sorveglia, e un suo colpo chiude la notte | l'ora dei lupi |

**La notte giusta:** cassetto (1:00–2:00) → boscaiolo (entro 3:00) → torre (4:00–5:00), con i corvi che attaccano mentre
si monta la lancetta → mezzanotte.

**Le false soluzioni hanno tutte una risposta.** Tagliare la corda, aprire la gabbia, uccidere il boia o scappare nel
bosco: a mezzanotte si ricomincia comunque, ogni volta con una scena breve diversa. Sono anche il lato comico.

## Come si impara, notte per notte
1. **Prima notte**, accorciata a 3 minuti: si assiste e basta. Botola, buio, di nuovo le 23:00.
2. **Seconda:** si esplora, si parla con l'orologiaio, si vede cadere la quercia.
3. **Terza e quarta:** si prova un pezzo alla volta e si sbaglia l'ordine.
4. **Quinta o sesta:** la notte giusta.

Chi capisce subito può farcela alla terza.

## Contro la noia
- Le battute già sentite si accorciano da sole.
- Una **panchina** fa passare il tempo fino all'evento successivo.
- Le cose imparate finiscono nel diario.
- Dalla quarta notte senza progressi, Kilgore pensa ad alta voce a un indizio; dalla sesta è più esplicito.
- **Morire** riporta alle 23:00, senza macchia e senza perdere istanti.
- I nemici danno istanti **solo la prima volta**, così la notte non si usa per salire di livello.
- Si può uscire dall'ingresso. Si salvano le cose imparate; si rientra alle 23:00.

## Il riavvolgimento
Nella radura l'apparecchio **non riavvolge**: «qui il tempo è già di qualcun altro». Altrimenti salverebbe dal boia e
confonderebbe i due ritorni. Torna quando la frattura si chiude.

## Il duello
L'orologio batte dodici. L'orologiaio cade e la corda lo rialza: **non vuole che la notte finisca**. È il boss di oggi,
con i corvi, più due novità:
- **I tre secondi:** ogni tanto torna dov'era e recupera la vita appena persa, se non si colpisce prima la corda che
  brilla.
- **Le notti passate:** a metà scontro compaiono le figure trasparenti di Kilgore, che rifanno i percorsi delle notti
  precedenti e colpiscono al suo fianco. Più notti hai vissuto, più aiuti hai.

**Fine:** la corda si spezza e nella radura, per la prima volta, fa giorno. L'orologiaio: «Tre secondi. Ecco a chi
dovevo ridarli.»

## Durata stimata, da misurare
| | |
|---|---|
| Prima notte | 3 min |
| Altre 4–5 notti da 6 minuti | 24–30 min |
| Dialoghi e scene | 5–8 min |
| Duello, con qualche tentativo | 8–12 min |
| **Totale** | **40–53 min**; circa 25 per chi risolve alla terza notte |

## Come si realizza
- **Nuovi:** `scripts/notte_impiccato.gd`, `data/notte.json` (orari, battute e indizi modificabili senza codice), la
  scena della radura.
- **Si riusano:** gli arredi del covo (`interni_rifai.gd`), le ronde di `furtivo.gd` per il boia, il rampino, il boss
  `boss_hanged`.
- **Da adattare:** `main.gd` (riavvolgimento e morte nella radura), `enemy.gd` (duello), menu debug.
- La vittoria registra ancora `boss_hanged`, quindi il cane, la Cosa e la tappa `a4_fratture` non cambiano.

| Passo | Contenuto | È fatto quando |
|---|---|---|
| 1 | Radura, orologio, ritorno alle 23:00, salvataggio | si vivono tre notti di fila senza errori |
| 2 | Personaggi, orari, enigma | `--nottetest` risolve la notte giusta e prova ogni falsa soluzione |
| 3 | Duello e finale | si chiude la frattura e l'Atto IV prosegue |
| 4 | Scene, suoni, indizi | **una tua partita cronometrata** |

I passi 1 e 2 si provano con grafica provvisoria: se la notte non diverte lì, si corregge prima di rifinirla.

## Deciso il 25/12
1. L'Impiccato è l'orologiaio di Vespra.
2. Il riavvolgimento è spento nella radura.
3. Le figure delle notti passate combattono nel duello (si possono aggiungere per ultime).
