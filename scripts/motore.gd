class_name Motore
extends RefCounted
## Tutte le regole di 7 Wonders: preparazione, scelta simultanea delle carte, commercio, conflitti, punteggio.
## Lo stato S è un Dictionary di soli dati (si salva in JSON e passa in rete così com'è).

const RISORSE := ["W", "S", "C", "O", "G", "L", "P"]
const GREZZE := "WSCO"
const NOMI_R := {"W": "legno", "S": "pietra", "C": "argilla", "O": "minerale", "G": "vetro", "L": "tessuto", "P": "papiro"}
const COLORI := ["marrone", "grigio", "blu", "giallo", "rosso", "verde", "viola"]
const NOMI_COL := {"marrone": "materie prime", "grigio": "manufatti", "blu": "edifici civili", "giallo": "edifici commerciali",
	"rosso": "edifici militari", "verde": "edifici scientifici", "viola": "gilde", "bianco": "leader"}
const VITTORIA := [0, 1, 3, 5]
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
		var tutte := MER.keys().filter(func(k): return MER[k].esp == "base" or esp.has(MER[k].esp))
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
			"mil": [], "mano": [], "scelta": null, "pend": null, "gratis_era": -1, "ultima": null, "pagato": [0, 0], "capi": [], "capi_mano": []}
		if esp.has("leaders"):
			g.monete = 6
		S.g.append(g)
	S.mazzi = opz.get("mazzi", {})
	_log("Comincia la partita: %s." % ", ".join(S.g.map(func(g): return "%s con %s (%s)" % [g.nome, MER[g.mer].nome, "lato A" if g.lato == 0 else "lato B"])))
	if esp.has("leaders"):
		# ognuno riceve 4 leader, ne tiene uno e passa gli altri a destra, finché ne ha 4
		var L := C.keys().filter(func(k): return C[k].col == "bianco" and C[k].esp == "leaders")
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
	for id in C:
		var c: Dictionary = C[id]
		if c.era != era or not (c.esp == "base" or S_esp.has(c.esp)):
			continue
		if c.col == "viola":
			gilde.append(id)
			continue
		for m in c.gioc:
			if int(m) <= n:
				L.append(id)
	if era == 3:
		gilde.shuffle()
		L += gilde.slice(0, n + 2)
	return L

func _inizia_era() -> void:
	var n: int = S.n
	var M: Array = S.mazzi.get(str(S.era), []).duplicate()
	if M.is_empty():
		M = mazzo_era(S.era, n, S.get("esp", []))
		M.shuffle()
	for i in n:
		S.g[i].mano = M.slice(i * 7, i * 7 + 7)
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
	var F := fasi_di(g)
	for f in g.fasi:
		E += F[f].eff
	return E
## Tutti gli effetti attivi di un giocatore: carte e fasi della meraviglia
func effetti(g: Dictionary) -> Array:
	var E := []
	for id in g.carte:
		E += C[id].eff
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
	var F := [[MER[g.mer].ris, true]] if MER[g.mer].ris != "" else []
	for id in g.carte:
		var c: Dictionary = C[id]
		for e in c.eff:
			if e[0] == "prod":
				var vend: bool = c.col in ["marrone", "grigio"] and (e.size() < 3 or e[2] != "no")
				F.append([e[1].replace("/", ""), vend])
	for e in eff_fasi(g):
		if e[0] == "prod":
			F.append([e[1].replace("/", ""), false])
	return F

## Prezzo di una risorsa comprata dal vicino a sinistra o a destra
func prezzo(i: int, lato: String, r: String) -> int:
	var cat := "grezze" if GREZZE.contains(r) else "lavorate"
	for e in effetti(S.g[i]):
		if e[0] == "comm" and e[1] == cat and (e[2] == "sd" or e[2] == lato):
			return 1
	return 2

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
	var pr := {}
	for r in RISORSE:
		pr[r] = [0, prezzo(i, "sx", r), prezzo(i, "dx", r), 1]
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
		var stato := {"min": 1 << 30, "passi": 0}
		_cerca(unita, 0, src, usate, pr, [0, 0, 0], ris, stato)
	var L := []
	for k in ris:
		L.append(ris[k])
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
		usate[j] = true
		var chi: int = src[j][1]
		var c: int = pr[r][chi]
		if chi > 0:
			p[chi - 1] += c
		_cerca(u, k + 1, src, usate, pr, p, ris, st)
		if chi > 0:
			p[chi - 1] -= c
		usate[j] = false

