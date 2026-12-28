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
	var f := FileAccess.open("res://assets/dati/testi.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"carte": C, "mer": M}))
	quit()
