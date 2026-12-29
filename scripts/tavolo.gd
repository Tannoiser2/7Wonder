class_name Tavolo
extends Control
## Il tavolo: le città dei giocatori (plancia della meraviglia e carte costruite, impilate per colore come sul tavolo vero),
## la mano di chi gioca da questo schermo con le azioni, il riquadro dell'era e le animazioni.
## Tutto è disegnato qui; i tocchi diventano segnali per main.gd.

signal mano(k: int)
signal azione(tipo: int, k: int)
signal paga(k: int, passo: int)
signal lente(id: String)
signal citta(i: int)
signal comando(q: String)

const R := 520.0 / 801.0          # larghezza / altezza delle carte
const RM := 1400.0 / 616.0        # larghezza / altezza delle plance
const ORDINE := ["marrone", "grigio", "giallo", "rosso", "blu", "verde", "viola", "nero", "bianco"]

var v := {}
var io := -1
var mia := {}
var sel := -1
var pag := {}              # carta -> indice del modo di pagare scelto
var tv := false
var aiuti := true
var attesa := false        # ho già scelto, aspetto gli altri
var guida := {}            # tutorial: {testo, evidenzia: [k...], avanti: bool}
var consiglio := ""
var cons_mossa := []
var frase := {}            # i -> [testo, scadenza]

var _zone := []            # [Rect2, tipo, dato]
var _mouse := Vector2(-1, -1)
var _prec := {}            # vista precedente, per le animazioni
var _nuove := {}           # "i|id" -> ms di comparsa
var _monete := {}          # i -> [differenza, ms]
var _fasi := {}            # i -> ms nuova fase
var _guerra_t := 0
var _guerra := []
var _t0 := 0
## replay
var rep := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func azzera() -> void:
	_prec = {}
	_nuove = {}
	_monete = {}
	_fasi = {}
	_guerra = []
	_guerra_t = 0
	sel = -1
	pag = {}
	rep = {}
	frase = {}

func mostra(nv: Dictionary, nio: int, nmia: Dictionary, natt: bool) -> void:
	var ora := Time.get_ticks_msec()
	if not _prec.is_empty() and nv.get("g", []).size() == _prec.get("g", []).size():
		for i in nv.g.size():
			var a: Dictionary = _prec.g[i]
			var b: Dictionary = nv.g[i]
			for id in b.carte:
				if not a.carte.has(id):
					_nuove["%d|%s" % [i, id]] = ora
			if int(b.monete) != int(a.monete):
				_monete[i] = [int(b.monete) - int(a.monete), ora]
			if int(b.fasi) > int(a.fasi):
				_fasi[i] = ora
		if int(nv.era) != int(_prec.era) or (nv.fine and not _prec.fine):
			if nv.get("guerra", []).size() > 0:
				_guerra = nv.guerra
				_guerra_t = ora
	v = nv
	io = nio
	mia = nmia
	attesa = natt
	_prec = nv
	if mia.get("pend") == null or mia.get("mano", []).size() <= sel:
		sel = -1
	queue_redraw()

func _process(_d: float) -> void:
	var ora := Time.get_ticks_msec()
	var anima := ora - _guerra_t < 5200 or not rep.is_empty()
	for k in _nuove:
		if ora - int(_nuove[k]) < 1400:
			anima = true
	for k in _monete:
		if ora - int(_monete[k][1]) < 2200:
			anima = true
	for k in _fasi:
		if ora - int(_fasi[k]) < 1600:
			anima = true
	for k in frase:
		if ora < int(frase[k][1]):
			anima = true
	if anima or Engine.get_frames_drawn() % 30 == 0:
		queue_redraw()

# ---------------------------------------------------------------- input
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
		queue_redraw()
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for z in range(_zone.size() - 1, -1, -1):
			var q: Array = _zone[z]
			if q[0].has_point(e.position):
				_tocca(q[1], q[2])
				accept_event()
				return
		if sel >= 0:
			sel = -1
			queue_redraw()
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		for z in range(_zone.size() - 1, -1, -1):
			var q: Array = _zone[z]
			if q[0].has_point(e.position) and q[1] in ["mano", "carta"]:
				lente.emit(q[2] if q[1] == "carta" else mia.mano[q[2]])
				return
func _tocca(tipo: String, d: Variant) -> void:
	match tipo:
		"mano": mano.emit(d)
		"azione": azione.emit(d[0], d[1])
		"paga": paga.emit(d[0], d[1])
		"carta": lente.emit(d)
		"lente_mano": lente.emit(mia.mano[d])
		"citta": citta.emit(d)
		"comando": comando.emit(d)
func _zona(r: Rect2, tipo: String, d: Variant) -> void:
	_zone.append([r, tipo, d])

# ---------------------------------------------------------------- disegno
func _draw() -> void:
	_zone = []
	if v.is_empty():
		return
	if not rep.is_empty():
		_disegna_replay()
		return
	var W := size.x
	var H := size.y
	_barra(Rect2(0, 0, W, 54))
	var n: int = v.g.size()
	if tv or io < 0:
		_layout_tv(Rect2(0, 58, W, H - 58))
	else:
		_layout_personale(Rect2(0, 58, W, H - 58))
	_disegna_guerra()

func _barra(r: Rect2) -> void:
	draw_rect(r, Color(UI.NOTTE, .88))
	draw_line(Vector2(0, r.end.y), Vector2(r.end.x, r.end.y), UI.ORO, 2)
	var era: int = v.era
	var t := "Era %s" % ["", "I", "II", "III"][era]
	if v.fine:
		t = "Fine della partita"
	elif v.fase == "settima":
		t += " · settima carta"
	else:
		t += " · turno %d di %d" % [mini(int(v.turno), int(v.get("turni", 6))), int(v.get("turni", 6))]
	UI.scrivi(self, Vector2(20, 38), t, 30, UI.ORO_CHIARO, UI.font_titoli)
	var x := 24 + UI.larghezza(t, 30, UI.font_titoli) + 30
	if not v.fine:
		var d := "Le carte passano a %s" % ("sinistra" if v.dir == "sx" else "destra")
		_freccia(Vector2(x + 20, 27), v.dir == "sx", 16, UI.ORO)
		UI.scrivi(self, Vector2(x + 48, 36), d, 23, UI.PAPIRO)
		x += 60 + UI.larghezza(d, 23)
	# Babele: la torre (tessere attive) e il Grande progetto dell'era
	var esp: Array = v.get("esp", [])
	if esp.has("torre"):
		UI.scrivi(self, Vector2(x, 36), "Torre:", 22, UI.ORO_CHIARO, UI.font_medio)
		x += UI.larghezza("Torre:", 22) + 8
		var att: Array = v.get("attive", [])
		for k in (3 if v.g.size() <= 4 else 4):
			var q := Rect2(x, 4, 46, 46)
			if k < att.size():
				draw_texture_rect(UI.tessera(int(att[k])), q, false)
				_zona(q, "carta", "t:%d" % int(att[k]))
			else:
				draw_rect(q, Color(1, 1, 1, .08))
				draw_rect(q, Color(UI.ORO, .5), false, 1)
			x += 50
		x += 16
	if esp.has("progetti") and str(v.get("progetto", "")) != "":
		var pq := Rect2(x, 4, 46 * 800.0 / 330.0, 46)
		draw_texture_rect(UI.progetto(v.progetto), pq, false)
		_zona(pq, "carta", "p:" + str(v.progetto))
		x += pq.size.x + 8
		var tp := "%d %s" % [int(v.pedine), "pedina" if int(v.pedine) == 1 else "pedine"]
		UI.scrivi(self, Vector2(x, 36), tp, 22, UI.PAPIRO, UI.font_medio)
	# pulsanti a destra
	var B := [["Menu", "menu"], ["Regolamento", "regole"], ["Diario", "diario"], ["Scarti %d" % int(v.nsc), "scarti"]]
	if v.fine:
		B.insert(1, ["Punteggio", "punteggio"])
	var bx := r.end.x - 14
	for b in B:
		var w := UI.larghezza(b[0], 22, UI.font_titoli) + 34
		bx -= w
		var q := Rect2(bx, 7, w, 40)
		_pulsante(q, b[0], 22, false, q.has_point(_mouse))
		_zona(q, "comando", b[1])
		bx -= 10