static func stesso_nome(a: String, b: String) -> bool:
	return C[a].en == C[b].en
func ha_costruito(g: Dictionary, id: String) -> bool:
	for x in g.carte:
		if stesso_nome(x, id):
			return true
	return false
## Si costruisce gratis grazie alla catena?
func catena(g: Dictionary, id: String) -> bool:
	for x in C[id].da:
		for y in g.carte:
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
		if catena(g, id):
			o.gratis = "catena"
			o.c = [[0, 0, 0]]
			o.m = 0
		elif ha_eff(g, "gratis_col", c.col):
			o.gratis = "leader"
			o.c = [[0, 0, 0]]
			o.m = 0
		elif c.m <= g.monete:
			var P := pagamenti(i, c.r, ha_eff(g, "sconto", c.col))
			o.c = P.filter(func(p): return p[0] + p[1] + p[2] + c.m <= g.monete)
		o.o = _olimpia(g) and o.gratis == ""
	var F := fasi_di(g)
	if g.fasi < F.size():
		o.f = pagamenti(i, F[g.fasi].r, ha_eff(g, "sconto", "fasi")).filter(func(p): return p[0] + p[1] + p[2] <= g.monete)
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
		var pag := [int(sc[2]) if sc.size() > 2 else 0, int(sc[3]) if sc.size() > 3 else 0, int(sc[4]) if sc.size() > 4 else 0]
		match tipo:
			0:
				if not o.c.has(pag):
					if o.c.is_empty():
						return false
					pag = o.c[0]
			1:
				if not o.f.has(pag):
					if o.f.is_empty():
						return false
					pag = o.f[0]
			2:
				pag = [0, 0, 0]
			3:
				if not o.o:
					return false
				pag = [0, 0, 0]
			_:
				return false
		g.scelta = {"t": tipo, "k": sc[1], "id": id, "pag": pag, "m": o.m, "gratis": o.gratis, "capo": d.k == "capo"}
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
		match s.t:
			0:
				g.monete -= ps + pd + pb + int(s.m)
			1:
				g.monete -= ps + pd + pb
		azioni.append([i, s.id, s.t, ps, pd])
	# le monete arrivano ai vicini tutte insieme, dopo che tutti hanno pagato
	for a in azioni:
		S.g[sx(a[0])].monete += a[3]
		S.g[dx(a[0])].monete += a[4]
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
				g.monete += nv * su_comm
		match a[2]:
			0, 3:
				var gia_col := {}
				g.carte.append(id)
				if a[2] == 3:
					g.gratis_era = S.era
				var spesa := ""
				if C[id].col == "bianco":
					spesa = (" pagando %d" % int(s.m)) if int(s.m) > 0 else " gratis"
				elif a[3] + a[4] + s.pag[2] > 0:
					spesa = " pagando %s" % _spesa(i, a[3], a[4], s.pag[2])
				elif a[2] == 3:
					spesa = " gratis grazie alla Statua di Zeus"
				elif s.gratis == "catena" and C[id].m + C[id].r.length() > 0:
					spesa = " gratis grazie alla catena"
				elif s.gratis == "leader":
					spesa = " gratis grazie a Ramses"
				_log("%s %s %s%s." % [g.nome, "recluta" if C[id].col == "bianco" else "costruisce", nome, spesa])
				dopo.append([i, C[id].eff])
				# Vitruvio e Senofonte
				if s.gratis == "catena":
					g.monete += somma_eff_tranne(g, "su_catena", id)
				for e in effetti(g):
					if e[0] == "su_colore" and e[1] == C[id].col and not C[id].eff.has(e):
						g.monete += int(e[2])
			1:
				var F := fasi_di(g)
				var e: Array = F[g.fasi].eff
				g.fasi += 1
				_log("%s costruisce la fase %d della meraviglia%s." % [g.nome, g.fasi, (" pagando %s" % _spesa(i, a[3], a[4], s.pag[2])) if a[3] + a[4] + s.pag[2] > 0 else ""])
				dopo.append([i, e])
			2:
				if C[id].col != "bianco":
					S.scarti.append(id)
				g.monete += 3
				_log("%s vende %s per 3 monete." % [g.nome, "un leader" if C[id].col == "bianco" else "una carta"])
		g.ultima = {"t": a[2], "id": id}
		g.scelta = null
	# effetti immediati dopo le costruzioni di tutti (le monete contano le carte appena costruite)
	for z in dopo:
		_immediati(z[0], z[1])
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

