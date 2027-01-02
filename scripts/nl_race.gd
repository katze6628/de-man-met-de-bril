extends Node
## Jordy van de uitlaat: racen om twintig euro, van stoplicht naar nergens, tegen een hatchback die het bijna doet.
## Het verkeer rijdt gewoon door, de trein ook. Je mag altijd stoppen.
const Verkeer := preload("res://scripts/nl_verkeer.gd"); const Auto := preload("res://scripts/nl_auto.gd"); const Wereld := preload("res://scripts/nl_wereld.gd")
const INZET := 20.0
var g; var spel; var F; var st := ""; var t := 0.0; var w = null; var eind := Vector2.ZERO; var uit_t := 0.0; var pech := -1.0; var gereden := 0.0; var tel := 0; var lengte := 0.0; var plan_: Array = []; var halt_ := {}; var kleur := Color(.62, .10, .32)
func start(m, s) -> void: g = m; spel = s; F = s.figuren
func _jp() -> Vector2: return g.verkeer.rijdt.midden() if g.verkeer.rijdt else Vector2(g.jebbe.position.x, g.jebbe.position.z)
func gesprek() -> void:
	F.zeg(F.met, "jordy", "hoi", func():
		if spel.samen(): F.zeg(F.met, "jordy", "samen", F._weg); return
		F.kies([["Racen om %d euro" % int(INZET), _ja], ["Ik heb een fiets", func(): F.zeg(F.met, "jordy", "nee", F._weg)]]))
func _ja() -> void:
	if F.geld < INZET: F.zeg(F.met, "jordy", "geld", F._weg); return
	if not _zet_klaar(): g.rijder.zeg("Jordy kijkt de straat in. Het is te druk. Zelfs voor hem.", 4.0); F._weg(); return
	F.zeg(F.met, "jordy", "ja", F._weg); st = "wacht"; t = 0.0
func _zet_klaar() -> bool:
	## zijn wagen op de weg vlak bij hem, en een route van ongeveer een kilometer
	var B = Wereld.Kaartdata.laad(); var V = g.verkeer; var p: Vector2 = F.plek("jordy"); var kand: Array = []
	for i in B.dichtbij(p):
		for om in 2:
			var kd: Array = B.lane(i, om); if kd.is_empty(): continue
			var q: Dictionary = V.baan(kd[0], kd[1]); if q.L < 24.0: continue
			for j in range(int(8.0 / q.st), q.p.size() - int(12.0 / q.st), 4):
				var af: float = q.p[j].distance_to(p); if af < 60.0 and not V.wagens.any(func(a): return a.f.distance_to(q.p[j]) < 9.0): kand.append([af, kd[0], kd[1], j * q.st])
	kand.sort_custom(func(a, b): return a[0] < b[0])
	var gehad := {}
	for c in kand:
		var sl := Vector2i(c[1].x, c[2]); if gehad.has(sl): continue
		gehad[sl] = 1; var r: Array = _route(B, V, c[1], c[2], c[3]); if r.is_empty(): continue
		_maak(c, r); return true
	return false
func _route(B, V, k: Vector2i, d: int, s0: float) -> Array:
	## Dijkstra over rijstroken. Eindigt op een rijstrook die ver weg ligt
	var van: Dictionary = V.baan(k, d); var af := {Vector2i(k.x, d): van.L - s0}; var uit := {}; var open := [[van.L - s0, Vector2i(k.x, d)]]; var best = null; var start_: Vector2 = van.p[int(s0 / van.st)]; var n := 0
	while open.size() and n < 1500:
		n += 1; var x: Array = open.pop_front(); var c: Vector2i = x[1]; if x[0] > af[c] + .01: continue
		var b: Dictionary = V.baan(Vector2i(c.x, 0), c.y)
		if x[0] > 850.0 and x[0] < 1350.0 and b.L > 40.0: var w_: float = b.p[-1].distance_to(start_); if best == null or w_ > best[0]: best = [w_, c]
		if x[0] > 1350.0: continue
		var nk: Vector2i = b.naar; var terug: int = (int(b.da) + 2) % 4
		for e in B.arm_[nk.x - Verkeer.KN].size():
			if e == terug or not B.arm(nk, e): continue
			var m := Vector2i(nk.x, e); var l: float = x[0] + V.baan(nk, e).L + 8.0; if l >= af.get(m, INF): continue
			af[m] = l; uit[m] = c; var i := open.bsearch_custom([l], func(a, z): return a[0] < z[0]); open.insert(i, [l, m])
	if best == null: return []
	var pad: Array = [best[1]]; while uit.has(pad[0]) and pad[0] != Vector2i(k.x, d): pad.push_front(uit[pad[0]])
	return pad if pad[0] == Vector2i(k.x, d) else []
