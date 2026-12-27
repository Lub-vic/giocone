# DA VERIFICARE / CORREGGERE (aggiornato 19/12)

## Da correggere (problemi noti)
- **Test `--inseguimentotest --rapido`** (`godot/scripts/chase_test.gd`): dopo i teletrasporti vicino a Lampo il mondo risulta nero. Da sistemare oppure togliere il modo rapido e le righe DIAG rimaste.
- **Salto a 88 mph in avanti**: nel test rapido il mondo diventa nero dopo il salto. Non si sa se sia colpa del test o reale. Per precauzione `JUMP_AHEAD` e' stato ridotto a 32. Da verificare in una partita vera.
- **Morte di Shai-Hulud della Forgia**: la mano sinistra scende sotto il pavimento (y circa -1.15) durante la morte.
- **Cartella `.bak`**: `godot/scripts/forge_debito_robot_costruisci.gd.bak` non tracciato; cancellare quando non serve piu'.
- **`locale/en.json`**: virgola finale preesistente (il parser di Godot la accetta, altri strumenti no).

## Da verificare in gioco (giudizio dell'utente in attesa)
- **Night of the Living Debt, ricarica e scudi** (27/12): solo prove automatiche. Da giudicare: durata della notte (100 s), crescita delle ondate, forza dell'eco, ricarica (3 al secondo in combattimento, anche nella storia), scudo su tutti i campioni (anche taglie e missioni). L'eco ha la figura di Kilgore velata di viola: si distingue abbastanza da quello vero?
- **Reazioni del Cronotone** (26/12): provate solo con prova automatica e scatti. Da giudicare: raggi, durate e danni (valori in cima a `reazioni.gd`), quanto il fuoco si propaga, se la legna bruciata (resta bruciata nel salvataggio) toglie troppo al paesaggio, aspetto delle zone anche di notte, con la pioggia e in prima persona.
- **Volo di Lampo**: scariche attorno, a scatti orizzontali (dash), archi verso terra; visto solo nell'anteprima isolata, non in gioco.
- **Laser dell'UFO**: raggio morbido con alone, aloni e bersaglio a billboard sulle altezze (non confermato dopo la correzione).
- **Scia di fuoco dell'auto** al salto a 88 mph: fiamme vere, striscia di brace.
- **HUD mph** sotto "CARRO" con tacca rossa del limite.
- **Saluto dei paesani**: saltello, scintille, saluto della guardia; non visto in gioco.
- **Frasi di memoria dei paesani** (ogni quarta battuta): provate solo con dati finti su 4 ruoli.
- **Pareti in prima persona**: sporco, ruggine, crepe, tubi e cavi in tutte le scene in prima persona (non solo manometri); controllare che non sia troppo scuro o ripetitivo.
- **Scena dei manometri**: luminosita' ridotta, verificare che resti leggibile.
- **Nome "SHAI-HULUD DELLA FORGIA"**: controllare che non resti "Debito" a schermo (i nomi interni dei file restano volutamente).

