class_name IA
## Giocatori artificiali e consigli.
## Ogni mossa possibile riceve un valore in "punti equivalenti": i punti che dà subito (calcolati davvero)
## più quanto vale per il futuro (risorse, catene, commercio, scudi, scienza), meno le monete spese,
## più (per i livelli alti) il danno evitato togliendo la carta a chi riceverà la mano.
## I pesi seguono i consigli dei giocatori forti di Board Game Arena: risorse presto, niente guerre perse
## in partenza, scienza solo se si raccoglie davvero, carte blu e gilde nell'Era III, togliere le carte
## che servono troppo ai vicini.

const NOMI_LIV := ["", "Facile", "Normale", "Esperto"]

## Domanda di risorse delle carte ancora da giocare, per era: quanto serve ogni risorsa
static var _domanda := {}
static func domanda(era: int) -> Dictionary:
	if _domanda.has(era):
		return _domanda[era]
	var d := {}
	for r in Motore.RISORSE:
		d[r] = 0.0
	for id in Motore.C:
		var c: Dictionary = Motore.C[id]
		if c.esp != "base" or c.era < era:
			continue
		var peso := 1.0 if c.era == era else .6
		for ch in c.r:
			d[ch] += peso
	var tot := 0.0
	for r in d:
		tot += d[r]
	for r in d:
		d[r] = d[r] / maxf(tot, 1.0) * 7.0
	_domanda[era] = d
	return d

## Tutte le mosse legali del giocatore i: [tipo, k, ps, pd]
static func mosse(m: Motore, i: int) -> Array:
	var g: Dictionary = m.S.g[i]
	var L := []
	if g.pend == null:
		return L
	if g.pend.k == "scarti":
		for k in m.S.scarti.size():
			if not m.ha_costruito(g, m.S.scarti[k]):
				L.append([k])
		L.append([-1])
		return L
	for k in g.mano.size():
		var o := m.opzioni(i, g.mano[k])
		if o.c.size() > 0:
			L.append([0, k, o.c[0][0], o.c[0][1]])
			if o.c.size() > 1:
				L.append([0, k, o.c[1][0], o.c[1][1]])
		if o.f.size() > 0:
			L.append([1, k, o.f[0][0], o.f[0][1]])
		if o.o:
			L.append([3, k, 0, 0])
		L.append([2, k, 0, 0])
	return L

static func scegli(m: Motore, i: int) -> Array:
	var g: Dictionary = m.S.g[i]
	var L := mosse(m, i)
	if L.is_empty():
		return []
	var liv: int = int(g.get("liv", 2))
	var best: Array = L[0]
	var bv := -1e9
	for z in L:
		var v := valuta(m, i, z, liv)
		# un po' di imprecisione per i livelli bassi
		v += randf_range(-1, 1) * [0.0, 2.2, .7, .15][liv]
		if v > bv:
			bv = v
			best = z
	return best

## Valore di una mossa per il giocatore i
static func valuta(m: Motore, i: int, z: Array, liv := 3) -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	if g.pend.k == "scarti":
		if z[0] < 0:
			return 0.0
		return _valore_costruzione(m, i, S.scarti[z[0]], 0, 0, 0)
	var id: String = g.mano[z[1]]
	var v := 0.0
	match z[0]:
		0:
			var spesa: int = z[2] + z[3] + (0 if m.catena(g, id) else Motore.C[id].m)
			v = _valore_costruzione(m, i, id, spesa, z[2], z[3])
		1:
			v = _valore_fase(m, i, z[2], z[3])
			# meglio usare per la meraviglia una carta che non serve a nessuno
			v -= _valore_carta_grezzo(m, i, id) * .10
		2:
			v = 3.0 * _val_moneta(S.era, g.monete) - .4
			v -= _valore_carta_grezzo(m, i, id) * .10
		3:
			v = _valore_costruzione(m, i, id, 0, 0, 0) + .3
			# la costruzione gratuita conviene sulle carte care
			v += (Motore.C[id].r.length() + Motore.C[id].m) * .35 - 1.0
	# togliere la carta a chi riceve la mano (Era I e III si passa a sinistra)
	if liv >= 2 and g.mano.size() > 1:
		var rice := m.sx(i) if S.era != 2 else m.dx(i)
		var danno := _valore_carta_grezzo(m, rice, id)
		v += danno * (.22 if liv == 2 else .34)
	return v

static func _val_moneta(era: int, monete: int) -> float:
	# all'inizio le monete servono per comprare; alla fine valgono un terzo di punto
	var base: float = [0.0, .75, .55, .40][era]
	if monete < 3:
		base += .15
	return base

## Punti in più subito (davvero calcolati) + valore futuro
static func _valore_costruzione(m: Motore, i: int, id: String, spesa: int, ps: int, pd: int) -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	var c: Dictionary = Motore.C[id]
	var era: int = S.era
	var prima := m.punti(i)
	g.carte.append(id)
	g.monete -= spesa
	var guad := 0
	for e in c.eff:
		if e[0] == "monete":
			guad += int(e[1])
		elif e[0] == "monete_per":
			guad += m.conta(i, e[1], e[2]) * int(e[3])
	g.monete += guad
	var dopo := m.punti(i)
	var sci_prima := m.simboli(i)
	g.carte.pop_back()
	g.monete += spesa - guad
	var v := float(dopo.tot - prima.tot - (dopo.oro - prima.oro))
	# monete: valore secondo l'era
	v += (guad - spesa) * _val_moneta(era, g.monete)
	# chi riceve le monete ne approfitta un po'
	v -= (ps + pd) * .12
	v += _futuro(m, i, c, sci_prima)
	return v

