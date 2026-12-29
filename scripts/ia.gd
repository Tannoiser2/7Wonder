class_name IA
## Giocatori artificiali e consigli.
## Ogni mossa possibile riceve un valore in "punti equivalenti": i punti che dà subito (calcolati davvero)
## più quanto vale per il futuro (risorse, catene, commercio, scudi, scienza), meno le monete spese,
## più (per i livelli alti) il danno evitato togliendo la carta a chi riceverà la mano.
## I pesi seguono i consigli dei giocatori forti di Board Game Arena: risorse presto, niente guerre perse
## in partenza, scienza solo se si raccoglie davvero, carte blu e gilde nell'Era III, togliere le carte
## che servono troppo ai vicini.

const NOMI_LIV := ["", "Facile", "Normale", "Esperto"]
## Pesi della valutazione (messi a punto con partite fra IA)
static var W := {"catena": 0.66, "comm": 1.518, "dom_mer": 0.842, "fase": 1.092, "m1": 0.529, "m2": 0.448, "m3": 0.34, "mil": 0.5, "milf": 0.753, "nega": 0.361, "nega2": 0.33, "res": 1.0, "scarta_val": 0.08, "sci0": 1.511, "sci1": 0.284, "urg": 0.6, "vendi": 0.326, "vic_res": 0.765, "vicino": 0.091}
## Pesi diversi per un giocatore (per le prove): giocatore -> dizionario
static var W_g := {}
static var _g := -1
## Il livello Normale ragiona in modo più semplice: non guarda che cosa producono i vicini,
## non ha fretta di finire la meraviglia e non conta le risorse delle fasi
const SEMPLICE := {"vic_res": 0.0, "urg": 0.0, "dom_mer": 0.0, "sci0": .7, "comm": 1.1}
static var _liv := 3
static func w(k: String) -> float:
	if _g >= 0 and W_g.has(_g):
		return W_g[_g].get(k, W[k])
	if _liv < 3 and SEMPLICE.has(k):
		return SEMPLICE[k]
	return W[k]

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
	if g.pend.k == "draft":
		for k in g.capi_mano.size():
			L.append([k])
		return L
	if g.pend.k == "babele":
		for k in g.tess_mano.size():
			L.append([k])
		return L
	if g.pend.k == "isola":
		for k in g.isola_scelta.size():
			L.append([k])
		return L
	if g.pend.k == "nave":
		for c in 4:
			if int(g.navi[c]) < 6 and not g.get("navi_usate", []).has(c):
				L.append([c])
		return L
	if g.pend.k == "recluta":
		for k in g.capi.size():
			if m.costo_capo(i, g.capi[k]) <= g.monete:
				L.append([k])
		L.append([-1])
		return L
	if g.pend.k == "mummia":
		var B: Array = g.carte.filter(func(c): return Motore.C[c].col == "bianco")
		for k in B.size():
			L.append([k])
		return L
	if g.pend.k == "debito":
		L.append([mini(int(g.deve), int(g.monete))])
		L.append([0])
		return L
	var M: Array = m.mano_di(g)
	for k in M.size():
		var o := m.opzioni(i, M[k])
		if o.c.size() > 0:
			L.append([0, k, o.c[0][0], o.c[0][1], o.c[0][2]])
			if o.c.size() > 1:
				L.append([0, k, o.c[1][0], o.c[1][1], o.c[1][2]])
		for q in o.ff.size():
			var p: Array = o.ff[q][1][0]
			L.append([1, k, p[0], p[1], p[2], q])
		if o.get("cp", []).size() > 0:
			var p2: Array = o.cp[0]
			L.append([0, k, p2[0], p2[1], p2[2], 0, 1])
		if o.get("cn", []).size() > 0:
			var p3: Array = o.cn[0]
			L.append([0, k, p3[0], p3[1], p3[2], 0, 0, 1])
		if o.get("on", []).size() > 0:
			var p4: Array = o.on[0]
			L.append([3, k, p4[0], p4[1], p4[2], 0, 0, 1])
		for q in o.ff.size():
			if o.ff[q].size() > 3 and (o.ff[q][3] as Array).size() > 0:
				var p5: Array = o.ff[q][3][0]
				L.append([1, k, p5[0], p5[1], p5[2], q, 0, 1])
		if m.S.get("esp", []).has("armada") and int(g.navi[1]) < 6 and g.pend.k != "capo":
			L.append([2, k, 1, 0, 0])
		if g.get("tessere", []).size() > 0 and g.pend.k != "capo":
			for t in g.tessere.size():
				L.append([4, k, t])
		if o.o:
			L.append([3, k, 0, 0, 0])
		L.append([2, k, 0, 0, 0])
	return L

