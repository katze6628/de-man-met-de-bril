extends Node
## De ambulance komt echt. Is er 112 gebeld, dan rijdt hij over de weg naar je toe, stappen er twee mensen uit, helpen ze wie er ligt en nemen die mee op de brancard.
const Wereld := preload("res://scripts/nl_wereld.gd"); const Verkeer := preload("res://scripts/nl_verkeer.gd"); const Auto := preload("res://scripts/nl_auto.gd"); const Stem := preload("res://scripts/nl_stem.gd"); const T := preload("res://scripts/nl_stemtekst.gd"); const Mens := preload("res://scripts/nl_mens.gd")
const GEEL := Color(.72, .55, .015); const JAS := Color(.46, .60, .03); const BROEK := Color(.02, .035, .08)
var g; var spel; var V; var U; var r = null; var wacht := 0.0; var net_t := 0.0; const PLEKKEN := 5; const BIJ := 45.0; var laatst := INF      # een ambulance neemt er vijf mee, van wie er in de buurt ligt
func start(m, s) -> void: g = m; spel = s; V = g.verkeer; U = g.buurt
func _jp() -> Vector2: return Vector2(g.jebbe.position.x, g.jebbe.position.z)
static func is_ambu(t: int, k: Color) -> bool: return t == 2 and absf(k.r - GEEL.r) + absf(k.g - GEEL.g) + absf(k.b - GEEL.b) < .02
func bezig_met(s) -> bool: return r != null and (r.s == s or r.get("n", 0) < PLEKKEN and r.st not in ["weg"] and _telt(s) and r.w.midden().distance_to(s.p) < BIJ)
func stand_van(s) -> String:
	if r == null or not bezig_met(s): return ""
	if r.s != s: return "De ambulance is er al. Ze komen zo ook hier."
	return "De ambulance is onderweg. Je kunt blijven, of doorlopen." if r.st == "rijdt" else "Ze zijn ermee bezig."
func na(dt: float) -> void:
	wacht -= dt
	if r == null:
		if wacht > 0.0: return
		wacht = .5
		for s in U.slacht:
			if not _telt(s) or s.gebeld <= (7.0 if s.baas == 0 else 11.0) or s.af > 90.0: continue
			if _andere(s.p): wacht = 3.0; break      # de ambulance van je medespeler is er al
			if s.baas != 0 and not g.net.is_host(): continue
			g.net.mensen.neem(s); s.set_meta("ambu", true); _roep(s); break
		return
	_tik(dt)
func _telt(s) -> bool: return is_instance_valid(s) and not (s.gedragen and (r == null or r.s != s)) and s in U.slacht and not s.meegenomen and s.gebeld > 0.0 and (s.rest > 1.0 or s.t > 8.0) and not s.has_meta("ambu")
func _andere(p: Vector2) -> bool:
	## rijdt of staat er al een ambulance met zwaailicht die niet van mij is?
	if not g.net.aan(): return false
	for w in V.wagens: if (r == null or w != r.w) and w.net_id != 0 and not w.eigen and not w.speler: var z = w.lijf.get_node_or_null("zwaai"); if z and z.aan and w.midden().distance_to(p) < 160.0: return true
	return false
func _volgende() -> bool:
	## ligt er nog iemand in de buurt en is er nog plek, dan pakken ze die ook mee. Wie leeft en er het slechtst aan toe is eerst
	if r.get("n", 0) >= PLEKKEN or r.h.size() < 2 or r.h.any(func(h): return not h in U.lopers): return false
	var best = null; var bk := -INF
	for s in U.slacht:
		if not _telt(s) or s.gebeld < 1.0: continue
		var af: float = r.w.midden().distance_to(s.p); if af > BIJ: continue
		var k: float = (-100.0 if s.dood else 0.0) + s.iss * .6 - af; if k > bk: bk = k; best = s
	if best == null: return false
	g.net.mensen.neem(best); best.set_meta("ambu", true); r.s = best
	for k in ["z0", "z1", "gil", "dank", "kant", "om", "b0", "bri", "laatste", "klem_t", "om_k"]: r.erase(k)
	r["ver"] = r.w.midden().distance_to(best.p); _naar("loop"); g.rijder.zeg("Ze lopen door naar de volgende.", 3.0) if best.af < 25.0 else null; return true