func _maak(c: Array, pad: Array) -> void:
	var V = g.verkeer; w = Verkeer.Wagen.new(); V.volg_id += 1; w.id = V.volg_id; w.t = 0; w.M = Auto.MAAT[0]; w.basis = w.M.achter - w.M.voor; w.neus = w.M.L + w.M.voor; w.pad = V.baan(c[1], c[2]); w.s = c[3]; w.factor = 2.1; w.trek = 2.7; w.spoed = true
	var i0 := int(w.s / w.pad.st); var di: Vector2 = (w.pad.p[mini(i0 + 1, w.pad.p.size() - 1)] - w.pad.p[maxi(i0 - 1, 0)]).normalized(); w.v = 0.0; w.fwd = di; w.tan_ = di; w.f = w.pad.p[i0]; w.r = w.f - di * w.basis; plan_ = []; lengte = w.pad.L - w.s
	for i in range(1, pad.size()): var a: Vector2i = pad[i - 1]; var b: Vector2i = pad[i]; plan_.append(V.kruising(Vector2i(b.x, 0), V.baan(Vector2i(a.x, 0), a.y).get("da", a.y), b.y)); plan_.append(V.baan(Vector2i(b.x, 0), b.y)); lengte += plan_[-1].L + plan_[-2].L
	var l: Dictionary = plan_[-1]; halt_ = {"van": l.van, "d": l.d, "s": l.L - 8.0}; eind = l.p[int((l.L - 8.0) / l.st)]
	w.plan = plan_.duplicate(); w.halt = {"van": w.pad.van, "d": w.pad.d, "s": w.s + .3}; V._bouw(w, kleur); V.wagens.append(w)
	for i in 4: w.wp[i] = V._wielpunt(w, i); w.wy[i] = Wereld.hoogte(Vector3(w.wp[i].x, 60.0 if w.pad.get("dek", false) else -60.0, w.wp[i].y))
	w.y = (w.wy[0] + w.wy[1] + w.wy[2] + w.wy[3]) * .25; V._zet(w, .016)
	w.set_meta("race", true); pech = randf_range(.35, .8) if randf() < .22 else -1.0
func doel():
	return Vector3(eind.x, 0, eind.y) if st == "race" else null
func na(dt: float) -> void:
	if st == "": return
	t += dt; var V = g.verkeer
	if w == null or not w in V.wagens:
		if st != "race": _klaar(); return
		w = null      # hij ligt zo ver achter dat hij niet meer getekend wordt: hij rijdt in gedachten door
	match st:
		"wacht":
			w.stil = 0.0
			if w.los: _stop("Je hebt de auto van Jordy geraakt. Hij zegt dat dat gisteren al zat."); return
			if V.rijdt and V.rijdt != w and _jp().distance_to(w.f) < 45.0: st = "tel"; t = 0.0; tel = 0; return
			if _jp().distance_to(w.f) > 160.0 or t > 150.0: _roep("weg"); _stop("")
			elif int(t) % 25 == 12 and fmod(t, 1.0) < dt: g.rijder.zeg("Jordy toetert. Pak een auto en kom ernaast staan.", 3.0); V.toet(w)
		"tel":
			if not V.rijdt: st = "wacht"; return
			if int(t) > tel: tel = int(t); g.sfx.speel("tik", g.jebbe.position, 2, 1.0 if tel < 3 else 1.6); g.rijder.zeg(["", "Drie.", "Twee.", "Rijden! %d meter, volg de pijl." % (roundi(lengte / 50.0) * 50)][mini(tel, 3)], 1.2 if tel < 3 else 4.0)
			if tel >= 3: st = "race"; t = 0.0; gereden = 0.0; uit_t = 0.0; w.halt = halt_; _roep("start")
		"race":
			var er := false
			if w == null:
				if pech != -2.0: gereden += 8.5 * dt
				er = gereden >= lengte
			else:
				gereden += w.v * dt; er = w.f.distance_to(eind) < 6.0 or w.v < .3 and V.tot_halt(w) < 2.5 and pech != -2.0
				if pech > 0.0 and gereden > lengte * pech and not w.los: w.halt = {"van": w.pad.van, "d": w.pad.d, "s": w.s + 6.0}; w.stoom = true; pech = -2.0; _roep("stuk"); g.rijder.zeg("Er komt rook uit de auto van Jordy. Hij zet de radio harder.", 4.0)
			if _jp().distance_to(eind) < 13.0 and V.rijdt: F.euro(INZET, "Gewonnen. Jordy gooit het geld uit het raam."); _roep("win"); _stop("")
			elif er: F.euro(-INZET, "Jordy was eerder. Hij doet alsof het niets is."); _roep("verlies"); _stop("")
			uit_t = 0.0 if V.rijdt else uit_t + dt
			if st == "race" and t > 420.0: _stop("Zeven minuten. Jullie zijn allebei niet aangekomen. Jordy noemt het gelijkspel.")
			if st == "race" and uit_t > 25.0: F.euro(-INZET, "Je bent uitgestapt. Dat telt als verliezen."); _roep("weg"); _stop("")
func _roep(k: String) -> void:
	if w and is_instance_valid(w.n) and w.f.distance_to(_jp()) < 90.0: F.Stem.speel("fg_jordy_" + k, w.n, 1.4, 6.0); g.rijder.zeg("Jordy: \"%s\"" % F.T.R.jordy[k], 3.0)
func _stop(tekst: String) -> void:
	if tekst != "": g.rijder.zeg(tekst, 4.0)
	_klaar()
func _klaar() -> void:
	if w != null and w in g.verkeer.wagens and not w.los: w.halt = {}; w.spoed = false; w.factor = 1.0
	if w != null and w.has_meta("race"): w.remove_meta("race")
	w = null; st = ""; t = 0.0