static func scegli(m: Motore, i: int) -> Array:
	var g: Dictionary = m.S.g[i]
	var L := mosse(m, i)
	if L.is_empty():
		return []
	var liv: int = int(g.get("liv", 2))
	_g = i
	_liv = liv
	var best: Array = L[0]
	var bv := -1e9
	for z in L:
		var v := valuta(m, i, z, liv)
		# un po' di imprecisione per i livelli bassi
		v += randf_range(-1, 1) * [0.0, 2.2, .7, .15][liv]
		if v > bv:
			bv = v
			best = z
	_g = -1
	_liv = 3
	return best

## Valore di una mossa per il giocatore i
static func valuta(m: Motore, i: int, z: Array, liv := 3) -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	if g.pend.k == "scarti":
		if z[0] < 0:
			return 0.0
		return _valore_costruzione(m, i, S.scarti[z[0]], 0, 0, 0)
	if g.pend.k == "draft":
		return valore_capo(m, i, g.capi_mano[z[0]])
	if g.pend.k == "babele":
		return valore_tessera(m, i, g.tess_mano[z[0]])
	if g.pend.k == "isola":
		return valore_isola(m, i, g.isola_scelta[z[0]])
	if g.pend.k == "nave":
		return valore_nave(m, i, z[0])
	if g.pend.k == "debito":
		# un debito costa un punto; una moneta vale meno di un punto quasi sempre
		return float(z[0]) * (1.0 - _val_moneta(S.era, g.monete))
	if g.pend.k == "mummia":
		# meglio mummificare il leader che vale di più da morto che da vivo
		var B: Array = g.carte.filter(func(c): return Motore.C[c].col == "bianco")
		var id0: String = B[z[0]]
		var prima: int = m.punti(i).tot
		g.carte.erase(id0)
		var dopo: int = m.punti(i).tot
		g.carte.append(id0)
		return 2.0 * Motore.C[id0].m - (prima - dopo) - _extra_capo(m, i, id0) * .5
	if g.pend.k == "recluta":
		if z[0] < 0:
			return .5
		var c: String = g.capi[z[0]]
		return _valore_costruzione(m, i, c, m.costo_capo(i, c), 0, 0) + _extra_capo(m, i, c)
	var M: Array = m.mano_di(g)
	var id: String = M[z[1]]
	var v := 0.0
	match z[0]:
		0:
			var o := m.opzioni(i, id)
			var pb: int = z[4] if z.size() > 4 else 0
			var part: bool = z.size() > 6 and int(z[6]) == 1
			var nav: bool = z.size() > 7 and int(z[7]) == 1
			var spesa: int = z[2] + z[3] + pb + (int(o.cm) if part else (int(o.nm) if nav else int(o.m)))
			v = _valore_costruzione(m, i, id, spesa, z[2], z[3])
			if part:
				v += _valore_partecipare(m, i)
			if nav:
				v += valore_nave(m, i, m.flotta_di(Motore.C[id].col))
			if Motore.C[id].col == "bianco":
				v += _extra_capo(m, i, id)
		1:
			v = _valore_fase(m, i, z[2], z[3] + (z[4] if z.size() > 4 else 0), z[5] if z.size() > 5 else 0, id)
			if z.size() > 7 and int(z[7]) == 1:
				var oo := m.opzioni(i, id)
				v += valore_nave(m, i, int(Motore.CANTIERI[int(g.cantiere)].mer)) - float(oo.ff[z[5]][4]) * _val_moneta(S.era, g.monete)
			# meglio usare per la meraviglia una carta che non serve a nessuno
			v -= _valore_carta_grezzo(m, i, id) * w("scarta_val")
			# urgenza: tante fasi da fare e pochi turni rimasti
			var restano: int = m.fasi_di(g).size() - int(g.fasi)
			var turni: float = (3 - S.era) * int(S.get("turni", 6)) + (int(S.get("turni", 6)) + 1 - S.turno)
			v += w("urg") * restano * 6.0 / maxf(turni, 1.0)
		2:
			if z[2] == 1:
				v = valore_nave(m, i, 1) - w("vendi")
			else:
				v = 3.0 * _val_moneta(S.era, g.monete) - w("vendi")
			v -= _valore_carta_grezzo(m, i, id) * w("scarta_val")
		4:
			# una tessera di Babele: punti delle tessere costruite e il suo effetto
			var t: int = g.tessere[z[2]]
			var nf: int = int(g.get("tess_fatte", 0))
			v = float(Motore.PUNTI_TESSERE[mini(nf + 1, 3)] - Motore.PUNTI_TESSERE[mini(nf, 3)])
			v += valore_tessera(m, i, t) * .6
			v -= _valore_carta_grezzo(m, i, id) * w("scarta_val") + 1.5
		3:
			v = _valore_costruzione(m, i, id, 0, 0, 0) + .3
			if z.size() > 7 and int(z[7]) == 1:
				v += valore_nave(m, i, m.flotta_di(Motore.C[id].col)) - (z[2] + z[3] + z[4]) * _val_moneta(S.era, g.monete)
			# la costruzione gratuita conviene sulle carte care
			v += (Motore.C[id].r.length() + Motore.C[id].m) * .35 - 1.0
	# togliere la carta a chi riceve la mano (Era I e III si passa a sinistra)
	if liv >= 2 and g.pend.k != "capo" and g.mano.size() > 1:
		var rice := m.sx(i) if S.era != 2 else m.dx(i)
		var danno := _valore_carta_grezzo(m, rice, id)
		v += danno * (w("nega2") if liv == 2 else w("nega"))
	return v

