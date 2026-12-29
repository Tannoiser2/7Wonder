extends SceneTree
## Prove delle regole: partite casuali complete e casi particolari.
## godot --headless --path . -s tests/regole.gd

var errori := 0
func ok(c: bool, t: String) -> void:
	if not c:
		errori += 1
		print("ERRORE: ", t)

func _init() -> void:
	Motore.carica()
	_prova_pagamenti()
	_prova_scienza()
	_prova_wonderpack()
	var t0 := Time.get_ticks_msec()
	for n in [3, 4, 5, 6, 7]:
		for k in int(OS.get_environment("PARTITE") if OS.get_environment("PARTITE") != "" else "2"):
			_partita_casuale(n, k % 2 == 1, [])
			_partita_casuale(n, k % 2 == 0, ["leaders"])
			_partita_casuale(n, k % 2 == 1, ["leaders", "wonderpack"], true)
			_partita_casuale(n, k % 2 == 0, ["wonderpack"], true)
			_partita_casuale(n, k % 2 == 1, ["cities"], true)
			_partita_casuale(n, k % 2 == 0, ["leaders", "cities", "wonderpack"], true)
			_partita_casuale(n, k % 2 == 1, ["torre", "progetti"])
			_partita_casuale(n, k % 2 == 0, ["armada"])
			_partita_casuale(n, k % 2 == 1, ["leaders", "cities", "armada", "torre", "progetti", "wonderpack"], true)
			_partita_casuale(n, k % 2 == 0, ["leaders", "cities", "wonderpack", "torre", "progetti"], true)
	print("tempo %d ms" % (Time.get_ticks_msec() - t0))
	print("errori: %d" % errori)
	quit(1 if errori else 0)

func _partita_casuale(n: int, lato_b: bool, esp: Array, nuove := false) -> void:
	var m := Motore.new()
	var gg := []
	for i in n:
		gg.append({"nome": "G%d" % i, "ia": true})
	var opz := {"lati": "B" if lato_b else "A", "esp": esp}
	if nuove:
		# le meraviglie nuove per prime, poi le altre
		var M := ["muraglia", "manneken", "stonehenge"] if esp.has("wonderpack") else []
		if esp.has("cities"):
			M += ["petra", "bisanzio"]
		if esp.has("armada"):
			M += ["siracusa"]
		if esp.has("leaders") and esp.has("wonderpack"):
			M.append("abusimbel")
		M.shuffle()
		var resto := Motore.MER.keys().filter(func(k): return not M.has(k) and (Motore.MER[k].esp == "base" or esp.has(Motore.MER[k].esp)) and (not Motore.MER[k].has("serve") or esp.has(Motore.MER[k].serve)))
		resto.shuffle()
		opz.mer = (M + resto).slice(0, n)
	m.nuova(gg, opz)
	var passi := 0
	while not m.S.fine and passi < 800:
		passi += 1
		var mosso := false
		for i in n:
			var g: Dictionary = m.S.g[i]
			if g.pend == null:
				continue
			mosso = true
			var L := IA.mosse(m, i)
			ok(L.size() > 0, "nessuna mossa per %s (%s)" % [g.nome, g.pend.k])
			if L.is_empty():
				return
			var sc: Array = L.pick_random() if randf() < .6 else IA.scegli(m, i)
			ok(m.rispondi(i, sc), "risposta %s a %s" % [sc, g.pend.k if g.pend != null else "?"])
			break
		if not mosso:
			break
	ok(m.S.fine, "partita a %d finita (%d passi)" % [n, passi])
	for g in m.S.g:
		ok(g.monete >= 0, "monete negative")
	ok(m.S.punti.size() == n, "punti")
	print("partita a %d %s %s: %s" % [n, "B" if lato_b else "A", esp, ", ".join(range(n).map(func(i): return "%s %d" % [m.S.g[i].mer, m.S.punti[i].tot]))])