## Pulsante disegnato: papiro o terracotta
func _pulsante(q: Rect2, t: String, px: int, forte := false, sopra := false, spento := false) -> void:
	var fondo: Color = UI.ROSSO if forte else UI.PAPIRO
	if sopra and not spento:
		fondo = fondo.lightened(.15)
	if spento:
		fondo = Color(UI.GRIGIO, .55)
	draw_style_box(UI.foglio(9, 0, fondo, UI.NOTTE, 2), q)
	var c: Color = UI.PAPIRO if forte or spento else UI.BRONZO
	var p := px
	while p > 12 and UI.larghezza(t, p, UI.font_titoli) > q.size.x - 14:
		p -= 1
	UI.scrivi(self, Vector2(q.position.x + (q.size.x - UI.larghezza(t, p, UI.font_titoli)) / 2, q.position.y + q.size.y / 2 + p * .36), t, p, c, UI.font_titoli)

func _freccia(c: Vector2, sinistra: bool, d: float, col: Color) -> void:
	var s := -1.0 if sinistra else 1.0
	var P := PackedVector2Array([c + Vector2(-d * s, 0), c + Vector2(0, -d * .8), c + Vector2(0, -d * .35), c + Vector2(d * s, -d * .35),
		c + Vector2(d * s, d * .35), c + Vector2(0, d * .35), c + Vector2(0, d * .8)])
	draw_colored_polygon(P, col)

# ---------------------------------------------------------------- disposizioni
## TV: tutte le città in cerchio (sopra da sinistra a destra, sotto da destra a sinistra), al centro l'era
func _layout_tv(r: Rect2) -> void:
	var n: int = v.g.size()
	var su := int(ceil(n / 2.0))
	var giu := n - su
	var fascia := 76.0
	var hp := (r.size.y - fascia - 16) / 2
	var w1 := (r.size.x - 16) / su
	for k in su:
		_citta(Rect2(r.position.x + 8 + k * w1, r.position.y + 4, w1 - 8, hp), k, true)
	var w2 := (r.size.x - 16) / maxi(giu, 1)
	for k in giu:
		var i := n - 1 - k
		_citta(Rect2(r.position.x + 8 + k * w2, r.position.y + 12 + hp + fascia, w2 - 8, hp), i, true)
	_fascia_centrale(Rect2(r.position.x + 8, r.position.y + 6 + hp, r.size.x - 16, fascia))

## Schermo personale: in alto gli avversari, al centro la mia città e le informazioni, in basso la mia mano
func _layout_personale(r: Rect2) -> void:
	var n: int = v.g.size()
	var altri := []
	# a partire dal vicino a sinistra, nell'ordine del tavolo
	for k in range(1, n):
		altri.append((io + k) % n)
	var ha := r.size.y * (.39 if n > 4 else .41)
	var wa := (r.size.x - 16) / altri.size()
	for k in altri.size():
		# il vicino di sinistra in fondo a destra, quello di destra in fondo a sinistra: come seduti al tavolo
		var j: int = altri[altri.size() - 1 - k]
		_citta(Rect2(r.position.x + 8 + k * wa, r.position.y + 2, wa - 8, ha), j, true)
	var hm := r.size.y * .30
	var ym := r.position.y + ha + 8
	var hh: float = r.end.y - ym - hm - 6
	var wi := minf(r.size.x * .30, 580.0)
	_citta(Rect2(r.position.x + 8, ym, r.size.x - wi - 24, hh), io, false)
	_informazioni(Rect2(r.end.x - wi - 8, ym, wi, hh))
	_mano(Rect2(r.position.x + 8, r.end.y - hm, r.size.x - 16, hm - 4))

# ---------------------------------------------------------------- città
func _citta(r: Rect2, j: int, compatta: bool) -> void:
	var g: Dictionary = v.g[j]
	var ora := Time.get_ticks_msec()
	var mio := j == io
	draw_style_box(UI.riquadro(Color(UI.NOTTE, .55), Color(UI.ORO, .75) if mio else Color(UI.PAPIRO, .18), 2, 10, 0), r)
	_zona(r, "citta", j)
	var hh := clampf(r.size.y * .12, 30, 48)
	_intestazione(Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, hh)), j)
	var y0 := r.position.y + hh + 8
	var avail := Rect2(r.position.x + 6, y0, r.size.x - 12, r.end.y - y0 - 6)
	# Armada: il cantiere navale a destra, con le quattro flotte
	if v.get("esp", []).has("armada"):
		var cw := minf(avail.size.y * .462, avail.size.x * .2)
		var dq := Rect2(avail.end.x - cw, avail.position.y + (avail.size.y - cw / .462) / 2, cw, cw / .462)
		_cantiere(dq, g)
		avail.size.x -= cw + 8
	if compatta and avail.size.x / avail.size.y > 1.75:
		var bh := minf(avail.size.y * .62, avail.size.x * .44 / RM)
		var bw := bh * RM
		var br := Rect2(avail.position.x, avail.position.y + 2, bw, bh)
		_plancia(br, g, j)
		_pile(Rect2(br.end.x + 12, avail.position.y, avail.end.x - br.end.x - 12, avail.size.y), g, j)
	elif compatta:
		var bh := minf(avail.size.x / RM, avail.size.y * .42)
		var bw := bh * RM
		var br := Rect2(avail.position.x + (avail.size.x - bw) / 2, avail.position.y, bw, bh)
		_plancia(br, g, j)
		_pile(Rect2(avail.position.x, br.end.y + bh * .10 + 4, avail.size.x, avail.end.y - br.end.y - bh * .10 - 4), g, j)
	else:
		var bh := minf(avail.size.y - 70, avail.size.x * .44 / RM)
		var bw := bh * RM
		var br := Rect2(avail.position.x, avail.position.y + 4, bw, bh)
		_plancia(br, g, j)
		_risorse(Rect2(avail.position.x, br.end.y + bh * .13 + 4, bw, avail.end.y - br.end.y - bh * .13 - 4), g)
		_pile(Rect2(br.end.x + 14, avail.position.y, avail.end.x - br.end.x - 14, avail.size.y), g, j)
	# frase della IA
	if frase.has(j) and ora < int(frase[j][1]):
		var t: String = frase[j][0]
		var px := 22
		var w := minf(UI.larghezza(t, px) + 30, r.size.x - 20)
		var q := Rect2(r.position.x + (r.size.x - w) / 2, r.position.y + hh + 10, w, 40)
		draw_style_box(UI.foglio(16, 0, Color.WHITE, UI.NOTTE, 2), q)
		UI.scrivi(self, q.position + Vector2(15, 28), t, px, UI.INCHIOSTRO, null, Color(0, 0, 0, 0), w - 30)

