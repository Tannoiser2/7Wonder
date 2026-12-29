class_name UI
## Stile dell'interfaccia: arenaria, papiro, bronzo e oro, come le carte e le plance di 7 Wonders.
## Titoli in Cinzel (le lettere incise delle carte), testi in Alegreya Sans.

static var font_titoli: Font
static var font_deco: Font
static var font_testo: Font
static var font_medio: Font
static var font_grasso: Font
static var font_corsivo: Font
static var cache := {}

const INCHIOSTRO := Color(0.17, 0.11, 0.06)
const BRONZO := Color(0.33, 0.21, 0.11)
const PAPIRO := Color(0.96, 0.91, 0.78)
const PAPIRO2 := Color(0.87, 0.79, 0.62)
const ORO := Color(0.88, 0.66, 0.24)
const ORO_CHIARO := Color(0.99, 0.86, 0.50)
const ROSSO := Color(0.66, 0.22, 0.13)
const BLU := Color(0.13, 0.36, 0.55)
const VERDE := Color(0.22, 0.50, 0.25)
const GRIGIO := Color(0.42, 0.37, 0.31)
const NOTTE := Color(0.10, 0.07, 0.05)
const COLORI := [Color(0.80, 0.24, 0.16), Color(0.15, 0.45, 0.75), Color(0.27, 0.60, 0.22), Color(0.88, 0.67, 0.12),
	Color(0.52, 0.27, 0.66), Color(0.92, 0.47, 0.13), Color(0.14, 0.62, 0.62)]
const COL_CARTE := {"marrone": Color(0.47, 0.29, 0.16), "grigio": Color(0.58, 0.58, 0.58), "blu": Color(0.16, 0.42, 0.75),
	"giallo": Color(0.93, 0.70, 0.12), "rosso": Color(0.78, 0.17, 0.12), "verde": Color(0.20, 0.55, 0.25), "viola": Color(0.44, 0.22, 0.55)}

static func prepara() -> void:
	if font_titoli == null:
		font_titoli = load("res://assets/font/Cinzel_700.ttf")
		font_deco = load("res://assets/font/CinzelDecorative_700.ttf")
		font_testo = load("res://assets/font/AlegreyaSans_500.ttf")
		font_medio = load("res://assets/font/AlegreyaSans_700.ttf")
		font_grasso = load("res://assets/font/AlegreyaSans_800.ttf")
		font_corsivo = load("res://assets/font/AlegreyaSans_500i.ttf")
static func tema() -> Theme:
	prepara()
	var t := Theme.new()
	t.default_font = font_medio
	t.default_font_size = 26
	return t
static func img(p: String) -> Texture2D:
	var q := "res://assets/img/" + p
	if not cache.has(q):
		cache[q] = load(q) if ResourceLoader.exists(q) else null
	return cache[q]
static func carta(id: String) -> Texture2D:
	return img("carte/%s.webp" % id)
static func dorso(era: int) -> Texture2D:
	return img("carte/dorso_%d.webp" % clampi(era, 1, 3))
static func meraviglia(id: String, lato: int) -> Texture2D:
	return img("meraviglie/%s_%s.webp" % [id, "a" if lato == 0 else "b"])
static func tessera(n: int) -> Texture2D:
	return img("babele/t%d.webp" % n)
static func progetto(id: String) -> Texture2D:
	return img("babele/%s.webp" % id)
static func cantiere(k: int) -> Texture2D:
	return img("cantieri/%d.webp" % k)
static func isola(id: String) -> Texture2D:
	return img("isole/%s.webp" % id)
static func icona(n: String) -> Texture2D:
	return img("icone/%s.png" % n)

static func riquadro(col: Color, bordo := Color(0, 0, 0, 0), spess := 0, raggio := 10, margine := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = bordo
	s.set_border_width_all(spess)
	s.set_corner_radius_all(raggio)
	s.set_content_margin_all(margine)
	return s
## Foglio di papiro con bordo di bronzo e ombra
static func foglio(raggio := 14, margine := 16, col := PAPIRO, bordo := BRONZO, spess := 3) -> StyleBoxFlat:
	var s := riquadro(col, bordo, spess, raggio, margine)
	s.shadow_color = Color(0, 0, 0, .40)
	s.shadow_size = 8
	s.shadow_offset = Vector2(2, 5)
	return s
static func testo(t: String, px := 26, col := INCHIOSTRO, f: Font = null) -> Label:
	prepara()
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f != null else font_medio)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
static func titolo(t: String, px := 40, col := BRONZO) -> Label:
	prepara()
	return testo(t, px, col, font_titoli)
