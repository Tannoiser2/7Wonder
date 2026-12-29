extends SceneTree
## Fotografie dell'interfaccia.
## xvfb-run godot --path . -s tests/foto.gd -- LARGxALT cartella scena [avversari] [seme]
## scene: menu, gioco, tv, fine, regole, tutorial, finestre
var main
var cart := ""
var pref := ""
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var p := a[0].split("x")
	cart = a[1]
	pref = a[0]
	DirAccess.make_dir_recursive_absolute(cart)
	root.size = Vector2i(int(p[0]), int(p[1]))
	_giro.call_deferred(a)
## Senza GPU disegnare costa: si disegnano solo gli ultimi fotogrammi prima della foto.
## (Serve --fixed-fps 60; da togliere se il gioco userà particelle GPU.)
func scatta(n: String, attesa := 40) -> void:
	RenderingServer.render_loop_enabled = false
	for i in attesa:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [cart, pref, n], .88)
	RenderingServer.render_loop_enabled = false
	print("foto ", n)
## fa giocare le IA (e me con la IA) fino al turno t dell'era e
func avanza(era: int, turno: int) -> void:
	var lim := 2000
	while lim > 0 and not main.m.S.fine:
		lim -= 1
		var S: Dictionary = main.m.S
		if S.era == era and S.turno >= turno and S.g[0].pend != null and S.g[0].pend.k == "carta":
			break
		for i in S.n:
			if S.g[i].pend != null:
				main.m.rispondi(i, IA.scegli(main.m, i))
				break
	main._cambiato()