const NAVI_X := [.09, .35, .60, .855]
const NAVI_Y := [.89, .76, .62, .48, .345, .205, .07]
const NAVI_COL := [Color(.82, .16, .12), Color(.95, .76, .15), Color(.15, .42, .80), Color(.18, .62, .24)]
func _cantiere(r: Rect2, g: Dictionary) -> void:
	draw_texture_rect(UI.cantiere(int(g.get("cantiere", 0))), r, false)
	draw_rect(r, Color(UI.NOTTE, .9), false, 2)
	var N: Array = g.get("navi", [0, 0, 0, 0])
	for c in 4:
		var p := Vector2(r.position.x + r.size.x * NAVI_X[c], r.position.y + r.size.y * NAVI_Y[clampi(int(N[c]), 0, 6)])
		var w := r.size.x * .13
		var q := Rect2(p.x - w / 2, p.y - w * .55, w, w * 1.1)
		draw_style_box(UI.riquadro(NAVI_COL[c], Color.WHITE, maxf(1.0, w * .1), w * .25, 0), q)
	# isole scoperte e forza navale
	var isole: Array = g.get("isole", [])
	var t := "Forza %d" % int(g.get("forza_navale", 0))
	if isole.size() > 0:
		t += " · isole %d" % isole.size()
	var px := int(clampf(r.size.x * .14, 11, 18))
	var tw := UI.larghezza(t, px)
	draw_rect(Rect2(r.position.x, r.end.y - px - 8, r.size.x, px + 8), Color(UI.NOTTE, .8))
	UI.scrivi(self, Vector2(r.get_center().x - tw / 2, r.end.y - 5), t, px, UI.PAPIRO)
func _intestazione(r: Rect2, j: int) -> void:
	var g: Dictionary = v.g[j]
	var col: Color = UI.COLORI[int(g.col) % UI.COLORI.size()]
	draw_style_box(UI.riquadro(Color(col.darkened(.55), .95), Color(col, .9), 2, 8, 0), r)
	var d := r.size.y
	_ritratto(Vector2(r.position.x + d * .55, r.get_center().y), d * .52, g)
	var px := int(d * .52)
	var x := r.position.x + d * 1.15
	# a destra: monete, scudi, segnalini militari, punti attuali
	var dx := r.end.x - 6
	var pezzi := []
	if aiuti or v.fine:
		pezzi.append(["punti", int(g.ora)])
	var mil := 0
	for t in g.mil:
		mil += int(t)
	pezzi.append(["mil", mil])
	pezzi.append(["scudo", int(g.scudi)])
	pezzi.append(["moneta", int(g.monete)])
	if int(g.get("debiti", 0)) > 0:
		pezzi.append(["debito", -int(g.debiti)])
	var ic := d * .86
	var x_moneta := dx
	for p in pezzi:
		var tw := UI.larghezza(str(p[1]), px, UI.font_titoli)
		dx -= tw + 4
		UI.scrivi(self, Vector2(dx, r.get_center().y + px * .36), str(p[1]), px, UI.PAPIRO, UI.font_titoli, UI.NOTTE)
		dx -= ic + 2
		var q := Rect2(dx, r.get_center().y - ic / 2, ic, ic)
		match p[0]:
			"punti": draw_texture_rect(UI.icona("punti"), q, false)
			"mil": draw_texture_rect(UI.icona("militare"), q.grow(-ic * .04), false)
			"scudo": draw_texture_rect(UI.icona("scudo"), q, false)
			"debito": draw_texture_rect(UI.icona("debito1"), q.grow(-ic * .05), false)
			"moneta":
				draw_texture_rect(UI.icona("moneta"), q.grow(-ic * .05), false)
				x_moneta = dx
		dx -= 12
	if g.get("diplo", false):
		dx -= ic + 4
		draw_texture_rect(UI.icona("diplomazia"), Rect2(dx, r.get_center().y - ic / 2, ic, ic), false)
		_zona(Rect2(dx, r.get_center().y - ic / 2, ic, ic), "citta", j)
		dx -= 8
	# variazione di monete appena avvenuta
	if _monete.has(j):
		var z: Array = _monete[j]
		var e := Time.get_ticks_msec() - int(z[1])
		if e < 2200:
			var a := 1.0 - e / 2200.0
			var t := ("+%d" if z[0] > 0 else "%d") % z[0]
			var tw := UI.larghezza(t, px, UI.font_titoli)
			var qx := x_moneta + ic / 2 - tw / 2
			draw_style_box(UI.riquadro(Color(UI.NOTTE, .9 * a), Color(UI.ORO, a), 2, 8, 0), Rect2(qx - 6, r.position.y + 3, tw + 12, d - 6))
			UI.scrivi(self, Vector2(qx, r.get_center().y + px * .36), t, px, Color(UI.ORO_CHIARO if z[0] > 0 else Color(1, .62, .5), a), UI.font_titoli)
	var nome: String = g.nome
	var spazio := dx - x - 8
	var pn := px
	while pn > 12 and UI.larghezza(nome, pn, UI.font_titoli) > spazio:
		pn -= 1
	UI.scrivi(self, Vector2(x, r.get_center().y + pn * .36), nome, pn, UI.PAPIRO, UI.font_titoli)
	# stato della scelta
	if not v.fine and g.get("attesa", false) == false and v.fase == "scelta":
		draw_circle(Vector2(r.position.x + d * .95, r.position.y + d * .22), d * .17, UI.VERDE)
		draw_arc(Vector2(r.position.x + d * .95, r.position.y + d * .22), d * .17, 0, TAU, 16, UI.PAPIRO, 2)

func _ritratto(c: Vector2, rr: float, g: Dictionary) -> void:
	var col: Color = UI.COLORI[int(g.col) % UI.COLORI.size()]
	draw_circle(c, rr, UI.NOTTE)
	draw_circle(c, rr * .94, col)
	var t := UI.img("volti/%d.webp" % (int(g.get("volto", 0)) % 12))
	if t == null:
		UI.disco(self, c, rr, col, UI.iniziali(g.nome))
		return
	var P := PackedVector2Array()
	var U := PackedVector2Array()
	var rq := rr * .84
	for k in 32:
		var a := TAU * k / 32
		P.append(c + Vector2(cos(a), sin(a)) * rq)
		U.append(Vector2(.5 + cos(a) * .5, .5 + sin(a) * .5))
	draw_colored_polygon(P, Color.WHITE, U, t)

## Le caselle delle fasi costruite (la Grande Muraglia le costruisce in qualsiasi ordine)
static func fasi_fatte(g: Dictionary) -> Array:
	var F: Array = g.get("fatte", [])
	if F.is_empty():
		return range(int(g.fasi))
	return F.map(func(f): return int(f.i))
