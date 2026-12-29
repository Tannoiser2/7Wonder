class_name Motore
extends RefCounted
## Tutte le regole di 7 Wonders: preparazione, scelta simultanea delle carte, commercio, conflitti, punteggio.
## Lo stato S è un Dictionary di soli dati (si salva in JSON e passa in rete così com'è).

const RISORSE := ["W", "S", "C", "O", "G", "L", "P"]
const GREZZE := "WSCO"
const NOMI_R := {"W": "legno", "S": "pietra", "C": "argilla", "O": "minerale", "G": "vetro", "L": "tessuto", "P": "papiro"}
const COLORI := ["marrone", "grigio", "blu", "giallo", "rosso", "verde", "viola"]
const NOMI_COL := {"marrone": "materie prime", "grigio": "manufatti", "blu": "edifici civili", "giallo": "edifici commerciali",
	"rosso": "edifici militari", "verde": "edifici scientifici", "viola": "gilde", "bianco": "leader", "nero": "carte nere"}
const VITTORIA := [0, 1, 3, 5]
## Babele: le 24 tessere della torre (numero -> testo)
const TESSERE := {
	1: "Chi costruisce una carta rossa paga in più alla banca tante monete quante l'era.",
	2: "Le carte rosse si costruiscono senza pagare le risorse (le monete sì).",
	3: "Le carte marroni doppie o a scelta non producono nulla.",
	4: "Empori, Mercato, Caravanserraglio e Foro non hanno effetto.",
	5: "Chi costruisce una carta blu riceve tante monete quante l'era.",
	6: "Chi costruisce una carta blu paga in più alla banca tante monete quante l'era.",
	7: "Le catene valgono anche con gli edifici dei due vicini.",
	8: "Le carte blu non si pagano con le risorse: si paga una moneta per ogni risorsa del costo.",
	9: "Comprare manufatti dai vicini costa 1 moneta in meno.",
	10: "Comprare manufatti dai vicini costa 1 moneta in più.",
	11: "Comprare materie prime dai vicini costa 1 moneta in meno.",
	12: "Comprare materie prime dai vicini costa 1 moneta in più.",
	13: "Chi costruisce gratis con una catena paga alla banca tante monete quante l'era.",
	14: "Chi costruisce gratis con una catena riceve tante monete quante l'era.",
	15: "Le fasi della meraviglia si costruiscono senza pagare le risorse (le monete sì).",
	16: "Chi costruisce una fase della meraviglia paga in più alla banca tante monete quante l'era.",
	17: "Ogni turno ognuno ha gratis un legno o una pietra.",
	18: "Ogni turno ognuno ha gratis un minerale o un'argilla.",
	19: "I segnalini di vittoria valgono meno: niente invece di 1, 1 invece di 3, 3 invece di 5.",
	20: "Le carte marroni con una sola risorsa ne producono quante ne servono.",
	21: "Ogni turno ognuno ha gratis un vetro, un tessuto o un papiro.",
	22: "Chi perde un conflitto prende due segnalini di sconfitta invece di uno.",
	23: "Le gilde non si pagano con le risorse: si paga una moneta per ogni risorsa del costo.",
	24: "Chi costruisce una gilda riceve 5 monete."}
## Babele: i Grandi progetti. pen: penalità per chi non partecipa se il progetto fallisce; prem: premio per ogni pedina
const PROGETTI := {
	"fabbrica": {"nome": "Fabbrica", "era": 1, "col": "marrone", "m": 2, "r": "", "pen": ["scarta", "grigio"], "prem": ["jolly", 1]},
	"strada_bastioni": {"nome": "Strada dei bastioni", "era": 1, "col": "giallo", "m": 1, "r": "S", "pen": ["monete"], "prem": ["monete", 4]},
	"gru": {"nome": "Gru", "era": 1, "col": "verde", "m": 1, "r": "", "pen": ["scarta", "marrone"], "prem": ["edificio", 1]},
	"doppie_mura": {"nome": "Doppie mura", "era": 1, "col": "rosso", "m": 1, "r": "", "pen": ["base"], "prem": ["vittoria", 1]},
	"belvedere": {"nome": "Belvedere", "era": 1, "col": "blu", "m": 1, "r": "C", "pen": ["scarta", "rosso"], "prem": ["fase", 1]},
	"fonderia": {"nome": "Fonderia", "era": 2, "col": "marrone", "m": 2, "r": "", "pen": ["scarta", "grigio"], "prem": ["pv_fasi", 1]},
	"porto_fluviale": {"nome": "Porto fluviale", "era": 2, "col": "giallo", "m": 1, "r": "L", "pen": ["monete"], "prem": ["monete", 6]},
	"rete_fognaria": {"nome": "Rete fognaria", "era": 2, "col": "verde", "m": 2, "r": "", "pen": ["scarta", "rosso"], "prem": ["edificio", 1]},
	"specchio_guerra": {"nome": "Specchio di guerra", "era": 2, "col": "rosso", "m": 2, "r": "G", "pen": ["scarta", "blu"], "prem": ["vittoria", 3]},
	"obelisco": {"nome": "Obelisco", "era": 2, "col": "blu", "m": 1, "r": "P", "pen": ["scarta", "marrone"], "prem": ["scudi", 1]},
	"serraglio": {"nome": "Serraglio", "era": 3, "col": "viola", "m": 4, "r": "", "pen": ["scarta", "verde"], "prem": ["pv_gilde", 1]},
	"gran_bazar": {"nome": "Gran bazar", "era": 3, "col": "giallo", "m": 4, "r": "O", "pen": ["scarta", "rosso"], "prem": ["monete", 12]},
	"archivi": {"nome": "Archivi", "era": 3, "col": "verde", "m": 4, "r": "", "pen": ["scarta", "blu"], "prem": ["pv_sci", 3]},
	"archi_trionfali": {"nome": "Archi trionfali", "era": 3, "col": "blu", "m": 5, "r": "", "pen": ["vittorie"], "prem": ["scudi", 2]},
	"trabucco": {"nome": "Trabucco gigante", "era": 3, "col": "rosso", "m": 5, "r": "W", "pen": ["monete"], "prem": ["vittoria", 5]}}
const PUNTI_TESSERE := [0, 2, 5, 10]
## Armada: i colori delle flotte (rossa, gialla, blu, verde) e gli 8 cantieri navali:
## per ogni flotta il costo dei 6 spazi (lettere = risorse, cifre = monete); "mer" è la flotta della meraviglia
const FLOTTE := ["rosso", "giallo", "blu", "verde"]
const NOMI_FLOTTE := ["rossa", "gialla", "blu", "verde"]
const CANTIERI := [
	{"mer": 3, "c": [["O", "G", "WS", "WL", "CO", "PL"], ["S", "L", "CO", "SP", "WS", "GP"], ["C", "P", "SC", "CG", "OW", "GL"], ["W", "2", "WO", "3", "SC", "4"]]},
	{"mer": 3, "c": [["C", "G", "SO", "WG", "WC", "PL"], ["O", "L", "WC", "SP", "SO", "GL"], ["S", "P", "WO", "CL", "CS", "PG"], ["W", "2", "CS", "3", "WO", "4"]]},
	{"mer": 2, "c": [["S", "G", "WO", "CL", "CS", "PG"], ["W", "P", "CS", "OG", "WO", "GL"], ["O", "L", "WC", "WP", "SO", "PL"], ["C", "2", "SO", "3", "WC", "4"]]},
	{"mer": 1, "c": [["O", "L", "CW", "WP", "SO", "GP"], ["C", "G", "SO", "OG", "WC", "LP"], ["W", "P", "CO", "SL", "WS", "GL"], ["S", "2", "WS", "3", "CO", "4"]]},
	{"mer": 0, "c": [["W", "P", "CS", "SG", "WO", "GL"], ["S", "L", "WO", "CP", "CS", "PG"], ["C", "G", "SO", "OL", "WC", "PL"], ["O", "2", "WC", "3", "SO", "4"]]},
	{"mer": 0, "c": [["S", "P", "CS", "CL", "WO", "GL"], ["O", "G", "WO", "OP", "CS", "PG"], ["W", "L", "CO", "SG", "WS", "PL"], ["C", "2", "WS", "3", "CO", "4"]]},
	{"mer": 2, "c": [["C", "L", "WO", "WG", "CS", "GP"], ["O", "G", "CS", "CP", "WO", "PL"], ["W", "P", "SO", "OL", "WC", "GL"], ["S", "2", "WC", "3", "SO", "4"]]},
	{"mer": 1, "c": [["W", "P", "CO", "OG", "WS", "PL"], ["C", "G", "WS", "SL", "CO", "GP"], ["O", "L", "WO", "WP", "SC", "GL"], ["S", "2", "SC", "3", "WO", "4"]]}]
const NAVALE_ROSSA := [0, 1, 2, 3, 4, 5, 8]
const MONETE_GIALLA := [0, 0, 3, 4, 5, 6, 0]
const TASSA_GIALLA := [0, 0, 1, 0, 2, 0, 4]
const LIVELLO_GIALLA := [0, 1, 1, 2, 2, 3, 4]
const PUNTI_BLU := [0, 1, 2, 4, 6, 8, 10]
const ESPLORA_VERDE := [0, 0, 1, 0, 2, 0, 3]
const NAVALE_VITTORIA := [[0, 0, 0], [3, 1, 0], [5, 3, 0], [7, 5, 3]]
## Armada: le 27 isole
const ISOLE := {
	"abitata": {"nome": "Isola abitata", "liv": 1, "eff": [["pv", 3]]},
	"topazio": {"nome": "Isola di topazio", "liv": 1, "eff": [["nave", 2]]},
	"ambra": {"nome": "Isola d'ambra", "liv": 1, "eff": [["nave", 1]]},
	"nebbie": {"nome": "Isola delle nebbie", "liv": 1, "eff": [["immune"]]},
	"vergine": {"nome": "Isola vergine", "liv": 1, "eff": [["prod", "S/C", "no"]]},
	"selvaggia": {"nome": "Isola selvaggia", "liv": 1, "eff": [["prod", "W/O", "no"]]},
	"bronzo": {"nome": "Isola di bronzo", "liv": 1, "eff": [["scudi", 1]]},
	"perduta": {"nome": "Isola perduta", "liv": 1, "eff": [["mer_libera"]]},
	"vento": {"nome": "Isola del vento", "liv": 1, "eff": [["navale", 1]]},
	"spumeggiante": {"nome": "Porto spumeggiante", "liv": 2, "eff": [["navi_diverse", 2]]},
	"porto_pirati": {"nome": "Porto dei pirati", "liv": 2, "eff": [["pirati", 1], ["pv", 3]]},
	"abbandonato": {"nome": "Porto abbandonato", "liv": 2, "eff": [["prod", "P/G/L", "no"]]},
	"antico": {"nome": "Porto antico", "liv": 2, "eff": [["sconto_navale"]]},
	"ferro": {"nome": "Porto di ferro", "liv": 2, "eff": [["scudi", 2]]},
	"dimenticato": {"nome": "Porto dimenticato", "liv": 2, "eff": [["fuga_navale"]]},
	"ventoso": {"nome": "Porto ventoso", "liv": 2, "eff": [["navale", 2]]},
	"statue": {"nome": "Porto delle statue", "liv": 2, "eff": [["pv", 5]]},
	"meraviglioso": {"nome": "Porto meraviglioso", "liv": 2, "eff": [["moneta_navale", 1]]},
	"lussuoso": {"nome": "Arcipelago lussuoso", "liv": 3, "eff": [["pv_livello", 2]]},
	"tempeste": {"nome": "Arcipelago delle tempeste", "liv": 3, "eff": [["navi_diverse", 3]]},
	"alisei": {"nome": "Arcipelago degli alisei", "liv": 3, "eff": [["navale", 3]]},
	"scarlatto": {"nome": "Arcipelago scarlatto", "liv": 3, "eff": [["scudi", 3]]},
	"sovrano": {"nome": "Arcipelago sovrano", "liv": 3, "eff": [["pv", 7]]},
	"oro": {"nome": "Arcipelago d'oro", "liv": 3, "eff": [["sci", "jolly"]]},
	"smeraldo": {"nome": "Arcipelago di smeraldo", "liv": 3, "eff": [["sci_frequente"]]},
	"arcobaleno": {"nome": "Arcipelago arcobaleno", "liv": 3, "eff": [["pv_arcobaleno"]]},
	"riparato": {"nome": "Arcipelago riparato", "liv": 3, "eff": [["pv_isole", 2]]}}
