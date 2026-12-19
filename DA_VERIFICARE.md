# DA VERIFICARE / CORREGGERE (aggiornato 19/12)

## Da correggere (problemi noti)
- **Test `--inseguimentotest --rapido`** (`godot/scripts/chase_test.gd`): dopo i teletrasporti vicino a Lampo il mondo risulta nero. Da sistemare oppure togliere il modo rapido e le righe DIAG rimaste.
- **Salto a 88 mph in avanti**: nel test rapido il mondo diventa nero dopo il salto. Non si sa se sia colpa del test o reale. Per precauzione `JUMP_AHEAD` e' stato ridotto a 32. Da verificare in una partita vera.
- **Morte di Shai-Hulud della Forgia**: la mano sinistra scende sotto il pavimento (y circa -1.15) durante la morte.
- **Cartella `.bak`**: `godot/scripts/forge_debito_robot_costruisci.gd.bak` non tracciato; cancellare quando non serve piu'.
- **`locale/en.json`**: virgola finale preesistente (il parser di Godot la accetta, altri strumenti no).

## Da verificare in gioco (giudizio dell'utente in attesa)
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