## La plancia della meraviglia: le fasi costruite hanno sotto la carta dell'era, come sul tavolo
func _plancia(r: Rect2, g: Dictionary, j: int) -> void:
	var F: Array = Motore.MER[g.mer].lati[g.lato]
	var nf := F.size()
	var ora := Time.get_ticks_msec()
	var fatti := fasi_fatte(g)
	# carte sotto le fasi costruite: sporge il fondo del dorso dell'era, come sul tavolo
	for f in fatti:
		var cx := _centro_fase(r, nf, f)
		var cw := r.size.x * .15
		var vis := r.size.y * .12
		var hc := cw / R
		var q := Rect2(cx - cw / 2, r.end.y - 2, cw, vis)
		draw_texture_rect_region(UI.dorso(1 + mini(f, 2)), q, Rect2(0, 801.0 * (1.0 - vis / hc), 520, 801.0 * vis / hc))
	draw_texture_rect(UI.meraviglia(g.mer, g.lato), r, false)
	draw_rect(r, Color(UI.NOTTE, .9), false, 2)
	for f in nf:
		var cx := _centro_fase(r, nf, f)
		var q := Rect2(cx - r.size.x / nf * .42, r.position.y + r.size.y * .73, r.size.x / nf * .84, r.size.y * .25)
		if fatti.has(f):
			draw_rect(q, Color(UI.ORO_CHIARO, .18))
			draw_rect(q, UI.ORO_CHIARO, false, 2)
			var ic := r.size.y * .20
			draw_texture_rect(UI.icona("punti"), Rect2(q.position.x + 2, q.position.y - ic * .55, ic, ic), false)
		else:
			draw_rect(q, Color(0, 0, 0, .18))
	if _fasi.has(j):
		var e := ora - int(_fasi[j])
		if e < 1600:
			var a := sin(PI * e / 1600.0)
			draw_rect(r.grow(4), Color(UI.ORO_CHIARO, a), false, 5)
func _centro_fase(r: Rect2, nf: int, f: int) -> float:
	# le fasi stanno in fila nella parte bassa della plancia
	match nf:
		2: return r.position.x + r.size.x * [.33, .70][f]
		4: return r.position.x + r.size.x * [.15, .38, .62, .86][f]
	return r.position.x + r.size.x * [.18, .50, .82][f]

## Le carte costruite impilate per colore: si vede la fascia in alto di ogni carta, dove sta l'effetto
func _pile(r: Rect2, g: Dictionary, j: int) -> void:
	var col := {}
	for id in g.carte:
		var c: String = Motore.C[id].col
		if not col.has(c):
			col[c] = []
		col[c].append(id)
	var usati := ORDINE.filter(func(c): return col.has(c))
	if usati.is_empty():
		UI.scrivi(self, r.position + Vector2(8, 30), "Nessun edificio" if j != io else "Ancora nessun edificio", 21, Color(UI.PAPIRO, .5), UI.font_corsivo)
		return
	var nc := maxi(usati.size(), 5)
	var gap := 6.0
	var cw := (r.size.x - gap * (nc - 1)) / nc
	var maxn := 1
	for c in usati:
		maxn = maxi(maxn, col[c].size())
	var ch := cw / R
	var fascia := ch * .25
	if fascia * (maxn - 1) + ch > r.size.y:
		# poco spazio: carte più piccole o fasce più strette
		ch = minf(ch, r.size.y / (1 + (maxn - 1) * .25))
		cw = ch * R
		fascia = (r.size.y - ch) / maxf(maxn - 1, 1)
		fascia = minf(fascia, ch * .25)
	var ora := Time.get_ticks_msec()
	var x := r.position.x + (r.size.x - (cw + gap) * usati.size() + gap) / 2
	for c in usati:
		var L: Array = col[c]
		for k in L.size():
			var q := Rect2(x, r.position.y + k * fascia, cw, ch)
			var id: String = L[k]
			var chiave := "%d|%s" % [j, id]
			var a := 1.0
			if _nuove.has(chiave):
				var e := ora - int(_nuove[chiave])
				if e < 1400:
					a = clampf(e / 500.0, 0, 1)
					q = q.grow((1.0 - a) * cw * .25)
			draw_texture_rect(UI.carta(id), q, false, Color(1, 1, 1, a))
			if _nuove.has(chiave) and ora - int(_nuove[chiave]) < 1400:
				draw_rect(q, Color(UI.ORO_CHIARO, 1.0 - (ora - int(_nuove[chiave])) / 1400.0), false, 3)
			var vis := Rect2(q.position, Vector2(cw, fascia if k < L.size() - 1 else ch))
			_zona(vis, "carta", id)
		x += cw + gap

## Le risorse che la città produce, sotto la plancia (solo nella propria città)
func _risorse(r: Rect2, g: Dictionary) -> void:
	if r.size.y < 24:
		return
	var P: Array = g.get("prod", [])
	var ic := clampf(r.size.y * .70, 22.0, 36.0)
	var x := r.position.x
	var y := r.position.y + 2
	UI.scrivi(self, Vector2(x, y + ic * .72), "Produci:", 20, UI.PAPIRO, UI.font_medio)
	x += UI.larghezza("Produci:", 20) + 10
	for p in P:
		var o: String = p[0]
		var w := ic * o.length() + 4
		if x + w > r.end.x:
			x = r.position.x
			y += ic + 6
			if y + ic > r.end.y:
				break
		for k in o.length():
			draw_texture_rect(UI.icona(o[k]), Rect2(x + k * ic, y, ic, ic), false, Color(1, 1, 1, 1.0 if p[1] else .75))
		if o.length() > 1:
			draw_rect(Rect2(x - 2, y - 2, ic * o.length() + 4, ic + 4), Color(UI.ORO, .7), false, 2)
		x += w + 8
	# simboli scientifici
	var s: Array = g.get("sci", [0, 0, 0, 0])
	if s[0] + s[1] + s[2] + s[3] > 0:
		y += ic + 8
		x = r.position.x
		if y + ic <= r.end.y:
			for k in 4:
				if s[k] > 0:
					draw_texture_rect(UI.icona(["co", "in", "ta", "co"][k]), Rect2(x, y, ic, ic), false, Color(1, 1, 1, 1) if k < 3 else Color(1, .9, .5))
					UI.scrivi(self, Vector2(x + ic + 2, y + ic * .78), "%d%s" % [s[k], "?" if k == 3 else ""], int(ic * .66), UI.PAPIRO, UI.font_titoli, UI.NOTTE)
					x += ic + 44

