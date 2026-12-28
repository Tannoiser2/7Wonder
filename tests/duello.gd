extends SceneTree
## Sfide fra giocatori artificiali: punteggio medio per livello (0 = mosse a caso).
func _init() -> void:
	Motore.carica()
	var N := int(OS.get_environment("PARTITE")) if OS.get_environment("PARTITE") != "" else 20
	var liv: Array = Array(OS.get_environment("LIVELLI").split(",")).map(func(x): return int(x)) if OS.get_environment("LIVELLI") != "" else [3, 2, 1, 0]
	var somma := {}
	var vinte := {}
	for l in liv:
		somma[l] = 0
		vinte[l] = 0
	var conta := {}
	for l in liv:
		conta[l] = conta.get(l, 0) + 1
	var t0 := Time.get_ticks_msec()
	for p in N:
		var n := liv.size()
		var gg := []
		var L := liv.duplicate()
		L.shuffle()
		for i in n:
			gg.append({"nome": "L%d" % L[i], "ia": true, "liv": L[i]})
		var m := Motore.new()
		m.nuova(gg, {"lati": "A" if p % 2 == 0 else "B"})
		var passi := 0
		while not m.S.fine and passi < 600:
			passi += 1
			for i in n:
				if m.S.g[i].pend != null:
					var sc: Array
					if L[i] == 0:
						sc = IA.mosse(m, i).pick_random()
					else:
						sc = IA.scegli(m, i)
					m.rispondi(i, sc)
					break
		for i in n:
			somma[L[i]] += m.S.punti[i].tot
		vinte[L[m.S.classifica[0]]] += 1
	for l in conta:
		print("livello %d: media %.1f, vinte %d" % [l, somma[l] / float(N * conta[l]), vinte[l]])
	print("tempo per partita %d ms" % ((Time.get_ticks_msec() - t0) / N))
	quit()
