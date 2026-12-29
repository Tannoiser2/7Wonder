class_name Vista
## Quello che si vede della partita: uguale per il tavolo, gli ospiti online e i telefoni.
## Le mani sono segrete: ognuno riceve solo la propria, con già calcolato che cosa può farci.

static func fai(m: Motore) -> Dictionary:
	var S := m.S
	var v := {"n": S.ev, "era": S.era, "turno": S.turno, "fase": S.fase, "fine": S.fine, "nsc": S.scarti.size(), "sca": S.scarti, "esp": S.get("esp", []), "turni": int(S.get("turni", 6)), "torre": S.get("torre", []), "attive": m.tessere_attive() if S.get("torre", []).size() > 0 else [],
		"progetto": S.get("progetto", ""), "pedine": int(S.get("pedine", 0)),
		"log": S.log.slice(-80), "g": [], "mani": {}, "guerra": [], "dir": "sx" if S.era != 2 else "dx"}
	for st in S.storia.slice(-3):
		if st.has("guerra") and int(st.era) == int(S.era) - 1 or (S.fine and st.has("guerra") and int(st.era) == 3):
			v.guerra = st.guerra
	if S.fine:
		v.punti = S.punti
		v.classifica = S.classifica
		v.storia = S.storia
	for i in S.n:
		var g: Dictionary = S.g[i]
		var p := m.punti(i)
		var sc := m.simboli(i)
		v.g.append({"nome": g.nome, "uid": g.uid, "ia": g.ia, "col": g.col, "volto": g.volto, "mer": g.mer, "lato": g.lato, "fasi": g.fasi,
			"carte": g.carte, "monete": g.monete, "mil": g.mil, "scudi": m.scudi(i), "sci": [sc.co, sc.in, sc.ta, sc.jolly],
			"ora": p.tot, "pronto": g.pend == null and S.fase == "scelta", "attesa": g.pend != null, "nmano": g.mano.size(),
			"ultima": g.ultima, "pagato": g.pagato, "prod": _produzione(m, g), "fatte": g.get("fatte", []), "mummie": g.get("mummie", []),
			"diplo": int(g.get("diplo", 0)) > 0, "ndiplo": int(g.get("diplo", 0)), "debiti": int(g.get("debiti", 0)),
			"part": int(g.get("part", 0)), "ntess": g.get("tessere", []).size(), "tess_fatte": int(g.get("tess_fatte", 0)), "jolly": int(g.get("jolly", 0)),
			"gratis_ed": int(g.get("gratis_ed", 0)), "gratis_fase": int(g.get("gratis_fase", 0)), "scudi_extra": int(g.get("scudi_extra", 0)), "premi": g.get("premi", []), "penalita": int(g.get("penalita", 0)), "senza_base": g.get("senza_base", false),
			"navi": g.get("navi", [0, 0, 0, 0]), "cantiere": int(g.get("cantiere", 0)), "isole": g.get("isole", []), "navale": g.get("navale", []),
			"livello": m.livello(i) if S.get("esp", []).has("armada") else 0, "forza_navale": m.forza_navale(i) if S.get("esp", []).has("armada") else 0})
		v.g[-1].ncapi = g.capi.size()
		if not g.ia:
			var x := {"i": i, "pend": g.pend, "mano": g.mano if g.pend != null or S.fase == "scelta" else [], "capi": g.capi, "tessere": g.get("tessere", [])}
			if g.pend != null:
				match g.pend.k:
					"capo", "recluta": x.mano = g.capi
					"draft": x.mano = g.capi_mano
					"mummia": x.mano = g.carte.filter(func(c): return Motore.C[c].col == "bianco")
					"babele": x.tess_mano = g.tess_mano
					"isola": x.isola_scelta = g.get("isola_scelta", [])
					"nave": x.navi_usate = g.get("navi_usate", [])
				_opzioni(m, i, x)
			v.mani[g.uid if g.uid != "" else "io"] = x
	return v

