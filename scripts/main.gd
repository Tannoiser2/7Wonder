extends Control
## Menu, preparazione, partita, giocatori IA, rete (stanza, telefoni, ospiti), tutorial e finestre.

const NOMI_IA := ["Cleopatra", "Cesare", "Nefertiti", "Hammurabi", "Hatshepsut", "Ramses", "Zenobia", "Pericle", "Ipazia", "Salomone", "Platone", "Saffo"]
const BATTUTE := {
	"blu": ["Il popolo ricorderà questo giorno.", "Un monumento degno di me.", "Punti sicuri, signori."],
	"rosso": ["Che i vicini tremino.", "Le mie legioni sono pronte.", "Meglio uno scudo in più."],
	"verde": ["La sapienza è la vera ricchezza.", "Ancora un simbolo e sarà un tris!"],
	"fase": ["La mia meraviglia cresce.", "Un'altra fase: gli dèi approvano."],
	"vende": ["Oro sonante, è sempre utile.", "Questa carta vale più in monete."],
	"viola": ["Una gilda: i vicini lavoreranno per me.", "Gli artigiani della città mi seguiranno."],
	"compra": ["Grazie per le risorse, vicino!", "Pago, ma ne vale la pena."]}

var rete: Rete
var tav: Tavolo
var sfondo: TextureRect
var strato: Control
var suoni := {}
var modo := ""                 # ia, tv, online, ospite, tutorial
var m: Motore
var io := -1
var v := {}
var mia := {}
var inviata := -1
var scelte := {"ia": 3, "liv": 2, "nome": "Stefano", "audio": true, "aiuti": true, "svelta": false, "volto": 1, "lati": "A", "esp": []}
var posti := []
var url_stanza := ""
var errore := ""
var schermata := "menu"
var finestra := ""
var guida: Guida
var salvata := ""
var codice_partita := ""
var consigli := {}
var _quando := {}              # giocatore IA -> ms in cui decide
var _pubblica := 0.0
var _salva := 0.0
var _remoto := 0.0
var _num := -1
var _visto := -1
var _finale_visto := false
var _pag := 0
var _citta_vista := 0
var _finale_t := 0

func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.tema()
	Motore.carica()
	sfondo = TextureRect.new()
	sfondo.texture = UI.img("tavolo.webp")
	sfondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sfondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sfondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(sfondo)
	tav = Tavolo.new()
	add_child(tav)
	tav.visible = false
	tav.mano.connect(_mano)
	tav.azione.connect(_azione)
	tav.paga.connect(func(k, p): tav.pag[k] = int(tav.pag.get(k, 0)) + p; suona("tocca"); _mostra())
	tav.lente.connect(_lente)
	tav.citta.connect(func(i): _citta_vista = i; _apri("citta"))
	tav.comando.connect(_comando)
	strato = Control.new()
	strato.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(strato)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento)
	for n in ["carta", "tocca", "punti", "fine", "turno", "abilita", "moneta"]:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://assets/suoni/%s.wav" % n)
		a.volume_db = -12
		add_child(a)
		suoni[n] = a
	var t := rete.carica("settemeraviglie_scelte")
	var j: Variant = JSON.parse_string(t) if t != "" else null
	if j is Dictionary:
		scelte.merge(Motore.intero(j), true)
	salvata = rete.carica("settemeraviglie_partita")
	resized.connect(_ridisegna)
	var q := rete.parametri()
	if q.has("s"):
		modo = "ospite"
		_entra(str(q.s))
	else:
		_splash()

func suona(n: String) -> void:
	if scelte.audio and suoni.has(n):
		suoni[n].play()
func _dim() -> Vector2:
	return get_viewport_rect().size
func _ridisegna() -> void:
	match schermata:
		"menu": _menu()
		"prepara": _prepara(modo)
		"stanza": _stanza()
		"splash": _splash()
	if schermata == "gioco" and finestra != "":
		_apri(finestra)
func _pagina() -> Control:
	UI.svuota(strato)
	finestra = ""
	tav.visible = false
	strato.mouse_filter = MOUSE_FILTER_IGNORE
	var c := Control.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	return c

# ---------------------------------------------------------------- avvio
## Schermata d'apertura: la copertina e il titolo, poi il menu
func _splash() -> void:
	schermata = "splash"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var nero := ColorRect.new()
	nero.color = UI.NOTTE
	UI.metti(c, nero, Rect2(0, 0, W, H))
	var d := minf(H * .86, W * .5)
	var im := UI.quadro(UI.img("copertina.webp"), Vector2(d, d))
	UI.metti(c, im, Rect2((W - d) / 2, H * .03, d, d))
	var t := UI.testo("Antoine Bauza · edizione digitale in italiano", 30, UI.ORO_CHIARO, UI.font_titoli)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(c, t, Rect2(0, H * .03 + d + 8, W, 44))
	var s := UI.testo("Tocca per cominciare", 24, Color(UI.PAPIRO, .7), UI.font_corsivo)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(c, s, Rect2(0, H - 50, W, 36))
	c.modulate.a = 0
	create_tween().tween_property(c, "modulate:a", 1.0, .9)
	var tw := create_tween().set_loops(6)
	tw.tween_property(s, "modulate:a", .25, .9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "modulate:a", 1.0, .9).set_trans(Tween.TRANS_SINE)
	var b := Button.new()
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(func(): suona("tocca"); _menu())
	UI.metti(c, b, Rect2(0, 0, W, H))
	get_tree().create_timer(4.5).timeout.connect(func():
		if schermata == "splash":
			_menu())

func _menu() -> void:
	schermata = "menu"
	m = null
	guida = null
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var sw := minf(H, W * .50)
	var im := UI.quadro(UI.img("copertina.webp"), Vector2(sw, H), true)
	im.clip_contents = true
	UI.metti(c, im, Rect2(0, 0, sw, H))
	var bordo := ColorRect.new()
	bordo.color = UI.ORO
	UI.metti(c, bordo, Rect2(sw, 0, 4, H))
	var x := sw + W * .035
	var w := W - x - W * .03
	var tt := UI.testo("7 Wonders", int(minf(96.0, w * .14)), UI.ORO_CHIARO, UI.font_deco)
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(c, tt, Rect2(x, 14, w, 112))
	var B := []
	if salvata != "":
		B.append(["Riprendi la partita", "Continua da dove eri rimasto", func(): _riprendi(salvata), "moneta3"])
	B.append(["Tutorial guidato", "Impara giocando: la prima era passo per passo", _avvia_tutorial, "punti"])
	B.append(["Gioca su questo dispositivo", "Scegli i posti: umani, IA di varia forza, anche solo IA", func(): _prepara("ia"), "scudo"])
	B.append(["Tavolo sulla TV", "Lo schermo fa da tavolo, si gioca dai telefoni col QR code", func(): _prepara("tv"), "G"])
	B.append(["Partita online", "Apri una stanza e invita gli amici", func(): _prepara("online"), "P"])
	B.append(["Entra in una stanza", "Con il codice di 4 lettere", _chiedi_stanza, "L"])
	B.append(["Riprendi con il codice", "Da un altro dispositivo, con 6 lettere", _chiedi_codice, "moneta6"])
	B.append(["Regolamento", "Regole complete illustrate, carte e meraviglie", func(): _apri("regole"), "ta"])
	var y := 136.0
	var h := minf(124.0, (H - y - 60) / B.size())
	var primo: Button = null
	for b in B:
		var n := UI.bottone_carta("", b[2], w, 30)
		UI.metti(c, n, Rect2(x, y, w, h - 10))
		if primo == null:
			primo = n
		var hh := h - 10
		var ic := UI.quadro(UI.icona(b[3]), Vector2(hh * .64, hh * .64))
		ic.position = Vector2(16, hh * .18)
		n.add_child(ic)
		UI.metti(n, UI.titolo(b[0], int(hh * .36), UI.BRONZO), Rect2(30 + hh * .66, hh * .06, w - 50 - hh * .6, hh * .50))
		var pt := int(hh * .25)
		while pt > 14 and UI.font_medio.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > w - 60 - hh * .6:
			pt -= 1
		UI.metti(n, UI.testo(b[1], pt, UI.GRIGIO), Rect2(30 + hh * .66, hh * .54, w - 50 - hh * .6, hh * .36))
		y += h
	var au := UI.testo(errore if errore != "" else "Un gioco di Antoine Bauza, illustrato da Miguel Coimbra", 21, UI.ROSSO.lightened(.3) if errore != "" else UI.PAPIRO, UI.font_medio if errore != "" else UI.font_corsivo)
	au.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(c, au, Rect2(x - 10, H - 48, w + 20, 40))
	errore = ""
	primo.grab_focus()