## Testo che va a capo: ha sempre una larghezza minima, così non si schiaccia in colonna
static func paragrafo(t: String, larghezza: float, px := 26, col := INCHIOSTRO, f: Font = null) -> Label:
	var l := testo(t, px, col, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size.x = larghezza
	l.size.x = larghezza
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
static func _colori_testo(b: Button, c: Color, spento: Color) -> void:
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, c)
	b.add_theme_color_override("font_disabled_color", spento)
## Pulsante principale: terracotta con lettere incise
static func bottone(t: String, azione: Callable, larg := 220.0, px := 28, col := ROSSO) -> Button:
	prepara()
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(larg, px * 2.0)
	b.add_theme_font_override("font", font_titoli)
	b.add_theme_font_size_override("font_size", px)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_colori_testo(b, PAPIRO, Color(PAPIRO, .5))
	b.add_theme_stylebox_override("normal", foglio(12, 8, col, NOTTE, 3))
	b.add_theme_stylebox_override("hover", foglio(12, 8, col.lightened(.14), ORO, 3))
	b.add_theme_stylebox_override("pressed", foglio(12, 8, col.darkened(.18), ORO, 3))
	b.add_theme_stylebox_override("disabled", riquadro(Color(GRIGIO, .45), Color(NOTTE, .25), 3, 12, 8))
	var f := riquadro(Color(1, 1, 1, 0), ORO_CHIARO, 4, 14, 8)
	f.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus", f)
	if azione.is_valid():
		b.pressed.connect(azione)
	return b
## Pulsante chiaro di papiro (acceso: bronzo)
static func bottone_carta(t: String, azione: Callable, larg := 160.0, px := 24, acceso := false) -> Button:
	var b := bottone(t, azione, larg, px)
	_colori_testo(b, PAPIRO if acceso else BRONZO, Color(GRIGIO, .5))
	b.add_theme_stylebox_override("normal", foglio(10, 8, BRONZO if acceso else PAPIRO, NOTTE, 3))
	b.add_theme_stylebox_override("hover", foglio(10, 8, BRONZO.lightened(.12) if acceso else Color.WHITE, ROSSO, 3))
	b.add_theme_stylebox_override("pressed", foglio(10, 8, BRONZO.darkened(.2) if acceso else PAPIRO2, ROSSO, 3))
	b.add_theme_stylebox_override("disabled", riquadro(Color(PAPIRO, .35), Color(NOTTE, .2), 2, 10, 8))
	return b
## Pulsante scuro per la barra in alto
static func bottone_barra(t: String, azione: Callable, larg := 130.0) -> Button:
	var b := bottone(t, azione, larg, 21)
	b.custom_minimum_size.y = 44
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", riquadro(Color(1, 1, 1, .10), Color(ORO, .55), 2, 8, 4))
	b.add_theme_stylebox_override("hover", riquadro(ROSSO, ORO_CHIARO, 2, 8, 4))
	b.add_theme_stylebox_override("pressed", riquadro(ROSSO.darkened(.2), ORO_CHIARO, 2, 8, 4))
	return b