## Che cosa può fare con ogni carta: costruire (modi di pagare), fase della meraviglia, vendere
static func _opzioni(m: Motore, i: int, x: Dictionary) -> void:
	var g: Dictionary = m.S.g[i]
	if g.pend.k == "scarti":
		var L := []
		for k in m.S.scarti.size():
			L.append(not m.ha_costruito(g, m.S.scarti[k]))
		x.ok_scarti = L
		return
	if g.pend.k == "debito":
		x.deve = int(g.deve)
		return
	if g.pend.k in ["draft", "mummia", "babele", "isola", "nave"]:
		return
	var O := []
	for id in x.mano:
		var o := m.opzioni(i, id)
		if g.pend.k == "recluta":
			o.f = []
		O.append(o)
	x.opz = O

## Risorse prodotte, per la plancia: [[opzioni, vendibile]]
static func _produzione(m: Motore, g: Dictionary) -> Array:
	return m.fonti(g)

## Un motore ricostruito da quello che si vede: serve ai consigli per chi gioca da ospite
static func motore(v: Dictionary, io: int, mano: Array, pend: Variant, capi: Array = [], extra: Dictionary = {}) -> Motore:
	var m := Motore.new()
	m.S = {"n": v.g.size(), "era": v.era, "turno": v.turno, "fase": v.fase, "fine": false, "scarti": v.get("sca", []), "turni": int(v.get("turni", 6)), "torre": v.get("torre", []), "progetto": v.get("progetto", ""), "pedine": int(v.get("pedine", 0)), "log": [],
		"isole_mazzo": {"1": [], "2": [], "3": []}, "esplora": [], "tasse": [], "pirati": [], "incursioni": [], "storia": [], "ev": 0, "nd": 0, "g": [], "opz": {}, "esp": v.get("esp", [])}
	var pk: String = pend.k if pend != null else ""
	for i in v.g.size():
		var a: Dictionary = v.g[i]
		m.S.g.append({"nome": a.nome, "uid": a.uid, "ia": a.ia, "col": a.col, "volto": a.volto, "mer": a.mer, "lato": a.lato, "fasi": a.fasi,
			"carte": a.carte.duplicate(), "monete": a.monete, "mil": a.mil.duplicate(), "mano": mano.duplicate() if i == io else [], "pend": pend if i == io else null,
			"gratis_era": -1, "liv": 3, "scelta": null, "ultima": null, "pagato": [0, 0], "capi": [], "capi_mano": [], "fatte": a.get("fatte", []).duplicate(true), "mummie": a.get("mummie", []).duplicate(), "debiti": int(a.get("debiti", 0)), "diplo": int(a.get("ndiplo", 0)), "deve": 0, "semi": 0,
			"tessere": [], "tess_mano": [], "tess_fatte": int(a.get("tess_fatte", 0)), "part": int(a.get("part", 0)), "jolly": int(a.get("jolly", 0)), "gratis_ed": int(a.get("gratis_ed", 0)),
			"gratis_fase": int(a.get("gratis_fase", 0)), "scudi_extra": int(a.get("scudi_extra", 0)), "premi": a.get("premi", []), "penalita": int(a.get("penalita", 0)), "senza_base": a.get("senza_base", false),
			"navi": a.get("navi", [0, 0, 0, 0]).duplicate(), "cantiere": int(a.get("cantiere", 0)), "isole": a.get("isole", []).duplicate(), "navale": a.get("navale", []).duplicate(),
			"vuole_nave": 0, "navi_div": 0, "navi_usate": []})
	var g: Dictionary = m.S.g[io]
	g.capi = capi.duplicate()
	g.tessere = extra.get("tessere", []).duplicate()
	g.tess_mano = extra.get("tess_mano", []).duplicate()
	g.deve = int(extra.get("deve", 0))
	g.isola_scelta = extra.get("isola_scelta", []).duplicate()
	g.navi_usate = extra.get("navi_usate", []).duplicate()
	if pk == "nave":
		g.vuole_nave = 1
	if pk in ["capo", "recluta"]:
		g.capi = mano.duplicate()
		g.mano = []
	elif pk == "mummia":
		g.mano = []
	elif pk == "draft":
		g.capi_mano = mano.duplicate()
		g.mano = []
	return m