const SCI := ["co", "in", "ta"]
const NOMI_SCI := {"co": "compasso", "in": "ingranaggio", "ta": "tavoletta", "jolly": "simbolo a scelta"}

static var C := {}        # carte per id
static var MER := {}      # meraviglie per id

static func carica() -> void:
	if not C.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/carte.json"))
	C = d.carte
	MER = d.meraviglie
	for id in C:
		C[id].id = id
		C[id].m = int(C[id].m)
		C[id].era = int(C[id].era)

## Converte i numeri che arrivano da JSON (sempre float) in interi, dove servono interi.
static func intero(v: Variant) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	if v is Array:
		var a := []
		for x in v:
			a.append(intero(x))
		return a
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = intero(v[k])
		return d
	return v

var S := {}

# ---------------------------------------------------------------- preparazione
## gg: [{nome, uid, ia, liv, col, volto}], opz: {lati: "A"|"B"|"caso", mer: [id...] facoltativo, mazzi: {} per il tutorial}
func nuova(gg: Array, opz := {}) -> void:
	carica()
	var n := gg.size()
	S = {"n": n, "era": 1, "turno": 1, "g": [], "scarti": [], "log": [], "storia": [], "ev": 0, "nd": 0, "fine": false,
		"fase": "scelta", "opz": opz.duplicate(true), "punti": [], "classifica": [], "mazzi": {}}
	var esp: Array = opz.get("esp", [])
	S.esp = esp
	var M: Array = opz.get("mer", [])
	if M.size() < n:
		var tutte := MER.keys().filter(func(k): return (MER[k].esp == "base" or esp.has(MER[k].esp)) and (not MER[k].has("serve") or esp.has(MER[k].serve)))
		tutte.shuffle()
		M = tutte
	for i in n:
		var p: Dictionary = gg[i]
		var lato := 0
		match str(opz.get("lati", "A")):
			"B": lato = 1
			"caso": lato = randi() % 2
		var g := {"nome": str(p.get("nome", "Giocatore")), "uid": str(p.get("uid", "")), "ia": bool(p.get("ia", false)), "liv": int(p.get("liv", 2)),
			"col": int(p.get("col", i)), "volto": int(p.get("volto", i)), "mer": M[i], "lato": lato, "fasi": 0, "carte": [], "monete": 3,
			"mil": [], "mano": [], "scelta": null, "pend": null, "gratis_era": -1, "ultima": null, "pagato": [0, 0], "capi": [], "capi_mano": [], "fatte": [], "mummie": [], "debiti": 0, "diplo": 0, "deve": 0, "semi": 0,
			"tessere": [], "tess_mano": [], "tess_fatte": 0, "part": 0, "jolly": 0, "gratis_ed": 0, "gratis_fase": 0, "scudi_extra": 0, "premi": [], "penalita": 0,
			"navi": [0, 0, 0, 0], "cantiere": 0, "isole": [], "navale": [], "vuole_nave": 0, "navi_div": 0, "navi_usate": []}
		if esp.has("leaders"):
			g.monete = 6
		g.monete += int(MER[g.mer].get("extra", 0))
		S.g.append(g)
	S.mazzi = opz.get("mazzi", {})
	_log("Comincia la partita: %s." % ", ".join(S.g.map(func(g): return "%s con %s (%s)" % [g.nome, MER[g.mer].nome, "lato A" if g.lato == 0 else "lato B"])))
	S.torre = []
	if esp.has("armada"):
		var cant := range(CANTIERI.size())
		cant.shuffle()
		for i in n:
			S.g[i].cantiere = cant[i % cant.size()]
		S.isole_mazzo = {}
		for liv in [1, 2, 3]:
			var L2 := ISOLE.keys().filter(func(x): return int(ISOLE[x].liv) == liv)
			L2.shuffle()
			S.isole_mazzo[str(liv)] = L2
		S.esplora = []
		S.tasse = []
		S.pirati = []
		S.incursioni = []
	if esp.has("torre"):
		# Babele: tre tessere a testa; se ne tiene una e si passano le altre a sinistra
		var T := range(1, 25)
		T.shuffle()
		for i in n:
			S.g[i].tess_mano = [T.pop_back(), T.pop_back(), T.pop_back()]
		S.fase = "draft"
		S.momento = "draft"
		for i in n:
			S.g[i].pend = _decisione(i, "babele")
		_log("Ognuno sceglie le sue tessere della Torre di Babele: se ne tiene una e passa le altre a sinistra.")
		S.ev += 1
		return
	_draft_capi()

## Dopo le tessere di Babele, i leader (se ci sono), poi la prima era
func _draft_capi() -> void:
	var n: int = S.n
	var esp: Array = S.get("esp", [])
	if esp.has("leaders"):
		# ognuno riceve 4 leader, ne tiene uno e passa gli altri a destra, finché ne ha 4
		var L := C.keys().filter(func(k): return C[k].col == "bianco" and (C[k].esp == "leaders" or (esp.has(C[k].esp) and esp.has(C[k].get("serve", "leaders")))))
		L.shuffle()
		S.capi_mazzo = L
		for i in n:
			S.g[i].capi_mano = []
			for k in 4:
				S.g[i].capi_mano.append(S.capi_mazzo.pop_back())
		S.fase = "draft"
		S.momento = "draft"
		for i in n:
			S.g[i].pend = _decisione(i, "draft")
		_log("Ognuno sceglie i suoi leader: se ne tiene uno e passa gli altri a destra.")
		S.ev += 1
		return
	_inizia_era()

## Il mazzo di un'era per n giocatori (le gilde: n + 2 a caso)
static func mazzo_era(era: int, n: int, S_esp: Array = []) -> Array:
	var L := []
	var gilde := []
	var nere := []
	var armada := []
	for id in C:
		var c: Dictionary = C[id]
		if c.era != era or not (c.esp == "base" or S_esp.has(c.esp)):
			continue
		if c.col == "viola":
			gilde.append(id)
			continue
		if c.col == "nero":
			nere.append(id)
			continue
		if c.esp == "armada":
			armada.append(id)
			continue
		for m in c.gioc:
			if int(m) <= n:
				L.append(id)
	if era == 3:
		gilde.shuffle()
		L += gilde.slice(0, n + 2)
	# Cities: tante carte nere quanti i giocatori (una carta in più a testa)
	nere.shuffle()
	L += nere.slice(0, n)
	# Armada: una carta Armada in più a testa
	armada.shuffle()
	L += armada.slice(0, n)
	return L

func _inizia_era() -> void:
	var n: int = S.n
	var M: Array = S.mazzi.get(str(S.era), []).duplicate()
	if M.is_empty():
		M = mazzo_era(S.era, n, S.get("esp", []))
		M.shuffle()
	var k: int = M.size() / n
	for i in n:
		S.g[i].mano = M.slice(i * k, i * k + k)
	S.turni = k - 1
	# Babele: il Grande progetto dell'era
	if S.get("esp", []).has("progetti"):
		var P := PROGETTI.keys().filter(func(x): return int(PROGETTI[x].era) == int(S.era))
		S.progetto = P.pick_random()
		S.pedine = n - 1
		for g in S.g:
			g.part = 0
		_log("Grande progetto dell'Era %s: %s (carte %s)." % [["", "I", "II", "III"][S.era], PROGETTI[S.progetto].nome, NOMI_COL[PROGETTI[S.progetto].col]])
	S.turno = 1
	_log("Era %s: si passano le carte verso %s." % [["", "I", "II", "III"][S.era], "sinistra" if S.era != 2 else "destra"])
	if S.get("esp", []).has("leaders") and S.g.any(func(g): return g.capi.size() > 0):
		# a inizio era ognuno gioca uno dei suoi leader
		S.fase = "capi"
		S.momento = "capi"
		for i in S.n:
			var g: Dictionary = S.g[i]
			g.scelta = null
			g.pend = _decisione(i, "capo") if g.capi.size() > 0 else null
		S.ev += 1
		return
	_chiedi_tutti()

func _chiedi_tutti() -> void:
	S.fase = "scelta"
	S.momento = "turno"
	for i in S.n:
		var g: Dictionary = S.g[i]
		g.scelta = null
		g.pend = _decisione(i, "carta")
	S.ev += 1

func _decisione(i: int, k: String) -> Dictionary:
	S.nd += 1
	return {"k": k, "nd": S.nd}

# ---------------------------------------------------------------- Babele
## Le tessere attive: le ultime 3 (fino a 4 giocatori) o 4 costruite
func tessere_attive() -> Array:
	var T: Array = S.get("torre", [])
	var k := 3 if int(S.n) <= 4 else 4
	return T.slice(maxi(0, T.size() - k))
func torre(n: int) -> bool:
	return S.get("torre", []).size() > 0 and tessere_attive().has(n)

# ---------------------------------------------------------------- Armada
## Il costo del prossimo spazio della flotta col: ["risorse", monete], o [] se è in fondo
func costo_navale(i: int, col: int) -> Array:
	var g: Dictionary = S.g[i]
	var pos: int = int(g.navi[col])
	if pos >= 6:
		return []
	var c: String = CANTIERI[int(g.cantiere)].c[col][pos]
	if c.is_valid_int():
		return ["", int(c)]
	if ha_eff(g, "sconto_navale"):
		c = c.substr(1)
	return [c, 0]
func flotta_di(col: String) -> int:
	return FLOTTE.find(col)
func livello(i: int) -> int:
	return LIVELLO_GIALLA[int(S.g[i].navi[1])] if S.g[i].has("navi") else 0
func forza_navale(i: int) -> int:
	var g: Dictionary = S.g[i]
	var n: int = NAVALE_ROSSA[int(g.navi[0])] + (2 if int(g.navi[1]) >= 6 else 0) + (1 if int(g.navi[2]) >= 6 else 0)
	for e in effetti(g):
		if e[0] == "navale":
			n += int(e[1])
	return n
## Una flotta avanza di uno spazio: monete e tasse (gialla), esplorazione (verde)
func muovi_nave(i: int, col: int) -> void:
	var g: Dictionary = S.g[i]
	if int(g.navi[col]) >= 6:
		return
	g.navi[col] = int(g.navi[col]) + 1
	var pos: int = int(g.navi[col])
	_log("%s fa avanzare la flotta %s (spazio %d)." % [g.nome, NOMI_FLOTTE[col], pos])
	if col == 1:
		if MONETE_GIALLA[pos] > 0:
			_banca(i, MONETE_GIALLA[pos])
		if TASSA_GIALLA[pos] > 0:
			S.tasse.append([i, TASSA_GIALLA[pos]])
	elif col == 3 and ESPLORA_VERDE[pos] > 0:
		S.esplora.append([i, ESPLORA_VERDE[pos]])
	var mn := somma_eff(g, "moneta_navale")
	if mn > 0:
		_banca(i, mn)
func prendi_isola(i: int, id: String) -> void:
	var g: Dictionary = S.g[i]
	g.isole.append(id)
	_log("%s scopre %s." % [g.nome, ISOLE[id].nome])
	_immediati(i, ISOLE[id].eff)

# ---------------------------------------------------------------- vicini, produzione, prezzi
func sx(i: int) -> int:
	return (i + 1) % S.n
func dx(i: int) -> int:
	return (i + S.n - 1) % S.n
func vicino(i: int, lato: String) -> int:
	return sx(i) if lato == "sx" else dx(i)

func fasi_di(g: Dictionary) -> Array:
	return MER[g.mer].lati[g.lato]
## Effetti di tutte le fasi costruite
func eff_fasi(g: Dictionary) -> Array:
	var E := []
	if g.has("fatte"):
		for f in g.fatte:
			E += f.eff
		return E
	var F := fasi_di(g)
	for f in g.fasi:
		E += F[f].eff
	return E