static func _val_moneta(era: int, monete: int) -> float:
	# all'inizio le monete servono per comprare; alla fine valgono un terzo di punto
	var base: float = [0.0, w("m1"), w("m2"), w("m3")][era]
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
	v -= (ps + pd) * w("vicino")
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
	# quello che i vicini producono si può comprare: vale meno produrlo
	var vic := {}
	for j in [m.sx(i), m.dx(i)]:
		for f in m.fonti(S.g[j]):
			if f[1]:
				for ch in f[0]:
					vic[ch] = vic.get(ch, 0.0) + 1.0 / f[0].length()
	# anche le fasi della meraviglia che mancano chiedono risorse
	var dom2 := dom.duplicate()
	var F := m.fasi_di(g)
	for k in range(int(g.fasi), F.size()):
		for ch in F[k].r:
			dom2[ch] = dom2.get(ch, 0.0) + w("dom_mer")
	for e in c.eff:
		match e[0]:
			"prod":
				var o: String = e[1].replace("/", "")
				var best := 0.0
				for ch in o:
					best = maxf(best, dom2[ch] / (1.0 + mie.get(ch, 0.0) * 1.3 + vic.get(ch, 0.0) * w("vic_res")))
				var peso := best * (1.0 + (o.length() - 1) * .25) * .85
				v += peso * resto * w("res")
			"comm":
				v += resto * w("comm") * (1.0 if e[2] == "sd" else .66)
			"scudi":
				v += _valore_scudi(m, i, int(e[1]))
			"debito_altri":
				v += float(e[1]) * (S.n - 1) * .3
			"debito_per":
				var tot := 0
				for j in S.n:
					if j != i:
						tot += m.conta(j, e[1], ["io"]) * int(e[2])
				v += tot * .3
			"diplomazia":
				var perdo := 0
				for j in [m.sx(i), m.dx(i)]:
					if m.scudi(j) > m.scudi(i):
						perdo += 1
				v += perdo * (1.0 + Motore.VITTORIA[era] * .5) + .3
			"maschera":
				if era < 3:
					v += (3 - era) * w("sci0")
			"prod_doppia", "prod_manca":
				v += resto * w("res") * .9
			"molo":
				v += resto * .5
			"fasi_senza_risorse":
				var rest: int = m.fasi_di(g).size() - int(g.fasi)
				v += rest * 1.5
			"monete_vicini":
				v -= float(e[1]) * 2.0 * w("vicino")
			"sci":
				if era < 3:
					# un simbolo vale di più se ne arriveranno altri
					var n: int = sci.co + sci.in + sci.ta + sci.jolly
					v += (3 - era) * (w("sci0") + n * w("sci1"))
	# catene: costruzioni gratuite in futuro
	if era < 3:
		for id in Motore.C:
			var d: Dictionary = Motore.C[id]
			if d.da.has(c.id) and d.era > era:
				v += w("catena") + d.r.length() * .25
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
		v += (dopo - prima) * posta * w("mil")
		# se si resta indietro di molto non serve inseguire
		if mio + n < suo - 2:
			v -= .3
		# vantaggio per le ere future
		if era < 3:
			v += n * w("milf") * (3 - era) * (1.0 if mio + n >= suo else .5)
	return v