## Prossima sessione (20/12) – volo in UFO, Atto IV (`a4_volo`)
- Scafo danneggiabile, riparazione col "pezzo di ricambio" (oggetto di gioco separato, non un Cronotone).
- Nemici a terra con armi moderne e dal futuro, nascosti nelle case distruttibili; radici difese da gruppi.
- Villaggio distruttibile, poi vortice finale con riavvolgimento (case che risorgono, Kilgore scende e guarda l'UFO risucchiato, niente didascalie).
- Alzare la quota di nemici con armi moderne/future nelle fasi avanzate (ora `arm_modern` 30% x `Chrono.eighties()`; `arm_future` solo da Chrono).
- Solo prove mirate, non il percorso intero.

## Altri aperti dai promemoria
- Partita vera completa Atti II-V e campanile duro.
- Esportare `build/Temporama.exe` solo su richiesta (eventuali export fatti durante le modifiche vanno rifatti).

## Atto II: rifatto il 19/12 (sera)
- **Tappa del carro a due fasi** (`a2_carro`): prima il carro (guardie), poi la freccia porta al **luogo del rito**, una collina fissa nella foresta a ovest del suo centro (`Main.rito_rect()`, `place_rito()`, `W3DLandmarks._rito`): la stessa scena della cutscene (scalinata, dolmen, obelischi, lapidi, albero). Provato con `--attitest --solo=a2_carro`; visto in uno scatto solo da una distanza.
- Da guardare in gioco: luminosita' della pietra, collisioni (la collina non si attraversa, si arriva ai piedi della scalinata), che il bosco attorno sia davvero sgombro, che il cielo che si chiude prima delle tre bufere sia leggibile (9 s).
- **Note del rituale**: tema di *Incontri ravvicinati* sulle sillabe (re, mi, do, do basso, sol), generato dal codice: da ascoltare.
- **Campanile alto** (20/12): ora esiste nel mondo, intero, a ovest della cattedrale (`Main.torre_rect()`, `place_torre()`, `W3DLandmarks._torre`, porta a sud, cella con campana e tetto). La tappa `a2_fulmine` porta li (`luogo {campanile:true}`). All arrivo, la prima volta, parte la breve scena `scenes/torre/arrivo.tscn` (`TorreCine`, costruita da `torre_costruisci.gd`): camera dalla porta su fino alla cella, due lampi, nero, poi la scalata. Da guardare: aspetto della torre da vicino e dall alto, la scena in gioco, la cima si perde nelle nuvole (nessuna cima visibile, la vetta dello scontro e una scena a parte). Spari viola e respawn al duello: da verificare.
- **Mirino di aggancio e rombi degli obiettivi** (20/12): ora seguono la quota del terreno (`Hud._proietta`, camera 3D al posto della trasformazione 2D). Mai visti in gioco: guardare su un pendio, con un nemico agganciato e con un obiettivo in vista.
- **Campanile alto sfumato in altezza** (20/12): la pietra si tinge verso la nebbia scura salendo (`W3DLandmarks._torre`, funzione `vela`). Mai visto in gioco: controllare che la cima non sparisca del tutto e che la scena d'arrivo (`TorreCine`) parta e passi alla scalata.
- **Carro e luogo del rito, corretti il 20/12 dopo la giocata** (mai visti in gioco): (1) al carro il dialogo non partiva perche' l'eroe si ferma a qualche passo: ora la tappa del carro si chiude da 7 celle; (2) la scalinata della collina e' solida e si sale davvero (`W3DLandmarks.RITO_MURI`, `rito_quota`, `W3DSkin.elev_at`), il rito parte all'altare in cima (`Main.rito_cell()` = cima +2), le tre guardie del rito sono tolte (nascevano dentro la collina). Da guardare: salita fluida, nessun muro invisibile di troppo ai lati, camera sulla piazzola, partenza di cutscene e gameplay del rituale.
- **Cutscene dell'assimilazione "tagliate"** (20/12): ipotesi, non provata: si saltavano con A/B (pad) o Spazio/Invio (tastiera), cioe' con i tasti di rotolata, interazione e attacco, premuti combattendo. Ora si salta solo con ESC o START (`CutSalta`, usato anche da bufere, svolta, luci e arrivo alla torre). Se il taglio c'e' ancora, e' un'altra causa: segnare in quale punto.
- **Camera della seconda fase della Cosa** (20/12): sempre alle spalle di Kilgore ma piu' bassa (27 gradi invece di 38), obiettivo piu' largo (31) e 2,2 celle di lato (`CosaBoss.CAMERA_*_FASE`, `W3DSkin`). Mai vista in gioco: potrebbe servire un vero giro della camera (non c'e' ancora, i comandi sono legati agli assi).
- **Giro di correzioni del 20/12 (sera), tutto senza prova in gioco:** (1) cutscene d'arrivo alla torre: era piazzata con lo scarto del mondo sottratto, quindi inquadrava il vuoto; ora usa le coordinate di cella come bufere_cine. Stesso errore corretto nella quota della scalinata del rito (`W3DSkin.rito_c`): prima non si saliva mai. (2) Campanile alto rifatto come la torre della scalata (pietra a blocchi, edera, balconi di legno con torce, finestre accese), cotto in `scenes/oggetti/campanile_alto/campanile_alto.tscn` (modificabile; `torre_cuoci.gd` lo riscrive dal codice `W3DLandmarks._torre_codice`). (3) Sulla torre ESC/START aprono la pausa; per scendere BACKSPACE o SELECT. (4) La magia del bastone sulla torre costa stamina come altrove (`ClimbTower`, evento "magia"). (5) Pedane scorrevoli: aggiunto il binario in alto a cui sono appese le catene. (6) Orda di a2_morti: niente armi moderne e un solo arciere per ondata. (7) Al carro, con le guardie vive, compare "PRIMA ABBATTI LE GUARDIE". Da guardare: se l'orda ha ancora troppi incantatori/lanciatori, dire quali nemici sono (nome o aspetto).
- **Castel Malora (25/12)**: partita vera (paura, difficolta' di Fedele e dello scontro, chiarezza degli enigmi, durata) e aspetto di stanze e figure.
- **Torce ai muri dei sotterranei**: si disegnano ma non fanno luce (il motore nasconde la loro luce 2D appena l'area e' pronta). A Castel Malora sono accese; negli altri luoghi no, perche' cambierebbe l'aspetto gia' regolato. Da decidere.