## Le fasi che il giocatore i può costruire adesso: [{"slot", "r", "eff", "nome"}]
## (di solito una sola; la Grande Muraglia tutte quelle che mancano; il Manneken Pis copia i vicini)
func fasi_possibili(i: int) -> Array:
	var g: Dictionary = S.g[i]
	var F := fasi_di(g)
	var L := []
	if g.fasi >= F.size():
		return L
	var fatti: Array = g.get("fatte", []).map(func(f): return int(f.i))
	if MER[g.mer].get("ordine_libero", false):
		for k in F.size():
			if not fatti.has(k):
				L.append({"slot": k, "r": F[k].r, "eff": F[k].eff, "m": int(F[k].get("m", 0))})
		return L
	var f: Dictionary = F[g.fasi]
	if f.eff.size() > 0 and f.eff[0][0] == "copia_fase":
		var j := vicino(i, f.eff[0][1])
		var G: Array = fasi_di(S.g[j])
		if MER[S.g[j].mer].get("ordine_libero", false):
			for k in G.size():
				L.append({"slot": g.fasi, "r": G[k].r, "eff": G[k].eff, "copia": [j, k], "m": int(G[k].get("m", 0))})
		else:
			var k: int = int(f.eff[0][2])
			if k < 0 or k >= G.size():
				k = G.size() - 1
			L.append({"slot": g.fasi, "r": G[k].r, "eff": G[k].eff, "copia": [j, k], "m": int(G[k].get("m", 0))})
		return L
	L.append({"slot": g.fasi, "r": f.r, "eff": f.eff, "m": int(f.get("m", 0))})
	return L
## Tutti gli effetti attivi di un giocatore: carte e fasi della meraviglia
func effetti(g: Dictionary) -> Array:
	var E := []
	for id in g.carte:
		E += C[id].eff
	for id in g.get("isole", []):
		E += ISOLE[id].eff
	if g.get("senza_base", false):
		return E + eff_fasi(g)
	return E + eff_fasi(g) + MER[g.mer].get("base", [[], []])[g.lato]
func ha_eff(g: Dictionary, k: String, a: Variant = null) -> bool:
	for e in effetti(g):
		if e[0] == k and (a == null or (e.size() > 1 and e[1] == a)):
			return true
	return false
func somma_eff(g: Dictionary, k: String) -> int:
	var n := 0
	for e in effetti(g):
		if e[0] == k:
			n += int(e[1])
	return n

## Fonti di risorse: [opzioni, vendibile]. Ogni fonte dà una risorsa per turno.
func fonti(g: Dictionary) -> Array:
	var F := [[MER[g.mer].ris, true]] if MER[g.mer].ris != "" and not g.get("senza_base", false) else []
	var t3 := torre(3)
	var t4 := torre(4)
	var t20 := torre(20)
	for id in g.carte:
		var c: Dictionary = C[id]
		var np: int = c.eff.filter(func(x): return x[0] == "prod").size()
		for e in c.eff:
			if e[0] == "prod":
				if c.col == "marrone" and t3 and (np > 1 or e[1].contains("/")):
					continue
				if c.col == "giallo" and t4:
					continue
				var vend: bool = c.col in ["marrone", "grigio"] and (e.size() < 3 or e[2] != "no")
				F.append([e[1].replace("/", ""), vend])
				if t20 and c.col == "marrone" and np == 1 and e[1].length() == 1:
					for x in 5:
						F.append([e[1], vend])
	for id in g.get("isole", []):
		for e in ISOLE[id].eff:
			if e[0] == "prod":
				F.append([e[1].replace("/", ""), false])
	for t in [[17, "WS"], [18, "OC"], [21, "GLP"]]:
		if torre(t[0]):
			F.append([t[1], false])
	for e in eff_fasi(g):
		if e[0] == "prod":
			F.append([e[1].replace("/", ""), false])
		elif e[0] == "prod_manca" or e[0] == "prod_doppia":
			pass
	for e in effetti(g):
		if e[0] == "prod_manca" or e[0] == "prod_doppia":
			# la Grande Muraglia: una risorsa che la città non produce con le carte marroni e grigie o la plancia
			var ha: String = MER[g.mer].ris if not g.get("senza_base", false) else ""
			for id in g.carte:
				if C[id].col in ["marrone", "grigio"]:
					for x in C[id].eff:
						if x[0] == "prod":
							ha += x[1]
			var manca := ""
			var gia := ""
			for r in RISORSE:
				if not ha.contains(r):
					manca += r
				else:
					gia += r
			var o: String = manca if e[0] == "prod_manca" else gia
			if o != "":
				F.append([o, false])
	return F
## Simboli di pietra sulle carte marroni (Stonehenge)
func pietre(g: Dictionary) -> int:
	var n := 0
	for id in g.carte:
		if C[id].col == "marrone":
			for e in C[id].eff:
				if e[0] == "prod":
					n += 1 if e[1].contains("/") and e[1].contains("S") else e[1].count("S") if not e[1].contains("/") else 0
	return n

## Prezzo di una risorsa comprata dal vicino a sinistra o a destra
func prezzo(i: int, lato: String, r: String) -> int:
	var cat := "grezze" if GREZZE.contains(r) else "lavorate"
	var p := 2
	if not torre(4):
		for e in effetti(S.g[i]):
			if e[0] == "comm" and e[1] == cat and (e[2] == "sd" or e[2] == lato):
				p = 1
				break
	if cat == "grezze":
		p += (1 if torre(12) else 0) - (1 if torre(11) else 0)
	else:
		p += (1 if torre(10) else 0) - (1 if torre(9) else 0)
	return maxi(0, p)

## Modi di pagare un costo in risorse: lista di [monete a sinistra, monete a destra, monete alla banca],
## solo quelli non peggiori di altri. Lista vuota: non si può pagare (mancano risorse anche comprandole).
## sconto: si può non pagare una risorsa a scelta (Leonida, Hammurabi, Archimede, Imhotep).
func pagamenti(i: int, costo: String, sconto := false) -> Array:
	if costo == "":
		return [[0, 0, 0]]
	var varianti := [costo]
	if sconto:
		varianti = []
		for k in costo.length():
			var v := costo.substr(0, k) + costo.substr(k + 1)
			if not varianti.has(v):
				varianti.append(v)
		if varianti.has(""):
			return [[0, 0, 0]]
	var g: Dictionary = S.g[i]
	var src := []        # [opzioni, chi: 0 io, 1 sx, 2 dx, 3 banca]
	for f in fonti(g):
		src.append([f[0], 0])
	for z in [[1, sx(i)], [2, dx(i)]]:
		for f in fonti(S.g[z[1]]):
			if f[1]:
				src.append([f[0], z[0]])
	if ha_eff(g, "banca"):
		src.append(["WSCOGLP", 3])
	# Armada: emporio lontano (si paga 1 moneta, qui alla banca)
	var lontani := 0
	for e in effetti(g):
		if e[0] == "emporio_lontano":
			lontani += int(e[2])
			var t: int = dx(dx(i)) if e[1] == "dx" else sx(sx(i))
			if t != i:
				for f in fonti(S.g[t]):
					if f[1]:
						src.append([f[0], 4])
	var pr := {}
	for r in RISORSE:
		pr[r] = [0, prezzo(i, "sx", r), prezzo(i, "dx", r), 1, 1]
	var ris := {}
	for cv in varianti:
		var unita := []
		for ch in cv:
			unita.append(ch)
		# prima le risorse con meno fonti: si taglia prima
		unita.sort_custom(func(a, b): return _conta_fonti(src, a) < _conta_fonti(src, b))
		var usate := []
		usate.resize(src.size())
		usate.fill(false)
		var stato := {"min": 1 << 30, "passi": 0, "far": 0, "farmax": lontani}
		_cerca(unita, 0, src, usate, pr, [0, 0, 0], ris, stato)
	var L := []
	var molo_s := ha_eff(g, "molo", "sx")
	var molo_d := ha_eff(g, "molo", "dx")
	for k in ris:
		var p: Array = ris[k].duplicate()
		if molo_s and p[0] > 0:
			p[0] -= 1
		if molo_d and p[1] > 0:
			p[1] -= 1
		if not L.has(p):
			L.append(p)
	var buoni := []
	for a in L:
		var peggio := false
		for b in L:
			if b != a and b[0] <= a[0] and b[1] <= a[1] and b[2] <= a[2]:
				peggio = true
				break
		if not peggio:
			buoni.append(a)
	buoni.sort_custom(func(a, b): return a[0] + a[1] + a[2] < b[0] + b[1] + b[2] or (a[0] + a[1] + a[2] == b[0] + b[1] + b[2] and a[0] < b[0]))
	return buoni
func _conta_fonti(src: Array, r: String) -> int:
	var n := 0
	for s in src:
		if s[0].contains(r):
			n += 1
	return n
func _cerca(u: Array, k: int, src: Array, usate: Array, pr: Dictionary, p: Array, ris: Dictionary, st: Dictionary) -> void:
	st.passi += 1
	if st.passi > 40000:
		return
	if p[0] + p[1] + p[2] > st.min + 6:
		return
	if k == u.size():
		ris["%d_%d_%d" % p] = p.duplicate()
		st.min = mini(st.min, p[0] + p[1] + p[2])
		return
	var r: String = u[k]
	var provate := {}
	for j in src.size():
		if usate[j] or not src[j][0].contains(r):
			continue
		# fonti uguali dello stesso proprietario sono intercambiabili: se ne prova una sola
		var chiave: String = "%s|%d" % [src[j][0], src[j][1]]
		if provate.has(chiave):
			continue
		provate[chiave] = true
		var chi: int = src[j][1]
		if chi == 4:
			if int(st.far) >= int(st.farmax):
				continue
			st.far = int(st.far) + 1
		usate[j] = true
		var c: int = pr[r][chi]
		var dove: int = mini(chi, 3) - 1
		if chi > 0:
			p[dove] += c
		_cerca(u, k + 1, src, usate, pr, p, ris, st)
		if chi > 0:
			p[dove] -= c
		usate[j] = false
		if chi == 4:
			st.far = int(st.far) - 1

static func stesso_nome(a: String, b: String) -> bool:
	return C[a].en == C[b].en
func ha_costruito(g: Dictionary, id: String) -> bool:
	for x in g.carte:
		if stesso_nome(x, id):
			return true
	return false
## Si costruisce gratis grazie alla catena?
func catena(g: Dictionary, id: String) -> bool:
	var tutte: Array = g.carte
	if torre(7):
		var i: int = S.g.find(g)
		if i >= 0:
			tutte = tutte + S.g[sx(i)].carte + S.g[dx(i)].carte
	for x in C[id].da:
		for y in tutte:
			if C[y].en == C[x].en:
				return true
	return false

## Quanto costa reclutare un leader (Mecenate e Roma A: gratis; Roma B: 2 in meno, ai vicini 1 in meno)
func costo_capo(i: int, id: String) -> int:
	var g: Dictionary = S.g[i]
	if ha_eff(g, "capi_gratis"):
		return 0
	var c: int = C[id].m - somma_eff(g, "sconto_capi")
	for j in [sx(i), dx(i)]:
		c -= somma_eff(S.g[j], "sconto_capi_vicini")
	return maxi(0, c)