func _giro(a: Array) -> void:
	seed(int(a[4]) if a.size() > 4 else 7)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var p: PackedStringArray = a[0].split("x")
	DisplayServer.window_set_size(Vector2i(int(p[0]), int(p[1])))
	root.size = Vector2i(int(p[0]), int(p[1]))
	await process_frame
	main.scelte.audio = false
	main.scelte.nome = "Stefano"
	if a.size() > 3:
		main.scelte.ia = int(a[3])
	match a[2]:
		"menu":
			await scatta("splash", 70)
			main._menu()
			await scatta("menu")
			main._prepara("ia")
			await scatta("prepara")
		"posti":
			main.scelte.posti = main._posti_predefiniti()
			main.scelte.posti[2].tipo = "umano"
			main.scelte.posti[4].tipo = "ia"
			main.scelte.posti[4].liv = 3
			main._prepara_posti()
			await scatta("posti")
			main.modo = "ia"
			main._avvia_partita()
			await scatta("sipario")
			main._confermato = "io"
			main._chiudi_finestra()
			main._aggiorna()
			await scatta("sipario_dopo")
			for x in main.scelte.posti:
				if x.tipo == "umano":
					x.tipo = "ia"
			main.modo = "ia"
			main._avvia_partita()
			for k in 40:
				for i in main.m.S.n:
					if main.m.S.g[i].pend != null:
						main.m.rispondi(i, IA.scegli(main.m, i))
						break
			main._cambiato()
			await scatta("soloia")
		"gioco":
			main.modo = "ia"
			main._avvia_partita()
			avanza(1, 1)
			await scatta("era1")
			main._mano(2)
			await scatta("scelta")
			avanza(2, 3)
			main._mano(0)
			await scatta("era2")
			avanza(3, 5)
			main._mano(1)
			await scatta("era3")
		"tv":
			main.modo = "tv"
			main.posti = []
			for k in int(main.scelte.ia):
				main.posti.append({"uid": "", "nome": main.NOMI_IA[k], "ia": true, "volto": k})
			main._avvia_partita()
			avanza(2, 4)
			await scatta("tv")
		"fine":
			main.modo = "ia"
			main._avvia_partita()
			avanza(4, 1)
			await scatta("guerra", 30)
			await scatta("fine_tavolo", 200)
			main._apri("punteggio")
			await scatta("punteggio", 400)
		"regole":
			main._apri("regole")
			for k in Regole.PAGINE.size():
				main._pag = k
				main._regole()
				await scatta("regole%02d" % k, 12)
		"tutorial":
			main._avvia_tutorial()
			await scatta("tut0")
			for k in 3:
				main._comando("guida")
			await scatta("tut3")
			main._mano(0)
			await scatta("tut3b")
		"leaders":
			main.modo = "ia"
			main.scelte.esp = ["leaders"]
			main._avvia_partita()
			await scatta("draft")
			main._mano(1)
			await scatta("draft_sel")
			for k in 4:
				for i in main.m.S.n:
					if main.m.S.g[i].pend != null:
						main.m.rispondi(i, IA.scegli(main.m, i))
			main._cambiato()
			await scatta("capi")
			main._mano(0)
			await scatta("capi_sel")
			avanza(3, 3)
			await scatta("capi_era3")
		"armada":
			main.modo = "ia"
			main.scelte.esp = ["armada"]
			main.scelte.ia = 3
			main.scelte.mer = ["siracusa", "giza", "rodi", "efeso"]
			main.scelte.lati = "A"
			main._avvia_partita()
			avanza(2, 3)
			main.m.S.g[0].monete = 14
			main._cambiato()
			var ci := 0
			for k in main.m.S.g[0].mano.size():
				if main.m.opzioni(0, main.m.S.g[0].mano[k]).get("cn", []).size() > 0:
					ci = k
			main._mano(ci)
			main.tav._guerra = []
			await scatta("armada_azioni")
			var g: Dictionary = main.m.S.g[0]
			g.vuole_nave = 1
			g.pend = main.m._decisione(0, "nave")
			main.m.S.ev += 1
			main._cambiato()
			await scatta("armada_nave")
			main.m.rispondi(0, [3])
			g.isola_scelta = ["abitata", "nebbie", "vento", "perduta"]
			g.pend = main.m._decisione(0, "isola")
			main.m.S.ev += 1
			main._cambiato()
			main._mano(1)
			await scatta("armada_isola")
			main.m.rispondi(0, [1])
			main._cambiato()
			main._citta_vista = 0
			main._apri("citta")
			await scatta("armada_citta")
		"babele":
			main.modo = "ia"
			main.scelte.esp = ["torre", "progetti", "leaders"]
			main.scelte.ia = 3
			main.scelte.mer = []
			main._prepara("ia")
			await scatta("babele_prepara")
			main._avvia_partita()
			main._mano(1)
			await scatta("babele_draft")
			while main.m.S.g[0].pend != null and main.m.S.g[0].pend.k in ["babele", "draft"]:
				for i in main.m.S.n:
					if main.m.S.g[i].pend != null:
						main.m.rispondi(i, IA.scegli(main.m, i))
			avanza(1, 2)
			main.m.S.torre = [2, 17, 9]
			main.m.S.g[0].monete = 9
			main._cambiato()
			var ci := -1
			for k in main.m.S.g[0].mano.size():
				if main.m.opzioni(0, main.m.S.g[0].mano[k]).get("cp", []).size() > 0:
					ci = k
			main._mano(ci if ci >= 0 else 0)
			await scatta("babele_azioni")
			main._azione(200, ci if ci >= 0 else 0)
			await scatta("babele_scelta_tessera")
			main._azione(12, 0)
			main._lente("p:" + main.m.S.progetto)
			await scatta("babele_progetto")
			main._chiudi_finestra()
			main._lente("t:17")
			await scatta("babele_tessera")
		"cities":
			main.modo = "ia"
			main.scelte.esp = ["leaders", "cities"]
			main.scelte.ia = 4
			main.scelte.mer = ["petra", "bisanzio", "giza", "rodi", "efeso"]
			main.scelte.lati = "A"
			main._avvia_partita()
			avanza(1, 1)
			main._mano(2)
			await scatta("cities_mano")
			avanza(2, 4)
			var g: Dictionary = main.m.S.g[0]
			g.deve = 3
			g.pend = main.m._decisione(0, "debito")
			main.m.S.ev += 1
			main._cambiato()
			await scatta("cities_debito")
			main.m.rispondi(0, [0])
			main._cambiato()
			avanza(3, 7)
			while not main.m.S.fine:
				for i in main.m.S.n:
					if main.m.S.g[i].pend != null:
						main.m.rispondi(i, IA.scegli(main.m, i))
						break
			main._cambiato()
			await scatta("cities_fine", 60)
			main._apri("punteggio")
			await scatta("cities_punteggio", 400)
		"wonderpack":
			main.modo = "ia"
			main.scelte.esp = ["leaders", "wonderpack"]
			main.scelte.ia = 3
			main.scelte.mer = ["muraglia", "manneken", "abusimbel", "stonehenge"]
			main.scelte.lati = "B"
			main._avvia_partita()
			avanza(1, 3)
			main.m.S.g[0].monete = 12
			main._cambiato()
			main._mano(0)
			await scatta("muraglia")
			main._citta_vista = 1
			main._apri("citta")
			await scatta("manneken_citta")
			main._chiudi_finestra()
			main.scelte.lati = "A"
			main.scelte.mer = ["manneken", "muraglia", "stonehenge", "giza"]
			main._avvia_partita()
			avanza(2, 2)
			main.m.S.g[0].monete = 12
			main._cambiato()
			main._mano(0)
			await scatta("manneken_a")
			avanza(3, 6)
			main._cambiato()
			await scatta("fine_era3")
		"finestre":
			main.modo = "ia"
			main._avvia_partita()
			avanza(3, 2)
			main._citta_vista = 1
			main._apri("citta")
			await scatta("citta")
			main._chiudi_finestra()
			main._lente("pantheon")
			await scatta("lente")
			main._chiudi_finestra()
			main._apri("scarti")
			await scatta("scarti")
			main._apri("diario")
			await scatta("diario")
	quit()