func _prepara(q: String) -> void:
	if q == "ia":
		_prepara_posti()
		return
	modo = q
	schermata = "prepara"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var mx := W * .05
	UI.metti(c, UI.cartiglio({"ia": "Gioca contro la IA", "tv": "Tavolo sulla TV", "online": "Partita online"}[q], Rect2(mx, 24, 760, 96), 54), Rect2(mx, 24, 760, 96))
	# a destra tre meraviglie
	var mw := W * .33
	for k in 3:
		var id: String = ["giza", "rodi", "babilonia"][k] if q == "ia" else (["alessandria", "efeso", "olimpia"][k] if q == "tv" else ["alicarnasso", "giza", "rodi"][k])
		var im := UI.quadro(UI.meraviglia(id, 0), Vector2(mw, mw / Tavolo.RM))
		im.position = Vector2(W * .62, H * .10 + k * (mw / Tavolo.RM + 26))
		c.add_child(im)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.foglio(18, 0))
	var lw := W * .53
	var y := 144.0
	var hp := H - y - 128
	UI.metti(c, p, Rect2(mx, y, lw, hp))
	var R := []
	if q == "ia":
		R.append(["Quanti avversari?", "ia"])
	R.append(["Quanto sono bravi i giocatori artificiali?", "liv"])
	R.append(["Lato delle meraviglie", "lati"])
	R.append(["Espansioni", "esp"])
	if q != "tv":
		R.append(["Come ti chiami?", "nome"])
		R.append(["Scegli il tuo ritratto", "volto"])
	else:
		R.append(["I nomi si scrivono sui telefoni. Si gioca da 3 a 7: i posti vuoti si possono dare alla IA.", ""])
	var rh := minf(hp / (R.size() + .5), 172.0)
	var yy := (hp - rh * (R.size() + .5)) / 2
	for z in R:
		if z[1] == "":
			UI.metti(p, UI.paragrafo(z[0], lw - 80, 28), Rect2(40, yy + 10, lw - 80, rh))
			yy += rh
			continue
		UI.metti(p, UI.titolo(z[0], 30, UI.BRONZO), Rect2(40, yy + 4, lw - 80, 44))
		var by := yy + 54
		var bh := minf(70.0, rh - 66)
		match z[1]:
			"ia":
				for k in range(2, 7):
					UI.metti(p, UI.bottone_carta(str(k), func():
						scelte.ia = k
						_prepara(modo), 86, 34, scelte.ia == k), Rect2(40 + (k - 2) * 100, by, 86, bh))
			"liv":
				var D := ["Facile", "Normale", "Esperto"]
				for k in 3:
					UI.metti(p, UI.bottone_carta(D[k], func():
						scelte.liv = k + 1
						_prepara(modo), 200, 28, scelte.liv == k + 1), Rect2(40 + k * 214, by, 200, bh))
			"lati":
				var D := [["Lato A", "A"], ["Lato B", "B"], ["A caso", "caso"]]
				for k in 3:
					UI.metti(p, UI.bottone_carta(D[k][0], func():
						scelte.lati = D[k][1]
						_prepara(modo), 200, 28, scelte.lati == D[k][1]), Rect2(40 + k * 214, by, 200, bh))
			"esp":
				# le espansioni attive sono i pulsanti scuri; se non stanno in una riga vanno su due
				var D := [["Leaders", "leaders"], ["Cities", "cities"], ["Wonder Pack", "wonderpack"], ["Torre di Babele", "torre"], ["Grandi progetti", "progetti"], ["Armada", "armada"]]
				var larg := []
				var tot := 0.0
				for z2 in D:
					var w2 := UI.larghezza(z2[0], 24, UI.font_titoli) + 40
					larg.append(w2)
					tot += w2 + 12
				var due := tot > lw - 80
				var hb := bh if not due else (rh * 1.5 - 62) / 2.0 - 4
				var xb := 40.0
				var yb := by
				for k in D.size():
					if due and xb + larg[k] > lw - 40:
						xb = 40.0
						yb += hb + 8
					var att: bool = scelte.esp.has(D[k][1])
					UI.metti(p, UI.bottone_carta(D[k][0], func():
						if scelte.esp.has(D[k][1]):
							scelte.esp.erase(D[k][1])
						else:
							scelte.esp.append(D[k][1])
						_prepara(modo), larg[k], 24, att), Rect2(xb, yb, larg[k], hb))
					xb += larg[k] + 12
				if due:
					yy += rh * .5
			"nome":
				var e := _campo("Il tuo nome", scelte.nome, 14, 32)
				e.text_changed.connect(func(t): scelte.nome = t)
				UI.metti(p, e, Rect2(40, by, minf(560, lw - 80), bh))
			"volto":
				var d := minf(bh + 6, (lw - 80) / 12 - 6)
				for k in 12:
					var b := Button.new()
					for s in ["normal", "hover", "pressed", "focus"]:
						b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
					b.pressed.connect(func():
						scelte.volto = k
						_prepara(modo))
					UI.metti(p, b, Rect2(40 + k * (d + 6), by - 2, d, d))
					var vo := UI.quadro(UI.img("volti/%d.webp" % k), Vector2(d, d))
					vo.modulate.a = 1.0 if scelte.volto == k else .45
					b.add_child(vo)
					if scelte.volto == k:
						var f := Panel.new()
						f.mouse_filter = MOUSE_FILTER_IGNORE
						f.add_theme_stylebox_override("panel", UI.riquadro(Color(0, 0, 0, 0), UI.ROSSO, 4, 4, 0))
						UI.metti(b, f, Rect2(-3, -3, d + 6, d + 6))
		yy += rh
	var by := H - 106
	UI.metti(c, UI.bottone_carta("Indietro", _menu, 220, 28), Rect2(mx, by, 220, 76))
	var g := UI.bottone("Si comincia" if q == "ia" else "Apri la stanza", func(): _comincia(), 380, 34)
	UI.metti(c, g, Rect2(mx + lw - 380, by, 380, 76))
	g.grab_focus()
## I posti al tavolo su questo dispositivo: nome e tipo (Umano, IA con la sua forza, Nessuno).
## 7 Wonders non ha un BOT ufficiale per queste partite, quindi la scelta BOT non c'è.
const TIPI_POSTO := [["Umano", "umano", 0], ["Facile", "ia", 1], ["Normale", "ia", 2], ["Esperta", "ia", 3], ["Nessuno", "nessuno", 0]]
const MAX_POSTI := 7

func _posti_predefiniti() -> Array:
	var L := []
	var V := range(12).filter(func(x): return x != scelte.volto)
	for k in MAX_POSTI:
		if k == 0:
			L.append({"nome": scelte.nome, "tipo": "umano", "liv": 2, "volto": scelte.volto})
		else:
			L.append({"nome": NOMI_IA[V[k - 1]], "tipo": "ia" if k <= scelte.ia else "nessuno", "liv": scelte.liv, "volto": V[k - 1]})
	return L

func _prepara_posti() -> void:
	modo = "ia"
	schermata = "prepara"
	if not scelte.has("posti") or scelte.posti.size() != MAX_POSTI:
		scelte.posti = _posti_predefiniti()
	var P: Array = scelte.posti
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var mx := W * .04
	UI.metti(c, UI.cartiglio("Gioca su questo dispositivo", Rect2(mx, 18, 880, 90), 50), Rect2(mx, 18, 880, 90))
	var pw := W - mx * 2
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.foglio(18, 0))
	var y0 := 122.0
	var hp := H - y0 - 122
	UI.metti(c, p, Rect2(mx, y0, pw, hp))
	var lw := minf(pw * .64, 1220.0)
	UI.metti(p, UI.titolo("I posti al tavolo", 32), Rect2(30, 12, lw * .45, 46))
	var attivi := P.filter(func(x): return x.tipo != "nessuno").size()
	var umani := P.filter(func(x): return x.tipo == "umano").size()
	var nota := "%d giocatori" % attivi
	if attivi < 3:
		nota = "Servono almeno 3 giocatori"
	elif umani == 0:
		nota += ": partita di sole IA, tu guardi"
	elif umani > 1:
		nota += ": %d umani si passano il dispositivo" % umani
	var ln := UI.testo(nota, 22, UI.ROSSO if attivi < 3 else UI.GRIGIO, UI.font_corsivo)
	ln.clip_text = true
	UI.metti(p, ln, Rect2(lw * .45, 18, lw * .53, 36))
	var rh := minf(100.0, (hp - 100) / float(MAX_POSTI))
	var bh := rh - 14
	var nw := clampf(lw * .24, 180, 300)
	var tx := 30 + bh + 12 + nw + 14
	var tw := (lw - tx - 20) / 5.0 - 8
	# sopra le tre forze dell'IA un'unica intestazione
	var ia_l := UI.testo("Intelligenza artificiale", 20, UI.GRIGIO, UI.font_corsivo)
	ia_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, ia_l, Rect2(tx + tw + 8, 60, tw * 3 + 16, 26))
	for k in MAX_POSTI:
		var x: Dictionary = P[k]
		var y := 90 + k * rh
		var vuoto: bool = x.tipo == "nessuno"
		var sb := Button.new()
		for st in ["normal", "hover", "pressed", "focus"]:
			sb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		sb.tooltip_text = "Cambia ritratto"
		sb.pressed.connect(func():
			var usati := P.map(func(z): return int(z.volto))
			var nv := (int(x.volto) + 1) % 12
			while usati.has(nv) and nv != int(x.volto):
				nv = (nv + 1) % 12
			x.volto = nv
			_prepara_posti())
		UI.metti(p, sb, Rect2(30, y, bh, bh))
		var vo := UI.quadro(UI.img("volti/%d.webp" % (int(x.volto) % 12)), Vector2(bh, bh))
		vo.modulate.a = .35 if vuoto else 1.0
		sb.add_child(vo)
		var e := _campo("Nome", x.nome, 14, int(clampf(bh * .4, 18, 28)))
		e.editable = not vuoto
		e.text_changed.connect(func(t): x.nome = t)
		UI.metti(p, e, Rect2(30 + bh + 12, y, nw, bh))
		for j in 5:
			var T: Array = TIPI_POSTO[j]
			var acceso: bool = x.tipo == T[1] and (T[1] != "ia" or int(x.liv) == T[2])
			var b := UI.bottone_carta(T[0], func():
				x.tipo = T[1]
				if T[1] == "ia":
					x.liv = T[2]
				_prepara_posti(), tw, int(clampf(bh * .32, 15, 22)), acceso)
			UI.metti(p, b, Rect2(tx + j * (tw + 8), y, tw, bh))
	# a destra: lato delle meraviglie ed espansioni
	var rx := lw + 16
	var rw := pw - rx - 26
	var yy := 12.0
	UI.metti(p, UI.titolo("Lato delle meraviglie", 28), Rect2(rx, yy, rw, 42))
	yy += 48
	var D := [["Lato A", "A"], ["Lato B", "B"], ["A caso", "caso"]]
	var bw := (rw - 16) / 3
	for k in 3:
		UI.metti(p, UI.bottone_carta(D[k][0], func():
			scelte.lati = D[k][1]
			_prepara_posti(), bw, 22, scelte.lati == D[k][1]), Rect2(rx + k * (bw + 8), yy, bw, 58))
	yy += 76
	UI.metti(p, UI.titolo("Espansioni", 28), Rect2(rx, yy, rw, 42))
	yy += 48
	var E := [["Leaders", "leaders"], ["Cities", "cities"], ["Wonder Pack", "wonderpack"], ["Torre di Babele", "torre"], ["Grandi progetti", "progetti"], ["Armada", "armada"]]
	var ew := (rw - 8) / 2
	for k in E.size():
		var att: bool = scelte.esp.has(E[k][1])
		UI.metti(p, UI.bottone_carta(E[k][0], func():
			if scelte.esp.has(E[k][1]):
				scelte.esp.erase(E[k][1])
			else:
				scelte.esp.append(E[k][1])
			_prepara_posti(), ew, 22, att), Rect2(rx + (k % 2) * (ew + 8), yy + (k / 2) * 66, ew, 58))
	yy += 3 * 66 + 14
	var mh := hp - yy - 20
	if mh > 120:
		var mw := minf(rw, mh * Tavolo.RM)
		var im := UI.quadro(UI.meraviglia("giza", 0), Vector2(mw, mw / Tavolo.RM))
		im.position = Vector2(rx + (rw - mw) / 2, yy)
		p.add_child(im)
	var by := H - 100
	UI.metti(c, UI.bottone_carta("Indietro", func():
		_salva_scelte()
		_menu(), 220, 28), Rect2(mx, by, 220, 76))
	UI.metti(c, UI.bottone_carta("Posti come all'inizio", func():
		scelte.posti = _posti_predefiniti()
		_prepara_posti(), 340, 24), Rect2(mx + 240, by, 340, 76))
	var g := UI.bottone("Si comincia", func(): _comincia(), 380, 34)
	g.disabled = attivi < 3
	UI.metti(c, g, Rect2(W - mx - 380, by, 380, 76))