## Che cosa può fare il giocatore i con la carta id: {"c": modi di pagare o [], "gratis": "catena"/"", "f": modi di pagare la fase o [], "o": olimpia, "m": monete alla banca}
func opzioni(i: int, id: String) -> Dictionary:
	var g: Dictionary = S.g[i]
	var c: Dictionary = C[id]
	var o := {"c": [], "gratis": "", "f": [], "o": false, "doppia": ha_costruito(g, id), "m": c.m}
	if c.col == "bianco":
		o.m = costo_capo(i, id)
		o.doppia = false
		if o.m <= g.monete:
			o.c = [[0, 0, 0]]
	elif not o.doppia:
		var era: int = int(S.era)
		# Babele: tasse sulle carte rosse e blu
		var tassa := era if (c.col == "rosso" and torre(1)) or (c.col == "blu" and torre(6)) else 0
		if catena(g, id):
			o.gratis = "catena"
			o.m = era if torre(13) else 0
			o.c = [[0, 0, 0]] if o.m <= g.monete else []
		elif ha_eff(g, "gratis_col", c.col):
			o.gratis = "leader"
			o.c = [[0, 0, 0]]
			o.m = 0
		else:
			o.m = c.m + tassa
			if o.m <= g.monete:
				var P: Array
				if c.col == "rosso" and torre(2):
					P = [[0, 0, 0]]
				elif (c.col == "blu" and torre(8)) or (c.col == "viola" and torre(23)):
					P = [[0, 0, c.r.length()]]
				else:
					P = pagamenti(i, c.r, ha_eff(g, "sconto", c.col))
				o.c = P.filter(func(p): return p[0] + p[1] + p[2] + o.m <= g.monete)
		o.o = _olimpia(g) and o.gratis == ""
		if c.col == "nero" and o.gratis == "" and ha_eff(g, "nera_gratis") and int(g.get("cal_era", 0)) != S.era:
			o.o = true
		if int(g.get("gratis_ed", 0)) > 0 and o.gratis == "":
			o.o = true
		# Babele: partecipare al Grande progetto costruendo una carta del suo colore
		o.cp = []
		var pr: String = S.get("progetto", "")
		if pr != "" and int(S.get("pedine", 0)) > 0 and int(g.get("part", 0)) == 0 and (c.col == PROGETTI[pr].col or int(g.get("jolly", 0)) > 0):
			var PR: Dictionary = PROGETTI[pr]
			var rr: String = PR.r
			var mm: int = int(PR.m) + int(o.m)
			var serve_carta: bool = o.gratis == "" and not (c.col == "rosso" and torre(2)) and not ((c.col == "blu" and torre(8)) or (c.col == "viola" and torre(23)))
			if serve_carta:
				rr = c.r + rr
			if mm <= g.monete:
				var P2: Array = pagamenti(i, rr, serve_carta and ha_eff(g, "sconto", c.col))
				if not serve_carta and o.c.size() > 0:
					P2 = P2.map(func(p): return [p[0] + o.c[0][0], p[1] + o.c[0][1], p[2] + o.c[0][2]])
				o.cp = P2.filter(func(p): return p[0] + p[1] + p[2] + mm <= g.monete)
				o.cm = mm
		# Armada: costruzione navale della flotta del colore della carta
		o.cn = []
		o.on = []
		var fl := flotta_di(c.col)
		if S.get("esp", []).has("armada") and fl >= 0:
			var cn := costo_navale(i, fl)
			if not cn.is_empty():
				var serve2: bool = o.gratis == "" and not (c.col == "rosso" and torre(2)) and not (c.col == "blu" and torre(8))
				var base_r: String = c.r if serve2 else ""
				var base_p: Array = [0, 0, 0] if serve2 or o.c.is_empty() else o.c[0]
				if (c.col == "blu" and torre(8)) and o.c.size() > 0:
					base_p = o.c[0]
				var mn: int = int(o.m) + int(cn[1])
				if mn <= g.monete and (serve2 or o.c.size() > 0):
					var P3: Array = pagamenti(i, base_r + cn[0], serve2 and ha_eff(g, "sconto", c.col))
					P3 = P3.map(func(p): return [p[0] + base_p[0], p[1] + base_p[1], p[2] + base_p[2]])
					o.cn = P3.filter(func(p): return p[0] + p[1] + p[2] + mn <= g.monete)
					o.nm = mn
				# costruzione gratuita (Olimpia, gettoni): si paga solo il costo navale
				if o.o and int(cn[1]) <= g.monete:
					o.on = pagamenti(i, cn[0]).filter(func(p): return p[0] + p[1] + p[2] + int(cn[1]) <= g.monete)
					o.onm = int(cn[1])
	o.ff = []
	var senza_r := ha_eff(g, "fasi_senza_risorse") or torre(15) or int(g.get("gratis_fase", 0)) > 0
	for fp in fasi_possibili(i):
		var fm: int = int(fp.get("m", 0)) + (int(S.era) if torre(16) else 0)
		var P := [[0, 0, 0]] if senza_r else pagamenti(i, fp.r, ha_eff(g, "sconto", "fasi"))
		P = P.filter(func(p): return p[0] + p[1] + p[2] + fm <= g.monete)
		if not P.is_empty():
			# Armada: la fase può portare con sé la costruzione navale della flotta della meraviglia
			var PN := []
			var nmm := 0
			if S.get("esp", []).has("armada"):
				var fl2: int = int(CANTIERI[int(g.cantiere)].mer)
				var cn2 := costo_navale(i, fl2)
				if ha_eff(g, "mer_libera"):
					PN = P
				elif not cn2.is_empty():
					nmm = int(cn2[1])
					var rr2: String = cn2[0] if senza_r else fp.r + cn2[0]
					PN = pagamenti(i, rr2, not senza_r and ha_eff(g, "sconto", "fasi")).filter(func(p): return p[0] + p[1] + p[2] + fm + nmm <= g.monete)
			o.ff.append([fp.slot, P, fp.get("copia", []), PN, nmm])
	if not o.ff.is_empty():
		o.f = o.ff[0][1]
	return o
func _olimpia(g: Dictionary) -> bool:
	if g.gratis_era == S.era:
		return false
	for e in eff_fasi(g):
		if e[0] == "gratis_era":
			return true
	return false

# ---------------------------------------------------------------- risposte
## sc per "carta"/"settima"/"capo": [tipo, k, ps, pd, pb]  tipo 0 costruisce (o recluta il leader), 1 fase della meraviglia,
##   2 vende (+3 monete), 3 gratis (Olimpia)
## sc per "draft": [k] il leader da tenere
## sc per "scarti": [k] indice nella pila degli scarti, -1 per rinunciare
## sc per "recluta": [k] il leader da reclutare subito, -1 per nessuno
func mano_di(g: Dictionary) -> Array:
	return g.capi if g.pend != null and g.pend.k == "capo" else g.mano
func rispondi(i: int, sc: Array) -> bool:
	var g: Dictionary = S.g[i]
	if g.pend == null or S.fine:
		return false
	var d: Dictionary = g.pend
	if d.k in ["carta", "settima", "capo"]:
		var M: Array = g.capi if d.k == "capo" else g.mano
		if sc.size() < 2 or not sc[1] is int or sc[1] < 0 or sc[1] >= M.size():
			return false
		var tipo: int = sc[0]
		var id: String = M[sc[1]]
		var o := opzioni(i, id)
		var fq := 0
		var pag := [int(sc[2]) if sc.size() > 2 else 0, int(sc[3]) if sc.size() > 3 else 0, int(sc[4]) if sc.size() > 4 else 0]
		var part := false
		var nav := -1
		var nm := 0
		var vuole_nav: bool = sc.size() > 7 and int(sc[7]) == 1
		match tipo:
			0:
				if vuole_nav and o.get("cn", []).size() > 0:
					nav = flotta_di(C[id].col)
					nm = int(o.nm) - int(o.m)
					if not o.cn.has(pag):
						pag = o.cn[0]
				elif sc.size() > 6 and int(sc[6]) == 1 and o.get("cp", []).size() > 0:
					part = true
					if not o.cp.has(pag):
						pag = o.cp[0]
				elif not o.c.has(pag):
					if o.c.is_empty():
						return false
					pag = o.c[0]
			1:
				if o.ff.is_empty():
					return false
				var q: int = clampi(int(sc[5]) if sc.size() > 5 else 0, 0, o.ff.size() - 1)
				if vuole_nav and o.ff[q].size() > 3 and not (o.ff[q][3] as Array).is_empty():
					nav = int(CANTIERI[int(g.cantiere)].mer)
					nm = int(o.ff[q][4])
					if not o.ff[q][3].has(pag):
						pag = o.ff[q][3][0]
				elif not o.ff[q][1].has(pag):
					pag = o.ff[q][1][0]
				fq = q
			2:
				# Armada: invece delle 3 monete la flotta gialla avanza gratis
				if sc.size() > 2 and int(sc[2]) == 1 and S.get("esp", []).has("armada") and int(g.navi[1]) < 6:
					nav = 9
				pag = [0, 0, 0]
			3:
				if not o.o:
					return false
				pag = [0, 0, 0]
				if vuole_nav and o.get("on", []).size() > 0:
					nav = flotta_di(C[id].col)
					nm = int(o.onm)
					pag = o.on[0] if not o.on.has([int(sc[2]) if sc.size() > 2 else 0, int(sc[3]) if sc.size() > 3 else 0, int(sc[4]) if sc.size() > 4 else 0]) else [int(sc[2]), int(sc[3]), int(sc[4])]
			4:
				# Babele: si scarta la carta per costruire una tessera della torre
				if g.tessere.is_empty() or d.k == "capo":
					return false
				pag = [0, 0, 0]
				fq = clampi(int(sc[2]) if sc.size() > 2 else 0, 0, g.tessere.size() - 1)
			_:
				return false
		g.scelta = {"t": tipo, "k": sc[1], "id": id, "pag": pag, "m": o.m, "gratis": o.gratis, "capo": d.k == "capo", "fq": fq, "part": part, "cm": int(o.get("cm", 0)), "nav": nav, "nm": nm}
		g.pend = null
		if d.k == "settima":
			_risolvi([i])
			_avanza()
		elif S.g.all(func(x): return x.pend == null):
			_risolvi(range(S.n).filter(func(j): return S.g[j].scelta != null))
			_avanza()
		S.ev += 1
		return true
	if d.k == "draft":
		var k: int = int(sc[0]) if sc.size() > 0 else -1
		if k < 0 or k >= g.capi_mano.size():
			return false
		g.scelta = {"k": k}
		g.pend = null
		if S.g.all(func(x): return x.pend == null):
			for x in S.g:
				x.capi.append(x.capi_mano[x.scelta.k])
				x.capi_mano.remove_at(x.scelta.k)
				x.scelta = null
			if S.g[0].capi_mano.is_empty():
				_inizia_era()
			else:
				# si passa a destra: si riceve dal vicino di sinistra
				var mani: Array = S.g.map(func(x): return x.capi_mano)
				for j in S.n:
					S.g[j].capi_mano = mani[sx(j)]
					S.g[j].pend = _decisione(j, "draft")
		S.ev += 1
		return true
	if d.k == "scarti":
		var k: int = int(sc[0]) if sc.size() > 0 else -1
		if k >= 0:
			if k >= S.scarti.size() or ha_costruito(g, S.scarti[k]):
				return false
			var id: String = S.scarti[k]
			S.scarti.remove_at(k)
			_costruisci(i, id)
			g.ultima = {"t": 4, "id": id}
			_log("%s costruisce %s dagli scarti, gratis." % [g.nome, C[id].nome])
			S.storia.append({"era": S.era, "turno": S.turno, "a": [[i, id, 4, 0, 0]]})
		else:
			_log("%s non prende nulla dagli scarti." % g.nome)
		g.pend = null
		S.ev += 1
		_avanza()
		return true
	if d.k == "isola":
		var cand: Array = g.get("isola_scelta", [])
		var k: int = int(sc[0]) if sc.size() > 0 else 0
		if k < 0 or k >= cand.size():
			return false
		var id: String = cand[k]
		var liv: int = int(ISOLE[id].liv)
		for x in cand:
			if x != id:
				S.isole_mazzo[str(liv)].append(x)
		S.isole_mazzo[str(liv)].shuffle()
		g.isola_scelta = []
		g.pend = null
		prendi_isola(i, id)
		S.ev += 1
		_avanza()
		return true
	if d.k == "nave":
		var col: int = int(sc[0]) if sc.size() > 0 else -1
		if col < 0 or col > 3 or int(g.navi[col]) >= 6 or g.get("navi_usate", []).has(col):
			return false
		g.pend = null
		if int(g.get("navi_div", 0)) > 0:
			g.navi_div = int(g.navi_div) - 1
			g.navi_usate.append(col)
			if int(g.navi_div) == 0:
				g.navi_usate = []
		else:
			g.vuole_nave = int(g.vuole_nave) - 1
		muovi_nave(i, col)
		S.ev += 1
		_avanza()
		return true
	if d.k == "babele":
		var k: int = int(sc[0]) if sc.size() > 0 else -1
		if k < 0 or k >= g.tess_mano.size():
			return false
		g.scelta = {"k": k}
		g.pend = null
		if S.g.all(func(x): return x.pend == null):
			for x in S.g:
				x.tessere.append(x.tess_mano[x.scelta.k])
				x.tess_mano.remove_at(x.scelta.k)
				x.scelta = null
			if S.g[0].tess_mano.is_empty():
				_draft_capi()
			else:
				# si passa a sinistra: si riceve dal vicino di destra
				var mani: Array = S.g.map(func(x): return x.tess_mano)
				for j in S.n:
					S.g[j].tess_mano = mani[dx(j)]
					S.g[j].pend = _decisione(j, "babele")
		S.ev += 1
		return true
	if d.k == "debito":
		var due: int = int(g.deve)
		var pag: int = clampi(int(sc[0]) if sc.size() > 0 else 0, 0, mini(due, int(g.monete)))
		g.monete -= pag
		g.debiti = int(g.get("debiti", 0)) + due - pag
		g.deve = 0
		_log("%s paga %d %s%s." % [g.nome, pag, "moneta" if pag == 1 else "monete", (" e prende %d %s" % [due - pag, "debito" if due - pag == 1 else "debiti"]) if due > pag else ""])
		g.pend = null
		S.ev += 1
		_avanza()
		return true
	if d.k == "mummia":
		var B: Array = g.carte.filter(func(x): return C[x].col == "bianco")
		var k: int = int(sc[0]) if sc.size() > 0 else -1
		if k < 0 or k >= B.size():
			return false
		var id: String = B[k]
		g.carte.erase(id)
		g.mummie.append(id)
		_log("%s mummifica %s ad Abu Simbel: a fine partita vale %d punti." % [g.nome, C[id].nome, 2 * int(C[id].m)])
		g.pend = null
		S.ev += 1
		_avanza()
		return true
	if d.k == "recluta":
		var k: int = int(sc[0]) if sc.size() > 0 else -1
		if k >= 0:
			if k >= g.capi.size() or costo_capo(i, g.capi[k]) > g.monete:
				return false
			var id: String = g.capi[k]
			g.capi.remove_at(k)
			g.monete -= costo_capo(i, id)
			_costruisci(i, id)
			g.ultima = {"t": 0, "id": id}
			_log("%s recluta subito %s." % [g.nome, C[id].nome])
			S.storia.append({"era": S.era, "turno": S.turno, "a": [[i, id, 0, 0, 0]]})
		g.pend = null
		S.ev += 1
		_avanza()
		return true
	return false

