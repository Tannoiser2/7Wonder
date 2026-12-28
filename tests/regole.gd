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
	var t0 := Time.get_ticks_msec()
	for n in [3, 4, 5, 6, 7]:
		for k in int(OS.get_environment("PARTITE") if OS.get_environment("PARTITE") != "" else "2"):
			_partita_casuale(n, k % 2 == 1)
	print("tempo %d ms" % (Time.get_ticks_msec() - t0))
	print("errori: %d" % errori)
	quit(1 if errori else 0)

func _partita_casuale(n: int, lato_b: bool) -> void:
	var m := Motore.new()
	var gg := []
	for i in n:
		gg.append({"nome": "G%d" % i, "ia": true})
	m.nuova(gg, {"lati": "B" if lato_b else "A"})
	var passi := 0
	while not m.S.fine and passi < 500:
		passi += 1
		var mosso := false
		for i in n:
			var g: Dictionary = m.S.g[i]
			if g.pend == null:
				continue
			mosso = true
			if g.pend.k == "scarti":
				var buone := []
				for k in m.S.scarti.size():
					if not m.ha_costruito(g, m.S.scarti[k]):
						buone.append(k)
				ok(m.rispondi(i, [buone.pick_random() if buone.size() else -1]), "scarti")
				break
			var possibili := []
			for k in g.mano.size():
				var o := m.opzioni(i, g.mano[k])
				for p in o.c:
					possibili.append([0, k, p[0], p[1]])
				for p in o.f:
					possibili.append([1, k, p[0], p[1]])
				if o.o:
					possibili.append([3, k, 0, 0])
				possibili.append([2, k, 0, 0])
			var sc: Array = possibili.pick_random()
			var monete_prima: int = g.monete
			ok(m.rispondi(i, sc), "risposta %s" % [sc])
			break
		if not mosso:
			break
	ok(m.S.fine, "partita a %d finita (%d passi)" % [n, passi])
	var tot := 0
	for g in m.S.g:
		ok(g.monete >= 0, "monete negative")
		tot += g.carte.size()
	ok(m.S.punti.size() == n, "punti")
	print("partita a %d %s: %s" % [n, "B" if lato_b else "A", ", ".join(range(n).map(func(i): return "%s %d" % [m.S.g[i].mer, m.S.punti[i].tot]))])

func _prova_pagamenti() -> void:
	var m := Motore.new()
	m.nuova([{"nome": "A"}, {"nome": "B"}, {"nome": "C"}], {"mer": ["giza", "rodi", "olimpia"]})
	var g: Dictionary = m.S.g[0]
	# A (pietra) vuole le Terme (pietra): gratis con la propria risorsa
	ok(m.pagamenti(0, "S") == [[0, 0]], "pietra propria")
	# minerale: lo ha Rodi a sinistra (B), costo 2
	ok(m.pagamenti(0, "O") == [[2, 0]], "minerale dal vicino a sinistra %s" % [m.pagamenti(0, "O")])
	# legno: lo ha Olimpia a destra (C)
	ok(m.pagamenti(0, "W") == [[0, 2]], "legno a destra %s" % [m.pagamenti(0, "W")])
	ok(m.pagamenti(0, "G") == [], "vetro introvabile")
	g.carte.append("emporio_ovest")
	ok(m.pagamenti(0, "O") == [[1, 0]], "sconto a sinistra")
	ok(m.pagamenti(0, "W") == [[0, 2]], "niente sconto a destra")
	m.S.g[1].carte.append("deposito")
	ok(m.pagamenti(0, "W") == [[1, 0], [0, 2]], "legno da due parti %s" % [m.pagamenti(0, "W")])
	ok(m.pagamenti(0, "WW") == [[1, 2]], "due legni %s" % [m.pagamenti(0, "WW")])
	ok(m.catena({"carte": ["terme"]}, "acquedotto"), "catena terme-acquedotto")

func _prova_scienza() -> void:
	ok(Motore.punti_scienza({"co": 1, "in": 1, "ta": 1, "jolly": 0}) == 10, "tris")
	ok(Motore.punti_scienza({"co": 3, "in": 0, "ta": 0, "jolly": 0}) == 9, "tre uguali")
	ok(Motore.punti_scienza({"co": 2, "in": 2, "ta": 1, "jolly": 1}) == 26, "jolly %d" % Motore.punti_scienza({"co": 2, "in": 2, "ta": 1, "jolly": 1}))