# ---------------------------------------------------------------- informazioni e mano
func _informazioni(r: Rect2) -> void:
	draw_style_box(UI.foglio(12, 0), r)
	var x := r.position.x + 20
	var w := r.size.x - 40
	var y := r.position.y + 16
	var g: Dictionary = v.g[io]
	var pend: Variant = mia.get("pend")
	var t := ""
	if v.fine:
		t = "La partita è finita."
	elif pend != null and pend.k == "scarti":
		t = "Alicarnasso: scegli una carta dagli scarti da costruire gratis."
	elif pend != null and pend.k == "settima":
		t = "Babilonia: puoi giocare anche l'ultima carta."
	elif pend != null and pend.k == "nave":
		t = "Armada: scegli la flotta che avanza di uno spazio, gratis."
	elif pend != null and pend.k == "isola":
		t = "Armada: la tua flotta verde esplora. Scegli l'isola da tenere."
	elif pend != null and pend.k == "babele":
		t = "Torre di Babele: scegli la tessera da tenere; le altre passano al vicino di sinistra. Alla fine ne avrai tre."
	elif pend != null and pend.k == "mummia":
		t = "Abu Simbel: scegli il leader da mummificare. Perde il suo effetto e a fine partita vale il doppio del suo costo."
	elif pend != null and pend.k == "draft" and not attesa:
		t = "Scegli il leader da tenere: gli altri passano al vicino di destra. Alla fine ne avrai quattro."
	elif pend != null and pend.k == "capo" and not attesa:
		t = "Inizio dell'era: gioca uno dei tuoi leader. Puoi reclutarlo pagando le monete, usarlo per la meraviglia o venderlo per 3 monete."
	elif pend != null and pend.k == "recluta":
		t = "Roma: puoi reclutare subito uno dei tuoi leader, pagandolo."
	elif attesa or pend == null:
		var chi := []
		for i in v.g.size():
			if v.g[i].get("attesa", false):
				chi.append(v.g[i].nome)
		t = "Aspetto %s." % _elenco(chi) if chi.size() > 0 else "Si gira la mano..."
	else:
		t = "Scegli una carta: costruiscila, usala per la meraviglia o vendila per 3 monete."
	if not guida.is_empty() and guida.get("testo", "") != "":
		t = guida.testo
	var px := 25
	var testo := UI.font_testo
	var h := testo.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, px).y
	while h > r.size.y * .55 and px > 16:
		px -= 1
		h = testo.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, px).y
	draw_multiline_string(UI.font_medio, Vector2(x, y + px), t, HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, UI.INCHIOSTRO)
	y += h + 14
	if not guida.is_empty() and guida.get("avanti", false):
		var q := Rect2(x, y, w, 52)
		_pulsante(q, "Avanti", 24, true, q.has_point(_mouse))
		_zona(q, "comando", "guida")
		y += 62
	# vicini: chi c'è a sinistra e a destra, e i loro scudi
	var n: int = v.g.size()
	var s := (io + 1) % n
	var d := (io + n - 1) % n
	var righe := [["A sinistra", s], ["A destra", d]]
	for z in righe:
		var a: Dictionary = v.g[z[1]]
		if y + 34 > r.end.y - 64:
			break
		UI.scrivi(self, Vector2(x, y + 24), "%s: %s" % [z[0], a.nome], 22, UI.BRONZO, UI.font_medio)
		var ic := 30.0
		var sx := r.end.x - 20 - 160
		draw_texture_rect(UI.icona("scudo"), Rect2(sx, y, ic, ic), false)
		UI.scrivi(self, Vector2(sx + ic + 4, y + 24), str(a.scudi), 24, UI.INCHIOSTRO, UI.font_titoli)
		draw_texture_rect(UI.icona("moneta"), Rect2(sx + 80, y, ic, ic), false)
		UI.scrivi(self, Vector2(sx + 80 + ic + 4, y + 24), str(a.monete), 24, UI.INCHIOSTRO, UI.font_titoli)
		y += 36
	var capi: Array = mia.get("capi", [])
	if capi.size() > 0 and not (pend != null and pend.k in ["capo", "recluta"]):
		var hc := minf(110.0, r.end.y - 70 - y - 30)
		if hc > 50:
			UI.scrivi(self, Vector2(x, y + 22), "I tuoi leader:", 21, UI.BRONZO, UI.font_medio)
			for k in capi.size():
				var q := Rect2(x + 150 + k * (hc * R + 8), y, hc * R, hc)
				draw_texture_rect(UI.carta(capi[k]), q, false)
				_zona(q, "carta", capi[k])
			y += hc + 10
	if consiglio != "" and y + 40 < r.end.y - 64:
		var ch := UI.font_corsivo.get_multiline_string_size(consiglio, HORIZONTAL_ALIGNMENT_LEFT, w, 22).y
		draw_multiline_string(UI.font_corsivo, Vector2(x, y + 24), consiglio, HORIZONTAL_ALIGNMENT_LEFT, w, 22, int((r.end.y - 70 - y) / 26), UI.BLU)
		y += ch + 8
	if pend != null and not attesa and not v.fine:
		var q := Rect2(x, r.end.y - 62, w, 50)
		_pulsante(q, "Consiglio", 22, false, q.has_point(_mouse))
		_zona(q, "comando", "consiglio")

func _elenco(L: Array) -> String:
	if L.size() <= 1:
		return "".join(L)
	return ", ".join(L.slice(0, -1)) + " e " + L[-1]