## Tutti i giocatori in L hanno scelto: si paga, si costruisce, poi gli effetti immediati.
func _risolvi(L: Array) -> void:
	var azioni := []
	for i in L:
		var g: Dictionary = S.g[i]
		var s: Dictionary = g.scelta
		if s.capo:
			g.capi.remove_at(s.k)
		else:
			g.mano.remove_at(s.k)
		var ps: int = s.pag[0]
		var pd: int = s.pag[1]
		var pb: int = s.pag[2]
		g.pagato = [ps, pd]
		g.monete -= int(s.get("nm", 0))
		match s.t:
			3:
				g.monete -= ps + pd + pb
			0:
				g.monete -= ps + pd + pb + (int(s.cm) if s.get("part", false) else int(s.m))
			1:
				var PP := fasi_possibili(i)
				var fp0: Dictionary = PP[clampi(int(s.get("fq", 0)), 0, PP.size() - 1)] if PP.size() > 0 else {}
				var fm: int = int(fp0.get("m", 0)) + (int(S.era) if torre(16) else 0)
				g.monete -= ps + pd + pb + fm
				# gettone del Grande progetto: fase gratis
				if int(g.get("gratis_fase", 0)) > 0 and fp0.size() > 0 and not (ha_eff(g, "fasi_senza_risorse") or torre(15)) and not pagamenti(i, fp0.r, ha_eff(g, "sconto", "fasi")).has([0, 0, 0]):
					g.gratis_fase = int(g.gratis_fase) - 1
		azioni.append([i, s.id, s.t, ps, pd])
	# le monete arrivano ai vicini tutte insieme, dopo che tutti hanno pagato
	for a in azioni:
		S.g[sx(a[0])].monete += a[3]
		S.g[dx(a[0])].monete += a[4]
	var nuove_tessere := []
	var dopo := []
	for a in azioni:
		var i: int = a[0]
		var g: Dictionary = S.g[i]
		var s: Dictionary = g.scelta
		var id: String = a[1]
		var nome: String = C[id].nome
		# Hatshepsut: una moneta per ogni vicino da cui si è comprato
		var su_comm := somma_eff(g, "su_commercio")
		if su_comm > 0 and a[2] in [0, 1]:
			var nv := (1 if a[3] > 0 else 0) + (1 if a[4] > 0 else 0)
			if nv > 0:
				_banca(i, nv * su_comm)
		match a[2]:
			0, 3:
				var gia_col := {}
				g.carte.append(id)
				if a[2] == 3:
					if C[id].col == "nero" and ha_eff(g, "nera_gratis") and int(g.get("cal_era", 0)) != S.era:
						g.cal_era = S.era
					elif _olimpia(g):
						g.gratis_era = S.era
					else:
						g.gratis_ed = int(g.get("gratis_ed", 0)) - 1
				# Babele: partecipazione al Grande progetto
				if s.get("part", false):
					var PR: Dictionary = PROGETTI[S.progetto]
					if int(S.pedine) > 0:
						S.pedine = int(S.pedine) - 1
						g.part = 1
						if C[id].col != PR.col:
							g.jolly = int(g.jolly) - 1
						_log("%s partecipa al Grande progetto (%s)." % [g.nome, PR.nome])
					else:
						g.monete += int(PR.m)
						_log("%s voleva partecipare al Grande progetto, ma le pedine sono finite." % g.nome)
				# Babele: tessere che danno monete
				var era2: int = int(S.era)
				if C[id].col == "blu" and torre(5):
					_banca(i, era2)
				if s.gratis == "catena" and torre(14):
					_banca(i, era2)
				if C[id].col == "viola" and torre(24):
					_banca(i, 5)
				var spesa := ""
				if C[id].col == "bianco":
					spesa = (" pagando %d" % int(s.m)) if int(s.m) > 0 else " gratis"
				elif a[3] + a[4] + s.pag[2] > 0:
					spesa = " pagando %s" % _spesa(i, a[3], a[4], s.pag[2])
				elif a[2] == 3:
					spesa = " gratis grazie a Caligola" if C[id].col == "nero" and int(g.get("cal_era", 0)) == S.era else " gratis grazie alla Statua di Zeus"
				elif s.gratis == "catena" and C[id].m + C[id].r.length() > 0:
					spesa = " gratis grazie alla catena"
				elif s.gratis == "leader":
					spesa = " gratis grazie a Ramses"
				_log("%s %s %s%s." % [g.nome, "recluta" if C[id].col == "bianco" else "costruisce", nome, spesa])
				dopo.append([i, C[id].eff])
				# Vitruvio e Senofonte
				if s.gratis == "catena":
					_banca(i, somma_eff_tranne(g, "su_catena", id))
				for e in effetti(g):
					if e[0] == "su_colore" and e[1] == C[id].col and not C[id].eff.has(e):
						_banca(i, int(e[2]))
			1:
				var P := fasi_possibili(i)
				var fp: Dictionary = P[clampi(int(s.get("fq", 0)), 0, P.size() - 1)]
				var e: Array = fp.eff
				if not g.has("fatte"):
					g.fatte = []
				g.fatte.append({"i": fp.slot, "eff": e, "carta": id})
				g.fasi += 1
				var copia := ""
				if fp.has("copia"):
					copia = ", copiando la fase %d di %s" % [int(fp.copia[1]) + 1, MER[S.g[fp.copia[0]].mer].nome]
				_log("%s costruisce la fase %d della meraviglia%s%s." % [g.nome, int(fp.slot) + 1, copia, (" pagando %s" % _spesa(i, a[3], a[4], s.pag[2])) if a[3] + a[4] + s.pag[2] > 0 else ""])
				dopo.append([i, e])
			4:
				S.scarti.append(id)
				var t: int = g.tessere[clampi(int(s.get("fq", 0)), 0, g.tessere.size() - 1)]
				g.tessere.erase(t)
				g.tess_fatte = int(g.get("tess_fatte", 0)) + 1
				nuove_tessere.append([t, i])
			2:
				if C[id].col != "bianco":
					S.scarti.append(id)
				if int(s.get("nav", -1)) == 9:
					_log("%s scarta una carta e fa avanzare gratis la flotta gialla." % g.nome)
					muovi_nave(i, 1)
				else:
					_banca(i, 3)
				_log("%s vende %s per 3 monete." % [g.nome, "un leader" if C[id].col == "bianco" else "una carta"])
		# Armada: costruzione navale
		var nv: int = int(s.get("nav", -1))
		if nv >= 0 and nv < 4:
			if a[2] == 1 and ha_eff(g, "mer_libera"):
				g.vuole_nave = int(g.get("vuole_nave", 0)) + 1
			else:
				muovi_nave(i, nv)
		g.ultima = {"t": a[2], "id": id}
		g.scelta = null
	# effetti immediati dopo le costruzioni di tutti (le monete contano le carte appena costruite)
	for z in dopo:
		_immediati(z[0], z[1])
	# le tessere di Babele si posano tutte insieme, in ordine di numero
	nuove_tessere.sort_custom(func(a, b): return a[0] < b[0])
	for z in nuove_tessere:
		S.torre.append(z[0])
		_log("%s costruisce la tessera %d della Torre di Babele: %s" % [S.g[z[1]].nome, z[0], TESSERE[z[0]]])
	S.storia.append({"era": S.era, "turno": S.turno, "a": azioni})
func somma_eff_tranne(g: Dictionary, k: String, id: String) -> int:
	var n := 0
	for x in g.carte:
		if x == id:
			continue
		for e in C[x].eff:
			if e[0] == k:
				n += int(e[1])
	return n
func _costruisci(i: int, id: String) -> void:
	S.g[i].carte.append(id)
	_immediati(i, C[id].eff)
func _spesa(i: int, ps: int, pd: int, pb := 0) -> String:
	var t := []
	if ps > 0:
		t.append("%d a %s" % [ps, S.g[sx(i)].nome])
	if pd > 0:
		t.append("%d a %s" % [pd, S.g[dx(i)].nome])
	if pb > 0:
		t.append("%d alla banca" % pb)
	return " e ".join(t)

## Monete prese dalla banca: Berenice ne aggiunge una, una volta per turno
func _banca(i: int, n: int) -> void:
	var g: Dictionary = S.g[i]
	if n <= 0:
		return
	g.monete += n
	var b := somma_eff(g, "bonus_banca")
	var chiave: int = int(S.era) * 100 + int(S.turno)
	if b > 0 and int(g.get("bb", -1)) != chiave:
		g.bb = chiave
		g.monete += b