func _campo(ph: String, t: String, n: int, px: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.max_length = n
	e.placeholder_text = ph
	e.add_theme_font_override("font", UI.font_medio)
	e.add_theme_font_size_override("font_size", px)
	e.add_theme_color_override("font_color", UI.INCHIOSTRO)
	e.add_theme_color_override("caret_color", UI.ROSSO)
	e.add_theme_color_override("font_placeholder_color", Color(UI.GRIGIO, .5))
	e.add_theme_stylebox_override("normal", UI.riquadro(Color.WHITE, UI.BRONZO, 3, 10, 12))
	e.add_theme_stylebox_override("focus", UI.riquadro(Color(1, 1, 1, 0), UI.ROSSO, 4, 10, 12))
	return e
func _salva_scelte() -> void:
	rete.salva("settemeraviglie_scelte", JSON.stringify(scelte))
func _comincia() -> void:
	if modo == "ia":
		var u = scelte.posti.filter(func(x): return x.tipo == "umano")
		if not u.is_empty():
			scelte.nome = u[0].nome
			scelte.volto = int(u[0].volto)
	if scelte.nome.strip_edges() == "":
		scelte.nome = "Giocatore"
	_salva_scelte()
	posti = []
	if modo == "ia":
		_avvia_partita()
		return
	if not rete.web:
		errore = "Stanze e telefoni funzionano nella versione web"
		_menu()
		return
	errore = ""
	url_stanza = ""
	rete.avvia("")
	_stanza()

# ---------------------------------------------------------------- stanza
func _stanza() -> void:
	schermata = "stanza"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	if modo == "ospite":
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", UI.foglio(20, 0))
		var d := minf(H * .45, 460.0)
		UI.metti(c, UI.quadro(UI.img("copertina.webp"), Vector2(d, d)), Rect2(W / 2 - d / 2, H / 2 - d - 40, d, d))
		UI.metti(c, p, Rect2(W / 2 - 500, H / 2 - 10, 1000, 260))
		var t := UI.testo("Stanza %s" % rete.codice if rete.codice != "" else "Mi collego...", 64, UI.INCHIOSTRO, UI.font_titoli)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(p, t, Rect2(20, 34, 960, 84))
		var l := UI.testo(errore if errore != "" else "Si comincia quando chi ospita dà il via", 30, UI.ROSSO if errore != "" else UI.INCHIOSTRO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(p, l, Rect2(20, 140, 960, 60))
		UI.metti(c, UI.bottone_carta("Esci", func():
			rete.chiudi()
			_menu(), 200, 28), Rect2(30, H - 100, 200, 70))
		return
	var mx := W * .05
	var lato := minf(H - 400, W * .30)
	var fp := Panel.new()
	fp.add_theme_stylebox_override("panel", UI.foglio(16, 0, Color.WHITE))
	UI.metti(c, fp, Rect2(mx, 120, lato, lato))
	UI.metti(c, UI.cartiglio("Inquadra e gioca", Rect2(mx, 24, lato, 80), 40), Rect2(mx, 24, lato, 80))
	var q := QR.new()
	q.dati = rete.qr(url_stanza) if url_stanza != "" else ""
	UI.metti(c, q, Rect2(mx + 12, 132, lato - 24, lato - 24))
	var co := UI.testo(" ".join(rete.codice.split("")) if rete.codice != "" else "...", 96, UI.ORO_CHIARO, UI.font_titoli)
	co.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(c, co, Rect2(mx, 126 + lato, lato, 110))
	UI.metti(c, UI.paragrafo("Inquadra il codice col telefono, oppure apri il gioco e scrivi le 4 lettere.", lato + 40, 25, UI.PAPIRO), Rect2(mx - 10, 236 + lato, lato + 40, 80))
	var x := mx + lato + W * .05
	var w := W - x - mx
	UI.metti(c, UI.cartiglio("Le civiltà al tavolo", Rect2(x, 24, minf(w, 700), 80), 44), Rect2(x, 24, minf(w, 700), 80))
	var L := _giocatori_stanza()
	var rh := minf(98.0, (H - 330) / 7)
	for k in 7:
		var pieno := k < L.size()
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", UI.foglio(12, 0) if pieno else UI.riquadro(Color(UI.PAPIRO, .18), Color(UI.PAPIRO, .25), 2, 12, 0))
		UI.metti(c, p, Rect2(x, 124 + k * rh, w, rh - 10))
		if pieno:
			var vo := UI.quadro(UI.img("volti/%d.webp" % (int(L[k].get("volto", k)) % 12)), Vector2(rh - 26, rh - 26))
			vo.position = Vector2(10, 8)
			p.add_child(vo)
		UI.metti(p, UI.titolo(L[k].nome if pieno else "Posto libero", int(rh * .36), UI.INCHIOSTRO if pieno else Color(UI.PAPIRO, .45)), Rect2(rh + 4, 0, w - rh - 380, rh - 12))
		if pieno and L[k].get("ia", false):
			UI.metti(p, UI.bottone_carta("Togli", func():
				posti.erase(L[k])
				_stanza(), 130, 22), Rect2(w - 146, 10, 130, rh - 30))
			# la forza di ogni giocatore IA: toccando cambia
			var lv := int(L[k].get("liv", scelte.liv))
			UI.metti(p, UI.bottone_carta("IA " + ["facile", "normale", "esperta"][clampi(lv, 1, 3) - 1], func():
				L[k].liv = lv % 3 + 1
				_stanza(), 200, 22, true), Rect2(w - 360, 10, 200, rh - 30))
	var y := 124 + 7 * rh + 4
	var ba := UI.bottone_carta("Aggiungi un giocatore IA", func():
		if _giocatori_stanza().size() < 7:
			var n := _volto_libero()
			posti.append({"uid": "", "nome": NOMI_IA[n], "ia": true, "volto": n, "liv": scelte.liv})
			_stanza(), 440, 26)
	ba.disabled = L.size() >= 7
	UI.metti(c, ba, Rect2(x, y, 440, 64))
	var g := UI.bottone("Si comincia", _avvia_partita, 360, 34)
	g.disabled = L.size() < 3 or rete.codice == ""
	UI.metti(c, g, Rect2(W - mx - 360, H - 96, 360, 76))
	UI.metti(c, UI.bottone_carta("Chiudi la stanza", func():
		rete.chiudi()
		_menu(), 280, 26), Rect2(x, H - 96, 280, 76))
	if errore != "":
		UI.metti(c, UI.testo(errore, 24, UI.ROSSO.lightened(.3)), Rect2(x, H - 136, w, 34))
	(g if not g.disabled else ba).grab_focus()
func _volto_libero() -> int:
	var usati := _giocatori_stanza().map(func(p): return int(p.get("volto", -1)))
	var L := range(12).filter(func(k): return not usati.has(k))
	return L.pick_random() if L.size() > 0 else randi() % 12
func _giocatori_stanza() -> Array:
	var L := []
	if modo == "online":
		L.append({"uid": "io", "nome": scelte.nome, "volto": scelte.volto})
	return L + posti

func _avvia_partita() -> void:
	var gg := []
	if modo == "ia":
		if not scelte.has("posti") or scelte.posti.size() != _posti_predefiniti().size():
			scelte.posti = _posti_predefiniti()
		var nu := 0
		for x in scelte.posti:
			if x.tipo == "nessuno":
				continue
			var nome: String = str(x.nome).strip_edges()
			if nome == "":
				nome = "Giocatore %d" % (gg.size() + 1)
			if x.tipo == "umano":
				gg.append({"uid": "io" if nu == 0 else "io%d" % (nu + 1), "nome": nome, "col": gg.size(), "volto": int(x.volto)})
				nu += 1
			else:
				gg.append({"nome": nome, "ia": true, "liv": int(x.liv), "col": gg.size(), "volto": int(x.volto)})
	else:
		for p in _giocatori_stanza():
			gg.append({"uid": p.uid, "nome": p.nome, "ia": p.get("ia", false), "liv": int(p.get("liv", scelte.liv)), "col": gg.size(), "volto": p.get("volto", gg.size())})
	guida = null
	m = Motore.new()
	m.nuova(gg, {"lati": scelte.lati, "esp": scelte.esp.duplicate(), "mer": scelte.get("mer", [])})
	_nuovo_codice()
	_entra_gioco()
func _avvia_tutorial() -> void:
	modo = "tutorial"
	guida = Guida.new()
	m = Motore.new()
	var vt: int = scelte.volto
	m.nuova([{"uid": "io", "nome": scelte.nome, "col": 0, "volto": vt}, {"nome": "Cleopatra", "ia": true, "liv": 2, "col": 1, "volto": 0 if vt != 0 else 2},
		{"nome": "Cesare", "ia": true, "liv": 2, "col": 2, "volto": 1 if vt != 1 else 3}], Guida.opzioni())
	_nuovo_codice()
	_entra_gioco()
func _nuovo_codice() -> void:
	codice_partita = ""
	for k in 6:
		codice_partita += "ABCDEFGHJKLMNPQRSTUVWXYZ"[randi() % 24]
func _entra_gioco() -> void:
	_confermato = ""
	_sipario_per = ""
	schermata = "gioco"
	finestra = ""
	UI.svuota(strato)
	tav.azzera()
	tav.visible = true
	tav.tv = modo == "tv"
	tav.aiuti = scelte.aiuti
	consigli = {}
	_quando = {}
	_num = -1
	inviata = -1
	_visto = -1
	_finale_visto = false
	_cambiato()

# ---------------------------------------------------------------- partita
func _cambiato() -> void:
	v = Vista.fai(m)
	for u in consigli:
		if v.mani.has(u) and v.mani[u].pend != null and v.mani[u].pend.nd == consigli[u].nd:
			v.mani[u].cons = consigli[u]
	_pubblica = .10
	_salva = .6
	_aggiorna()
var _confermato := ""
var _sipario_per := ""

## Su questo dispositivo possono giocare più umani (si passano il dispositivo) o nessuno (solo IA)
func _chiave_locale() -> String:
	var locali := []
	for u in v.mani:
		if str(u).begins_with("io"):
			locali.append(u)
	locali.sort()
	if locali.is_empty():
		return "-"
	if locali.size() == 1:
		return locali[0]
	if v.fine:
		return _confermato if _confermato != "" else locali[0]
	# chi ha ancora da decidere (in 7 Wonders si sceglie tutti insieme: uno alla volta)
	var tocca := ""
	if locali.has(_confermato) and v.mani[_confermato].get("pend") != null:
		tocca = _confermato
	else:
		for u in locali:
			if v.mani[u].get("pend") != null:
				tocca = u
				break
	if tocca == "":
		return "-"
	if tocca != _confermato:
		if _sipario_per != tocca:
			_sipario_per = tocca
			_sipario.call_deferred(v.g[int(v.mani[tocca].i)].nome, tocca)
		return "-"
	return tocca

func _sipario(nome: String, u: String) -> void:
	if schermata != "gioco" or _confermato == u:
		return
	finestra = "sipario"
	var c := _velo()
	c.color = Color(0.06, 0.05, 0.04, .97)
	strato.mouse_filter = MOUSE_FILTER_STOP
	var W := _dim().x
	var H := _dim().y
	var p := _foglio_finestra(c, Rect2(W / 2 - 480, H / 2 - 220, 960, 440))
	var t := UI.titolo("Tocca a %s" % nome, 56, UI.ROSSO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, t, Rect2(20, 40, 920, 90))
	var l := UI.paragrafo("Passa il dispositivo a %s. La sua mano comparirà quando tocca il pulsante." % nome, 820, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, l, Rect2(70, 150, 820, 120))
	var b := UI.bottone("Sono %s: mostra la mia mano" % nome, func():
		_confermato = u
		_chiudi_finestra()
		_aggiorna(), 700, 30)
	UI.metti(p, b, Rect2(130, 300, 700, 90))
	b.grab_focus()

func _aggiorna() -> void:
	var chiave := "io" if modo in ["online", "tutorial"] else (rete.uid if modo == "ospite" else "-")
	if modo == "ia":
		chiave = _chiave_locale()
	mia = v.mani.get(chiave, {})
	io = int(mia.get("i", -1))
	var nd: int = int(mia.pend.nd) if mia.get("pend") != null else -1
	if nd != _num:
		tav.sel = -1
		tav.pag = {}
		tav.consiglio = ""
		tav.cons_mossa = []
		_num = nd
		if nd >= 0:
			suona("turno")
	if v.n != _visto:
		if _visto >= 0 and not v.fine:
			suona("carta")
		_visto = v.n
	_mostra()
	if v.fine and not _finale_visto:
		_finale_visto = true
		_finale_t = Time.get_ticks_msec()
		get_tree().create_timer(5.6).timeout.connect(func():
			if schermata == "gioco" and v.get("fine", false) and finestra == "":
				suona("fine")
				_apri("punteggio"))
func _mostra() -> void:
	if guida != null:
		tav.guida = guida.per_tavolo(m, io) if not v.fine else {}
		if guida.libero() and mia.get("pend") != null and tav.cons_mossa.is_empty():
			_consiglia()
	tav.mostra(v, io, mia, _num >= 0 and _num == inviata)
func _mio_turno() -> bool:
	return mia.get("pend") != null and _num != inviata
func _mano(k: int) -> void:
	if not _mio_turno():
		return
	suona("tocca")
	tav.sel = -1 if tav.sel == k else k
	tav.tess_k = -1
	_mostra()
func _azione(tipo: int, k: int) -> void:
	if not _mio_turno():
		return
	var d: Dictionary = mia.pend
	if tipo in [5, 6, 7, 8, 9, 10, 13, 14]:
		_invia([k])
		return
	if tipo >= 500:
		var o5: Dictionary = mia.opz[k]
		var p5: Array = o5.ff[tipo - 500][3][0]
		_invia([1, k, p5[0], p5[1], p5[2], tipo - 500, 0, 1])
		return
	if tipo == 400:
		var p4: Array = mia.opz[k].cn[0]
		_invia([0, k, p4[0], p4[1], p4[2], 0, 0, 1])
		return
	if tipo == 401:
		var p6: Array = mia.opz[k].on[0]
		_invia([3, k, p6[0], p6[1], p6[2], 0, 0, 1])
		return
	if tipo == 402:
		_invia([2, k, 1])
		return
	if tipo >= 300:
		var oc: Dictionary = mia.opz[k]
		var pc: Array = oc.cp[0]
		_invia([0, k, pc[0], pc[1], pc[2], 0, 1])
		return
	if tipo == 200:
		tav.tess_k = k
		_mostra()
		return
	if tipo == 11:
		var kk: int = tav.tess_k
		tav.tess_k = -1
		_invia([4, kk, k])
		return
	if tipo == 12:
		tav.tess_k = -1
		_mostra()
		return
	var fq := 0
	if tipo >= 100:
		fq = tipo - 100
		tipo = 1
	if guida != null and not guida.permesso(tipo, k, mia):
		tav.consiglio = guida.rimprovero()
		suona("tocca")
		_mostra()
		return
	var o: Dictionary = mia.opz[k]
	var p := [0, 0, 0]
	if tipo == 0 and o.c.size() > 0:
		p = o.c[clampi(int(tav.pag.get(k, 0)) % maxi(o.c.size(), 1), 0, o.c.size() - 1)]
	elif tipo == 1 and o.get("ff", []).size() > fq:
		p = o.ff[fq][1][0]
	elif tipo == 1 and o.f.size() > 0:
		p = o.f[0]
	_invia([tipo, k, p[0], p[1], p[2] if p.size() > 2 else 0, fq])
func _invia(sc: Array) -> void:
	tav.tess_k = -1
	var d: Variant = mia.get("pend")
	if d == null:
		return
	suona("carta")
	if modo == "ospite":
		inviata = int(d.nd)
		rete.azione("a", {"nd": d.nd, "sc": sc})
		_mostra()
		return
	if m.rispondi(io, sc):
		inviata = int(d.nd)
		if guida != null:
			guida.fatto(m)
		_cambiato()
func _consiglia() -> void:
	if io < 0 or mia.get("pend") == null:
		return
	var q := Vista.motore(v, io, mia.get("mano", []), mia.pend, mia.get("capi", []), mia)
	var r := IA.scegli(q, io) if q.S.g[io].pend != null else []
	if r.is_empty():
		return
	tav.cons_mossa = r
	tav.consiglio = IA.perche(q, io, r)
func _comando(q: String) -> void:
	match q:
		"consiglio":
			_consiglia()
			var pk: String = mia.get("pend", {}).get("k", "")
			if tav.cons_mossa.size() > 1 and pk != "scarti":
				tav.sel = tav.cons_mossa[1]
			elif pk in ["draft", "recluta", "mummia", "babele", "isola"]:
				tav.sel = tav.cons_mossa[0]
			suona("tocca")
			_mostra()
		"guida":
			if guida != null:
				guida.avanti()
				suona("tocca")
				_mostra()
		"fine_replay":
			tav.ferma_replay()
			_apri("punteggio")
		_:
			_apri(q)

func _ritmo(s: float) -> float:
	return s * (.45 if scelte.svelta else 1.0)
func _process(dt: float) -> void:
	if m == null or schermata != "gioco" or modo == "ospite":
		return
	if _pubblica > 0:
		_pubblica -= dt
		if _pubblica <= 0 and modo in ["tv", "online"]:
			rete.stato(v)
	if _salva > 0:
		_salva -= dt
		if _salva <= 0:
			_scrivi_salvataggio()
	if _remoto > 0:
		_remoto -= dt
		if _remoto <= 0 and rete.web and salvata != "":
			rete.salva_campionato(codice_partita, salvata)
	if m.S.fine or finestra == "regole":
		return
	if guida != null and guida.ferma():
		return
	_lavora_ia()
func _lavora_ia() -> void:
	var ora := Time.get_ticks_msec()
	for i in m.S.n:
		var g: Dictionary = m.S.g[i]
		if not g.ia or g.pend == null:
			_quando.erase(i)
			continue
		var chiave := "%d" % g.pend.nd
		if not _quando.has(i) or _quando[i][0] != chiave:
			# le IA ci pensano un po', ognuna con i suoi tempi
			var att := randf_range(.9, 2.6) if g.pend.k == "carta" else 1.3
			if m.S.turno == 1 and g.pend.k == "carta":
				att += 1.2
			_quando[i] = [chiave, ora + int(_ritmo(att) * 1000)]
			continue
		if ora >= int(_quando[i][1]):
			_quando.erase(i)
			_gioca_ia(i)
			return
func _gioca_ia(i: int) -> void:
	var g: Dictionary = m.S.g[i]
	var d: Dictionary = g.pend
	var r: Array = []
	if guida != null:
		r = guida.copione(m, i)
	if r.is_empty():
		r = IA.scegli(m, i)
	var tipo := ""
	if d.k == "carta" and r.size() > 1:
		var id: String = g.mano[r[1]]
		match int(r[0]):
			1: tipo = "fase"
			2: tipo = "vende"
			0:
				var c: String = Motore.C[id].col
				if r[2] + r[3] > 2: tipo = "compra"
				elif c in ["blu", "rosso", "verde", "viola"]: tipo = c
	if not m.rispondi(i, r):
		m.rispondi(i, IA.scegli(m, i))
	if modo != "tutorial" and tipo != "" and randf() < .16 and not m.S.fine:
		tav.frase[i] = [BATTUTE[tipo][randi() % BATTUTE[tipo].size()], Time.get_ticks_msec() + 3200]
	_cambiato()

func _scrivi_salvataggio() -> void:
	if modo == "tutorial":
		return
	if m.S.fine:
		salvata = ""
		rete.salva("settemeraviglie_partita", "")
		return
	salvata = JSON.stringify({"S": m.S, "modo": modo, "codice": codice_partita, "stanza": rete.codice})
	rete.salva("settemeraviglie_partita", salvata)
	if _remoto <= 0:
		_remoto = 4.0
func _riprendi(j: String) -> void:
	var d: Variant = JSON.parse_string(j) if j != "" else null
	if not d is Dictionary or not d.has("S"):
		errore = "Non trovo questa partita"
		salvata = ""
		_menu()
		return
	guida = null
	m = Motore.new()
	m.S = Motore.intero(d.S)
	modo = d.modo
	codice_partita = d.codice
	if modo in ["tv", "online"] and rete.web:
		rete.avvia(d.get("stanza", ""))
	_entra_gioco()

# ---------------------------------------------------------------- rete
func _chiedi_stanza() -> void:
	_domanda("Entra in una stanza", "4 lettere", 4, func(t):
		modo = "ospite"
		_domanda("Come ti chiami?", "Il tuo nome", 14, func(nome):
			scelte.nome = nome
			_salva_scelte()
			_entra(t), scelte.nome))
func _chiedi_codice() -> void:
	_domanda("Riprendi una partita", "6 lettere", 6, func(t):
		if not rete.web:
			errore = "I codici funzionano nella versione web"
		else:
			rete.chiedi_campionato(t.to_upper())
			errore = "Cerco la partita..."
		_menu())
func _domanda(t: String, ph: String, n: int, f: Callable, gia := "") -> void:
	var c := _pagina()
	schermata = "domanda"
	var W := _dim().x
	var H := _dim().y
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.foglio(20, 0))
	UI.metti(c, p, Rect2(W / 2 - 400, H / 2 - 210, 800, 420))
	UI.metti(p, UI.titolo(t, 46), Rect2(50, 34, 700, 70))
	var e := _campo(ph, gia, n, 54)
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if n < 10:
		e.add_theme_font_override("font", UI.font_grasso)
		e.text_changed.connect(func(x):
			var q := e.caret_column
			e.text = x.to_upper()
			e.caret_column = q)
	UI.metti(p, e, Rect2(50, 130, 700, 110))
	UI.metti(p, UI.bottone_carta("Indietro", _menu, 260, 28), Rect2(50, 294, 260, 76))
	var ok := func():
		if e.text.length() == n or (n > 10 and e.text.strip_edges() != ""):
			f.call(e.text.strip_edges())
	UI.metti(p, UI.bottone("Vai", ok, 400, 32), Rect2(350, 294, 400, 76))
	e.text_submitted.connect(func(_x): ok.call())
	e.grab_focus()
func _entra(cod: String) -> void:
	if not rete.web:
		errore = "Le stanze funzionano nella versione web"
		_menu()
		return
	errore = ""
	m = null
	rete.entra(cod, scelte.nome, scelte.volto)
	_stanza()
func _volto_di(e: Dictionary, altro: int) -> int:
	var n := int(e.get("volto", -1)) if e.get("volto") != null else -1
	return n if n >= 0 and n < 12 else altro
func _evento(e: Dictionary) -> void:
	match e.get("e", ""):
		"stanza":
			url_stanza = rete.url
			if schermata == "stanza":
				_stanza()
			elif schermata == "gioco":
				rete.stato(v)
		"dentro":
			if schermata == "stanza":
				_stanza()
		"entra":
			var u: String = e.uid
			if m != null and schermata == "gioco":
				rete.stato(v)
				return
			for p in posti:
				if p.uid == u:
					p.nome = str(e.nome).substr(0, 14)
					p.volto = _volto_di(e, p.volto)
					_stanza()
					return
			if schermata == "stanza" and _giocatori_stanza().size() < 7:
				posti.append({"uid": u, "nome": str(e.nome).substr(0, 14), "volto": _volto_di(e, _volto_libero())})
				suona("punti")
				_stanza()
		"esce":
			if schermata == "stanza":
				posti = posti.filter(func(p): return p.uid != e.uid)
				_stanza()
		"azione":
			var p: Variant = JSON.parse_string(str(e.get("p", "")))
			if m == null or not p is Dictionary or schermata != "gioco":
				return
			p = Motore.intero(p)
			if e.k == "a" and p.get("sc") is Array:
				for i in m.S.g.size():
					var g: Dictionary = m.S.g[i]
					if g.uid == e.uid and g.uid != "" and g.pend != null and g.pend.nd == p.get("nd"):
						if m.rispondi(i, p.sc):
							_cambiato()
						return
			elif e.k == "cons":
				for i in m.S.g.size():
					var g: Dictionary = m.S.g[i]
					if g.uid == e.uid and g.uid != "" and g.pend != null:
						var l: int = g.liv
						g.liv = 3
						var r := IA.scegli(m, i)
						g.liv = l
						consigli[g.uid] = {"nd": g.pend.nd, "r": r, "t": IA.perche(m, i, r)}
						_cambiato()
						return
			elif e.k == "posto":
				if m.S.g.any(func(g): return g.uid == e.uid) or not p.get("i") is int or p.i < 0 or p.i >= m.S.g.size():
					return
				var g: Dictionary = m.S.g[p.i]
				if g.ia:
					g.ia = false
					g.uid = e.uid
					g.nome = str(p.get("nome", g.nome)).substr(0, 14)
					_cambiato()
		"stato":
			var d: Variant = JSON.parse_string(str(e.j))
			if modo != "ospite" or not d is Dictionary:
				return
			d = Motore.intero(d)
			if d.has("attesa"):
				_stanza()
				return
			v = d
			if schermata != "gioco":
				schermata = "gioco"
				finestra = ""
				UI.svuota(strato)
				tav.azzera()
				tav.visible = true
				tav.tv = false
				tav.aiuti = scelte.aiuti
				_num = -1
				inviata = -1
				_visto = -1
				_finale_visto = false
			if not v.fine:
				_finale_visto = false
			_aggiorna()
		"campionato":
			if schermata == "menu":
				if e.get("dati", "") == "":
					errore = "Nessuna partita con il codice %s" % e.get("codice", "")
					_menu()
				else:
					_riprendi(e.dati)
		"errore":
			errore = str(e.get("msg", ""))
			if modo == "ospite":
				_menu()
			elif schermata == "stanza":
				errore = "Non riesco a collegarmi: " + errore
				_stanza()

# ---------------------------------------------------------------- finestre
func _chiudi_finestra() -> void:
	finestra = ""
	strato.mouse_filter = MOUSE_FILTER_IGNORE
	if schermata == "menu":
		_menu()
		return
	UI.svuota(strato)
func _velo() -> Control:
	UI.svuota(strato)
	var c := ColorRect.new()
	c.color = Color(UI.NOTTE, .78)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and finestra != "sipario":
			_chiudi_finestra())
	return c