## La mano: le carte sono i comandi. Toccata una carta, sopra compaiono le azioni.
func _mano(r: Rect2) -> void:
	var M: Array = mia.get("mano", [])
	var pend: Variant = mia.get("pend")
	if pend != null and pend.k == "scarti":
		_scelta_scarti(r)
		return
	if pend != null and tess_k >= 0 and pend.k in ["carta", "settima"]:
		# scelta della tessera da costruire scartando la carta
		var TT: Array = mia.get("tessere", [])
		var sz2 := minf(r.size.y - 110, 240.0)
		var x2 := r.get_center().x - (TT.size() * (sz2 + 24) - 24) / 2
		UI.scrivi(self, Vector2(r.get_center().x - UI.larghezza("Quale tessera costruisci? La carta va negli scarti.", 26) / 2, r.position.y + 26), "Quale tessera costruisci? La carta va negli scarti.", 26, UI.ORO_CHIARO, null, UI.NOTTE)
		for k in TT.size():
			var q := Rect2(x2 + k * (sz2 + 24), r.position.y + 44, sz2, sz2)
			draw_texture_rect(UI.tessera(int(TT[k])), q, false)
			if q.has_point(_mouse):
				draw_rect(q.grow(4), UI.ORO_CHIARO, false, 4)
				var t2: String = Motore.TESSERE[int(TT[k])]
				UI.scrivi(self, Vector2(r.get_center().x - UI.larghezza(t2, 22) / 2, r.end.y - 62), t2, 22, UI.PAPIRO, null, UI.NOTTE)
			_zona(q, "azione", [11, k])
		var b2 := Rect2(r.get_center().x - 130, r.end.y - 48, 260, 44)
		_pulsante(b2, "Annulla", 22, false, b2.has_point(_mouse))
		_zona(b2, "azione", [12, 0])
		return
	if pend != null and pend.k == "nave":
		var usate: Array = mia.get("navi_usate", [])
		var N: Array = mia_g().get("navi", [0, 0, 0, 0])
		var t3 := "Quale flotta fai avanzare di uno spazio, gratis?"
		UI.scrivi(self, Vector2(r.get_center().x - UI.larghezza(t3, 28) / 2, r.position.y + 40), t3, 28, UI.ORO_CHIARO, null, UI.NOTTE)
		var bw := 260.0
		var x3 := r.get_center().x - (4 * (bw + 16) - 16) / 2
		for c in 4:
			var b := Rect2(x3 + c * (bw + 16), r.position.y + 80, bw, 70)
			var ok: bool = int(N[c]) < 6 and not usate.has(c)
			draw_style_box(UI.riquadro(NAVI_COL[c] if ok else Color(.3, .3, .3), Color.WHITE if b.has_point(_mouse) and ok else UI.NOTTE, 3, 12, 0), b)
			var tt := "Flotta %s (%d)" % [Motore.NOMI_FLOTTE[c], int(N[c])]
			UI.scrivi(self, Vector2(b.get_center().x - UI.larghezza(tt, 24, UI.font_titoli) / 2, b.get_center().y + 9), tt, 24, Color.WHITE, UI.font_titoli, UI.NOTTE)
			if ok:
				_zona(b, "azione", [13, c])
		return
	if pend != null and pend.k == "isola":
		var IS: Array = mia.get("isola_scelta", [])
		var iw := minf((r.size.x - 60) / maxf(1, IS.size()) - 16, 360.0)
		var ih := iw * 0.645
		var x4 := r.get_center().x - (IS.size() * (iw + 16) - 16) / 2
		UI.scrivi(self, Vector2(r.get_center().x - UI.larghezza("Scegli l'isola da scoprire", 26) / 2, r.position.y + 26), "Scegli l'isola da scoprire", 26, UI.ORO_CHIARO, null, UI.NOTTE)
		for k in IS.size():
			var q := Rect2(x4 + k * (iw + 16), r.position.y + 44, iw, ih)
			if k == sel:
				draw_rect(q.grow(5), UI.ORO_CHIARO, false, 5)
			draw_texture_rect(UI.isola(IS[k]), q, false)
			_zona(q, "mano", k)
		if sel >= 0 and sel < IS.size():
			var tx := " ".join(Motore.ISOLE[IS[sel]].eff.map(func(e): return Motore.testo_effetto(e)))
			UI.scrivi(self, Vector2(r.get_center().x - UI.larghezza(tx, 22) / 2, minf(r.position.y + 44 + ih + 30, r.end.y - 58)), tx, 22, UI.PAPIRO, null, UI.NOTTE)
			var b2 := Rect2(r.get_center().x - 200, r.end.y - 48, 400, 46)
			_pulsante(b2, "Scopri questa isola", 24, true, b2.has_point(_mouse))
			_zona(b2, "azione", [14, sel])
		return
	if pend != null and pend.k == "babele":
		var TM: Array = mia.get("tess_mano", [])
		var sz := minf(r.size.y - 90, 260.0)
		var x0 := r.get_center().x - (TM.size() * (sz + 24) - 24) / 2
		for k in TM.size():
			var q := Rect2(x0 + k * (sz + 24), r.position.y + 10, sz, sz)
			if k == sel:
				draw_rect(q.grow(5), UI.ORO_CHIARO, false, 5)
			draw_texture_rect(UI.tessera(int(TM[k])), q, false)
			_zona(q, "mano", k)
		if sel >= 0 and sel < TM.size():
			var t: String = Motore.TESSERE[int(TM[sel])]
			UI.scrivi(self, Vector2(r.get_center().x - UI.larghezza(t, 24) / 2, r.position.y + sz + 46), t, 24, UI.PAPIRO, null, UI.NOTTE)
			var b := Rect2(r.get_center().x - 200, r.end.y - 50, 400, 48)
			_pulsante(b, "Tieni questa tessera", 24, true, b.has_point(_mouse))
			_zona(b, "azione", [10, sel])
		return
	if pend != null and pend.k == "debito":
		var due: int = int(mia.get("deve", 0))
		var pu: int = mini(due, int(mia_g().get("monete", 0)))
		var t := "Devi pagare %d %s alla banca. Ogni moneta che non paghi diventa un debito: -1 punto a fine partita." % [due, "moneta" if due == 1 else "monete"]
		UI.scrivi(self, Vector2(r.position.x + (r.size.x - UI.larghezza(t, 26)) / 2, r.position.y + r.size.y * .35), t, 26, UI.PAPIRO, null, UI.NOTTE)
		var w := 420.0
		var b1 := Rect2(r.get_center().x - w - 12, r.position.y + r.size.y * .5, w, 60)
		var b2 := Rect2(r.get_center().x + 12, b1.position.y, w, 60)
		if pu > 0:
			_pulsante(b1, "Paga %d%s" % [pu, (" e prendi %d debiti" % (due - pu)) if due > pu else ""], 24, true, b1.has_point(_mouse))
			_zona(b1, "azione", [8, pu])
		_pulsante(b2, "Prendi %d %s" % [due, "debito" if due == 1 else "debiti"], 24, false, b2.has_point(_mouse))
		_zona(b2, "azione", [8, 0])
		return
	if M.is_empty():
		var t := "Le tue carte arrivano all'inizio dell'era." if not v.fine else ""
		UI.scrivi(self, r.position + Vector2(20, r.size.y / 2), t, 26, Color(UI.PAPIRO, .6), UI.font_corsivo)
		return
	var n := M.size()
	var ch := r.size.y - 8
	var cw := ch * R
	var gap := 14.0
	if (cw + gap) * n > r.size.x:
		cw = (r.size.x - gap * (n - 1)) / n
		ch = cw / R
	var x0 := r.position.x + (r.size.x - (cw + gap) * n + gap) / 2
	var O: Array = mia.get("opz", [])
	var draft: bool = pend != null and pend.k in ["draft", "mummia"]
	var evid: Array = guida.get("evidenzia", [])
	for k in n:
		var su := k == sel
		var q := Rect2(x0 + k * (cw + gap), r.end.y - ch - (34.0 if su else 0.0), cw, ch)
		if k == sel:
			draw_rect(q.grow(5), UI.ORO_CHIARO, false, 5)
		draw_texture_rect(UI.carta(M[k]), q, false)
		if O.size() > k and not attesa:
			var o: Dictionary = O[k]
			if o.doppia:
				_nastro(q, "Già costruita", UI.GRIGIO)
			elif o.gratis != "" and Motore.C[M[k]].col != "bianco":
				_nastro(q, "Gratis: catena" if o.gratis == "catena" else "Gratis: Ramses", UI.VERDE)
			elif o.c.is_empty():
				draw_rect(q, Color(0, 0, 0, .35))
				_nastro(q, "Non puoi costruirla", Color(.35, .3, .25))
			else:
				var p: Array = o.c[0]
				var tot: int = p[0] + p[1] + (int(p[2]) if p.size() > 2 else 0) + int(o.m)
				if tot > 0:
					_nastro(q, "Costa %d %s" % [tot, "moneta" if tot == 1 else "monete"], UI.BRONZO)
		if attesa and pend == null and v.g[io].get("ultima") != null:
			pass
		if evid.has(k):
			var a := .5 + .5 * sin(Time.get_ticks_msec() / 220.0)
			draw_rect(q.grow(8), Color(UI.ORO_CHIARO, a), false, 6)
		if cons_mossa.size() > 1 and cons_mossa[1] == k:
			draw_rect(q.grow(3), UI.BLU.lightened(.3), false, 4)
		_zona(q, "mano", k)
	if attesa:
		var q := Rect2(r.position.x, r.position.y, r.size.x, r.size.y)
		draw_rect(q, Color(UI.NOTTE, .45))
		var t := "Hai scelto. Aspetta gli altri giocatori."
		UI.scrivi(self, Vector2(r.position.x + (r.size.x - UI.larghezza(t, 34, UI.font_titoli)) / 2, r.get_center().y + 12), t, 34, UI.ORO_CHIARO, UI.font_titoli, UI.NOTTE)
		return
	if draft and sel >= 0 and sel < n:
		var w := clampf(cw * 1.55, 260, 420)
		var b := Rect2(clampf(x0 + sel * (cw + gap) + cw / 2 - w / 2, 10, size.x - w - 10), r.end.y - ch - 34 - 70, w, 54)
		var mum: bool = pend.k == "mummia"
		_pulsante(b, "Mummifica questo leader" if mum else "Tieni questo leader", 24, true, b.has_point(_mouse))
		_zona(b, "azione", [7 if mum else 5, sel])
	elif sel >= 0 and sel < n and O.size() > sel:
		_azioni(Rect2(x0 + sel * (cw + gap), r.end.y - ch - 34, cw, ch), sel, O[sel])