func _immediati(i: int, E: Array) -> void:
	var g: Dictionary = S.g[i]
	for e in E:
		match e[0]:
			"monete":
				_banca(i, int(e[1]))
			"monete_per":
				var n := conta(i, e[1], e[2]) * int(e[3])
				if n > 0:
					_banca(i, n)
					_log("%s riceve %d monete." % [g.nome, n])
			"scarti":
				g["vuole_scarti"] = true
			"recluta":
				g["vuole_recluta"] = true
			"nave_libera":
				if S.get("esp", []).has("armada"):
					g.vuole_nave = int(g.get("vuole_nave", 0)) + 1
			"navi_diverse":
				if S.get("esp", []).has("armada"):
					g.navi_div = int(e[1])
					g.navi_usate = []
			"nave":
				muovi_nave(i, int(e[1]))
			"pirati":
				S.pirati.append([i, int(e[1])])
			"isola":
				var mz: Array = S.get("isole_mazzo", {}).get(str(int(e[1])), [])
				if mz.size() > 0:
					prendi_isola(i, mz.pop_back())
			"incursione":
				var t: int = dx(dx(i)) if e[1] == "dx" else sx(sx(i))
				S.incursioni.append([i, t])
				_log("%s prepara un'incursione contro %s." % [g.nome, S.g[t].nome])
			"monete_vicini":
				_banca(sx(i), int(e[1]))
				_banca(dx(i), int(e[1]))
				_log("%s e %s ricevono %d monete." % [S.g[sx(i)].nome, S.g[dx(i)].nome, int(e[1])])
			"debito_altri":
				for j in S.n:
					if j != i:
						S.g[j].deve = int(S.g[j].get("deve", 0)) + int(e[1])
				_log("Per %s tutti gli altri devono pagare %d monete." % [g.nome, int(e[1])])
			"debito_per":
				for j in S.n:
					if j != i:
						S.g[j].deve = int(S.g[j].get("deve", 0)) + conta(j, e[1], ["io"]) * int(e[2])
				_log("Per %s gli altri pagano %d moneta per ogni %s." % [g.nome, int(e[2]), _cosa(e[1])])
			"diplomazia":
				g["diplo"] = int(g.get("diplo", 0)) + 1
				_log("%s prende un segnalino di diplomazia: salterà il prossimo conflitto." % g.nome)
			"mummia":
				g["vuole_mummia"] = true
			"monete_pietra":
				var n := pietre(g) * int(e[1])
				if n > 0:
					_banca(i, n)
					_log("%s riceve %d monete per la pietra." % [g.nome, n])
			"pesca_capi":
				var mz: Array = S.get("capi_mazzo", [])
				for k in mini(int(e[1]), mz.size()):
					g.capi.append(mz.pop_back())
				_log("%s pesca nuovi leader." % g.nome)

## Quante carte di un colore (o fasi, sconfitte, vittorie) hanno i giocatori indicati ("sx", "io", "dx")
func conta(i: int, cosa: String, chi: Array) -> int:
	var n := 0
	for w in chi:
		var j := i if w == "io" else vicino(i, w)
		var g: Dictionary = S.g[j]
		match cosa:
			"fasi": n += int(g.fasi)
			"sconfitte": n += g.mil.filter(func(x): return x < 0).size()
			"vittorie": n += g.mil.filter(func(x): return x > 0).size()
			_:
				for id in g.carte:
					if C[id].col == cosa:
						n += 1
	return n

## Dopo ogni risoluzione: settima carta della Babilonia, carte dagli scarti, leader da reclutare,
## poi si passano le mani, si comincia il turno dopo i leader, o finisce l'era.
func _avanza() -> void:
	if S.g.any(func(g): return g.pend != null):
		return
	if S.get("esp", []).has("armada") and _armada_fine_turno():
		return
	var dopo_capi: bool = S.get("momento", "turno") == "capi"
	var fine_era: bool = not dopo_capi and S.g.all(func(g): return g.mano.size() <= 1)
	if fine_era:
		for i in S.n:
			var g: Dictionary = S.g[i]
			if g.mano.size() == 1 and _settima(g) and int(g.get("settima_era", 0)) != S.era:
				g["settima_era"] = S.era
				S.fase = "settima"
				g.pend = _decisione(i, "settima")
				S.ev += 1
				return
		for g in S.g:
			for id in g.mano:
				S.scarti.append(id)
			g.mano = []
	for i in S.n:
		var g: Dictionary = S.g[i]
		if int(g.get("deve", 0)) > 0:
			if not S.get("esp", []).has("cities") or int(g.monete) == 0:
				# senza Cities si paga quello che si può; con Cities, senza monete, si prendono debiti
				var pag: int = mini(int(g.deve), int(g.monete))
				g.monete -= pag
				if S.get("esp", []).has("cities") and int(g.deve) > pag:
					g.debiti = int(g.get("debiti", 0)) + int(g.deve) - pag
					_log("%s prende %d %s." % [g.nome, int(g.deve) - pag, "debito" if int(g.deve) - pag == 1 else "debiti"])
				g.deve = 0
			else:
				S.fase = "debito"
				g.pend = _decisione(i, "debito")
				S.ev += 1
				return
	for i in S.n:
		var g: Dictionary = S.g[i]
		if g.get("vuole_scarti", false):
			g.erase("vuole_scarti")
			if S.scarti.any(func(id): return not ha_costruito(g, id)):
				S.fase = "scarti"
				g.pend = _decisione(i, "scarti")
				S.ev += 1
				return
			_log("%s potrebbe prendere una carta dagli scarti, ma non ce n'è nessuna utile." % g.nome)
		if g.get("vuole_mummia", false):
			g.erase("vuole_mummia")
			if g.carte.any(func(x): return C[x].col == "bianco"):
				S.fase = "mummia"
				g.pend = _decisione(i, "mummia")
				S.ev += 1
				return
			_log("%s non ha leader da mummificare." % g.nome)
		if g.get("vuole_recluta", false):
			g.erase("vuole_recluta")
			if g.capi.any(func(id): return costo_capo(i, id) <= g.monete):
				S.fase = "recluta"
				g.pend = _decisione(i, "recluta")
				S.ev += 1
				return
	if dopo_capi:
		_chiedi_tutti()
	elif fine_era:
		_chiudi_era()
	else:
		_passa_mani()

## Armada, a fine turno: esplorazioni, flotte da far avanzare, tasse e pirati. true se aspetta una scelta.
func _armada_fine_turno() -> bool:
	# esplorazioni: chi esplora da solo un livello pesca 4 isole; in più si dividono le isole di quel livello
	var E: Array = S.get("esplora", [])
	if not E.is_empty():
		S.esplora = []
		for liv in [1, 2, 3]:
			var chi := E.filter(func(x): return int(x[1]) == liv).map(func(x): return int(x[0]))
			if chi.is_empty():
				continue
			var mz: Array = S.isole_mazzo[str(liv)]
			mz.shuffle()
			var quante: int = 4 if chi.size() == 1 else mz.size() / chi.size()
			for j in chi:
				var cand := []
				for q in mini(quante, mz.size()):
					cand.append(mz.pop_back())
				if cand.is_empty():
					continue
				S.g[j].isola_scelta = cand
				S.g[j].pend = _decisione(j, "isola")
		if S.g.any(func(g): return g.pend != null):
			S.fase = "isola"
			S.ev += 1
			return true
	for i in S.n:
		var g: Dictionary = S.g[i]
		if int(g.get("vuole_nave", 0)) > 0 or int(g.get("navi_div", 0)) > 0:
			if range(4).any(func(c): return int(g.navi[c]) < 6 and not g.get("navi_usate", []).has(c)):
				S.fase = "nave"
				g.pend = _decisione(i, "nave")
				S.ev += 1
				return true
			g.vuole_nave = 0
			g.navi_div = 0
	# tasse (vale la più alta del turno) e pirati: le perdite diventano monete da pagare
	var T: Array = S.get("tasse", [])
	if not T.is_empty():
		T.sort_custom(func(a, b): return a[1] > b[1])
		var chi: int = T[0][0]
		var tassa: int = T[0][1]
		for j in S.n:
			if j != chi and not ha_eff(S.g[j], "immune"):
				var dov: int = maxi(0, tassa - livello(j))
				if dov > 0:
					S.g[j].deve = int(S.g[j].get("deve", 0)) + dov
		_log("Tassa di %s: chi ha un livello commerciale più basso di %d paga la differenza." % [S.g[chi].nome, tassa])
		S.tasse = []
	for z in S.get("pirati", []):
		for j in S.n:
			if j != z[0] and not ha_eff(S.g[j], "immune"):
				var dov2: int = livello(j) * int(z[1])
				if dov2 > 0:
					S.g[j].deve = int(S.g[j].get("deve", 0)) + dov2
		_log("I pirati di %s: gli altri perdono una moneta per ogni livello commerciale." % S.g[z[0]].nome)
	S.pirati = []
	return false

func _passa_mani() -> void:
	var n: int = S.n
	var mani: Array = S.g.map(func(g): return g.mano)
	for i in n:
		# Era I e III verso sinistra, Era II verso destra
		var da := dx(i) if S.era != 2 else sx(i)
		S.g[i].mano = mani[da]
	S.turno += 1
	_chiedi_tutti()

func _settima(g: Dictionary) -> bool:
	for e in eff_fasi(g):
		if e[0] == "settima":
			return true
	return false

func _chiudi_era() -> void:
	for g in S.g:
		for id in g.mano:
			S.scarti.append(id)
		g.mano = []
	# conflitti militari con i due vicini
	var esiti := []
	# chi ha la diplomazia salta i conflitti: i suoi vicini si affrontano fra loro
	var attivi := range(S.n).filter(func(x): return int(S.g[x].get("diplo", 0)) <= 0)
	for x in S.n:
		if int(S.g[x].get("diplo", 0)) > 0:
			S.g[x].diplo = int(S.g[x].diplo) - 1
	var na := attivi.size()
	for q in (na if na > 2 else (1 if na == 2 else 0)):
		var i: int = attivi[q]
		var j: int = attivi[(q + 1) % na]
		var a := scudi(i)
		var b := scudi(j)
		if a > b:
			_vince(i, j)
			esiti.append([i, j, a, b])
		elif b > a:
			_vince(j, i)
			esiti.append([j, i, b, a])
		else:
			esiti.append([i, j, a, b, true])
	var t := []
	for e in esiti:
		if e.size() > 4:
			t.append("%s e %s pari (%d)" % [S.g[e[0]].nome, S.g[e[1]].nome, e[2]])
		else:
			t.append("%s batte %s (%d a %d)" % [S.g[e[0]].nome, S.g[e[1]].nome, e[2], e[3]])
	_log("Conflitti dell'Era %s: %s." % [["", "I", "II", "III"][S.era], "; ".join(t)])
	# Armada: incursioni (conflitto terrestre con il vicino del vicino), poi i conflitti navali
	if S.get("esp", []).has("armada"):
		var fatte := esiti.map(func(e): return [mini(e[0], e[1]), maxi(e[0], e[1])])
		for z in S.get("incursioni", []):
			var i: int = z[0]
			var j: int = z[1]
			var cop := [mini(i, j), maxi(i, j)]
			if i == j or fatte.has(cop):
				continue
			fatte.append(cop)
			var a := scudi(i)
			var b := scudi(j)
			if a > b:
				_vince(i, j)
				esiti.append([i, j, a, b])
			elif b > a:
				_vince(j, i)
				esiti.append([j, i, b, a])
			else:
				esiti.append([i, j, a, b, true])
			_log("Incursione di %s contro %s: %d a %d." % [S.g[i].nome, S.g[j].nome, a, b])
		S.incursioni = []
		_conflitti_navali()
	S.storia.append({"era": S.era, "guerra": esiti})
	_chiudi_progetto()
	if S.era == 3:
		for g in S.g:
			g.capi = []
		_finisci()
		return
	S.era += 1
	_inizia_era()

## Armada: il più debole in mare perde, i primi due (tre nell'Era III) vincono; con gli spareggi delle regole
func _conflitti_navali() -> void:
	var era: int = int(S.era)
	var forza := {}
	for i in S.n:
		forza[i] = forza_navale(i)
	var tutti := range(S.n)
	var valori := tutti.map(func(i): return forza[i])
	if valori.min() == valori.max():
		_log("Conflitti navali dell'Era %s: tutti pari, nessun segnalino." % ["", "I", "II", "III"][era])
		return
	var minimo: int = valori.min()
	var sconfitti := tutti.filter(func(i): return forza[i] == minimo)
	var t := []
	for i in sconfitti:
		if ha_eff(S.g[i], "fuga_navale"):
			t.append("%s si sottrae al conflitto (Porto dimenticato)" % S.g[i].nome)
			continue
		S.g[i].navale.append(-era)
		t.append("%s sconfitto (-%d)" % [S.g[i].nome, era])
	# classifica dei vincitori fra chi non è stato sconfitto
	var restanti := tutti.filter(func(i): return not sconfitti.has(i))
	var gradi: Array = NAVALE_VITTORIA[era]
	var posto := 0
	var forze := restanti.map(func(i): return forza[i])
	var distinti := []
	for f in forze:
		if not distinti.has(f):
			distinti.append(f)
	distinti.sort()
	distinti.reverse()
	for f in distinti:
		if posto >= 3:
			break
		var chi := restanti.filter(func(i): return forza[i] == f)
		# in caso di pari si prende il premio del posto successivo, e quello dopo scala
		var premio_posto: int = posto + (1 if chi.size() > 1 else 0)
		var premio: int = gradi[premio_posto] if premio_posto < 3 else 0
		if premio > 0:
			for i in chi:
				S.g[i].navale.append(premio)
				t.append("%s +%d" % [S.g[i].nome, premio])
		posto += chi.size()
	_log("Conflitti navali dell'Era %s: %s." % [["", "I", "II", "III"][era], "; ".join(t)])