func _apri(q: String) -> void:
	finestra = q
	match q:
		"sipario":
			_sipario_per = ""
			_aggiorna()
		"regole": _regole()
		"diario": _diario()
		"menu": _menu_partita()
		"citta": _finestra_citta(_citta_vista)
		"scarti": _scarti()
		"punteggio": _punteggio()
func _foglio_finestra(c: Control, r: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.foglio(18, 0))
	UI.metti(c, p, r)
	return p
func _menu_partita() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var stanza := modo in ["tv", "online"] and url_stanza != ""
	var w := 1240.0 if stanza else 760.0
	var p := _foglio_finestra(c, Rect2((W - w) / 2, (H - 820) / 2, w, 820))
	UI.metti(p, UI.titolo("Menu", 48), Rect2(50, 24, 500, 70))
	var B := [["Continua", _chiudi_finestra, true], ["Suoni: %s" % ("sì" if scelte.audio else "no"), func():
		scelte.audio = not scelte.audio
		_salva_scelte()
		_apri("menu"), false], ["Punti sempre in vista: %s" % ("sì" if scelte.aiuti else "no"), func():
		scelte.aiuti = not scelte.aiuti
		tav.aiuti = scelte.aiuti
		_salva_scelte()
		_mostra()
		_apri("menu"), false], ["Ritmo della IA: %s" % ("svelto" if scelte.svelta else "tranquillo"), func():
		scelte.svelta = not scelte.svelta
		_salva_scelte()
		_apri("menu"), false], ["Schermo intero", func(): rete.schermo_intero(), false], ["Torna al menu principale", func():
		if modo == "ospite" or modo in ["tv", "online"]:
			rete.chiudi()
		if modo != "ospite" and m != null and not m.S.fine:
			_scrivi_salvataggio()
		_menu(), false]]
	var y := 116.0
	for b in B:
		UI.metti(p, UI.bottone(b[0], b[1], 660, 28) if b[2] else UI.bottone_carta(b[0], b[1], 660, 26), Rect2(50, y, 660, 72))
		y += 88
	if modo in ["ia", "tv", "online"]:
		UI.metti(p, UI.testo("Per riprendere da un altro dispositivo:", 24, UI.GRIGIO), Rect2(50, y + 8, 440, 50))
		UI.metti(p, UI.testo(codice_partita, 44, UI.ROSSO, UI.font_grasso), Rect2(490, y + 4, 230, 56))
	if stanza:
		var q := QR.new()
		q.dati = rete.qr(url_stanza)
		UI.metti(p, q, Rect2(760, 116, 430, 430))
		UI.metti(p, UI.testo("Stanza %s" % rete.codice, 46, UI.ROSSO, UI.font_grasso), Rect2(760, 560, 430, 70))
		UI.metti(p, UI.paragrafo("Chi entra adesso può prendere il posto di un giocatore IA, o riprendere il proprio.", 430, 25, UI.INCHIOSTRO), Rect2(760, 634, 430, 120))