func _nastro(q: Rect2, t: String, col: Color) -> void:
	var px := int(clampf(q.size.x * .105, 13, 22))
	var h := px * 1.55
	var b := Rect2(q.position.x + 3, q.end.y - h - q.size.y * .015, q.size.x - 6, h)
	draw_rect(b, Color(col, .92))
	var p := px
	while p > 10 and UI.larghezza(t, p) > b.size.x - 6:
		p -= 1
	UI.scrivi(self, Vector2(b.position.x + (b.size.x - UI.larghezza(t, p)) / 2, b.position.y + h * .72), t, p, UI.PAPIRO)

## I pulsanti delle azioni sopra la carta scelta
var tess_k := -1
func mia_g() -> Dictionary:
	return v.g[int(mia.i)] if mia.has("i") and int(mia.i) < v.g.size() else {}
func _azioni(q: Rect2, k: int, o: Dictionary) -> void:
	var B := []
	var id: String = mia.mano[k]
	var ip: int = pag.get(k, 0)
	var pk: String = mia.pend.k if mia.get("pend") != null else ""
	if pk == "recluta":
		if not o.c.is_empty():
			B.append(["Recluta subito%s" % ((" (%d %s)" % [int(o.m), "moneta" if int(o.m) == 1 else "monete"]) if int(o.m) > 0 else " gratis"), [6, k], true])
		B.append(["Nessuno", [6, -1], false])
	elif Motore.C[id].col == "bianco":
		if not o.c.is_empty():
			B.append(["Recluta%s" % ((" (%d %s)" % [int(o.m), "moneta" if int(o.m) == 1 else "monete"]) if int(o.m) > 0 else " gratis"), [0, k], true])
	elif not o.doppia:
		if o.gratis != "":
			B.append(["Costruisci gratis", [0, k], true])
		elif not o.c.is_empty():
			ip = clampi(ip, 0, o.c.size() - 1)
			var p: Array = o.c[ip]
			B.append([_testo_paga("Costruisci", p, int(o.m)), [0, k], true])
		if o.get("o", false):
			B.append(["Costruisci gratis (Caligola)" if Motore.C[id].col == "nero" else "Costruisci gratis (Olimpia)", [3, k], true])
	if o.get("cn", []).size() > 0:
		var fl: int = Motore.FLOTTE.find(Motore.C[id].col)
		B.append([_testo_paga("Costruisci e flotta %s" % Motore.NOMI_FLOTTE[fl], o.cn[0], int(o.get("nm", 0))), [400, k], true])
	if o.get("on", []).size() > 0:
		B.append([_testo_paga("Gratis e flotta %s" % Motore.NOMI_FLOTTE[Motore.FLOTTE.find(Motore.C[id].col)], o.on[0], int(o.get("onm", 0))), [401, k], true])
	if o.get("cp", []).size() > 0:
		var PR: Dictionary = Motore.PROGETTI[str(v.progetto)]
		B.append([_testo_paga("Costruisci e partecipa: %s" % PR.nome, o.cp[0], int(o.get("cm", 0))), [300, k], true])
	if pk != "recluta":
		var FF: Array = o.get("ff", [])
		if FF.is_empty() and not o.f.is_empty():
			FF = [[int(mia_g().get("fasi", 0)), o.f, []]]
		for q2 in FF.size():
			var ff: Array = FF[q2]
			var et := "Fase della meraviglia"
			if ff.size() > 2 and not (ff[2] as Array).is_empty():
				et = "Fase %d (copia %s)" % [int(ff[0]) + 1, Motore.MER[v.g[int(ff[2][0])].mer].nome] if FF.size() == 1 else "Copia la fase %d di %s" % [int(ff[2][1]) + 1, Motore.MER[v.g[int(ff[2][0])].mer].nome]
			elif FF.size() > 1:
				et = "Fase %d della meraviglia" % (int(ff[0]) + 1)
			B.append([_testo_paga(et, ff[1][0], 0), [100 + q2, k], false])
			if ff.size() > 3 and (ff[3] as Array).size() > 0:
				var flm: int = int(Motore.CANTIERI[int(mia_g().get("cantiere", 0))].mer)
				var et2 := "Fase e flotta %s" % Motore.NOMI_FLOTTE[flm] if FF.size() == 1 else "Fase %d e flotta %s" % [int(ff[0]) + 1, Motore.NOMI_FLOTTE[flm]]
				B.append([_testo_paga(et2, ff[3][0], int(ff[4])), [500 + q2, k], false])
		B.append(["Vendi: +3 monete", [2, k], false])
		if v.get("esp", []).has("armada") and int(mia_g().get("navi", [0, 0, 0, 0])[1]) < 6:
			B.append(["Scarta: flotta gialla avanza", [402, k], false])
		var TT: Array = mia.get("tessere", [])
		if pk != "capo" and TT.size() > 0:
			B.append(["Tessera della torre", [200, k], false])
	var w := clampf(q.size.x * 1.55, 260, 420)
	var bh := 50.0
	var x := clampf(q.get_center().x - w / 2, 10, size.x - w - 10)
	var y := q.position.y - 12 - (bh + 8) * B.size()
	if o.c.size() > 1 and o.gratis == "":
		y -= bh + 8
		var r := Rect2(x, y, w, bh)
		_pulsante(r, "Altro modo di pagare (%d di %d)" % [ip + 1, o.c.size()], 19, false, r.has_point(_mouse))
		_zona(r, "paga", [k, 1])
		y += bh + 8
	for b in B:
		var r := Rect2(x, y, w, bh)
		_pulsante(r, b[0], 22, b[2], r.has_point(_mouse))
		_zona(r, "azione", b[1])
		y += bh + 8
	# lente sulla carta
	var lq := Rect2(q.end.x - 44, q.position.y + 4, 40, 40)
	draw_circle(lq.get_center(), 19, Color(UI.NOTTE, .8))
	UI.numero(self, lq.get_center(), "?", 26, UI.ORO_CHIARO, UI.NOTTE)
	_zona(lq, "lente_mano", k)
func _testo_paga(t: String, p: Array, m: int) -> String:
	var n: int = v.g.size()
	var s := []
	var banca: int = m + (int(p[2]) if p.size() > 2 else 0)
	if banca > 0:
		s.append("%d alla banca" % banca)
	if p[0] > 0:
		s.append("%d a %s" % [p[0], v.g[(io + 1) % n].nome])
	if p[1] > 0:
		s.append("%d a %s" % [p[1], v.g[(io + n - 1) % n].nome])
	return t + ("" if s.is_empty() else " (%s)" % ", ".join(s))

## Alicarnasso: le carte scartate, si tocca quella da costruire
func _scelta_scarti(r: Rect2) -> void:
	var L: Array = v.get("sca", [])
	var ok: Array = mia.get("ok_scarti", [])
	var n := L.size()
	var ch := r.size.y - 60
	var cw := ch * R
	var gap := 8.0
	if (cw + gap) * n > r.size.x - 260:
		cw = (r.size.x - 260 - gap * (n - 1)) / maxf(n, 1)
		ch = cw / R
	for k in n:
		var q := Rect2(r.position.x + k * (cw + gap), r.end.y - ch, cw, ch)
		draw_texture_rect(UI.carta(L[k]), q, false, Color(1, 1, 1, 1.0 if k < ok.size() and ok[k] else .4))
		if k < ok.size() and ok[k]:
			_zona(q, "azione", [9, k])
	var b := Rect2(r.end.x - 240, r.end.y - 60, 230, 54)
	_pulsante(b, "Nessuna", 24, false, b.has_point(_mouse))
	_zona(b, "azione", [9, -1])
	UI.scrivi(self, Vector2(r.position.x, r.position.y + 30), "Tocca la carta da costruire gratis (le carte chiare)", 26, UI.ORO_CHIARO, UI.font_titoli, UI.NOTTE)