static func _valore_fase(m: Motore, i: int, ps: int, pd: int, q := 0, carta := "") -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	var P := m.fasi_possibili(i)
	var fp: Dictionary = P[clampi(q, 0, P.size() - 1)]
	var e: Array = fp.eff
	var prima := m.punti(i)
	var sci := m.simboli(i)
	g.fasi += 1
	g.fatte.append({"i": fp.slot, "eff": e, "carta": carta if carta != "" else "deposito"})
	g.monete -= ps + pd
	var guad := 0
	for x in e:
		if x[0] == "monete":
			guad += int(x[1])
	g.monete += guad
	var dopo := m.punti(i)
	g.fasi -= 1
	g.fatte.pop_back()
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
			"maschera": v += 3.0
			"monete_vicini": v -= float(x[1]) * w("vicino") * 2.0
			"debito_altri": v += .6 * float(S.n - 1)
			"diplomazia":
				# non perdere i conflitti di quest'era
				var perdo := 0
				for j in [m.sx(i), m.dx(i)]:
					if m.scudi(j) > m.scudi(i):
						perdo += 1
				v += perdo * (1.0 + Motore.VITTORIA[S.era] * .5) + .5
			"prod_manca": v += (3.0 - S.era + 1.0) * w("res") * 2.0
			"mummia":
				var best := 0.0
				for c in g.carte:
					if Motore.C[c].col == "bianco":
						best = maxf(best, 2.0 * Motore.C[c].m - 2.0)
				v += best
			"pv_colore_carta": pass
	return v + w("fase")

## Armada: quanto vale far avanzare di uno spazio la flotta col
static func valore_nave(m: Motore, i: int, col: int) -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	var pos: int = int(g.navi[col])
	if pos >= 6:
		return -5.0
	var era: int = int(S.era)
	var resto: float = 3.0 - era + 1.0
	match col:
		0:
			# forza navale: conta la posizione rispetto agli altri
			var mia := m.forza_navale(i)
			var gain: int = Motore.NAVALE_ROSSA[pos + 1] - Motore.NAVALE_ROSSA[pos]
			var sopra := 0
			for j in S.n:
				if j != i and m.forza_navale(j) >= mia and m.forza_navale(j) < mia + gain + 1:
					sopra += 1
			return gain * .6 + sopra * (1.0 + era * .7) * .6
		1:
			var v: float = Motore.MONETE_GIALLA[pos + 1] * _val_moneta(era, g.monete)
			v += Motore.TASSA_GIALLA[pos + 1] * (S.n - 1) * .25
			v += (Motore.LIVELLO_GIALLA[pos + 1] - Motore.LIVELLO_GIALLA[pos]) * resto * .4
			if pos + 1 == 6:
				v += 1.5
			return v
		2:
			return float(Motore.PUNTI_BLU[pos + 1] - Motore.PUNTI_BLU[pos]) + (1.0 if pos + 1 == 6 else 0.0)
		3:
			return 3.5 + Motore.ESPLORA_VERDE[pos + 1] * .5 if Motore.ESPLORA_VERDE[pos + 1] > 0 else .8
	return 0.0
