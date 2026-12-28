extends SceneTree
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
	for c in JSON.parse_string(OS.get_environment("CAND")):
		var cand: Dictionary = IA.W.duplicate()
		for k in c:
			cand[k] = c[k]
		print(c, " -> %+.2f" % partite(cand, int(OS.get_environment("N")), 777))
	quit()
