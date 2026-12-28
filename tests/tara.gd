extends SceneTree
## Messa a punto dei pesi della IA: piccole variazioni, tenute se battono i pesi attuali.
## godot --headless --path . -s tests/tara.gd  (GIRI, PARTITE)
func partite(cand: Dictionary, N: int, seme: int) -> float:
	var diff := 0.0
	for p in N:
		seed(seme + p)
		var n := 4
		var gg := []
		for i in n:
			gg.append({"nome": "G%d" % i, "ia": true, "liv": 3})
		var m := Motore.new()
		m.nuova(gg, {"lati": "A" if p % 2 == 0 else "B"})
		# i candidati siedono a posti alterni, e a ogni partita si scambiano
		IA.W_g = {}
		for i in n:
			if (i + p) % 2 == 0:
				IA.W_g[i] = cand
		var passi := 0
		while not m.S.fine and passi < 600:
			passi += 1
			for i in n:
				if m.S.g[i].pend != null:
					m.rispondi(i, IA.scegli(m, i))
					break
		for i in n:
			diff += m.S.punti[i].tot * (1 if (i + p) % 2 == 0 else -1)
	IA.W_g = {}
	return diff / (N * 2.0)
func _init() -> void:
	Motore.carica()
	var G := int(OS.get_environment("GIRI")) if OS.get_environment("GIRI") != "" else 12
	var N := int(OS.get_environment("PARTITE")) if OS.get_environment("PARTITE") != "" else 60
	var chiavi := IA.W.keys()
	for g in G:
		var c: Dictionary = IA.W.duplicate()
		var k: String = chiavi.pick_random()
		var k2: String = chiavi.pick_random()
		c[k] = c[k] * randf_range(.6, 1.6)
		c[k2] = c[k2] * randf_range(.7, 1.4)
		var d := partite(c, N, 1000 * g)
		print("giro %d: %s %.2f %s %.2f -> %+.2f" % [g, k, c[k], k2, c[k2], d])
		if d > .6:
			IA.W = c
			print("  tenuto: ", JSON.stringify(IA.W))
	print("FINALE ", JSON.stringify(IA.W))
	quit()