## Babele: a fine era il Grande progetto riesce (tutte le pedine prese) o fallisce
func _chiudi_progetto() -> void:
	var pr: String = S.get("progetto", "")
	if pr == "":
		return
	var PR: Dictionary = PROGETTI[pr]
	if int(S.pedine) <= 0:
		_log("Il Grande progetto %s è riuscito: i partecipanti ricevono il premio." % PR.nome)
		for i in S.n:
			var g: Dictionary = S.g[i]
			for q in int(g.part):
				_premio(i, PR.prem)
	else:
		_log("Il Grande progetto %s è fallito: chi non ha partecipato subisce la penalità." % PR.nome)
		for i in S.n:
			if int(S.g[i].part) == 0:
				_penalita(i, PR.pen)
	for g in S.g:
		g.part = 0
	S.progetto = ""
func _premio(i: int, pr: Array) -> void:
	var g: Dictionary = S.g[i]
	match pr[0]:
		"monete": _banca(i, int(pr[1]))
		"jolly": g.jolly = int(g.jolly) + 1
		"edificio": g.gratis_ed = int(g.gratis_ed) + 1
		"fase": g.gratis_fase = int(g.gratis_fase) + 1
		"scudi": g.scudi_extra = int(g.scudi_extra) + int(pr[1])
		"vittoria": g.mil.append(int(pr[1]))
		_: g.premi.append(pr)
func _penalita(i: int, pen: Array) -> void:
	var g: Dictionary = S.g[i]
	var ok := false
	match pen[0]:
		"monete":
			if int(g.monete) > 0:
				_log("%s perde tutte le sue %d monete." % [g.nome, int(g.monete)])
				g.monete = 0
				ok = true
		"scarta":
			# si scarta la carta di quel colore che fa perdere meno punti
			var L: Array = g.carte.filter(func(x): return C[x].col == pen[1])
			if not L.is_empty():
				var best := ""
				var bv := 1 << 30
				var prima: int = punti(i).tot
				for x in L:
					g.carte.erase(x)
					var dv: int = prima - int(punti(i).tot)
					g.carte.append(x)
					if dv < bv:
						bv = dv
						best = x
				g.carte.erase(best)
				S.scarti.append(best)
				_log("%s scarta %s." % [g.nome, C[best].nome])
				ok = true
		"vittorie":
			var V: Array = g.mil.filter(func(x): return x > 0)
			if V.size() >= 2:
				V.sort()
				g.mil.erase(V[0])
				g.mil.erase(V[1])
				_log("%s perde due segnalini di vittoria." % g.nome)
				ok = true
		"base":
			if MER[g.mer].get("extra", 0) == 0 and not g.get("senza_base", false):
				g.senza_base = true
				_log("%s perde per sempre la risorsa e l'effetto di base della sua meraviglia." % g.nome)
				ok = true
			elif MER[g.mer].get("extra", 0) > 0:
				g.penalita = int(g.penalita) + 1
				_log("%s prende un segnalino di penalità da 1 punto." % g.nome)
				return
	if not ok:
		g.penalita = int(g.penalita) + int(S.era)
		_log("%s non può pagare la penalità e prende un segnalino da %d %s." % [g.nome, int(S.era), "punto" if int(S.era) == 1 else "punti"])

## Chi vince prende il segnalino di vittoria; chi perde quello di sconfitta (Tomiri lo gira a chi l'ha battuta)
func _vince(v: int, p: int) -> void:
	# Babele 19: segnalini di vittoria più bassi
	var val: int = VITTORIA[S.era]
	if torre(19):
		val = [0, 0, 1, 3][S.era]
	if val > 0:
		S.g[v].mil.append(val)
	var n := somma_eff(S.g[v], "su_vittoria")
	if n > 0:
		_banca(v, n)
	var nsc := 2 if torre(22) else 1
	for q in nsc:
		_sconfitta(v, p)
func _sconfitta(v: int, p: int) -> void:
	if ha_eff(S.g[p], "tomiri"):
		S.g[v].mil.append(-1)
	else:
		S.g[p].mil.append(-1)
		if ha_eff(S.g[p], "semiramide"):
			S.g[p].semi = int(S.g[p].get("semi", 0)) + 1

func scudi(i: int) -> int:
	var n: int = int(S.g[i].get("semi", 0)) + int(S.g[i].get("scudi_extra", 0))
	for e in effetti(S.g[i]):
		if e[0] == "scudi":
			n += int(e[1])
	return n

# ---------------------------------------------------------------- punteggio
func simboli(i: int) -> Dictionary:
	var s := {"co": 0, "in": 0, "ta": 0, "jolly": 0}
	for e in effetti(S.g[i]):
		if e[0] == "sci":
			s[e[1]] += 1
	return s
static func punti_scienza(s: Dictionary, bonus := 0) -> int:
	var best := 0
	var j: int = s.get("jolly", 0)
	for a in j + 1:
		for b in j - a + 1:
			var c: int = j - a - b
			var x: int = s.co + a
			var y: int = s.in + b
			var z: int = s.ta + c
			best = maxi(best, x * x + y * y + z * z + (7 + bonus) * mini(x, mini(y, z)))
	return best

## Il miglior punteggio scientifico con n maschere, ognuna su uno dei simboli disponibili
static func scienza_maschere(s: Dictionary, bonus: int, disp: Array, n: int) -> int:
	if n <= 0 or disp.is_empty():
		return punti_scienza(s, bonus)
	# ogni maschera copia una carta diversa
	var best := punti_scienza(s, bonus)
	var provati := {}
	for q in disp.size():
		var k: String = disp[q]
		if provati.has(k):
			continue
		provati[k] = true
		var t := s.duplicate()
		t[k] = int(t.get(k, 0)) + 1
		var resto := disp.duplicate()
		resto.remove_at(q)
		best = maxi(best, scienza_maschere(t, bonus, resto, n - 1))
	return best
## Punti per categoria: militare, tesoro, meraviglia, civili, commercio, gilde, scienza, leader, totale
func punti(i: int) -> Dictionary:
	var g: Dictionary = S.g[i]
	var p := {"mil": 0, "oro": 0, "mer": 0, "blu": 0, "giallo": 0, "viola": 0, "verde": 0, "bianco": 0, "nero": 0, "babel": 0, "armada": 0}
	for x in g.mil:
		p.mil += x
	for x in g.get("navale", []):
		p.mil += int(x)
	p.oro = int(g.monete) / 3 - int(g.get("debiti", 0))
	if g.has("fatte"):
		for f in g.fatte:
			for e in f.eff:
				if e[0] == "pv_colore_carta":
					p.mer += conta(i, C[f.carta].col, ["sx", "dx"])
				else:
					p.mer += _punti_eff(i, e)
	else:
		for e in eff_fasi(g):
			p.mer += _punti_eff(i, e)
	for id in g.get("mummie", []):
		p.mer += 2 * int(C[id].m)
	var bonus_set := 0
	var tetto: bool = S.get("esp", []).has("armada")
	for id in g.carte:
		var c: Dictionary = C[id]
		var dove: String = c.col if c.col in ["blu", "giallo", "viola", "bianco", "nero"] else "blu"
		var vc := 0
		for e in c.eff:
			vc += _punti_eff(i, e)
			if e[0] == "pv_set" and e[1] == "sci":
				bonus_set += int(e[2])
		# Armada: ogni gilda vale al massimo 10 punti
		if tetto and c.col == "viola":
			vc = mini(vc, 10)
		p[dove] += vc
	# copie: Olimpia lato B copia la gilda migliore di un vicino, la Gilda delle cortigiane un leader
	var copia := ""
	var s := simboli(i)
	for e in effetti(g):
		if e[0] == "copia_gilda" or e[0] == "copia_capo":
			var col: String = "viola" if e[0] == "copia_gilda" else "bianco"
			var best := -1
			var scelta := ""
			for j in [sx(i), dx(i)]:
				for id in S.g[j].carte:
					if C[id].col == col and not ha_costruito(g, id):
						var v := _valore_gilda(i, id)
						if v > best:
							best = v
							scelta = id
			if scelta != "":
				copia = scelta if copia == "" else copia + "," + scelta
				if C[scelta].eff[0][0] == "sci":
					s.jolly += 1
				elif C[scelta].eff[0][0] == "pv_set" and C[scelta].eff[0][1] == "sci":
					bonus_set += int(C[scelta].eff[0][2])
				else:
					p.viola += best
	# Armada: simboli uguali a quello che si ha di più
	for e in effetti(g):
		if e[0] == "sci_frequente":
			var best_k := "co"
			var best_v := -1
			for k in ["co", "in", "ta"]:
				var t2 := s.duplicate()
				t2[k] = int(t2[k]) + 1
				var v2 := punti_scienza(t2, bonus_set)
				if int(s[k]) >= maxi(int(s.co), maxi(int(s.in), int(s.ta))) and v2 > best_v:
					best_v = v2
					best_k = k
			s[best_k] = int(s[best_k]) + 1
	var masc := 0
	for e in effetti(g):
		if e[0] == "maschera":
			masc += 1
	if masc > 0:
		# la maschera copia un simbolo di una carta verde dei vicini
		var disp := []
		for j in [sx(i), dx(i)]:
			for id in S.g[j].carte:
				if C[id].col == "verde":
					for e in C[id].eff:
						if e[0] == "sci":
							disp.append(e[1])
		p.verde = scienza_maschere(s, bonus_set, disp, masc)
	else:
		p.verde = punti_scienza(s, bonus_set)
	# Babele: tessere costruite, premi dei Grandi progetti, penalità
	var esp: Array = S.get("esp", [])
	if esp.has("torre") or esp.has("progetti"):
		p.babel = PUNTI_TESSERE[mini(int(g.get("tess_fatte", 0)), 3)] - int(g.get("penalita", 0))
		for pr in g.get("premi", []):
			match pr[0]:
				"pv_fasi": p.babel += int(g.fasi)
				"pv_gilde": p.babel += conta(i, "viola", ["io", "sx", "dx"])
				"pv_sci":
					var ss := simboli(i)
					p.babel += mini(ss.co, mini(ss.in, ss.ta)) * int(pr[1])
	# Armada: flotta blu, isole
	if S.get("esp", []).has("armada"):
		p.armada = PUNTI_BLU[int(g.navi[2])]
		for id in g.isole:
			for e in ISOLE[id].eff:
				match e[0]:
					"pv": p.armada += int(e[1])
					"pv_livello": p.armada += livello(i) * int(e[1])
					"pv_isole": p.armada += g.isole.size() * int(e[1])
					"pv_arcobaleno":
						var mx := 0
						for col in COLORI + ["nero"]:
							mx = maxi(mx, conta(i, col, ["io"]))
						p.armada += mx
	p.tot = p.mil + p.oro + p.mer + p.blu + p.giallo + p.viola + p.verde + p.bianco + p.nero + p.babel + p.armada
	p.copia = copia
	return p
## Punti di fine partita di un effetto
func _punti_eff(i: int, e: Array) -> int:
	var g: Dictionary = S.g[i]
	match e[0]:
		"pv": return int(e[1])
		"pv_per": return conta(i, e[1], e[2]) * int(e[3])
		"pv_monete": return int(g.monete) / int(e[1])
		"pv_pietra": return pietre(g) * int(e[1])
		"pv_livello": return livello(i) * int(e[1])
		"pv_set":
			match e[1]:
				"rbv": return mini(conta(i, "rosso", ["io"]), mini(conta(i, "blu", ["io"]), conta(i, "verde", ["io"]))) * int(e[2])
				"sette":
					var n := 99
					for c in COLORI:
						n = mini(n, conta(i, c, ["io"]))
					return n * int(e[2])
	return 0
