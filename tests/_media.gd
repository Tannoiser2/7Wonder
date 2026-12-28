extends SceneTree
## punteggio medio e fasi medie di 4 IA esperte con i pesi indicati in CAND (uguali per tutti)
func _init() -> void:
	Motore.carica()
	for c in JSON.parse_string(OS.get_environment("CAND")):
		var base: Dictionary = IA.W.duplicate()
		for k in c:
			IA.W[k] = c[k]
		var tot := 0.0
		var fasi := 0.0
		var marr := 0.0
		var N := int(OS.get_environment("N"))
		for p in N:
			seed(500 + p)
			var m := Motore.new()
			var gg := []
			for i in 4:
				gg.append({"nome": "G%d" % i, "ia": true, "liv": 3})
			m.nuova(gg, {"lati": "A" if p % 2 == 0 else "B"})
			while not m.S.fine:
				for i in 4:
					if m.S.g[i].pend != null:
						m.rispondi(i, IA.scegli(m, i))
						break
			for i in 4:
				tot += m.S.punti[i].tot
				fasi += m.S.g[i].fasi
				marr += m.S.g[i].carte.filter(func(x): return Motore.C[x].col in ["marrone", "grigio"]).size()
		print(c, " media %.1f fasi %.2f risorse %.2f" % [tot / N / 4, fasi / N / 4, marr / N / 4])
		IA.W = base
	quit()
