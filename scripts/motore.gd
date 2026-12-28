class_name Motore
extends RefCounted
## Tutte le regole di 7 Wonders: preparazione, scelta simultanea delle carte, commercio, conflitti, punteggio.
## Lo stato S è un Dictionary di soli dati (si salva in JSON e passa in rete così com'è).

const RISORSE := ["W", "S", "C", "O", "G", "L", "P"]
const GREZZE := "WSCO"
const NOMI_R := {"W": "legno", "S": "pietra", "C": "argilla", "O": "minerale", "G": "vetro", "L": "tessuto", "P": "papiro"}
const COLORI := ["marrone", "grigio", "blu", "giallo", "rosso", "verde", "viola"]
const NOMI_COL := {"marrone": "materie prime", "grigio": "manufatti", "blu": "edifici civili", "giallo": "edifici commerciali",
	"rosso": "edifici militari", "verde": "edifici scientifici", "viola": "gilde"}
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
	var M: Array = opz.get("mer", [])
	if M.size() < n:
		var tutte := MER.keys().filter(func(k): return MER[k].esp == "base")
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
			"mil": [], "mano": [], "scelta": null, "pend": null, "gratis_era": -1, "ultima": null, "pagato": [0, 0]}
		S.g.append(g)
	S.mazzi = opz.get("mazzi", {})
	_log("Comincia la partita: %s." % ", ".join(S.g.map(func(g): return "%s con %s (%s)" % [g.nome, MER[g.mer].nome, "lato A" if g.lato == 0 else "lato B"])))
	_inizia_era()

## Il mazzo di un'era per n giocatori (le gilde: n + 2 a caso)
static func mazzo_era(era: int, n: int) -> Array:
	var L := []
	var gilde := []
	for id in C:
		var c: Dictionary = C[id]
		if c.era != era or c.esp != "base":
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
		M = mazzo_era(S.era, n)
		M.shuffle()
	for i in n:
		S.g[i].mano = M.slice(i * 7, i * 7 + 7)
	S.turno = 1
	_log("Era %s: si passano le carte verso %s." % [["", "I", "II", "III"][S.era], "sinistra" if S.era != 2 else "destra"])
	_chiedi_tutti()

func _chiedi_tutti() -> void:
	S.fase = "scelta"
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
	return E + eff_fasi(g)

## Fonti di risorse: [opzioni, vendibile]. Ogni fonte dà una risorsa per turno.
func fonti(g: Dictionary) -> Array:
	var F := [[MER[g.mer].ris, true]]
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

## Modi di pagare un costo in risorse: lista di [monete a sinistra, monete a destra], solo quelli non peggiori di altri.
## Lista vuota: non si può pagare (mancano risorse anche comprandole).
func pagamenti(i: int, costo: String) -> Array:
	if costo == "":
		return [[0, 0]]
	var g: Dictionary = S.g[i]
	var src := []        # [opzioni, chi: 0 io, 1 sx, 2 dx]
	for f in fonti(g):
		src.append([f[0], 0])
	for z in [[1, sx(i)], [2, dx(i)]]:
		for f in fonti(S.g[z[1]]):
			if f[1]:
				src.append([f[0], z[0]])
	var pr := {}
	for r in RISORSE:
		pr[r] = [0, prezzo(i, "sx", r), prezzo(i, "dx", r)]
	var unita := []
	for ch in costo:
		unita.append(ch)
	# prima le risorse con meno fonti: si taglia prima
	unita.sort_custom(func(a, b): return _conta_fonti(src, a) < _conta_fonti(src, b))
	var ris := {}
	var usate := []
	usate.resize(src.size())
	usate.fill(false)
	var stato := {"min": 1 << 30, "passi": 0}
	_cerca(unita, 0, src, usate, pr, 0, 0, ris, stato)
	var L := []
	for k in ris:
		L.append(ris[k])
	# si tengono solo i pagamenti che nessun altro batte su entrambi i lati
	var buoni := []
	for a in L:
		var peggio := false
		for b in L:
			if b != a and b[0] <= a[0] and b[1] <= a[1]:
				peggio = true
				break
		if not peggio:
			buoni.append(a)
	buoni.sort_custom(func(a, b): return a[0] + a[1] < b[0] + b[1] or (a[0] + a[1] == b[0] + b[1] and a[0] < b[0]))
	return buoni
func _conta_fonti(src: Array, r: String) -> int:
	var n := 0
	for s in src:
		if s[0].contains(r):
			n += 1
	return n