## Armada: quanto vale un'isola
static func valore_isola(m: Motore, i: int, id: String) -> float:
	var v := 0.0
	var era: int = int(m.S.era)
	var resto: float = 3.0 - era + 1.0
	for e in Motore.ISOLE[id].eff:
		match e[0]:
			"pv": v += float(e[1])
			"scudi": v += _valore_scudi(m, i, int(e[1]))
			"navale": v += float(e[1]) * 1.2
			"prod": v += resto * w("res") * 1.2
			"nave": v += valore_nave(m, i, int(e[1]))
			"navi_diverse": v += 2.2 * float(e[1])
			"pv_livello": v += float(m.livello(i)) * float(e[1]) + 1.0
			"pv_isole": v += float(m.S.g[i].isole.size() + 1) * float(e[1])
			"sci", "sci_frequente": v += 4.0
			"pv_arcobaleno": v += 5.0
			_: v += 1.5 * resto * .5
	return v
## Babele: quanto conviene a me una tessera (rispetto agli altri)
static func valore_tessera(m: Motore, i: int, t: int) -> float:
	var g: Dictionary = m.S.g[i]
	var col := {}
	for id in g.mano:
		col[Motore.C[id].col] = col.get(Motore.C[id].col, 0) + 1
	match t:
		2: return 1.0 + col.get("rosso", 0) * .8
		5: return .8 + col.get("blu", 0) * .7
		8: return .5 + col.get("blu", 0) * .4 if g.monete > 6 else -.3
		14: return 1.0
		15: return 1.5 if int(g.fasi) < m.fasi_di(g).size() else 0.0
		17, 18, 21: return 1.2
		24: return .6 + col.get("viola", 0) * 1.2
		11, 9: return .5
		7: return .6
		20: return .8 if g.carte.any(func(x): return Motore.C[x].col == "marrone") else .2
		1, 6, 13, 16, 10, 12: return -.2
		19, 22: return .4 if m.scudi(i) >= maxi(m.scudi(m.sx(i)), m.scudi(m.dx(i))) else -.4
	return .2
## Babele: quanto vale partecipare al Grande progetto
static func _valore_partecipare(m: Motore, i: int) -> float:
	var S := m.S
	var g: Dictionary = S.g[i]
	var PR: Dictionary = Motore.PROGETTI[S.progetto]
	var pr: Array = PR.prem
	var premio := 2.0
	match pr[0]:
		"monete": premio = float(pr[1]) * _val_moneta(mini(S.era + 1, 3), g.monete)
		"vittoria": premio = float(pr[1])
		"scudi": premio = 1.5 * pr[1] * (3 - S.era + .5)
		"edificio", "fase": premio = 3.5
		"jolly": premio = 1.5
		"pv_fasi": premio = float(m.fasi_di(g).size())
		"pv_gilde": premio = float(m.conta(i, "viola", ["io", "sx", "dx"])) + 1.0
		"pv_sci":
			var ss := m.simboli(i)
			premio = float(mini(ss.co, mini(ss.in, ss.ta)) * 3) + 1.0
	# più pedine mancano e meno turni restano, meno è probabile che riesca
	var restano: int = int(S.get("turni", 6)) + 1 - int(S.turno)
	var prob := clampf(1.0 - (float(S.pedine) - 1.0) / maxf(1.0, restano * .8), .2, .95)
	# non partecipare espone alla penalità se fallisce
	var evitata := 2.5 * (1.0 - prob) + .8
	return premio * prob + evitata - float(PR.m) * _val_moneta(S.era, g.monete) * .2