func _diario() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var p := _foglio_finestra(c, Rect2(W * .08, 40, W * .84, H - 80))
	UI.metti(p, UI.titolo("Diario della partita", 46), Rect2(50, 18, 900, 70))
	UI.metti(p, UI.bottone_carta("Chiudi", _chiudi_finestra, 200, 26), Rect2(W * .84 - 240, 22, 200, 60))
	# due colonne con le ultime righe: niente barre di scorrimento
	var righe := int((H - 80 - 130) / 34)
	var L: Array = v.log.slice(-righe * 2)
	var cw := (W * .84 - 100) / 2
	var ult := -1
	for q in L.size():
		var x := 50 + (q / righe) * (cw + 20)
		var y := 100 + (q % righe) * 34
		var e: int = int(L[q][0])
		if e != ult or q % righe == 0:
			UI.metti(p, UI.titolo(["", "I", "II", "III"][clampi(e, 0, 3)], 22, UI.ROSSO), Rect2(x, y, 50, 32))
			ult = e
		var l := UI.testo(L[q][1], 22)
		l.clip_text = true
		UI.metti(p, l, Rect2(x + 52, y, cw - 56, 32))
## Le carte scartate sono pubbliche
func _scarti() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var p := _foglio_finestra(c, Rect2(40, 40, W - 80, H - 80))
	var L: Array = v.get("sca", [])
	UI.metti(p, UI.titolo("Carte scartate: %d" % L.size(), 44), Rect2(40, 14, 900, 70))
	UI.metti(p, UI.bottone_carta("Chiudi", _chiudi_finestra, 200, 26), Rect2(W - 80 - 230, 18, 200, 60))
	if L.is_empty():
		UI.metti(p, UI.testo("Nessuna carta scartata, per ora.", 28, UI.GRIGIO), Rect2(40, 120, 700, 50))
		return
	var n := L.size()
	var aw := W - 80 - 80
	var ah := H - 80 - 130
	var best := 0.0
	var rig := 1
	for z in range(1, 6):
		var h := minf(ah / z - 10, (aw / ceil(n / float(z)) - 10) / Tavolo.R)
		if h > best:
			best = h
			rig = z
	var pr := int(ceil(n / float(rig)))
	for q in n:
		_carta_ferma(p, L[q], Rect2(40 + (q % pr) * (best * Tavolo.R + 10), 100 + (q / pr) * (best + 10), best * Tavolo.R, best))
