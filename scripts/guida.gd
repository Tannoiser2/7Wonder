class_name Guida
extends RefCounted
## Il tutorial: una partita vera a tre (tu, Cleopatra e Cesare). La prima era è preparata turno per turno,
## con una lezione a ogni passo; nelle ere II e III giochi tu, con il consiglio sempre in vista.

const MANO_TU := ["deposito", "terme", "emporio_est", "palizzata", "speziale", "altare", "telaio"]
const MANO_CLEO := ["cavapietra", "filone", "vetreria", "officina", "teatro", "caserma", "mercato"]
const MANO_CES := ["pozza", "fossa", "legnaia", "torchio", "scrittoio", "torre", "emporio_ovest"]
## Le scelte degli avversari nella prima era: [carta, tipo]
const COPIONE := {
	1: {1: ["officina", 0], 2: ["pozza", 0]},
	2: {1: ["altare", 0], 2: ["caserma", 0]},
	3: {1: ["legnaia", 0], 2: ["palizzata", 0]},
	4: {1: ["cavapietra", 0], 2: ["torchio", 0]},
	5: {1: ["telaio", 0], 2: ["mercato", 0]},
	6: {1: ["fossa", 0], 2: ["speziale", 2]}}
## Passi: senza "turno" sono spiegazioni con Avanti; con "turno" chiedono una mossa precisa
const PASSI := [
	{"t": "Benvenuto! Guidi una delle sette grandi città dell'antichità. In tre ere costruirai edifici e la tua meraviglia: vince chi alla fine ha più punti vittoria."},
	{"t": "La tua città è Giza: la plancia è qui sopra, al centro. In alto a sinistra c'è la risorsa che produce da sola, la pietra. Sotto ci sono le tre fasi della Grande Piramide, ognuna con il suo costo."},
	{"t": "In basso c'è la tua mano: 7 carte. A ogni turno ne scegli una, poi passi le altre al vicino. Tutti giocano insieme, nello stesso momento."},
	{"turno": 1, "carta": "deposito", "tipo": 0, "t": "Turno 1. Le risorse servono per costruire quasi tutto. Il Deposito di legname è gratis e ti dà un legno a ogni turno, per sempre. Tocca la carta, poi Costruisci."},
	{"t": "Fatto! Le carte che hai in mano passano a sinistra, a Cleopatra; tu ricevi quelle di Cesare, dalla destra. Guarda in alto: ognuno ha costruito la sua carta."},
	{"turno": 2, "carta": "torre", "tipo": 0, "t": "Turno 2. La Torre di guardia costa un'argilla, che non hai. Ma Cesare, il tuo vicino di destra, ha la Pozza d'argilla: puoi comprarla da lui per 2 monete. Le risorse dei vicini non si consumano. Costruisci la Torre."},
	{"t": "Hai pagato 2 monete a Cesare. La Torre ti dà uno scudo: alla fine di ogni era si confrontano gli scudi con i due vicini, e chi ne ha di più vince un segnalino che vale punti."},
	{"turno": 3, "carta": "teatro", "tipo": 0, "t": "Turno 3. Il Teatro è gratis e vale 2 punti. In più guarda in basso a destra sulla carta: c'è scritto Statua. Chi ha il Teatro, nell'Era II costruirà la Statua senza pagare nulla: è una catena."},
	{"t": "Hai ricevuto 2 monete: Cesare ha comprato il tuo legno per costruire la Palizzata. Quando un vicino compra le tue risorse, i soldi vanno a te."},
	{"turno": 4, "carta": "emporio_est", "tipo": 1, "t": "Turno 4. Invece di costruire una carta puoi usarla per una fase della meraviglia. La prima fase di Giza costa due pietre: una la produci tu, l'altra la compri da Cleopatra, che ha la Legnaia. Tocca l'Emporio orientale e scegli Fase della meraviglia."},
	{"t": "La carta è finita sotto la plancia, girata: non conta più come edificio, ma la fase è costruita e vale 3 punti."},
	{"turno": 5, "carta": "emporio_ovest", "tipo": 0, "t": "Turno 5. Ti è rimasta una moneta sola. L'Emporio occidentale è gratis e da adesso compri le materie prime da Cleopatra, a sinistra, a 1 moneta invece di 2. Costruiscilo."},
	{"turno": 6, "carta": "vetreria", "tipo": 2, "t": "Ultimo turno dell'era: ti restano due carte, una la giochi e l'altra si scarta. Sei a corto di monete, e una carta che non ti serve si può sempre vendere per 3. Vendi la Vetreria."},
	{"t": "Fine dell'Era I: adesso si confrontano gli scudi con i vicini. Guarda i conflitti al centro dello schermo."},
	{"t": "Da qui in poi decidi tu. Nelle ere II e III ti segno in blu la carta che sceglierei io e sotto ti dico perché. Ricorda: Era II si passa a destra, Era III di nuovo a sinistra, e nell'Era III arrivano le gilde."},
]

var q := 0
var _ultimo_turno := -1

static func opzioni() -> Dictionary:
	return {"lati": "A", "mer": ["giza", "alessandria", "rodi"], "mazzi": {"1": MANO_TU + MANO_CLEO + MANO_CES}}

func passo() -> Dictionary:
	return PASSI[q] if q < PASSI.size() else {}
func avanti() -> void:
	q += 1
## Le IA aspettano mentre si legge una spiegazione
func ferma() -> bool:
	return q < 3
## Dopo l'ultima spiegazione si gioca liberamente, con il consiglio in vista
func libero() -> bool:
	return q >= PASSI.size() - 1
func per_tavolo(m: Motore, io: int) -> Dictionary:
	var p := passo()
	if p.is_empty():
		return {}
	var out := {"testo": p.t, "avanti": not p.has("turno"), "evidenzia": []}
	if p.has("turno") and io >= 0:
		var g: Dictionary = m.S.g[io]
		var k: int = g.mano.find(p.carta)
		if k >= 0:
			out.evidenzia = [k]
	return out
func permesso(tipo: int, k: int, mia: Dictionary) -> bool:
	var p := passo()
	if p.is_empty() or q >= PASSI.size() - 1:
		return true
	if not p.has("turno"):
		return false
	return mia.mano[k] == p.carta and tipo == int(p.tipo)
func rimprovero() -> String:
	var p := passo()
	if not p.has("turno"):
		return "Prima leggi la spiegazione e premi Avanti."
	var a: String = ["Costruisci", "Fase della meraviglia", "Vendi"][int(p.tipo)]
	return "Per questa lezione tocca la carta che lampeggia e scegli: %s." % a
func fatto(m: Motore) -> void:
	var p := passo()
	if not p.is_empty() and p.has("turno"):
		q += 1
## Le mosse degli avversari nella prima era
func copione(m: Motore, i: int) -> Array:
	if m.S.era != 1 or not COPIONE.has(int(m.S.turno)):
		return []
	var c: Array = COPIONE[int(m.S.turno)].get(i, [])
	if c.is_empty():
		return []
	var g: Dictionary = m.S.g[i]
	var k: int = g.mano.find(c[0])
	if k < 0:
		return []
	var o := m.opzioni(i, c[0])
	if int(c[1]) == 0:
		if o.c.is_empty():
			return []
		return [0, k, o.c[0][0], o.c[0][1]]
	return [int(c[1]), k, 0, 0]