func _cerca(u: Array, k: int, src: Array, usate: Array, pr: Dictionary, ps: int, pd: int, ris: Dictionary, st: Dictionary) -> void:
	st.passi += 1
	if st.passi > 40000:
		return
	if ps + pd > st.min + 6:
		return
	if k == u.size():
		ris["%d_%d" % [ps, pd]] = [ps, pd]
		st.min = mini(st.min, ps + pd)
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
		var c: int = pr[r][src[j][1]]
		_cerca(u, k + 1, src, usate, pr, ps + (c if src[j][1] == 1 else 0), pd + (c if src[j][1] == 2 else 0), ris, st)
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

## Che cosa può fare il giocatore i con la carta id: {"c": pagamenti o [] , "gratis": "catena"/"", "f": pagamenti fase o [], "o": olimpia}
func opzioni(i: int, id: String) -> Dictionary:
	var g: Dictionary = S.g[i]
	var c: Dictionary = C[id]
	var o := {"c": [], "gratis": "", "f": [], "o": false, "doppia": ha_costruito(g, id)}
	if not o.doppia:
		if catena(g, id):
			o.gratis = "catena"
			o.c = [[0, 0]]
		elif c.m <= g.monete:
			var P := pagamenti(i, c.r)
			o.c = P.filter(func(p): return p[0] + p[1] + c.m <= g.monete)
		o.o = _olimpia(g) and o.gratis == ""
	var F := fasi_di(g)
	if g.fasi < F.size():
		o.f = pagamenti(i, F[g.fasi].r).filter(func(p): return p[0] + p[1] <= g.monete)
	return o
func _olimpia(g: Dictionary) -> bool:
	if g.gratis_era == S.era:
		return false
	for e in eff_fasi(g):
		if e[0] == "gratis_era":
			return true
	return false

# ---------------------------------------------------------------- risposte
## sc per "carta"/"settima": [tipo, k, ps, pd]  tipo 0 costruisce, 1 fase della meraviglia, 2 scarta (+3 monete), 3 gratis (Olimpia)
## sc per "scarti": [k] indice nella pila degli scarti, -1 per rinunciare
func rispondi(i: int, sc: Array) -> bool:
	var g: Dictionary = S.g[i]
	if g.pend == null or S.fine:
		return false
	var d: Dictionary = g.pend
	if d.k in ["carta", "settima"]:
		if sc.size() < 2 or not sc[1] is int or sc[1] < 0 or sc[1] >= g.mano.size():
			return false
		var tipo: int = sc[0]
		var id: String = g.mano[sc[1]]
		var o := opzioni(i, id)
		var pag := [int(sc[2]) if sc.size() > 2 else 0, int(sc[3]) if sc.size() > 3 else 0]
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
				pag = [0, 0]
			3:
				if not o.o:
					return false
				pag = [0, 0]
			_:
				return false
		g.scelta = {"t": tipo, "k": sc[1], "id": id, "pag": pag}
		g.pend = null
		if d.k == "settima":
			_risolvi([i])
			_avanza()
		elif S.g.all(func(x): return x.pend == null):
			_risolvi(range(S.n))
			_avanza()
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
	return false

## Tutti i giocatori in L hanno scelto: si paga, si costruisce, poi gli effetti immediati.
func _risolvi(L: Array) -> void:
	var azioni := []
	for i in L:
		var g: Dictionary = S.g[i]
		var s: Dictionary = g.scelta
		g.mano.remove_at(s.k)
		var ps: int = s.pag[0]
		var pd: int = s.pag[1]
		g.pagato = [ps, pd]
		match s.t:
			0:
				g.monete -= ps + pd + (0 if catena(g, s.id) else C[s.id].m)
			1:
				g.monete -= ps + pd
		azioni.append([i, s.id, s.t, ps, pd])
	# le monete arrivano ai vicini tutte insieme, dopo che tutti hanno pagato
	for a in azioni:
		S.g[sx(a[0])].monete += a[3]
		S.g[dx(a[0])].monete += a[4]
	var dopo := []
	for a in azioni:
		var i: int = a[0]
		var g: Dictionary = S.g[i]
		var id: String = a[1]
		var nome: String = C[id].nome
		match a[2]:
			0, 3:
				g.carte.append(id)
				if a[2] == 3:
					g.gratis_era = S.era
				var spesa := ""
				if a[3] + a[4] > 0:
					spesa = " pagando %s" % _spesa(i, a[3], a[4])
				elif a[2] == 3:
					spesa = " gratis grazie alla Statua di Zeus"
				elif catena(g, id) and C[id].da.size() > 0 and C[id].m + C[id].r.length() > 0:
					spesa = " gratis grazie alla catena"
				_log("%s costruisce %s%s." % [g.nome, nome, spesa])
				dopo.append([i, C[id].eff])
			1:
				var F := fasi_di(g)
				var e: Array = F[g.fasi].eff
				g.fasi += 1
				_log("%s costruisce la fase %d della meraviglia%s." % [g.nome, g.fasi, (" pagando %s" % _spesa(i, a[3], a[4])) if a[3] + a[4] > 0 else ""])
				dopo.append([i, e])
			2:
				S.scarti.append(id)
				g.monete += 3
				_log("%s vende una carta per 3 monete." % g.nome)
		g.ultima = {"t": a[2], "id": id}
	# effetti immediati dopo le costruzioni di tutti (le monete contano le carte appena costruite)
	for z in dopo:
		_immediati(z[0], z[1])
	S.storia.append({"era": S.era, "turno": S.turno, "a": azioni})