## Una carta ferma che si ingrandisce toccandola
func _carta_ferma(p: Control, id: String, r: Rect2) -> Control:
	var b := TextureButton.new()
	b.texture_normal = UI.carta(id)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.pressed.connect(func(): _lente(id))
	UI.metti(p, b, r)
	return b
## La città di un giocatore da vicino: plancia, carte, punti fin qui
func _finestra_citta(j: int) -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var g: Dictionary = v.g[j]
	var p := _foglio_finestra(c, Rect2(30, 24, W - 60, H - 48))
	var mw := (W - 60) * .46
	UI.metti(p, UI.titolo(g.nome, 46, UI.INCHIOSTRO), Rect2(36, 14, mw, 64))
	var M: Dictionary = Motore.MER[g.mer]
	UI.metti(p, UI.testo("%s, lato %s" % [M.nome, "A" if g.lato == 0 else "B"], 26, UI.GRIGIO, UI.font_corsivo), Rect2(36, 72, mw, 36))
	var pl := UI.quadro(UI.meraviglia(g.mer, g.lato), Vector2(mw, mw / Tavolo.RM))
	pl.position = Vector2(36, 116)
	p.add_child(pl)
	var y := 126 + mw / Tavolo.RM
	var F: Array = M.lati[g.lato]
	var fatti := Tavolo.fasi_fatte(g)
	if M.get("extra", 0) > 0:
		UI.metti(p, UI.ricco("Non produce risorse: si comincia con %d monete in più." % int(M.extra), mw, 23), Rect2(36, y, mw, 40))
		y += 40
	if M.get("ordine_libero", false):
		UI.metti(p, UI.ricco("Le fasi si costruiscono [b]in qualsiasi ordine[/b].", mw, 23), Rect2(36, y, mw, 40))
		y += 40
	for f in F.size():
		var costo := ("costa " + Motore.testo_costo(F[f].r, int(F[f].get("m", 0))) + ". ") if F[f].r != "" or int(F[f].get("m", 0)) > 0 else ""
		var t := "[b]Fase %d%s[/b]: %s%s" % [f + 1, " (costruita)" if fatti.has(f) else "", costo, " ".join(F[f].eff.map(func(e): return Motore.testo_effetto(e)))]
		var r := UI.ricco(t, mw, 23, UI.INCHIOSTRO if fatti.has(f) else UI.GRIGIO)
		UI.metti(p, r, Rect2(36, y, mw, 60))
		y += 58
	var pu := m.punti(j) if m != null else {}
	var pm: int = g.mil.reduce(func(a, b): return a + b, 0)
	var t2 := "{moneta} %d %s    {scudo} %d %s    {militare} %d %s militari" % [int(g.monete), "moneta" if int(g.monete) == 1 else "monete", int(g.scudi), "scudo" if int(g.scudi) == 1 else "scudi", pm, "punto" if absi(pm) == 1 else "punti"]
	UI.metti(p, UI.ricco(t2, mw, 26), Rect2(36, y + 10, mw, 50))
	UI.metti(p, UI.ricco("{punti} [b]%d punti[/b] se la partita finisse adesso" % int(g.ora), mw, 28), Rect2(36, y + 64, mw, 50))
	if v.get("esp", []).has("armada"):
		var N: Array = g.get("navi", [0, 0, 0, 0])
		var ta := "[b]Flotte[/b]: rossa %d, gialla %d, blu %d, verde %d. Forza navale %d, livello commerciale %d." % [int(N[0]), int(N[1]), int(N[2]), int(N[3]), int(g.get("forza_navale", 0)), int(g.get("livello", 0))]
		UI.metti(p, UI.ricco(ta, mw, 22), Rect2(36, y + 116, mw, 60))
		var IS: Array = g.get("isole", [])
		for k in IS.size():
			var iw := minf(200.0, (mw - 10 * (IS.size() - 1)) / maxf(1, IS.size()))
			var im2 := UI.quadro(UI.isola(IS[k]), Vector2(iw, iw * .645))
			im2.position = Vector2(36 + k * (iw + 10), y + 180)
			p.add_child(im2)
	# le carte, divise per colore
	var x0 := 36 + mw + 30
	var aw := W - 60 - x0 - 30
	var col := {}
	for id in g.carte:
		var k: String = Motore.C[id].col
		if not col.has(k):
			col[k] = []
		col[k].append(id)
	var usati := Tavolo.ORDINE.filter(func(k): return col.has(k))
	var nc := maxi(usati.size(), 4)
	var cw := minf(aw / nc - 10, 170.0)
	var maxn := 1
	for k in usati:
		maxn = maxi(maxn, col[k].size())
	var ch := cw / Tavolo.R
	var ah := H - 48 - 140
	var fascia := minf(ch * .30, (ah - ch) / maxf(maxn - 1, 1))
	for a in usati.size():
		var L: Array = col[usati[a]]
		for k in L.size():
			_carta_ferma(p, L[k], Rect2(x0 + a * (cw + 10), 30 + k * fascia, cw, ch))
	if usati.is_empty():
		UI.metti(p, UI.testo("Nessun edificio costruito.", 28, UI.GRIGIO), Rect2(x0, 40, aw, 50))
	UI.metti(p, UI.bottone("Chiudi", _chiudi_finestra, 220, 28), Rect2(W - 60 - 250, H - 48 - 90, 220, 66))
