class_name Vista
## Quello che si vede della partita: uguale per il tavolo, gli ospiti online e i telefoni.
## Le mani sono segrete: ognuno riceve solo la propria, con già calcolato che cosa può farci.

static func fai(m: Motore) -> Dictionary:
	var S := m.S
	var v := {"n": S.ev, "era": S.era, "turno": S.turno, "fase": S.fase, "fine": S.fine, "nsc": S.scarti.size(), "sca": S.scarti,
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
			"ultima": g.ultima, "pagato": g.pagato, "prod": _produzione(m, g)})
		if not g.ia:
			var x := {"i": i, "pend": g.pend, "mano": g.mano if g.pend != null or S.fase == "scelta" else []}
			if g.pend != null:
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
	var O := []
	for id in g.mano:
		var o := m.opzioni(i, id)
		o.m = Motore.C[id].m if o.gratis == "" else 0
		O.append(o)
	x.opz = O

## Risorse prodotte, per la plancia: [[opzioni, vendibile]]
static func _produzione(m: Motore, g: Dictionary) -> Array:
	return m.fonti(g)

## Un motore ricostruito da quello che si vede: serve ai consigli per chi gioca da ospite
static func motore(v: Dictionary, io: int, mano: Array, pend: Variant) -> Motore:
	var m := Motore.new()
	m.S = {"n": v.g.size(), "era": v.era, "turno": v.turno, "fase": v.fase, "fine": false, "scarti": v.get("sca", []), "log": [], "storia": [], "ev": 0, "nd": 0, "g": [], "opz": {}}
	for i in v.g.size():
		var a: Dictionary = v.g[i]
		m.S.g.append({"nome": a.nome, "uid": a.uid, "ia": a.ia, "col": a.col, "volto": a.volto, "mer": a.mer, "lato": a.lato, "fasi": a.fasi,
			"carte": a.carte.duplicate(), "monete": a.monete, "mil": a.mil.duplicate(), "mano": mano.duplicate() if i == io else [], "pend": pend if i == io else null,
			"gratis_era": -1, "liv": 3, "scelta": null, "ultima": null, "pagato": [0, 0]})
	return m
