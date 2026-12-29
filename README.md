# 7 Wonders — versione digitale in italiano

Conversione in Godot 4 di **7 Wonders** (Antoine Bauza, Repos Production) con l'espansione **Leaders**.
Tutte le carte e le plance sono tradotte in italiano sulla grafica originale.

Si gioca su https://tannoiser2.github.io/7Wonder/

## Che cosa c'è

- **Gioco base**: tutte le carte delle tre ere, le 10 gilde, 7 meraviglie con lato A e B, da 3 a 7 giocatori.
- **Leaders**: 36 leader, 4 gilde nuove, la meraviglia di Roma (lati A e B), la scelta iniziale dei leader e il turno dei leader a ogni era. Si attiva nella preparazione, alla voce *Espansioni*.
- **Cities**: 27 carte nere (8 carte a testa e 7 turni per era), debiti, diplomazia, spie, 3 gilde, 6 leader, Petra e Bisanzio.
- **Wonder Pack**: la Grande Muraglia (fasi in qualsiasi ordine), Abu Simbel (con Leaders), Stonehenge e il Manneken Pis.
- **Babel**: la Torre di Babele (24 tessere che cambiano le regole per tutti) e i 15 Grandi progetti, attivabili anche separatamente.
- **Armada**: 8 cantieri navali con le quattro flotte, 24 carte Armada, 27 isole, tasse, pirati, incursioni, conflitti navali e la meraviglia di Siracusa.
- **Contro la IA**: da 2 a 6 avversari, tre livelli (facile, normale, esperto).
- **Tavolo sulla TV**: la TV mostra il tavolo; ognuno gioca dal telefono inquadrando il QR code. I posti vuoti si danno alla IA.
- **Online** con salvataggio su Firebase (progetto condiviso della ludoteca, radice `settemeraviglie/rooms`).
- **Tutorial** con la prima era guidata turno per turno e **regolamento illustrato** completo (tutte le espansioni comprese).
- Replay continuo, foglio dei punti finale, diario, consiglio della IA, **LOG della partita** scaricabile per addestrare la IA.

## Non inclusi

Le Game Wonders (escluse per scelta), le espansioni dei fan e gli Anniversary Pack.

## Struttura

- `scripts/motore.gd` regole; `ia.gd` giocatore artificiale; `vista.gd` ciò che vede ogni giocatore;
  `tavolo.gd` disegno del tavolo; `main.gd` schermate; `guida.gd` tutorial; `regole.gd` regolamento.
- `web/telefono.html` + `web/js/telefono.js` pagina del telefono; `web/js/rete.js` Firebase.
- `tools/` generazione dati, traduzione delle etichette, controllo dei glifi, build web.
- `tests/` partite automatiche (`regole.gd`), sfide fra IA (`duello.gd`), taratura dei pesi (`tara.gd`), schermate (`foto.gd`).

## Pubblicazione

GitHub Pages parte solo a mano (Actions → Run workflow) o con un commit che contiene `[pubblica]`.
La scheda della ludoteca è in `ludoteca/`.