## Carta grande con la spiegazione
## Babele: una tessera della torre o un Grande progetto, ingranditi con la spiegazione
func _lente_babele(id: String) -> void:
	var prima := finestra
	var c := ColorRect.new()
	c.color = Color(UI.NOTTE, .84)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			finestra = prima
			c.queue_free())
	var W := _dim().x
	var H := _dim().y
	var tessera := id.begins_with("t:")
	var chiave := id.substr(2)
	var tex: Texture2D = UI.tessera(int(chiave)) if tessera else UI.progetto(chiave)
	var w := minf(W * .5, 760.0) if not tessera else minf(H * .5, 460.0)
	var h := w * tex.get_height() / tex.get_width()
	var tw := minf(700.0, W - w - 120)
	var x := (W - w - tw - 50) / 2
	var im := UI.quadro(tex, Vector2(w, h))
	im.position = Vector2(x, (H - h) / 2)
	c.add_child(im)
	var p := Panel.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.foglio(18, 0))
	var ph := maxf(h, 360.0)
	UI.metti(c, p, Rect2(x + w + 50, (H - ph) / 2, tw, ph))
	var tit := ""
	var t := ""
	if tessera:
		tit = "Tessera %s della torre" % chiave
		t = Motore.TESSERE[int(chiave)] + "\n\nVale per tutti finché un'altra tessera non la copre."
	else:
		var PR: Dictionary = Motore.PROGETTI[chiave]
		tit = PR.nome
		t = "[b]Grande progetto dell'Era %s[/b], carte %s.\n\n" % [["", "I", "II", "III"][int(PR.era)], Motore.NOMI_COL[PR.col]]
		t += "[b]Per partecipare[/b]: quando costruisci una %s paghi in più %s.\n\n" % [Motore._cosa(PR.col), Motore.testo_costo(PR.r, int(PR.m))]
		t += "[b]Se riesce[/b] (tutte le pedine prese): %s\n\n" % Motore.testo_premio(PR.prem)
		t += "[b]Se fallisce[/b], chi non ha partecipato: %s" % Motore.testo_penalita(PR.pen)
	UI.metti(p, UI.titolo(tit, 40, UI.INCHIOSTRO), Rect2(30, 20, tw - 60, 60))
	UI.metti(p, UI.ricco(t, tw - 60, 25), Rect2(30, 96, tw - 60, ph - 110))
func _lente(id: String) -> void:
	if id == "":
		return
	if id.begins_with("t:") or id.begins_with("p:"):
		_lente_babele(id)
		return
	var prima := finestra
	var c := ColorRect.new()
	c.color = Color(UI.NOTTE, .84)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			finestra = prima
			c.queue_free())
	var W := _dim().x
	var H := _dim().y
	var h := minf(H * .84, 900.0)
	var w := h * Tavolo.R
	var tw := minf(760.0, W - w - 120)
	var x := (W - w - tw - 50) / 2
	var im := UI.quadro(UI.carta(id), Vector2(w, h))
	im.position = Vector2(x, (H - h) / 2)
	c.add_child(im)
	var p := Panel.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.foglio(18, 0))
	UI.metti(c, p, Rect2(x + w + 50, (H - h) / 2, tw, h))
	var d: Dictionary = Motore.C[id]
	UI.metti(p, UI.titolo(d.nome, 50, UI.INCHIOSTRO), Rect2(36, 20, tw - 60, 70))
	var t := "[b]%s[/b], Era %s.\n" % [Motore.NOMI_COL[d.col].capitalize(), ["", "I", "II", "III"][d.era]]
	t += "[b]Costo:[/b] %s.\n\n" % Motore.testo_costo(d.r, d.m)
	t += "[b]Effetto:[/b] %s" % Motore.testo_carta(id)
	if d.da.size() > 0:
		t += "\n\n[b]Gratis[/b] se hai già %s (catena)." % " o ".join(d.da.map(func(x): return Motore.C[x].nome))
	var dopo := []
	for k in Motore.C:
		if Motore.C[k].da.has(id):
			dopo.append(Motore.C[k].nome)
	if dopo.size() > 0:
		t += "\n\n[b]Catena:[/b] chi la costruisce avrà gratis %s." % " e ".join(dopo)
	var px := 30
	while px > 18 and UI.font_testo.get_multiline_string_size(t.replace("[b]", "").replace("[/b]", ""), HORIZONTAL_ALIGNMENT_LEFT, tw - 90, px).y * 1.12 > h - 180:
		px -= 1
	UI.metti(p, UI.ricco(t, tw - 72, px), Rect2(36, 104, tw - 72, h - 170))
	UI.metti(p, UI.testo("Tocca per chiudere", 22, UI.GRIGIO, UI.font_corsivo), Rect2(36, h - 52, tw - 72, 40))

## Il foglio dei punti, colonna per colonna come a fine partita
func _punteggio() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var p := _foglio_finestra(c, Rect2(30, 20, W - 60, H - 40))
	var P: Array = v.punti
	var n: int = v.g.size()
	var cl: Array = v.classifica
	var win: int = cl[0]
	var tit := "Vince %s con %d punti!" % [v.g[win].nome, int(P[win].tot)]
	if io >= 0:
		var pos := cl.find(io) + 1
		tit = "Hai vinto con %d punti!" % int(P[io].tot) if pos == 1 else "Sei %d° su %d: vince %s con %d punti" % [pos, n, v.g[win].nome, int(P[win].tot)]
	UI.metti(p, UI.titolo(tit, 42, UI.INCHIOSTRO), Rect2(36, 14, W - 160, 64))
	var F := Foglio.new()
	F.v = v
	F.t0 = Time.get_ticks_msec()
	var fh := H - 40 - 200
	var fw := minf(W - 60 - 72, fh * 1.6)
	UI.metti(p, F, Rect2(36, 86, fw, fh))
	F.suona = func(): suona("punti")
	var bx := 36 + fw + 30
	var bw := W - 60 - bx - 36
	var by := 100.0
	if bw > 200:
		for k in cl.size():
			var i: int = cl[k]
			var r := UI.ricco("[b]%d°[/b]  %s  [b]%d[/b]" % [k + 1, v.g[i].nome, int(P[i].tot)], bw, 25)
			UI.metti(p, r, Rect2(bx, by, bw, 40))
			by += 42
	var B := [["Replay", func():
		_chiudi_finestra()
		tav.avvia_replay(v.get("storia", []), v.g), false], ["Scarica il log", _scarica_log, false]]
	if modo != "ospite":
		B.append(["Nuova partita", func():
			if modo == "ia": _prepara("ia")
			elif modo in ["tv", "online"]: _rivincita()
			else: _menu(), true])
	B.append(["Menu", func():
		if modo in ["tv", "online", "ospite"]:
			rete.chiudi()
		_menu(), false])
	var x := 36.0
	var bwid := (W - 60 - 72 - 20 * (B.size() - 1)) / B.size()
	for b in B:
		UI.metti(p, UI.bottone(b[0], b[1], bwid, 26) if b[2] else UI.bottone_carta(b[0], b[1], bwid, 24), Rect2(x, H - 40 - 96, bwid, 70))
		x += bwid + 20
func _rivincita() -> void:
	posti = []
	for g in m.S.g:
		if g.uid != "io":
			posti.append({"uid": g.uid, "nome": g.nome, "ia": g.ia, "volto": g.volto})
	m = null
	_stanza()
	rete.stato({"attesa": true})
## Il log della partita, per addestrare la IA
func _scarica_log() -> void:
	var d := {"gioco": "7 Wonders", "data": Time.get_datetime_string_from_system(), "modo": modo, "giocatori": [], "storia": v.get("storia", []), "punti": v.get("punti", []), "classifica": v.get("classifica", []), "diario": v.get("log", [])}
	for g in v.g:
		d.giocatori.append({"nome": g.nome, "ia": g.ia, "meraviglia": g.mer, "lato": "A" if g.lato == 0 else "B", "carte": g.carte, "monete": g.monete, "militare": g.mil})
	var nome := "7wonders_%s.json" % Time.get_datetime_string_from_system().replace(":", "-")
	var dove := rete.scarica(nome, JSON.stringify(d, "  "))
	if dove != "":
		print("log salvato in ", dove)