func _costruisci(i: int, id: String) -> void:
	S.g[i].carte.append(id)
	_immediati(i, C[id].eff)
func _spesa(i: int, ps: int, pd: int) -> String:
	var t := []
	if ps > 0:
		t.append("%d a %s" % [ps, S.g[sx(i)].nome])
	if pd > 0:
		t.append("%d a %s" % [pd, S.g[dx(i)].nome])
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

## Quante carte di un colore (o fasi, sconfitte) hanno i giocatori indicati ("sx", "io", "dx")
func conta(i: int, cosa: String, chi: Array) -> int:
	var n := 0
	for w in chi:
		var j := i if w == "io" else vicino(i, w)
		var g: Dictionary = S.g[j]
		match cosa:
			"fasi": n += int(g.fasi)
			"sconfitte": n += g.mil.filter(func(x): return x < 0).size()
			_:
				for id in g.carte:
					if C[id].col == cosa:
						n += 1
	return n

## Dopo ogni risoluzione: settima carta della Babilonia, carte dagli scarti, poi si passano le mani o finisce l'era.
func _avanza() -> void:
	if S.g.any(func(g): return g.pend != null):
		return
	var fine_era: bool = S.g.all(func(g): return g.mano.size() <= 1)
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
	if fine_era:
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
			S.g[i].mil.append(VITTORIA[S.era])
			S.g[j].mil.append(-1)
			esiti.append([i, j, a, b])
		elif b > a:
			S.g[j].mil.append(VITTORIA[S.era])
			S.g[i].mil.append(-1)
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
		_finisci()
		return
	S.era += 1
	_inizia_era()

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
static func punti_scienza(s: Dictionary) -> int:
	var best := 0
	var j: int = s.get("jolly", 0)
	for a in j + 1:
		for b in j - a + 1:
			var c: int = j - a - b
			var x: int = s.co + a
			var y: int = s.in + b
			var z: int = s.ta + c
			best = maxi(best, x * x + y * y + z * z + 7 * mini(x, mini(y, z)))
	return best

## Punti per categoria: militare, tesoro, meraviglia, civili, commercio, gilde, scienza, totale
func punti(i: int) -> Dictionary:
	var g: Dictionary = S.g[i]
	var p := {"mil": 0, "oro": 0, "mer": 0, "blu": 0, "giallo": 0, "viola": 0, "verde": 0}
	for x in g.mil:
		p.mil += x
	p.oro = int(g.monete) / 3
	for e in eff_fasi(g):
		if e[0] == "pv":
			p.mer += int(e[1])
		elif e[0] == "pv_per":
			p.mer += conta(i, e[1], e[2]) * int(e[3])
	for id in g.carte:
		var c: Dictionary = C[id]
		for e in c.eff:
			var dove: String = "blu" if c.col == "blu" else ("giallo" if c.col == "giallo" else ("viola" if c.col == "viola" else "blu"))
			if e[0] == "pv":
				p[dove] += int(e[1])
			elif e[0] == "pv_per":
				p[dove] += conta(i, e[1], e[2]) * int(e[3])
	# Olimpia lato B: copia la gilda migliore di un vicino
	var copia := ""
	for e in eff_fasi(g):
		if e[0] == "copia_gilda":
			var best := -1
			for j in [sx(i), dx(i)]:
				for id in S.g[j].carte:
					if C[id].col == "viola":
						var v := _valore_gilda(i, id)
						if v > best:
							best = v
							copia = id
			if copia != "" and C[copia].eff[0][0] != "sci":
				p.viola += best
	var s := simboli(i)
	if copia != "" and C[copia].eff[0][0] == "sci":
		s.jolly += 1
	p.verde = punti_scienza(s)
	p.tot = p.mil + p.oro + p.mer + p.blu + p.giallo + p.viola + p.verde
	p.copia = copia
	return p
func _valore_gilda(i: int, id: String) -> int:
	var v := 0
	for e in C[id].eff:
		if e[0] == "pv_per":
			v += conta(i, e[1], e[2]) * int(e[3])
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
		s = "tue e dei due vicini"
	elif chi.has("io"):
		s = "tue"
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
	return ""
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
	return c
static func testo_carta(id: String) -> String:
	var c: Dictionary = C[id]
	var t := []
	for e in c.eff:
		t.append(testo_effetto(e))
	return " ".join(t)