func _prova_pagamenti() -> void:
	var m := Motore.new()
	m.nuova([{"nome": "A"}, {"nome": "B"}, {"nome": "C"}], {"mer": ["giza", "rodi", "olimpia"]})
	var g: Dictionary = m.S.g[0]
	# A (pietra) vuole le Terme (pietra): gratis con la propria risorsa
	ok(m.pagamenti(0, "S") == [[0, 0, 0]], "pietra propria")
	# minerale: lo ha Rodi a sinistra (B), costo 2
	ok(m.pagamenti(0, "O") == [[2, 0, 0]], "minerale dal vicino a sinistra %s" % [m.pagamenti(0, "O")])
	# legno: lo ha Olimpia a destra (C)
	ok(m.pagamenti(0, "W") == [[0, 2, 0]], "legno a destra %s" % [m.pagamenti(0, "W")])
	ok(m.pagamenti(0, "G") == [], "vetro introvabile")
	g.carte.append("emporio_ovest")
	ok(m.pagamenti(0, "O") == [[1, 0, 0]], "sconto a sinistra")
	ok(m.pagamenti(0, "W") == [[0, 2, 0]], "niente sconto a destra")
	m.S.g[1].carte.append("deposito")
	ok(m.pagamenti(0, "W") == [[1, 0, 0], [0, 2, 0]], "legno da due parti %s" % [m.pagamenti(0, "W")])
	ok(m.pagamenti(0, "WW") == [[1, 2, 0]], "due legni %s" % [m.pagamenti(0, "WW")])
	ok(m.catena({"carte": ["terme"]}, "acquedotto"), "catena terme-acquedotto")

func _prova_scienza() -> void:
	ok(Motore.punti_scienza({"co": 1, "in": 1, "ta": 1, "jolly": 0}) == 10, "tris")
	ok(Motore.punti_scienza({"co": 3, "in": 0, "ta": 0, "jolly": 0}) == 9, "tre uguali")
	ok(Motore.punti_scienza({"co": 2, "in": 2, "ta": 1, "jolly": 1}) == 26, "jolly %d" % Motore.punti_scienza({"co": 2, "in": 2, "ta": 1, "jolly": 1}))

func _prova_wonderpack() -> void:
	var m := Motore.new()
	m.nuova([{"nome": "A"}, {"nome": "B"}, {"nome": "C"}, {"nome": "D"}], {"mer": ["manneken", "giza", "muraglia", "stonehenge"], "esp": ["wonderpack"]})
	# sx(0) = 1 (Giza), dx(0) = 3 (Stonehenge)
	var P := m.fasi_possibili(0)
	ok(P.size() == 1 and P[0].r == "SS", "Manneken copia la fase 1 di Giza: %s" % [P])
	ok(m.S.g[0].monete == 7, "Manneken parte con 7 monete")
	ok(m.fasi_possibili(2).size() == 4, "Muraglia: 4 fasi a scelta")
	m.S.g[2].fatte = [{"i": 2, "eff": [["scudi", 2]], "carta": "deposito"}]
	m.S.g[2].fasi = 1
	ok(m.fasi_possibili(2).size() == 3 and m.scudi(2) == 2, "Muraglia: fase 3 costruita per prima")
	# diplomazia: chi la usa salta i conflitti
	m.S.g[1].diplo = 1
	m.S.g[3].carte.append("caserma")
	m._chiudi_era()
	ok(m.S.g[1].mil.is_empty(), "diplomazia: nessun segnalino")
	ok(m.S.g[3].mil.size() == 2, "Stonehenge affronta i due vicini attivi: %s" % [m.S.g[3].mil])
	# pietre
	m.S.g[3].carte.append("cava")
	m.S.g[3].carte.append("cavapietra")
	ok(m.pietre(m.S.g[3]) >= 2, "pietre contate: %d" % m.pietre(m.S.g[3]))