func _tijd(a: float) -> float: return a + maxf(0.0, r.get("ver", 0.0) - 8.0) * .9
# ------------------------------------------------------------------ de weg erheen
func _dichtstbij(p: Vector2) -> Dictionary:
	## de rijstrook waar hij kan stoppen, vlak voor het slachtoffer
	var b := {"d": 1e9}
	if p.x > 3870.0:
		var B = Wereld.Kaartdata.laad()
		for i in B.dichtbij(p):
			for om in 2:
				var kd: Array = B.lane(i, om); if kd.is_empty(): continue
				var q: Dictionary = V.baan(kd[0], kd[1])
				for j in range(0, q.p.size(), 2): var a: float = q.p[j].distance_to(p); if a < b.d: b = {"d": a, "k": kd[0], "e": kd[1], "s": j * q.st, "L": q.L}
		return b
	var K := Vector2i(roundi(p.x / 60.0), floori(p.y / 120.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for d in 4:
				var k := K + Vector2i(x, z); if not Verkeer.arm(k, d): continue
				var q: Dictionary = V.baan(k, d); var i := 0
				while i < q.p.size():
					var a: float = q.p[i].distance_to(p); if a < b.d: b = {"d": a, "k": k, "e": d, "s": i * q.st, "L": q.L}
					i += 2
	return b
func _roep(s) -> void:
	if spel.schuld and Mens.LOPERS.filter(spel.schuld.leeft).size() < 3: return      # er is niemand meer om te komen
	var w = stuur_wagen(s.p, GEEL, 1.3); if w == null: return
	licht(w, true); r = {"s": s, "w": w, "st": "rijdt", "t": 0.0, "T": 0.0, "h": [], "br": null, "k": 0.0, "van": [], "naar": []}
func stuur_wagen(doel: Vector2, kleur: Color, factor: float):
	## een busje dat buiten beeld begint en over de weg naar deze plek rijdt. Lukt het niet, dan null
	var b := _dichtstbij(doel); if b.d > 30.0: return null
	var halt: float = clampf(b.s - (6.2 if b.d < 3.0 else 3.5), 1.0, b.L - 2.0); var wegen := [[{"k": b.k, "d": b.e}]]; var best = null; var jp := _jp()
	for diep in (6 if doel.x > 3870.0 else 3):      # terugrekenen: van welke straten kan hij komen?
		var nieuw_: Array = []
		for pad in wegen:
			var k0: Vector2i = pad[0].k; var d0: int = pad[0].d; var q: Dictionary = V.baan(k0, d0); var lim: float = halt - 30.0 if pad.size() == 1 else q.L - 4.0; var x := lim
			while x > 3.0:
				var p: Vector2 = q.p[int(x / q.st)]; var af := p.distance_to(jp); var w3 := Vector3(p.x, 1, p.y)
				if af > 58.0 and af < 170.0 and g.wereld.vakken.has(Vector2i(roundi(p.x / 60.0), roundi(p.y / 120.0))) and not V.wagens.any(func(a): return a.f.distance_to(p) < 14.0) and (af > 130.0 or not V.kijk.is_position_in_frustum(w3) or not V._zicht(p)):
					var kost: float = absf(af - 105.0) + pad.size() * 14.0; if best == null or kost < best.kost: best = {"kost": kost, "pad": pad, "x": x}
				x -= 7.0
			if k0.x >= Verkeer.KN: for z_ in Wereld.Kaartdata.B.voor(k0, d0): nieuw_.append([{"k": z_[0], "d": z_[1]}] + pad)
			else:
				for e in 4:
					if e == (d0 + 2) % 4: continue
					var vk: Vector2i = Verkeer.buur(k0, (e + 2) % 4); if Verkeer.arm(vk, e): nieuw_.append([{"k": vk, "d": e}] + pad)
		wegen = nieuw_
	if best == null: return null
	var pad: Array = best.pad; var w := Verkeer.Wagen.new(); V.volg_id += 1; w.id = V.volg_id; w.t = 2; w.M = Auto.MAAT[2]; w.basis = w.M.achter - w.M.voor; w.neus = w.M.L + w.M.voor; w.pad = V.baan(pad[0].k, pad[0].d); w.s = best.x; w.factor = factor; w.trek = 2.4; w.spoed = true
	var i0 := int(w.s / w.pad.st); var di: Vector2 = (w.pad.p[mini(i0 + 1, w.pad.p.size() - 1)] - w.pad.p[maxi(i0 - 1, 0)]).normalized(); w.v = w.pad.vm[i0]; w.fwd = di; w.tan_ = di; w.f = w.pad.p[i0]; w.r = w.f - di * w.basis
	for i in range(1, pad.size()): w.plan.append(V.kruising(pad[i].k, V.baan(pad[i - 1].k, pad[i - 1].d).get("da", pad[i - 1].d), pad[i].d)); w.plan.append(V.baan(pad[i].k, pad[i].d))
	w.halt = {"van": b.k, "d": b.e, "s": halt}; V._verder(w); V._bouw(w, kleur, -1 if kleur != GEEL else 3); V.wagens.append(w)
	for i in 4: w.wp[i] = V._wielpunt(w, i); w.wy[i] = Wereld.hoogte(Vector3(w.wp[i].x, 60.0 if w.pad.get("dek", false) else -60.0, w.wp[i].y))
	w.y = (w.wy[0] + w.wy[1] + w.wy[2] + w.wy[3]) * .25; V._zet(w, .016); return w
static func licht(w, aan: bool) -> void: var z = w.lijf.get_node_or_null("zwaai"); if z: z.geluid = aan; if z: z.aan = true
# ------------------------------------------------------------------ onderweg, helpen, meenemen
func _tik(dt: float) -> void:
	var w = r.w; var s = r.s; r.t += dt; r["T"] += dt
	if not w in V.wagens or w.speler or w.los and (r.st in ["rijdt", "weg"] or w.pos.distance_to(r.sta) > 1.0): _klaar_ermee(true); return      # hij is geramd of gestolen
	if (not is_instance_valid(s) or not s in U.slacht) and not r.st in ["instap", "weg"]:
		s = null; r.s = null; if r.br and is_instance_valid(r.br): r.br.queue_free(); r.br = null
		if r.st == "rijdt": _naar("weg")      # nog onderweg en er is niemand meer: gewoon doorrijden
		elif not _volgende(): _naar("instap")
		s = r.s
	if g.net.aan():
		net_t -= dt
		if net_t <= 0.0 and (w.v > .02 or r.br != null or net_t < -1.0): net_t = .066; g.net.ambu(w, r.br)
	match r.st:
		"rijdt":
			var af_: float = w.f.distance_to(s.p)
			if w.v < .1 and V.tot_halt(w) < 1.6 or w.stil > 4.0 and af_ < 32.0 or w.stil > 9.0 and af_ < 75.0:      # staat er iets in de weg, dan gaan ze te voet verder
				licht(w, false); _stap_uit(); return
			if r.t > 70.0 or w.stil > 15.0: wacht = 6.0; r = null; w.spoed = false; w.halt = {}; if s != null and is_instance_valid(s) and s.has_meta("ambu"): s.remove_meta("ambu")      # komt er niet door: dan maar zoals vroeger
		"loop":
			var er := 0
			for i in 2: if r.h[i].deel.get("am_er", false): er += 1
			if er == 2 or r.t > _tijd(14.0): _naar("help"); _zeg(1, "am_ruimte") if U.lopers.any(func(q): return q.deel.get("kijkt") == s) and randf() < .7 else null
		"help":
			if r.t > 2.2 and not r.has("z0"): r["z0"] = true; _zeg(0, "am_hoi" if not s.dood else "am_stil")
			if r.t > 6.8 and not r.has("z1"): r["z1"] = true; _zeg(1, "am_dood" if s.dood else ("am_bot" if s.bot.size() or s.mens.breuk[0] != Vector3.ZERO or s.mens.breuk[1] != Vector3.ZERO else ("am_bloed" if s.iss >= 9 else "am_licht")))
			if r.has("z1") and r.t > 8.5 and s.bot.size() and s.bewust > .5 and not s.dood and not r.has("gil"): r["gil"] = true; g.sfx.speel("gil%d" % (randi() % 2), s.mens.P[2], -2, s.stem)
			if r.t > (13.5 if r.get("n", 0) == 0 else 8.5): _naar("haal")
			elif r.t > 11.0 and not r.has("dank") and _jp().distance_to(s.p) < 6.0 and s.hulp: r["dank"] = true; _zeg(0, "am_dank")
		"haal":      # de een haalt de brancard
			if r.h[0].deel.get("am_er", false) or r.t > _tijd(12.0):
				if r.br == null: _brancard(); _deuren(w, true); r.t = 0.0; r.h[0].deel["am_er"] = true; r.h[0].deel["breed"] = .62      # met een brancard heb je meer ruimte nodig
				elif r.t > .8: _naar("tot")
		"tot":
			if r.h[0].deel.get("am_er", false) or r.t > _tijd(14.0): _naar("til"); _zeg(1, "am_til"); s.gedragen = true; s.rest = .5; r.van = s.mens.P.duplicate()
		"til":
			var u: float = smoothstep(1.9, 3.1, r.t); _draag(s, u)
			if r.t > 3.3: _naar("terug")
		"terug":
			_draag(s, 1.0)
			if r.h[0].deel.get("am_er", false) and r.has("om") or r.t > _tijd(22.0): _naar("in"); r["b0"] = r.br.global_transform
		"in":
			var u2: float = smoothstep(.6, 2.1, r.t); var ach := Vector3(-w.fwd.x, 0, -w.fwd.y); var goed := Transform3D(Basis(Vector3.UP, atan2(-w.fwd.x, -w.fwd.y)), Vector3(w.midden().x, r.b0.origin.y, w.midden().y) + ach * (w.M.L + 1.33)); var t0: Transform3D = (r.b0 as Transform3D).interpolate_with(goed, smoothstep(0.0, .6, r.t)); t0.origin += -ach * 2.35 * u2 + Vector3(0, .12 * smoothstep(0.0, .4, u2), 0); r.br.global_transform = t0; _draag(s, 1.0)
			if r.t > 2.3:
				s.meegenomen = true; r.br.queue_free(); r.br = null; r.s = null; r["n"] = r.get("n", 0) + 1; _deuren(w, false); g.sfx.speel("deur", Vector3(w.r.x, 1, w.r.y), 1, .8)
				if not _volgende(): _naar("instap")
		"instap":
			if r.h.is_empty() or r.h.all(func(h): return h.deel.get("am_er", false)) or r.t > 12.0:
				if w.pos.distance_to(r.sta) > .35 or absf(w.fwd.angle_to(r.sta_f)) > .06: _klaar_ermee(); return      # van zijn plek geduwd: de wagen blijft hier
				for h in r.h: if h in U.lopers: U._weg(h)
				r.h = []; g.sfx.speel("deur", Vector3(w.f.x, 1, w.f.y), 0); _naar("weg"); w.los = false; w.bestuurd = true; w.v = 0.0; w.a = 0.0; w.gas = 0.0; w.hand = false; w.chauf_weg = false; w.halt = {}; w.stil = 0.0; licht(w, true)
		"weg":
			if r.t > 6.0: w.spoed = w.af < 60.0
			if w.af > 150.0 or r.t > 45.0: w.spoed = false; g.net.ambu_weg(w) if g.net.aan() else null; wacht = 6.0 if r.get("n", 0) >= PLEKKEN else 60.0; r = null      # daarna is het even stil
	if r and r.st not in ["rijdt", "weg", "instap"]:
		for h in r.h: if not h in U.lopers or h.deel.get("stuurt") != Callable(self, "_stuur"): _aangevallen(h); return
func _naar(st: String) -> void:
	r.st = st; r.t = 0.0
	for h in r.h: h.deel["am_er"] = false; h.deel.erase("weg"); h.deel.erase("best"); h.deel["klem"] = 0.0; h.deel["zk"] = 0.0
func _zeg(i: int, k: String) -> void:
	if r.h.size() <= i: return
	var h = r.h[i]; var n: String = h.mens.naam; Stem.speel("%s_%s" % [k, n], h.n, 1.6, 4.0)
	if h.af < 16.0: g.rijder.zeg("Ambulance: \"%s\"" % T.AMBU[k], 4.0)
func _stap_uit() -> void:
	var w = r.w; var ri := Vector2(-w.fwd.y, w.fwd.x); g.sfx.speel("deur", Vector3(w.f.x, 1, w.f.y), 1); w.chauf_weg = true; V.botsen.maak_los(w); w.vel = Vector2.ZERO; w.gw = 0.0; w.bestuurd = false; r["sta"] = w.pos; r["sta_f"] = w.fwd      # een gewone, lege auto zolang ze bezig zijn
	for i in 2:
		var p: Vector2 = w.midden() + ri * (1.0 if i else -1.0) * (w.M.W + .42) - w.fwd * .9; var n: String = U._naam()
		if n == "" or r.h.any(func(h): return h.mens.naam == n) or n == r.s.naam:      # niemand meer over in de buurt: dan iemand die nu niet te zien is
			var l: Array = Mens.LOPERS.filter(func(x): return x != r.s.naam and (spel.schuld == null or spel.schuld.leeft(x)) and not r.h.any(func(h): return h.mens.naam == x)); var vrij: Array = l.filter(func(x): return not U.lopers.any(func(q): return q.mens.naam == x and q.af < 60.0) and (spel.schuld == null or spel.schuld.leeft(x))); n = (vrij if vrij.size() else l)[i % maxi(1, (vrij if vrij.size() else l).size())]
		var L = U._maak_loper(n, w.id + i, ""); U._weg_kleding(L, JAS, 1.0, BROEK); L.p = U.stap(p, p); L.dir = (r.s.p - p).normalized(); L.vast = false; L.gang = "loop"; L.h = Wereld.hoogte(Vector3(p.x, 0, p.y)); L.deel["nat_t"] = 1e9; L.deel["stuurt"] = _stuur; L.deel["ambu"] = i; L.deel["hsv"] = []; L.punten = PackedVector2Array([L.p, r.s.p]); L.i = 1
		U.lopers.append(L); U._houding(L, .016); L.n.position = Vector3(L.p.x, L.h, L.p.y); r.h.append(L)
	_naar("loop")
func _plek(i: int) -> Array:
	## waar moet deze hulpverlener nu heen, en waar kijkt hij naar?
	var w = r.w; var s = r.s; var ri := Vector2(-w.fwd.y, w.fwd.x); var zij := 1.0 if i else -1.0; var achter: Vector2 = w.midden() - w.fwd * (w.M.L + 1.8)
	if r.st == "instap" or s == null: return [w.midden() + ri * zij * (w.M.W + .42) - w.fwd * .9, w.midden()]
	var P: Array = s.mens.P; var a := Vector2(P[0].x, P[0].z); var b := Vector2(P[1].x, P[1].z); var as_ := (b - a).normalized() if a.distance_to(b) > .05 else Vector2(0, 1); var dw := as_.orthogonal(); var m := a.lerp(b, .75 if i else .35)
	if i == 0 and r.st == "haal": return [achter, w.midden()]
	if i == 0 and r.st in ["tot", "til"]: return [a - as_ * 1.55 + dw * .75, a + dw * .75] if r.st == "tot" else [r.h[0].p, a]
	if r.st == "terug" and i == 0 and not r.has("om"):      # met een brancard van twee meter neem je de bocht ruim
		var l: Vector2 = V._lokaal(w, r.h[0].p); if l.y > w.M.L + 2.6 or r.t > 9.0: r["om"] = true
		var kz := 1.0 if l.x >= 0.0 else -1.0; var u: Vector2 = w.midden() - w.fwd * (w.M.L + 3.1) + ri * kz * maxf(1.9, minf(absf(l.x), 2.6)); return [u, u - w.fwd * 2.0]
	if r.st in ["terug", "in"]: return [w.midden() - w.fwd * (w.M.L + 2.75), w.midden()] if i == 0 else [w.midden() - w.fwd * (w.M.L + 1.2) + ri * 1.15, w.midden() - w.fwd * (w.M.L + .3)]
	if r.h.size() == 2 and not r.has("kant"): r["kant"] = 1.0 if (r.h[0].p - a).dot(dw) > 0.0 else -1.0
	return [m + dw * r.get("kant", 1.0) * (-zij) * .62, m]
func loop(L, z: Vector2, kijkt: Vector2, top: float, dt: float, kn := 0.0) -> bool:
	## een mens met een taak: loopt naar z, om alles heen, en kijkt daar naar kijkt. L.deel.am_er = hij is er
	for a in U.stil_auto():      # staat er een auto op die plek, dan ernaast
		var l: Vector2 = V._lokaal(a, z); var X: float = a.M.W + .26; var Z: float = a.M.L + .26
		if absf(l.x) < X and absf(l.y) < Z:
			if X - absf(l.x) < Z - absf(l.y): l.x = X * (1.0 if l.x >= 0 else -1.0)
			else: l.y = Z * (1.0 if l.y >= 0 else -1.0)
			z = a.midden() + Vector2(-a.fwd.y, a.fwd.x) * l.x - a.fwd * l.y
	var d: Vector2 = z - L.p; var af: float = d.length()
	var er: bool = af < .16 or L.deel.get("am_er", false) and af < .5
	if not er and af > 3.0 and not L.deel.has("weg") and not L.deel.get("zoekt", false) and L.klok > L.deel.get("zk", 0.0): L.deel["zk"] = L.klok + 2.0; U.zoek.vraag(L, z)
	var ri := d / maxf(af, .01)
	if L.deel.has("weg"):
		var l: Array = L.deel.weg
		while l.size() and L.p.distance_to(l[0]) < .4: l.pop_front()
		if l.is_empty(): L.deel.erase("weg")
		else: ri = (l[0] - L.p).normalized()
	elif af > .8: ri = ((U._om_auto(L, z) as Vector2) - L.p).normalized()
	L.v = move_toward(L.v, 0.0 if er or kn > .05 else minf(top, .35 + af * 1.6), dt * 5.0); var oud: Vector2 = L.p; L.p = U.stap(L.p, L.p + ri * L.v * dt, .16 if af < 1.5 else .24); L.stil = 0.0
	# schiet hij niet op, dan een nieuwe route zoeken; lukt ook dat niet, dan helpt hij vanaf deze plek
	if af < L.deel.get("best", INF) - .12: L.deel["best"] = af; L.deel["klem"] = 0.0
	else: L.deel["klem"] = L.deel.get("klem", 0.0) + dt * float(not er and kn < .05)
	if L.deel.klem > .9 and not L.deel.get("zoekt", false) and not L.deel.has("weg") and af > .7: U.zoek.vraag(L, z)
	if L.deel.klem > (1.8 if af < 1.1 else 7.0): er = true
	L.deel["am_er"] = er or L.deel.get("am_er", false) and af < .6
	var kijk: Vector2 = (kijkt - L.p) if er or kn > .05 or af < .35 else ri; if kijk.length() < .05: kijk = L.dir
	L.dir = L.dir.slerp(kijk.normalized(), 1.0 - exp(-dt * 6.0)).normalized() if L.dir.dot(kijk.normalized()) > -.98 else L.dir.rotated(dt * 6.0); L.h = lerpf(L.h, Wereld.hoogte(Vector3(L.p.x, 0, L.p.y)), 1.0 - exp(-dt * 12.0));
	return er
func _stuur(L, dt: float) -> void:
	if r == null: L.deel.erase("stuurt"); L.deel.erase("kniel"); spel.leven.bijkomen(L); return
	var i: int = L.deel.get("ambu", 0); L.klok += dt; var q := _plek(i); var z: Vector2 = q[0]; var d: Vector2 = z - L.p; var af: float = d.length(); var knielt: bool = r.st in ["help", "til"] or i == 1 and r.st in ["haal", "tot"]; var kn: float = L.deel.get("kniel", 0.0)
	if r.st == "til": knielt = r.t < 1.6 or r.t > 9.0
	if knielt and L.deel.get("am_er", false): kn = move_toward(kn, 1.0, dt * 1.6)
	else: kn = move_toward(kn, 0.0, dt * 1.9)
	var duwt: bool = i == 0 and r.br != null and r.st in ["tot", "terug", "in"]; loop(L, z, q[1], (1.25 if duwt and r.st == "terug" else 1.6 if duwt else (2.6 if r.st == "loop" else 1.7)), dt, kn)
	L.deel["kniel"] = kn; L.deel["schrik"] = 0.0
	var s = r.s
	if s and kn > .02: L.deel["werk"] = s.mens.P[1].lerp(s.mens.P[0], .25 if i == 0 else .9) if not (r.st == "help" and i == 1 and s.bot.size()) else _wondplek(s)
	if duwt: L.deel["duwt"] = 1.0; L.deel["breed"] = .52
	else: L.deel.erase("duwt"); L.deel.erase("breed")
	U._houding(L, dt); L.n.position = Vector3(L.p.x, L.h, L.p.y); L.n.rotation = Vector3(0, atan2(-L.dir.x, -L.dir.y), 0)
	if duwt and r.st != "in" and r.br: _duw(L, dt)
func _duw(L, dt: float) -> void:
	## de brancard is twee meter lang en botst zelf. De voorkant zwenkt om auto's en muren heen
	var n: Node3D = r.br; var ri: Vector2 = r.get("bri", L.dir); if L.v > .06: ri = ri.slerp(L.dir, 1.0 - exp(-dt * 3.5)).normalized() if ri.dot(L.dir) > -.98 else ri.rotated(dt * 2.0)
	for k in 3:
		for a in [2.25, 1.55, .85]:
			var p: Vector2 = L.p + ri * a; var q: Vector2 = _ruim(p, .36)
			if q.distance_to(p) > .004: var nw: Vector2 = (q - L.p).normalized(); ri = nw if nw.dot(ri) > .2 else ri
	r["bri"] = ri; var mid: Vector2 = L.p + ri * 1.42; L.dir = L.dir.slerp(ri, .5).normalized() if L.dir.dot(ri) > -.9 else ri
	var vast_ := false
	for a in [2.25, 1.55, .85]: if _ruim(L.p + ri * a, .30).distance_to(L.p + ri * a) > .10: vast_ = true
	if vast_ and r.has("laatste") and L.p.distance_to(r.laatste[0]) < .6: L.p = r.laatste[0]; ri = r.laatste[1]; r["bri"] = ri.rotated((1.0 if r.get("om_k", 1.0) > 0 else -1.0) * dt * .9); r["klem_t"] = r.get("klem_t", 0.0) + dt; mid = L.p + ri * 1.42
	else: r["laatste"] = [L.p, ri]; r["klem_t"] = 0.0
	if r.get("klem_t", 0.0) > 1.2: r["om_k"] = -r.get("om_k", 1.0); r["klem_t"] = 0.0
	n.global_transform = Transform3D(Basis(Vector3.UP, atan2(-ri.x, -ri.y)), Vector3(mid.x, Wereld.hoogte(Vector3(mid.x, 0, mid.y)), mid.y)); L.n.position = Vector3(L.p.x, L.h, L.p.y); L.n.rotation.y = atan2(-ri.x, -ri.y)
func _ruim(p: Vector2, r_: float) -> Vector2:
	## deze plek, vrij van muren en van elke auto
	var u: Vector3 = g.wereld.duw_stil(Vector3(p.x, 0, p.y), r_); var q := Vector2(u.x, u.z)
	for a in V.wagens:
		if a.af > 60.0 and a != r.w: continue
		var l: Vector2 = V._lokaal(a, q); var X: float = a.M.W + r_; var Z: float = a.M.L + r_
		if absf(l.x) >= X or absf(l.y) >= Z: continue
		if X - absf(l.x) < Z - absf(l.y): l.x = X * (1.0 if l.x >= 0 else -1.0)
		else: l.y = Z * (1.0 if l.y >= 0 else -1.0)
		q = a.midden() + Vector2(-a.fwd.y, a.fwd.x) * l.x - a.fwd * l.y
	return q
func _wondplek(s) -> Vector3:
	for k in 2: if s.mens.breuk[k] != Vector3.ZERO: return s.mens.P[10 + k * 3]
	for k in 2: if s.mens.armknik[k] != Vector3.ZERO: return s.mens.P[4 + k * 3]
	return s.mens.P[0]
func _aangevallen(h) -> void:
	## wie een hulpverlener aanvalt, heeft geen hulp meer
	var jij: bool = h.deel.has("gw") or U.geweld_t > 0.0 and h.p.distance_to(_jp()) < 8.0 or V.rijdt != null and h.p.distance_to(V.rijdt.midden()) < 9.0
	var rest_: Array = r.h.filter(func(x): return x != h and x in U.lopers and x.deel.get("stuurt") == Callable(self, "_stuur")); if h in U.lopers: h.deel.erase("kniel")
	var s = r.s; if s and is_instance_valid(s) and s.gedragen: s.gedragen = false; s.ontdooi()
	for x in rest_:
		x.deel.erase("kniel"); x.deel.erase("duwt")
		if jij: Stem.speel("am_af_%s" % x.mens.naam, x.n, 1.7, 6.0); g.rijder.zeg("\"%s\"" % T.AMBU.am_af, 4.0); spel.geweld._vlucht(x)
		else: x.deel.erase("stuurt"); spel.leven.bijkomen(x)
	r.w.halt = {}; r.w.spoed = false; if r.br: r.br.queue_free()
	if g.net.aan() and r.w in V.wagens: g.net.ambu(r.w)
	if not jij:      # aangereden door het verkeer: er komt een andere wagen, voor allebei
		if s and is_instance_valid(s) and s.has_meta("ambu"): s.remove_meta("ambu")
		r = null; wacht = 12.0; return
	if h.deel.has("gw") or h not in U.lopers: spel.praatjes.zag("slaan", h.p, h.mens.naam)
	r = null; wacht = 120.0
func _klaar_ermee(weg_ := false) -> void:
	r.w.halt = {}; r.w.spoed = false
	if weg_ and r.w.speler and r.h.size(): _zeg(0, "am_af"); spel.praatjes.zag("auto", r.w.pos, r.h[0].mens.naam)
	if r.br and is_instance_valid(r.br): r.br.queue_free()
	if g.net.aan() and r.w in V.wagens: g.net.ambu(r.w)
	var s = r.s; if s and is_instance_valid(s): s.gedragen = false; s.ontdooi()
	for h in r.h: if h in U.lopers and h.deel.get("stuurt") == Callable(self, "_stuur"): h.deel.erase("kniel"); h.deel.erase("duwt"); h.deel.erase("stuurt"); spel.leven.bijkomen(h)
	# geramd of gestolen terwijl er nog iemand ligt: dan komt er een andere
	if weg_ and s and is_instance_valid(s) and s in U.slacht and s.has_meta("ambu"): s.remove_meta("ambu"); r = null; wacht = 14.0; return
	r = null; wacht = 60.0
# ------------------------------------------------------------------ brancard en lichaam
static var _st: ArrayMesh
func _brancard() -> void:
	var n := _maak_brancard(); add_child(n); r.br = n; var h = r.h[0]; n.global_position = Vector3(h.p.x, h.h, h.p.y)
	# hij rijdt hem van de wagen af naar buiten: de kant op waar plek is, en niet over de patiënt heen
	var best: Vector2 = -r.w.fwd; var bs := -INF
	for k in 13:
		var ri: Vector2 = (-r.w.fwd as Vector2).rotated((k + 1) / 2 * (.26 if k % 2 else -.26)); var sc := -float(k) * .05
		for a in [.60, 1.42, 2.25]: var q: Vector2 = h.p + ri * a; sc -= _ruim(q, .36).distance_to(q) * 20.0; sc -= maxf(0.0, .75 - q.distance_to(r.s.p)) * 4.0
		if sc > bs: bs = sc; best = ri
	r["bri"] = best; h.dir = best; n.rotation.y = atan2(-best.x, -best.y); n.position += Vector3(best.x, 0, best.y) * 1.42
var bij_gast := {}      # wagen -> brancard die de ander duwt
func gast_brancard(w, q: Vector4) -> void:
	var n = bij_gast.get(w.net_id)
	if q == Vector4.INF or not q.is_finite():
		if n and is_instance_valid(n): n.queue_free()
		bij_gast.erase(w.net_id); return
	if n == null or not is_instance_valid(n): n = _maak_brancard(); add_child(n); bij_gast[w.net_id] = n; n.global_position = Vector3(q.x, q.y, q.z); n.rotation.y = q.w
	var tw: Tween = n.create_tween().set_parallel(); tw.tween_property(n, "global_position", Vector3(q.x, q.y, q.z), .08); tw.tween_property(n, "rotation:y", lerp_angle(n.rotation.y, q.w, 1.0), .08)
static func _maak_brancard() -> Node3D:
	var n := Node3D.new(); var alu := StandardMaterial3D.new(); alu.albedo_color = Color(.55, .56, .58); alu.metallic = .8; alu.roughness = .35; var mat_ := StandardMaterial3D.new(); mat_.albedo_color = Color(.70, .30, .02); mat_.roughness = .7; var wit := StandardMaterial3D.new(); wit.albedo_color = Color(.72, .73, .72); wit.roughness = .9; var zw := StandardMaterial3D.new(); zw.albedo_color = Color(.02, .02, .02)
	for x in [[Vector3(0, .74, 0), Vector3(.52, .07, 1.86), mat_], [Vector3(0, .785, 0), Vector3(.48, .02, 1.80), wit], [Vector3(0, .83, -.76), Vector3(.40, .07, .28), wit], [Vector3(-.27, .69, 0), Vector3(.03, .03, 1.95), alu], [Vector3(.27, .69, 0), Vector3(.03, .03, 1.95), alu], [Vector3(0, .80, .99), Vector3(.54, .03, .03), alu], [Vector3(-.27, .745, .98), Vector3(.03, .13, .03), alu], [Vector3(.27, .745, .98), Vector3(.03, .13, .03), alu], [Vector3(-.23, .24, 0), Vector3(.03, .03, 1.3), alu], [Vector3(.23, .24, 0), Vector3(.03, .03, 1.3), alu]]: _doos(n, x[0], x[1], x[2])
	for z in [-1.0, 1.0]:
		for x in [-.23, .23]: var p := _doos(n, Vector3(x, .47, 0), Vector3(.025, .80, .025), alu); p.rotation.x = z * .93
		for x in [-.23, .23]: var c := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .095; cy.bottom_radius = .095; cy.height = .035; cy.radial_segments = 14; c.mesh = cy; c.material_override = zw; c.rotation.z = PI / 2; c.position = Vector3(x, .095, z * .62); n.add_child(c); _doos(n, Vector3(x, .17, z * .62), Vector3(.03, .15, .03), alu)
	return n
static func _doos(n: Node3D, p: Vector3, m: Vector3, mat_: Material) -> MeshInstance3D: var x := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = m; x.mesh = b; x.material_override = mat_; x.position = p; n.add_child(x); return x
func _draag(s, u: float) -> void:
	## het lijf gaat van de straat naar de brancard: van zoals hij lag naar plat op zijn rug
	var m = s.mens; var B: Transform3D = r.br.global_transform; var top: float = .80 + .115 * m.maat
	for i in 15:
		var q: Vector3 = m._rest(i) * m.maat; if i in [4, 5, 7, 8]: q.x *= .72
		var naar := B * Vector3(-q.x, top + q.z * .55 * -1.0, (.98 - q.y) * 1.0 + .02); var van: Vector3 = r.van[i]; m.P[i] = van.lerp(naar, u) + Vector3(0, .22 * sin(PI * u), 0); m.Q[i] = m.P[i]
	s.position = m.uit_punten(); s.p = Vector2(m.P[0].x, m.P[0].z)
# ------------------------------------------------------------------ hoe de wagen eruitziet (ook bij de ander online)
static func kleed(w) -> void:
	var z := Zwaai.new(); z.name = "zwaai"; w.lijf.add_child(z); z.maak(w)
func _deuren(w, open: bool) -> void:
	var z = w.lijf.get_node_or_null("zwaai"); if z: z.open_d = 1.0 if open else 0.0; if open: g.sfx.speel("deur", Vector3(w.r.x, 1, w.r.y), 1, .8)
class Zwaai extends Node3D:
	var aan := false; var geluid := false; var open_d := 0.0; var open_ := 0.0; var t := 0.0; var bl := []; var lampen := []; var deur := []; var binnen: Node3D; var gl: AudioStreamPlayer3D; var w
	static var toon: AudioStreamWAV
	static func _toon() -> AudioStreamWAV:
		if toon: return toon
		var n := 22050; var d := PackedByteArray(); d.resize(n * 2); var f := 0.0
		for i in n:      # tweetoon, een halve seconde hoog en een halve seconde laag
			f += TAU * (500.0 if i < n / 2 else 375.0) / 22050.0; var om := minf(1.0, minf(float(i % (n / 2)), float(n / 2 - i % (n / 2))) / 180.0); d.encode_s16(i * 2, int(clampf((sin(f) + .42 * sin(f * 2.0) + .30 * sin(f * 3.0) + .12 * sin(f * 5.0)) * .5, -1, 1) * om * 21000.0))
		toon = AudioStreamWAV.new(); toon.format = AudioStreamWAV.FORMAT_16_BITS; toon.mix_rate = 22050; toon.data = d; toon.loop_mode = AudioStreamWAV.LOOP_FORWARD; toon.loop_end = n; return toon
	func maak(w_) -> void:
		w = w_; var M: Dictionary = w.M; var h: float = M.h
		var balk := StandardMaterial3D.new(); balk.albedo_color = Color(.03, .05, .12); balk.roughness = .2
		for q in [[Vector3(0, h + .055, -.55), Vector3(1.10, .09, .22)], [Vector3(0, h + .04, 1.95), Vector3(.9, .07, .14)]]:
			ding(q[0], q[1], balk)
			for s in [-1.0, 1.0]:
				var m := StandardMaterial3D.new(); m.albedo_color = Color(.02, .08, .5); m.emission_enabled = true; m.emission = Color(.05, .22, 1.0); m.emission_energy_multiplier = 0.0; ding(q[0] + Vector3(s * q[1].x * .33, .01, 0), Vector3(q[1].x * .28, .085, q[1].z + .02), m); bl.append([m, 0 if s < 0 else 1])
		for s in [-1.0, 1.0]:
			var l := OmniLight3D.new(); l.light_color = Color(.12, .32, 1.0); l.omni_range = 16.0; l.light_energy = 0.0; l.position = Vector3(s * .7, h + .5, -.4); l.shadow_enabled = false; l.light_volumetric_fog_energy = 2.0; l.distance_fade_enabled = true; l.distance_fade_begin = 90.0; add_child(l); lampen.append(l)
		var bw := StandardMaterial3D.new(); bw.albedo_color = Color(.02, .06, .35); bw.roughness = .4; var rd := StandardMaterial3D.new(); rd.albedo_color = Color(.55, .03, .02); rd.roughness = .4
		for s in [-1.0, 1.0]:
			for i in 9:      # schuine blauwe en rode banen
				var x := ding(Vector3(s * (M.W + .004), .80, -1.35 + i * .42), Vector3(.012, .24, .17), bw if i % 2 else rd); x.rotation.x = .5
			var t_ := Label3D.new(); t_.text = "AMBULANCE"; t_.font_size = 120; t_.pixel_size = .0021; t_.modulate = Color(.02, .06, .35); t_.outline_size = 0; t_.position = Vector3(s * (M.W - .035), 1.42, .85); t_.rotation = Vector3(-.10, s * PI / 2, 0); t_.shaded = true; t_.double_sided = false; t_.visibility_range_end = 60.0; add_child(t_)
		var lak := StandardMaterial3D.new(); lak.albedo_color = GEEL; lak.roughness = .35; var wit := StandardMaterial3D.new(); wit.albedo_color = Color(.8, .82, .82); wit.emission_enabled = true; wit.emission = Color(.75, .85, .9); wit.emission_energy_multiplier = .35
		binnen = Node3D.new(); binnen.position = Vector3(0, 0, M.L + .012); add_child(binnen); binnen.visible = false
		for q in [[Vector3(0, 1.17, 0), Vector3(1.44, 1.16, .008), wit], [Vector3(0, .66, .006), Vector3(1.44, .12, .01), balk], [Vector3(-.52, 1.30, .006), Vector3(.30, .62, .01), balk], [Vector3(.50, 1.45, .006), Vector3(.34, .10, .01), rd]]: var x := ding(q[0], q[1], q[2]); remove_child(x); binnen.add_child(x)
		for s in [-1.0, 1.0]:
			var d := Node3D.new(); d.position = Vector3(s * .74, 1.17, M.L + .02); add_child(d); d.visible = false; var x := ding(Vector3(-s * .36, 0, 0), Vector3(.71, 1.18, .045), lak); remove_child(x); d.add_child(x); var ru := ding(Vector3(-s * .36, .30, 0), Vector3(.50, .40, .052), balk); remove_child(ru); d.add_child(ru); deur.append([d, s])
		gl = AudioStreamPlayer3D.new(); gl.stream = _toon(); gl.unit_size = 14.0; gl.max_distance = 260.0; gl.volume_db = -60.0; gl.position = Vector3(0, h, -.5); gl.bus = "Voertuigen"; gl.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP; add_child(gl)
	func ding(p: Vector3, m: Vector3, mat_: Material) -> MeshInstance3D: var x := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = m; x.mesh = b; x.material_override = mat_; x.position = p; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(x); return x
	func _process(dt: float) -> void:
		t += dt; var f := fmod(t, .72) / .72
		for q in bl: var o: bool = aan and (f < .5) == (q[1] == 0) and fmod(f, .125) < .085; q[0].emission_energy_multiplier = 9.0 if o else 0.05
		for i in 2: var o: bool = aan and (f < .5) == (i == 0) and fmod(f, .125) < .085; lampen[i].light_energy = 3.2 if o else 0.0; lampen[i].visible = o
		if geluid and not gl.playing: gl.play()
		gl.volume_db = move_toward(gl.volume_db, 2.0 if geluid else -60.0, dt * 70.0)
		if gl.playing and not geluid and gl.volume_db < -55.0: gl.stop()
		open_ = move_toward(open_, open_d, dt * 1.4); binnen.visible = open_ > .02
		for q in deur: q[0].visible = open_ > .02; q[0].rotation.y = q[1] * smoothstep(0.0, 1.0, open_) * 1.75