func _immediati(i: int, E: Array) -> void:
	var g: Dictionary = S.g[i]
	for e in E:
		match e[0]:
			"monete":
				g.monete += int(e[1])
			"monete_per":
				var n := conta(i, e[1], e[2]) * int(e[3])
				if n > 0:
					g.monete += n
					_log("%s riceve %d monete." % [g.nome, n])
			"scarti":
				g["vuole_scarti"] = true
			"recluta":
				g["vuole_recluta"] = true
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
		if g.get("vuole_scarti", false):
			g.erase("vuole_scarti")
			if S.scarti.any(func(id): return not ha_costruito(g, id)):
				S.fase = "scarti"
				g.pend = _decisione(i, "scarti")
				S.ev += 1
				return
			_log("%s potrebbe prendere una carta dagli scarti, ma non ce n'è nessuna utile." % g.nome)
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
	for i in S.n:
		var j := sx(i)
		if j == i:
			continue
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
	S.storia.append({"era": S.era, "guerra": esiti})
	if S.era == 3:
		for g in S.g:
			g.capi = []
		_finisci()
		return
	S.era += 1
	_inizia_era()

## Chi vince prende il segnalino di vittoria; chi perde quello di sconfitta (Tomiri lo gira a chi l'ha battuta)
func _vince(v: int, p: int) -> void:
	S.g[v].mil.append(VITTORIA[S.era])
	var n := somma_eff(S.g[v], "su_vittoria")
	if n > 0:
		S.g[v].monete += n
	if ha_eff(S.g[p], "tomiri"):
		S.g[v].mil.append(-1)
	else:
		S.g[p].mil.append(-1)

func scudi(i: int) -> int:
	var n := 0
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

## Punti per categoria: militare, tesoro, meraviglia, civili, commercio, gilde, scienza, leader, totale
func punti(i: int) -> Dictionary:
	var g: Dictionary = S.g[i]
	var p := {"mil": 0, "oro": 0, "mer": 0, "blu": 0, "giallo": 0, "viola": 0, "verde": 0, "bianco": 0}
	for x in g.mil:
		p.mil += x
	p.oro = int(g.monete) / 3
	for e in eff_fasi(g):
		p.mer += _punti_eff(i, e)
	var bonus_set := 0
	for id in g.carte:
		var c: Dictionary = C[id]
		var dove: String = c.col if c.col in ["blu", "giallo", "viola", "bianco"] else "blu"
		for e in c.eff:
			p[dove] += _punti_eff(i, e)
			if e[0] == "pv_set" and e[1] == "sci":
				bonus_set += int(e[2])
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
	p.verde = punti_scienza(s, bonus_set)
	p.tot = p.mil + p.oro + p.mer + p.blu + p.giallo + p.viola + p.verde + p.bianco
	p.copia = copia
	return p
## Punti di fine partita di un effetto
func _punti_eff(i: int, e: Array) -> int:
	var g: Dictionary = S.g[i]
	match e[0]:
		"pv": return int(e[1])
		"pv_per": return conta(i, e[1], e[2]) * int(e[3])
		"pv_monete": return int(g.monete) / int(e[1])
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
		"recluta": return "Recluti subito un leader della tua mano, pagandolo."
	return ""
static func _plurale_col(c: String) -> String:
	match c:
		"rosso": return "le carte rosse"
		"blu": return "le carte blu"
		"verde": return "le carte verdi"
		"giallo": return "le carte gialle"
		"viola": return "le gilde"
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
		"vittorie": return "segnalino di vittoria"
	return c
static func testo_carta(id: String) -> String:
	var c: Dictionary = C[id]
	var t := []
	for e in c.eff:
		t.append(testo_effetto(e))
	return " ".join(t)