# ---------------------------------------------------------------- TV: fascia centrale
func _fascia_centrale(r: Rect2) -> void:
	draw_style_box(UI.riquadro(Color(UI.NOTTE, .78), UI.ORO, 2, 12, 0), r)
	var era: int = v.era
	var dorso := UI.dorso(era)
	var h := r.size.y - 12
	draw_texture_rect(dorso, Rect2(r.position.x + 10, r.position.y + 6, h * R, h), false)
	var x := r.position.x + 20 + h * R
	var t := "Era %s" % ["", "I", "II", "III"][era] if not v.fine else "Fine della partita"
	UI.scrivi(self, Vector2(x, r.get_center().y + 16), t, 42, UI.ORO_CHIARO, UI.font_deco, UI.NOTTE)
	x += UI.larghezza(t, 42, UI.font_deco) + 30
	if v.fine:
		return
	var s := "turno %d" % mini(int(v.turno), 6)
	UI.scrivi(self, Vector2(x, r.get_center().y + 12), s, 28, UI.PAPIRO, UI.font_titoli)
	x += UI.larghezza(s, 28, UI.font_titoli) + 30
	_freccia(Vector2(x + 26, r.get_center().y), v.dir == "sx", 24, UI.ORO)
	UI.scrivi(self, Vector2(x + 64, r.get_center().y + 10), "le carte passano a %s" % ("sinistra" if v.dir == "sx" else "destra"), 24, UI.PAPIRO)
	# chi ha già scelto
	var n: int = v.g.size()
	var d := r.size.y * .62
	var xx := r.end.x - 20 - n * (d + 10)
	UI.scrivi(self, Vector2(xx - UI.larghezza("Hanno scelto:", 22) - 14, r.get_center().y + 8), "Hanno scelto:", 22, UI.PAPIRO)
	for i in n:
		var c := Vector2(xx + i * (d + 10) + d / 2, r.get_center().y)
		_ritratto(c, d / 2, v.g[i])
		if not v.g[i].get("attesa", false):
			draw_circle(c + Vector2(d * .32, d * .32), d * .2, UI.VERDE)
			draw_arc(c + Vector2(d * .32, d * .32), d * .2, 0, TAU, 16, UI.PAPIRO, 2)
		else:
			draw_circle(c, d / 2, Color(0, 0, 0, .45))

# ---------------------------------------------------------------- conflitti di fine era
func _disegna_guerra() -> void:
	var e := Time.get_ticks_msec() - _guerra_t
	if _guerra.is_empty() or e > 5200:
		return
	var a := clampf(minf(e / 300.0, (5200 - e) / 400.0), 0, 1)
	var n := _guerra.size()
	var rh := 64.0
	var w := 860.0
	var h := 110 + n * rh
	var r := Rect2((size.x - w) / 2, (size.y - h) / 2, w, h)
	draw_style_box(UI.foglio(16, 0, Color(UI.PAPIRO, a), Color(UI.NOTTE, a), 3), r)
	var era_fine := int(v.era) - 1 if not v.fine else 3
	var t := "Conflitti dell'Era %s" % ["", "I", "II", "III"][clampi(era_fine, 1, 3)]
	UI.scrivi(self, Vector2(r.position.x + (w - UI.larghezza(t, 40, UI.font_titoli)) / 2, r.position.y + 58), t, 40, Color(UI.ROSSO, a), UI.font_titoli)
	for k in n:
		var z: Array = _guerra[k]
		var y := r.position.y + 84 + k * rh
		var A: Dictionary = v.g[z[0]]
		var B: Dictionary = v.g[z[1]]
		var pari := z.size() > 4
		var ic := 44.0
		_ritratto(Vector2(r.position.x + 50, y + rh / 2), 24, A)
		UI.scrivi(self, Vector2(r.position.x + 84, y + 42), "%s  %d" % [A.nome, z[2]], 27, Color(UI.INCHIOSTRO, a), UI.font_titoli)
		var mid := r.position.x + w / 2
		if pari:
			UI.scrivi(self, Vector2(mid - 30, y + 42), "pari", 26, Color(UI.GRIGIO, a), UI.font_corsivo)
		else:
			draw_texture_rect(UI.icona("mil_%d" % Motore.VITTORIA[clampi(era_fine, 1, 3)]), Rect2(mid - ic - 6, y + 10, ic, ic), false, Color(1, 1, 1, a))
			draw_texture_rect(UI.icona("mil_-1"), Rect2(mid + 6, y + 10, ic, ic), false, Color(1, 1, 1, a))
		var tb := "%d  %s" % [z[3], B.nome]
		UI.scrivi(self, Vector2(r.end.x - 84 - UI.larghezza(tb, 27, UI.font_titoli), y + 42), tb, 27, Color(UI.INCHIOSTRO, a), UI.font_titoli)
		_ritratto(Vector2(r.end.x - 50, y + rh / 2), 24, B)

# ---------------------------------------------------------------- replay finale, continuo
## rep: {storia, t0, durata, g (giocatori), n}
func avvia_replay(storia: Array, giocatori: Array) -> void:
	var passi := storia.filter(func(s): return s.has("a"))
	rep = {"storia": passi, "t0": Time.get_ticks_msec(), "g": giocatori, "passo": 700.0}
	queue_redraw()
func ferma_replay() -> void:
	rep = {}
	queue_redraw()
func _disegna_replay() -> void:
	var passi: Array = rep.storia
	var e := float(Time.get_ticks_msec() - int(rep.t0))
	var pos := e / float(rep.passo)
	if pos > passi.size() + 2:
		rep = {}
		comando.emit("fine_replay")
		return
	# città ricostruite fino al passo corrente; le carte del passo in corso entrano sfumando
	var n: int = rep.g.size()
	var finte := []
	for i in n:
		var a: Dictionary = rep.g[i]
		finte.append({"nome": a.nome, "col": a.col, "volto": a.volto, "mer": a.mer, "lato": a.lato, "fasi": 0, "carte": [], "monete": 0, "mil": [], "scudi": 0, "ora": 0, "attesa": false})
	var era := 1
	var ora := Time.get_ticks_msec()
	_nuove = {}
	for k in mini(int(pos) + 1, passi.size()):
		var st: Dictionary = passi[k]
		era = int(st.era)
		for z in st.a:
			var i: int = z[0]
			match int(z[2]):
				0, 3, 4:
					finte[i].carte.append(z[1])
					if k == int(pos):
						_nuove["%d|%s" % [i, z[1]]] = ora - int((pos - k) * 1400)
				1:
					finte[i].fasi += 1
	var salva := v
	v = {"g": finte, "era": era, "turno": 1, "fine": true, "fase": "", "dir": "sx", "nsc": 0}
	var W := size.x
	var H := size.y
	draw_rect(Rect2(0, 0, W, 54), Color(UI.NOTTE, .88))
	UI.scrivi(self, Vector2(20, 38), "Replay della partita · Era %s" % ["", "I", "II", "III"][era], 30, UI.ORO_CHIARO, UI.font_titoli)
	var q := Rect2(W - 200, 7, 186, 40)
	_pulsante(q, "Ferma", 22, true, q.has_point(_mouse))
	_zona(q, "comando", "fine_replay")
	var io_prec := io
	io = -1
	_layout_tv(Rect2(0, 58, W, H - 58))
	io = io_prec
	v = salva