static func quadro(t: Texture2D, d: Vector2, copri := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if copri else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = d
	r.size = d
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
static func svuota(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
static func metti(p: Node, n: Control, r: Rect2) -> Control:
	n.position = r.position
	n.size = r.size
	p.add_child(n)
	return n
## Testo con le icone del gioco fra graffe: "Costa {W}{W}"
static func ricco(t: String, larg: float, px := 26, col := INCHIOSTRO) -> RichTextLabel:
	prepara()
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = larg
	r.size.x = larg
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", font_testo)
	r.add_theme_font_override("bold_font", font_grasso)
	r.add_theme_font_override("italics_font", font_corsivo)
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		r.add_theme_font_size_override(k, px)
	r.add_theme_color_override("default_color", col)
	r.text = icone_bb(t, px)
	return r
static func icone_bb(t: String, px: int) -> String:
	var o := ""
	var i := 0
	while i < t.length():
		if t[i] == "{":
			var j := t.find("}", i)
			o += "[img height=%d]res://assets/img/icone/%s.png[/img]" % [int(px * 1.25), t.substr(i + 1, j - i - 1)]
			i = j + 1
		else:
			o += t[i]
			i += 1
	return o
## Volto del giocatore: cerchio del suo colore con le iniziali incise
static func volto(g: Dictionary, d: float) -> Control:
	var c := Volto.new()
	c.col = COLORI[int(g.get("col", 0)) % COLORI.size()]
	c.t = iniziali(str(g.get("nome", "?")))
	c.size = Vector2(d, d)
	c.custom_minimum_size = c.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
static func iniziali(n: String) -> String:
	var p := n.strip_edges().split(" ", false)
	if p.is_empty():
		return "?"
	if p.size() == 1:
		return p[0].substr(0, 2).to_upper()
	return (p[0].substr(0, 1) + p[-1].substr(0, 1)).to_upper()
class Volto extends Control:
	var col := Color.WHITE
	var t := ""
	func _draw() -> void:
		UI.disco(self, size / 2, size.x / 2, col, t)
static func disco(c: CanvasItem, ctr: Vector2, r: float, col: Color, t: String) -> void:
	c.draw_circle(ctr, r, NOTTE)
	c.draw_circle(ctr, r * .92, ORO)
	c.draw_circle(ctr, r * .82, col)
	if t != "":
		numero(c, ctr, t, int(r * (.95 if t.length() < 2 else .78)), PAPIRO, NOTTE)
## Numero centrato con il contorno
static func numero(c: CanvasItem, p: Vector2, t: String, px: int, col: Color, bordo: Color, f: Font = null) -> void:
	prepara()
	var fo := f if f != null else font_titoli
	var w := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var o := p + Vector2(-w / 2, px * .34)
	c.draw_string_outline(fo, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(2, px / 6), bordo)
	c.draw_string(fo, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
## Testo semplice disegnato (sinistra), con contorno facoltativo
static func scrivi(c: CanvasItem, p: Vector2, t: String, px: int, col: Color, f: Font = null, bordo := Color(0, 0, 0, 0), larg := -1.0) -> void:
	prepara()
	var fo := f if f != null else font_medio
	if bordo.a > 0:
		c.draw_string_outline(fo, p, t, HORIZONTAL_ALIGNMENT_LEFT, larg, px, maxi(2, px / 7), bordo)
	c.draw_string(fo, p, t, HORIZONTAL_ALIGNMENT_LEFT, larg, px, col)
static func larghezza(t: String, px: int, f: Font = null) -> float:
	prepara()
	return (f if f != null else font_medio).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
## Alloro dei punti con il numero dentro
static func punti(c: CanvasItem, r: Rect2, n: int) -> void:
	c.draw_texture_rect(icona("punti"), r, false)
	var t := str(n)
	numero(c, r.get_center() + Vector2(0, r.size.y * .02), t, int(r.size.y * (.48 if t.length() < 3 else .38)), PAPIRO, NOTTE)
## Moneta con il valore
static func moneta(c: CanvasItem, r: Rect2, n: int) -> void:
	c.draw_texture_rect(icona("moneta3"), r, false)
	c.draw_circle(r.get_center(), r.size.x * .30, Color(.80, .62, .20))
	numero(c, r.get_center(), str(n), int(r.size.y * (.50 if n < 10 else .40)), PAPIRO, NOTTE)
## Titolo su cartiglio
static func cartiglio(t: String, r: Rect2, px: int, col := INCHIOSTRO) -> Control:
	var p := Panel.new()
	var s := riquadro(PAPIRO, BRONZO, 3, 6, 0)
	s.shadow_color = Color(0, 0, 0, .4)
	s.shadow_size = 6
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = r.position
	p.size = r.size
	var q := px
	prepara()
	while q > 14 and font_titoli.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, q).x > r.size.x * .90:
		q -= 1
	var l := titolo(t, q, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	metti(p, l, Rect2(0, 0, r.size.x, r.size.y))
	return p