func _valore_gilda(i: int, id: String) -> int:
	var v := 0
	for e in C[id].eff:
		if e[0] in ["pv", "pv_per", "pv_monete", "pv_set"]:
			v += _punti_eff(i, e)
		elif e[0] == "sci":
			var s := simboli(i)
			var a := punti_scienza(s)
			s.jolly += 1
			v += punti_scienza(s) - a
	return v

func _finisci() -> void:
	S.fine = true
	S.fase = "fine"
	S.punti = []
	for i in S.n:
		S.punti.append(punti(i))
	var ord := range(S.n)
	ord.sort_custom(func(a, b): return S.punti[a].tot > S.punti[b].tot or (S.punti[a].tot == S.punti[b].tot and S.g[a].monete > S.g[b].monete))
	S.classifica = ord
	_log("Fine della partita: vince %s con %d punti." % [S.g[ord[0]].nome, S.punti[ord[0]].tot])
	S.ev += 1

# ---------------------------------------------------------------- testi
func _log(t: String) -> void:
	S.log.append([S.era, t])

static func nome_ris(r: String) -> String:
	return NOMI_R.get(r, r)
## Costo scritto per esteso: "2 legno, 1 minerale"
static func testo_costo(r: String, m := 0) -> String:
	var t := []
	if m > 0:
		t.append("%d %s" % [m, "moneta" if m == 1 else "monete"])
	var conti := {}
	for ch in r:
		conti[ch] = conti.get(ch, 0) + 1
	for k in RISORSE:
		if conti.has(k):
			t.append("%d %s" % [conti[k], NOMI_R[k]])
	return "gratis" if t.is_empty() else ", ".join(t)
static func testo_chi(chi: Array) -> String:
	var s := ""
	if chi.has("io") and chi.has("sx"):
		s = "tua e dei due vicini"
	elif chi.has("io"):
		s = "che hai"
	else:
		s = "dei due vicini"
	return s
static func testo_effetto(e: Array) -> String:
	match e[0]:
		"prod":
			var o: PackedStringArray = e[1].split("/")
			if o.size() == 1:
				return "Produce 1 %s." % NOMI_R[o[0]]
			var nomi := Array(o).map(func(x): return NOMI_R[x])
			return "Produce ogni turno 1 a scelta fra %s%s." % [", ".join(nomi.slice(0, -1)) + " e " + nomi[-1], " (non si vende ai vicini)" if e.size() > 2 and e[2] == "no" else ""]
		"pv": return "%d punti vittoria." % e[1]
		"scudi": return "%d %s." % [e[1], "scudo" if int(e[1]) == 1 else "scudi"]
		"sci": return "Simbolo scientifico: %s." % NOMI_SCI[e[1]]
		"comm":
			var q: String = "le materie prime (legno, pietra, argilla, minerale)" if e[1] == "grezze" else "i manufatti (vetro, tessuto, papiro)"
			var v: String = {"sx": "dal vicino a sinistra", "dx": "dal vicino a destra", "sd": "da entrambi i vicini"}[e[2]]
			return "Compri %s %s a 1 moneta invece di 2." % [q, v]
		"monete": return "Ricevi subito %d monete." % e[1]
		"monete_per": return "Ricevi subito %d %s per ogni %s %s." % [e[3], "moneta" if int(e[3]) == 1 else "monete", _cosa(e[1]), testo_chi(e[2])]
		"pv_per": return "A fine partita %d %s per ogni %s %s." % [e[3], "punto" if int(e[3]) == 1 else "punti", _cosa(e[1]), testo_chi(e[2])]
		"gratis_era": return "Una volta per era costruisci gratis una carta."
		"scarti": return "Subito: costruisci gratis una carta presa dagli scarti."
		"settima": return "Alla fine di ogni era puoi giocare anche la settima carta invece di scartarla."
		"copia_gilda": return "A fine partita copi una gilda di un vicino (la migliore per te)."
		"copia_capo": return "A fine partita copi un leader di un vicino (il migliore per te)."
		"sconto": return "Costruisci %s con una risorsa in meno." % ("le fasi della meraviglia" if e[1] == "fasi" else _plurale_col(e[1]))
		"gratis_col": return "Costruisci gratis %s." % _plurale_col(e[1])
		"capi_gratis": return "Recluti i leader senza pagarli."
		"sconto_capi": return "I leader ti costano %d monete in meno." % e[1]
		"sconto_capi_vicini": return "Ai tuoi vicini i leader costano %d moneta in meno." % e[1]
		"banca": return "Una volta per turno puoi comprare una risorsa qualsiasi dalla banca per 1 moneta."
		"su_catena": return "Ricevi %d monete ogni volta che costruisci gratis con una catena." % e[1]
		"su_colore": return "Ricevi %d monete per ogni %s che costruisci da adesso." % [e[2], _cosa(e[1])]
		"su_commercio": return "Ricevi %d moneta per ogni vicino da cui compri risorse in un turno." % e[1]
		"su_vittoria": return "Ricevi %d monete per ogni segnalino di vittoria che conquisti." % e[1]
		"tomiri": return "Quando perdi un conflitto, il segnalino di sconfitta va a chi ti ha battuto."
		"pv_set":
			match e[1]:
				"sci": return "Ogni tris di simboli scientifici ti dà %d punti in più." % e[2]
				"rbv": return "A fine partita %d punti per ogni serie di carta rossa, blu e verde." % e[2]
				"sette": return "A fine partita %d punti per ogni serie di carte dei 7 colori." % e[2]
		"pv_monete": return "A fine partita 1 punto ogni %d monete (oltre al tesoro)." % e[1]
		"pesca_capi": return "Peschi %d nuovi leader." % e[1]
		"debito_per": return "Tutti gli altri pagano %d moneta per ogni loro %s (o prendono debiti)." % [e[2], _cosa(e[1])]
		"prod_doppia": return "Produce ogni turno 1 risorsa a scelta fra quelle che già producono le tue carte marroni e grigie e la plancia (non si vende ai vicini)."
		"molo": return "Ogni turno la prima risorsa che compri dal vicino a %s costa 1 moneta in meno." % ("sinistra" if e[1] == "sx" else "destra")
		"fasi_senza_risorse": return "Costruisci le fasi della meraviglia senza pagare le risorse (le monete sì)."
		"bonus_banca": return "Quando prendi monete dalla banca ne ricevi %d in più (una volta per turno)." % e[1]
		"nera_gratis": return "Una volta per era costruisci gratis una carta nera."
		"semiramide": return "Da adesso ogni segnalino di sconfitta che prendi conta anche come uno scudo."
		"nave_libera": return "Una tua flotta a scelta avanza di uno spazio, gratis."
		"navi_diverse": return "%d tue flotte diverse avanzano di uno spazio, gratis." % e[1]
		"nave": return "La flotta %s avanza di uno spazio, gratis." % NOMI_FLOTTE[int(e[1])]
		"incursione": return "Incursione: a fine era combatti anche con il vicino del vicino a %s." % ("destra" if e[1] == "dx" else "sinistra")
		"navale": return "%d %s." % [e[1], "scudo navale" if int(e[1]) == 1 else "scudi navali"]
		"pirati": return "Pirati: tutti gli altri perdono una moneta per ogni loro livello commerciale."
		"emporio_lontano": return "%s per turno compri una materia prima o un manufatto dal vicino del vicino a %s per 1 moneta." % ["Una volta" if int(e[2]) == 1 else "Due volte", "destra" if e[1] == "dx" else "sinistra"]
		"pv_livello": return "A fine partita %d punti per ogni tuo livello commerciale." % e[1]
		"isola": return "Prendi subito la prima isola di livello %d." % e[1]
		"sci_frequente": return "Un simbolo scientifico in più, uguale a quello che hai di più."
		"immune": return "Non perdi monete per le tasse e per i pirati."
		"mer_libera": return "Le costruzioni navali con le fasi della meraviglia sono gratis e scegli tu la flotta."
		"sconto_navale": return "Le costruzioni navali costano una risorsa in meno."
		"fuga_navale": return "A fine era puoi non partecipare ai conflitti navali."
		"moneta_navale": return "Ricevi %d moneta per ogni costruzione navale." % e[1]
		"pv_arcobaleno": return "A fine partita 1 punto per ogni carta del colore che hai di più."
		"pv_isole": return "A fine partita %d punti per ogni tua isola." % e[1]
		"monete_vicini": return "Anche ognuno dei due vicini riceve %d monete." % e[1]
		"debito_altri": return "Tutti gli altri giocatori pagano %d monete alla banca (o prendono debiti)." % e[1]
		"diplomazia": return "Prendi un segnalino di diplomazia: al prossimo conflitto non partecipi e i tuoi vicini si affrontano fra loro."
		"maschera": return "A fine partita copi il simbolo scientifico di una carta verde di un vicino."
		"prod_manca": return "Produce ogni turno 1 risorsa a scelta fra quelle che le tue carte marroni e grigie e la plancia non producono (non si vende ai vicini)."
		"mummia": return "Mummifichi uno dei tuoi leader: perde il suo effetto e a fine partita vale il doppio del suo costo in punti."
		"pv_pietra": return "A fine partita %d %s per ogni pietra prodotta dalle tue carte marroni." % [e[1], "punto" if int(e[1]) == 1 else "punti"]
		"monete_pietra": return "Ricevi subito %d moneta per ogni pietra prodotta dalle tue carte marroni." % e[1]
		"pv_colore_carta": return "A fine partita 1 punto per ogni carta dei due vicini del colore della carta usata per questa fase."
		"copia_fase": return "Copia costo ed effetto della %s fase della meraviglia del vicino a %s." % [["prima", "seconda"][int(e[2])] if int(e[2]) >= 0 else "ultima", "sinistra" if e[1] == "sx" else "destra"]
		"recluta": return "Recluti subito un leader della tua mano, pagandolo."
	return ""
static func testo_premio(pr: Array) -> String:
	match pr[0]:
		"monete": return "%d monete per ogni pedina." % pr[1]
		"jolly": return "un gettone per partecipare a un altro Grande progetto di qualsiasi colore."
		"edificio": return "un gettone per costruire gratis un edificio."
		"fase": return "un gettone per costruire una fase della meraviglia senza pagare le risorse."
		"scudi": return "%d %s in più in ogni conflitto." % [pr[1], "scudo" if int(pr[1]) == 1 else "scudi"]
		"vittoria": return "un segnalino di vittoria da %d." % pr[1]
		"pv_fasi": return "a fine partita 1 punto per ogni fase della tua meraviglia."
		"pv_gilde": return "a fine partita 1 punto per ogni gilda tua e dei vicini."
		"pv_sci": return "a fine partita 3 punti per ogni tris di simboli scientifici."
	return ""
static func testo_penalita(pen: Array) -> String:
	var t := ""
	match pen[0]:
		"monete": t = "perde tutte le sue monete."
		"scarta": t = "scarta una sua %s." % _cosa(pen[1])
		"vittorie": t = "perde due segnalini di vittoria."
		"base": t = "perde per sempre la risorsa e l'effetto di base della sua meraviglia."
	return t + " Chi non può pagare prende un segnalino di penalità da tanti punti quanti l'era."
static func _plurale_col(c: String) -> String:
	match c:
		"rosso": return "le carte rosse"
		"blu": return "le carte blu"
		"verde": return "le carte verdi"
		"giallo": return "le carte gialle"
		"viola": return "le gilde"
		"nero": return "le carte nere"
		"marrone": return "le carte marroni"
		"grigio": return "le carte grigie"
	return c
static func _cosa(c: String) -> String:
	match c:
		"fasi": return "fase di meraviglia costruita"
		"sconfitte": return "segnalino di sconfitta"
		"marrone": return "carta marrone"
		"grigio": return "carta grigia"
		"blu": return "carta blu"
		"giallo": return "carta gialla"
		"rosso": return "carta rossa"
		"verde": return "carta verde"
		"viola": return "gilda"
		"bianco": return "leader"
		"nero": return "carta nera"
		"vittorie": return "segnalino di vittoria"
	return c
static func testo_carta(id: String) -> String:
	var c: Dictionary = C[id]
	var t := []
	for e in c.eff:
		t.append(testo_effetto(e))
	return " ".join(t)