## Quanto vale per il futuro: risorse, catene, commercio, scudi, scienza
static func _futuro(m: Motore, i: int, c: Dictionary, sci: Dictionary) -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	var era: int = S.era
	var v := 0.0
	var resto: float = (3.0 - era) + (7.0 - S.turno) / 7.0     # quanta partita resta
	var dom := domanda(era)
	var mie := {}
	for f in m.fonti(g):
		for ch in f[0]:
			mie[ch] = mie.get(ch, 0.0) + 1.0 / f[0].length()
	for e in c.eff:
		match e[0]:
			"prod":
				var o: String = e[1].replace("/", "")
				var best := 0.0
				for ch in o:
					best = maxf(best, dom[ch] / (1.0 + mie.get(ch, 0.0) * 1.3))
				var w := best * (1.0 + (o.length() - 1) * .25) * .85
				v += w * resto * .55
			"comm":
				v += resto * (.9 if e[2] == "sd" else .6)
			"scudi":
				v += _valore_scudi(m, i, int(e[1]))
			"sci":
				if era < 3:
					# un simbolo vale di più se ne arriveranno altri
					var n: int = sci.co + sci.in + sci.ta + sci.jolly
					v += (3 - era) * (.7 + n * .25)
	# catene: costruzioni gratuite in futuro
	if era < 3:
		for id in Motore.C:
			var d: Dictionary = Motore.C[id]
			if d.da.has(c.id) and d.era > era:
				v += .9 + d.r.length() * .25
	return v

## Valore di n scudi in più: guarda i due vicini adesso e nelle ere che restano
static func _valore_scudi(m: Motore, i: int, n: int) -> float:
	var S := m.S
	var era: int = S.era
	var mio := m.scudi(i)
	var v := 0.0
	for j in [m.sx(i), m.dx(i)]:
		var suo := m.scudi(j)
		var prima := signf(mio - suo)
		var dopo := signf(mio + n - suo)
		var posta: float = Motore.VITTORIA[era] + 1
		v += (dopo - prima) * posta * .5
		# se si resta indietro di molto non serve inseguire
		if mio + n < suo - 2:
			v -= .3
		# vantaggio per le ere future
		if era < 3:
			v += n * .25 * (3 - era) * (1.0 if mio + n >= suo else .5)
	return v

static func _valore_fase(m: Motore, i: int, ps: int, pd: int) -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	var F := m.fasi_di(g)
	var e: Array = F[g.fasi].eff
	var prima := m.punti(i)
	var sci := m.simboli(i)
	g.fasi += 1
	g.monete -= ps + pd
	var guad := 0
	for x in e:
		if x[0] == "monete":
			guad += int(x[1])
	g.monete += guad
	var dopo := m.punti(i)
	g.fasi -= 1
	g.monete += ps + pd - guad
	var v := float(dopo.tot - prima.tot - (dopo.oro - prima.oro))
	v += (guad - ps - pd) * _val_moneta(S.era, g.monete)
	v += _futuro(m, i, {"id": "", "eff": e}, sci)
	for x in e:
		match x[0]:
			"gratis_era": v += 2.5 * (3 - S.era + 1)
			"scarti": v += 4.0 if S.scarti.size() > 3 else 2.0
			"settima": v += 2.0 * (3 - S.era + 1)
			"copia_gilda": v += 5.0
	return v + .6

## Valore approssimato di una carta per un giocatore qualsiasi (senza pagare): serve per togliere carte ai vicini
static func _valore_carta_grezzo(m: Motore, j: int, id: String) -> float:
	var g: Dictionary = m.S.g[j]
	if m.ha_costruito(g, id):
		return 0.0
	var v := _valore_costruzione(m, j, id, 0, 0, 0)
	var o := m.pagamenti(j, Motore.C[id].r)
	if o.is_empty() and not m.catena(g, id):
		v *= .35
	return maxf(v, 0.0)

## Perché la IA consiglia questa mossa: una frase semplice
static func perche(m: Motore, i: int, z: Array) -> String:
	var g: Dictionary = m.S.g[i]
	if g.pend.k == "scarti":
		if z[0] < 0:
			return "Fra gli scarti non c'è niente che valga la pena."
		return "Dagli scarti conviene prendere %s." % Motore.C[m.S.scarti[z[0]]].nome
	var id: String = g.mano[z[1]]
	var c: Dictionary = Motore.C[id]
	match z[0]:
		1:
			return "Conviene costruire la fase della meraviglia, usando %s che ti serve poco." % c.nome
		2:
			return "Conviene vendere %s per 3 monete: le altre carte non ti danno abbastanza." % c.nome
		3:
			return "Usa la costruzione gratuita di Olimpia per %s, che costerebbe parecchio." % c.nome
	var t := "Conviene costruire %s" % c.nome
	var e: Array = c.eff[0]
	match e[0]:
		"prod": t += ": le risorse servono per tutta la partita"
		"pv": t += ": %d punti sicuri" % e[1]
		"scudi": t += ": con gli scudi puoi vincere i conflitti con i vicini"
		"sci": t += ": i simboli scientifici uguali e i tris valgono molti punti"
		"comm": t += ": comprare dai vicini ti costerà meno"
		"monete", "monete_per": t += ": monete subito"
		"pv_per": t += ": a fine partita vale parecchio"
	if z[2] + z[3] > 0:
		t += " (paghi %d)" % (z[2] + z[3])
	return t + "."
