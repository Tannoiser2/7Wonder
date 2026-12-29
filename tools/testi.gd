extends SceneTree
## Scrive assets/dati/testi.json per la pagina dei telefoni: nome, effetto, costo e colore di ogni carta; nomi delle meraviglie.
func _init() -> void:
	Motore.carica()
	var C := {}
	for id in Motore.C:
		var c: Dictionary = Motore.C[id]
		C[id] = [c.nome, Motore.testo_carta(id), Motore.testo_costo(c.r, c.m), c.col]
	var M := {}
	for id in Motore.MER:
		M[id] = Motore.MER[id].nome
	var T := {}
	for n in Motore.TESSERE:
		T[str(n)] = Motore.TESSERE[n]
	var P := {}
	for id in Motore.PROGETTI:
		var pr: Dictionary = Motore.PROGETTI[id]
		P[id] = [pr.nome, pr.col, Motore.testo_costo(pr.r, int(pr.m)), Motore.testo_premio(pr.prem), Motore.testo_penalita(pr.pen)]
	var I := {}
	for id in Motore.ISOLE:
		I[id] = [Motore.ISOLE[id].nome, " ".join(Motore.ISOLE[id].eff.map(func(e): return Motore.testo_effetto(e)))]
	var f := FileAccess.open("res://assets/dati/testi.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"carte": C, "mer": M, "tessere": T, "progetti": P, "isole": I}))
	quit()