func _regole() -> void:
	finestra = "regole"
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var f := _foglio_finestra(c, Rect2(20, 15, W - 40, H - 30))
	var P: Array = Regole.PAGINE
	_pag = clampi(_pag, 0, P.size() - 1)
	var iw := 380.0
	var h := (H - 90) / P.size()
	for q in P.size():
		var b := UI.bottone_carta(P[q].t, func():
			_pag = q
			suona("tocca")
			_regole(), iw - 20, int(clampf(h * .46, 18, 23)), q == _pag)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", UI.font_medio)
		b.add_theme_stylebox_override("normal", UI.riquadro(UI.BRONZO if q == _pag else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 8, 8))
		b.add_theme_stylebox_override("hover", UI.riquadro(UI.BRONZO if q == _pag else Color(UI.ROSSO, .18), Color(0, 0, 0, 0), 0, 8, 8))
		b.focus_mode = FOCUS_NONE
		UI.metti(f, b, Rect2(24, 30 + q * h, iw - 20, h - 3))
	var x := iw + 40
	var w := W - 40 - x - 40
	var pg: Dictionary = P[_pag]
	UI.metti(f, UI.titolo(pg.t, 48, UI.INCHIOSTRO), Rect2(x, 22, w - 220, 68))
	UI.metti(f, UI.bottone("Chiudi", _chiudi_finestra, 190, 26), Rect2(x + w - 190, 26, 190, 60))
	var cw := (w - 50) / 2
	var hd := H - 30 - 110 - 96
	var px := 34
	var sc := 1.5
	while px > 16 and maxf(_misura(pg.s, cw, px, sc), _misura(pg.d, cw, px, sc)) > hd:
		if sc > .7 and sc * 24 > px - 4:
			sc -= .06
		else:
			px -= 1
	_misura(pg.s, cw, px, sc, f, Vector2(x, 104))
	_misura(pg.d, cw, px, sc, f, Vector2(x + cw + 50, 104))
	var by := H - 30 - 78
	if _pag > 0:
		UI.metti(f, UI.bottone_carta("Indietro", func():
			_pag -= 1
			_regole(), 200, 24), Rect2(x, by, 200, 60))
	var np := UI.testo("%d di %d" % [_pag + 1, P.size()], 24, UI.GRIGIO)
	np.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(f, np, Rect2(x + w / 2 - 100, by, 200, 60))
	if _pag < P.size() - 1:
		UI.metti(f, UI.bottone_carta("Avanti", func():
			_pag += 1
			_regole(), 200, 24), Rect2(x + w - 200, by, 200, 60))
var _alte := {}
## Blocchi del regolamento: h titoletto, p testo, n nota, i icona e testo, c carte, m meraviglia, t tabella, d disegno
func _misura(blocchi: Array, w: float, px: int, sc: float, p: Control = null, o := Vector2.ZERO) -> float:
	var y := 0.0
	for b in blocchi:
		match b[0]:
			"h":
				if p:
					UI.metti(p, UI.titolo(b[1], int(px * 1.12), UI.ROSSO.darkened(.05)), Rect2(o.x, o.y + y, w, px * 1.6))
				y += px * 1.7
			"p", "n":
				var mg := 18.0 if b[0] == "n" else 0.0
				var h := _alto(b[1], w - mg * 2, px)
				if p:
					if b[0] == "n":
						var q := Panel.new()
						q.mouse_filter = MOUSE_FILTER_IGNORE
						q.add_theme_stylebox_override("panel", UI.riquadro(Color(UI.ORO, .16), Color(UI.BRONZO, .5), 2, 12, 0))
						UI.metti(p, q, Rect2(o.x, o.y + y, w, h + 20))
					UI.metti(p, UI.ricco(b[1], w - mg * 2, px), Rect2(o.x + mg, o.y + y + (10 if b[0] == "n" else 0), w - mg * 2, h))
				y += h + (34 if b[0] == "n" else 12)
			"i":
				var ic := px * 1.7
				var h := maxf(_alto(b[2], w - ic - 16, px), ic)
				if p:
					var n: Control
					if b[1].is_valid_int():
						n = Rombo.new()
						n.t = b[1]
						n.size = Vector2(ic, ic)
					else:
						n = UI.quadro(UI.icona(b[1]), Vector2(ic, ic))
					n.position = Vector2(o.x, o.y + y)
					p.add_child(n)
					UI.metti(p, UI.ricco(b[2], w - ic - 16, px), Rect2(o.x + ic + 16, o.y + y + (0 if h > ic else (ic - _alto(b[2], w - ic - 16, px)) / 2), w - ic - 16, h))
				y += h + 10
			"c":
				var hc: float = b[2] * sc
				var larg: float = (hc * Tavolo.R + 12) * b[1].size() - 12
				if larg > w:
					hc *= w / larg
				if p:
					var x := 0.0
					for id in b[1]:
						var cw := hc * Tavolo.R
						if str(id).begins_with("dorso"):
							var q := UI.quadro(UI.img("carte/%s.webp" % id), Vector2(cw, hc))
							q.position = o + Vector2(x, y)
							p.add_child(q)
						else:
							_carta_ferma(p, id, Rect2(o + Vector2(x, y), Vector2(cw, hc)))
						x += cw + 12
				y += hc + 14
			"m":
				var hm: float = minf(b[2] * sc, w / Tavolo.RM)
				if p:
					var q := UI.quadro(UI.meraviglia(b[1], int(b[3]) if b.size() > 3 else 0), Vector2(hm * Tavolo.RM, hm))
					q.position = o + Vector2(0, y)
					p.add_child(q)
				y += hm + 14
			"t":
				var rh := px * 1.6
				if p:
					for q in b[1].size():
						var L: Array = b[1][q]
						var lw := w / L.size()
						var fo := Panel.new()
						fo.mouse_filter = MOUSE_FILTER_IGNORE
						fo.add_theme_stylebox_override("panel", UI.riquadro(Color(UI.BRONZO, .18 if q % 2 == 0 else .06), Color(0, 0, 0, 0), 0, 4, 0))
						UI.metti(p, fo, Rect2(o.x, o.y + y + q * rh, w, rh))
						for z in L.size():
							UI.metti(p, UI.ricco("[center]" + L[z] + "[/center]", lw, px), Rect2(o.x + z * lw, o.y + y + q * rh + px * .1, lw, rh))
				y += rh * b[1].size() + 14
			"d":
				var hd: float = b[2] * sc
				if p:
					UI.metti(p, UI.quadro(UI.img(b[1]), Vector2(w, hd)), Rect2(o.x, o.y + y, w, hd))
				y += hd + 12
	return y
func _alto(t: String, w: float, px: int) -> float:
	var k := "%s|%d|%d" % [t, w, px]
	if not _alte.has(k):
		var s := t.replace("{", "mm {")
		var r := RegEx.new()
		r.compile("\\{[^}]*\\}")
		s = r.sub(s, "", true).replace("[b]", "").replace("[/b]", "")
		_alte[k] = UI.font_testo.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w * .95, px).y + 2
	return _alte[k]

class Rombo extends Control:
	var t := ""
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size / 2
		for z in [[.62, UI.NOTTE], [.55, UI.ROSSO]]:
			var d: float = size.x * z[0]
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), z[1])
		UI.numero(self, c, t, int(size.x * .62), UI.PAPIRO, UI.NOTTE)

## Il foglio dei punti di 7 Wonders: le righe si riempiono una dopo l'altra
class Foglio extends Control:
	var v := {}
	var t0 := 0
	var suona: Callable
	var _riga := -1
	var _t := 0.0
	const RIGHE := ["mil", "oro", "mer", "blu", "giallo", "verde", "viola"]
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		var t := UI.img("foglio.webp")
		draw_texture_rect(t, Rect2(Vector2.ZERO, size), false)
		# geometria del foglio originale (1454 x 1307): prima colonna di icone, 8 colonne di giocatori, 11 righe
		var sx := size.x / 1454.0
		var sy := size.y / 1307.0
		var x0 := 222.0
		var cw := 147.0
		var ys := [55, 165, 276, 387, 498, 610, 720, 832, 945, 1052, 1130]
		var hs := [100, 100, 100, 100, 100, 100, 100, 100, 100, 66, 100]
		var P: Array = v.punti
		var n: int = v.g.size()
		var e := _t
		var riga := int(e / .55)
		if riga != _riga and riga <= 8:
			_riga = riga
			if riga >= 1 and suona.is_valid():
				suona.call()
		for i in n:
			var g: Dictionary = v.g[i]
			var cx := (x0 + i * cw + cw / 2) * sx
			# nome in alto
			var nome: String = g.nome
			var px := int(30 * sy)
			while px > 10 and UI.larghezza(nome, px, UI.font_titoli) > cw * sx - 8:
				px -= 1
			UI.scrivi(self, Vector2(cx - UI.larghezza(nome, px, UI.font_titoli) / 2, (ys[0] + 62) * sy), nome, px, UI.INCHIOSTRO, UI.font_titoli)
			var mostra := [P[i].mil, P[i].oro, P[i].mer, P[i].blu, P[i].giallo, P[i].verde, P[i].viola]
			# righe: 1 militare, 2 tesoro, 3 meraviglia, 4 blu, 5 gialle, 6 scienza, 7 gilde; 8 e 9 per le espansioni
			for k in 7:
				if riga > k:
					var val := str(int(mostra[k]))
					UI.numero(self, Vector2(cx, (ys[k + 1] + hs[k + 1] / 2) * sy), val, int(52 * sy), UI.INCHIOSTRO, Color(1, 1, 1, .7))
			# riga 8: Armada e Babel; riga 9: leader e carte nere
			var r8: int = int(P[i].get("armada", 0)) + int(P[i].get("babel", 0))
			if riga > 7 and (r8 != 0 or P[i].has("armada") or P[i].has("babel")):
				UI.numero(self, Vector2(cx, (ys[8] + hs[8] / 2) * sy), str(r8), int(52 * sy), UI.INCHIOSTRO, Color(1, 1, 1, .7))
			var r9: int = int(P[i].get("bianco", 0)) + int(P[i].get("nero", 0))
			if riga > 7 and r9 != 0:
				UI.numero(self, Vector2(cx, (ys[9] + hs[9] / 2) * sy), str(r9), int(46 * sy), UI.INCHIOSTRO, Color(1, 1, 1, .7))
			if riga > 8:
				var tot := str(int(P[i].tot))
				var vince: bool = int(v.classifica[0]) == i
				UI.numero(self, Vector2(cx, (ys[10] + 50) * sy), tot, int(62 * sy), UI.ROSSO if vince else UI.INCHIOSTRO, Color(1, 1, 1, .8))
				if vince:
					draw_rect(Rect2((x0 + i * cw + 4) * sx, (ys[10] - 4) * sy, (cw - 8) * sx, 108 * sy), UI.ROSSO, false, 4)