## Valore di un leader per la partita che resta: punti di adesso più quanto crescerà
static func valore_capo(m: Motore, i: int, id: String) -> float:
	return _valore_costruzione(m, i, id, 0, 0, 0) + _extra_capo(m, i, id) - Motore.C[id].m * .35
static func _extra_capo(m: Motore, i: int, id: String) -> float:
	var era: int = m.S.era
	var resto: float = 3.0 - era + 1.0
	var v := 0.0
	for e in Motore.C[id].eff:
		match e[0]:
			"sconto": v += 1.6 * resto
			"gratis_col": v += 5.0 if era < 3 else 2.0
			"capi_gratis": v += 1.5 * float(m.S.g[i].capi.size())
			"banca": v += 1.3 * resto
			"su_catena", "su_colore": v += 1.0 * resto
			"su_commercio": v += .9 * resto
			"su_vittoria": v += .8 * resto
			"tomiri": v += 1.0 * resto
			"pv_per": v += float(e[3]) * 1.3 * (resto - 1.0)
			"pv_set": v += 2.0 * (resto - 1.0)
			"pv_monete": v += 1.5 * (resto - 1.0)
			"scarti": v += 2.5 if m.S.scarti.size() > 4 else .5
			"bonus_banca": v += 1.2 * resto
			"nera_gratis": v += 2.0 * resto
			"semiramide": v += .7 * resto
			"diplomazia": v += 1.5
	return v

## Valore approssimato di una carta per un giocatore qualsiasi (senza pagare): serve per togliere carte ai vicini
static func _valore_carta_grezzo(m: Motore, j: int, id: String) -> float:
	var g: Dictionary = m.S.g[j]
	if m.ha_costruito(g, id):
		return 0.0
	var v := _valore_costruzione(m, j, id, 0, 0, 0)
	var o := m.pagamenti(j, Motore.C[id].r, m.ha_eff(g, "sconto", Motore.C[id].col))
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
	if g.pend.k == "draft":
		return "Conviene tenere %s." % Motore.C[g.capi_mano[z[0]]].nome
	if g.pend.k == "isola":
		return "Conviene scegliere %s." % Motore.ISOLE[g.isola_scelta[z[0]]].nome
	if g.pend.k == "nave":
		return "Conviene far avanzare la flotta %s." % Motore.NOMI_FLOTTE[z[0]]
	if g.pend.k == "babele":
		return "Conviene tenere la tessera %d: %s" % [g.tess_mano[z[0]], Motore.TESSERE[g.tess_mano[z[0]]]]
	if g.pend.k == "mummia":
		var B: Array = g.carte.filter(func(c): return Motore.C[c].col == "bianco")
		return "Conviene mummificare %s." % Motore.C[B[z[0]]].nome
	if g.pend.k == "debito":
		return "Conviene pagare con le monete: un debito costa un punto intero." if z[0] > 0 else "Conviene prendere i debiti."
	if g.pend.k == "recluta":
		return "Conviene non reclutare nessuno." if z[0] < 0 else "Conviene reclutare %s." % Motore.C[g.capi[z[0]]].nome
	var id: String = m.mano_di(g)[z[1]]
	var c: Dictionary = Motore.C[id]
	if c.col == "bianco" and z[0] == 0:
		return "Conviene reclutare %s: %s" % [c.nome, Motore.testo_carta(id)]
	if z.size() > 7 and int(z[7]) == 1:
		return "Conviene costruire %s e far avanzare la flotta." % c.nome
	if z[0] == 2 and z[2] == 1:
		return "Conviene scartare %s e far avanzare gratis la flotta gialla." % c.nome
	if z[0] == 0 and z.size() > 6 and int(z[6]) == 1:
		return "Conviene costruire %s e partecipare al Grande progetto." % c.nome
	match z[0]:
		4:
			return "Conviene scartare %s per costruire la tessera %d della torre." % [c.nome, g.tessere[z[2]]]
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
	var pb: int = z[4] if z.size() > 4 else 0
	if z[2] + z[3] + pb > 0:
		t += " (paghi %d)" % (z[2] + z[3] + pb)
	return t + "."
