extends SceneTree
## Een aap achter het toetsenbord: loopt, rent, rijdt, slaat, praat, plast, stapt in en uit. Ondertussen kijkt een bewaker elk beeld of er iets geks gebeurt.
## ZAAD=n  MIN=speelminuten  RUST=1 (geen geweld)
var g; var f := 0; var r := RandomNumberGenerator.new(); var vast := {}; var t := 0.0; var doe_t := 0.0; var fouten := {}; var eerste := {}; var vorig := {}; var duur := 600.0; var jp0 := Vector3.INF; var gereisd := 0; var laatst: Array = []; var tel := {}; var auto_t := 0.0; var serie := 0; var gezien := {}
func _initialize() -> void: r.seed = int(OS.get_environment("ZAAD")) if OS.has_environment("ZAAD") else 1; seed(r.seed); duur = 60.0 * (float(OS.get_environment("MIN")) if OS.has_environment("MIN") else 10.0); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func toets(k: int, aan: bool) -> void:
	if aan == vast.has(k): return
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = aan; Input.parse_input_event(e)
	if aan: vast[k] = true
	else: vast.erase(k)
func tik_(k: int) -> void: toets(k, true); straks.append([.12, k]); tel[k] = tel.get(k, 0) + 1
var straks: Array = []
func muis(k: int) -> void:
	for a in [true, false]: var e := InputEventMouseButton.new(); e.button_index = k; e.pressed = a; Input.parse_input_event(e)
func mis(soort: String, wat: String) -> void:
	fouten[soort] = fouten.get(soort, 0) + 1
	if fouten[soort] <= 6: print("MIS %-22s %6.1f s  %s   [%s]" % [soort, t, wat, " ".join(laatst.slice(-4))])
func _zie(p: Vector2, h := 1.0) -> bool: return g.cam.is_position_in_frustum(Vector3(p.x, h, p.y))
func _process(d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1; t += d
	if f == 5: 
		var st := OS.get_environment("STAD").split(",", false)      # STAD=x,z : begin daar in Bolle
		if st.size() == 2: var p := Vector3(6000.0 + float(st[0]), 0, float(st[1])); g.wereld.tik(p, true); g.jebbe.plaats(Vector3(p.x, g.wereld.get_script().hoogte(p), p.z), 0)
		else: g.jebbe.plaats(Vector3(-3.5, 0, 33), 0)
		g.vorig_p = Vector3.INF; return false
	if f == 60 and r.seed % 2 == 0: g.kies_karakter("juan")
	if f < 90: return false
	for q in straks.duplicate():
		q[0] -= d
		if q[0] <= 0.0:
			straks.erase(q)
			if q[1] == -5: tik_(KEY_E); laatst.append("E")
			if q[1] != -5: toets(q[1], false)
	doe_t -= d
	if doe_t <= 0.0: _kies()
	if vast.has(-1): pass
	g.cy += sin(t * .7) * .01
	_bewaak(d)
	if t > duur:
		print("KLAAR  %.0f minuten gespeeld, afwijkingen: %s" % [t / 60.0, fouten]); print("gedaan ", tel, "  meegemaakt ", gezien.keys().map(func(k): return "%s %d" % [k, gezien[k].size()]), gezien.get("film", {}).keys()); return true
	return false
func _kies() -> void:
	doe_t = r.randf_range(.5, 3.0); var S = g.spel; var rust := OS.has_environment("RUST")
	if S.keuzes.size(): var i: int = r.randi() % S.keuzes.size(); laatst.append("kies:%s" % str(S.keuzes[i][0]).left(18)); tik_(KEY_1 + i); return
	var x := r.randf()
	if not g.verkeer.rijdt: auto_t = t
	if g.verkeer.rijdt:
		for k in [KEY_W, KEY_S, KEY_A, KEY_D]: toets(k, false)
		if t - auto_t > 25.0: x = .99
		if x < .6: toets(KEY_W, true); laatst.append("gas")
		elif x < .75: toets(KEY_S, true); laatst.append("rem")
		elif x < .90: toets(KEY_W, true); toets([KEY_A, KEY_D][r.randi() % 2], true); doe_t = r.randf_range(.2, .8); laatst.append("bocht")
		else: tik_(KEY_E); laatst.append("E(auto)")
		return
	for k in [KEY_W, KEY_S, KEY_A, KEY_D, KEY_SHIFT]: toets(k, false)
	if serie > 0: serie -= 1; muis(MOUSE_BUTTON_LEFT if r.randf() < .7 else MOUSE_BUTTON_RIGHT); doe_t = .45; laatst.append("klik"); return
	if r.randf() < .22:      # er vlak naast gaan staan: iemand aanspreken of slaan, een auto of fiets pakken
		var jp := Vector2(g.jebbe.position.x, g.jebbe.position.z); var l: Array = []
		for w in g.buurt.lopers: l.append([w.p, w.p + Vector2(.9, 0).rotated(r.randf() * TAU), "mens"])
		for w in g.verkeer.wagens: if w.v < 3.0: l.append([w.midden(), w.midden() + Vector2(-w.fwd.y, w.fwd.x) * -(w.M.W + .55) - w.fwd * w.M.deur[1], "auto"])
		for w in g.buurt.slacht: l.append([w.p, w.p + Vector2(.8, .2), "ligt"])
		l = l.filter(func(q): return q[0].distance_to(jp) < 60.0)
		if l.size():
			var q: Array = l[r.randi() % l.size()]; var p: Vector3 = g.wereld.duw_uit(Vector3(q[1].x, 0, q[1].y), .3); g.jebbe.plaats(p, 0); g.vorig_p = Vector3.INF; gereisd = 3; var n: Vector2 = q[0] - Vector2(p.x, p.z); g.cy = atan2(-n.x, -n.y); g.jebbe.yaw = g.cy; doe_t = .25; laatst.append("bij:" + q[2])
			if q[2] != "auto" and not rust and r.randf() < .6: serie = r.randi_range(1, 6)
			else: straks.append([.2, -5])
			return
	if x < .40: toets(KEY_W, true); g.cy += r.randf_range(-1.2, 1.2); laatst.append("loop"); toets(KEY_SHIFT, r.randf() < .4)
	elif x < .52:      # naar iemand of iets toe
		var l: Array = g.buurt.lopers.map(func(w): return w.p) + g.verkeer.wagens.map(func(w): return w.midden() + Vector2(-w.fwd.y, w.fwd.x) * -1.6) + g.buurt.fietsers.map(func(w): return w.c); l = l.filter(func(p): return p.distance_to(Vector2(g.jebbe.position.x, g.jebbe.position.z)) < 40.0)
		if l.size(): var p: Vector2 = l[r.randi() % l.size()]; var n: Vector2 = p - Vector2(g.jebbe.position.x, g.jebbe.position.z); g.cy = atan2(-n.x, -n.y); toets(KEY_W, true); toets(KEY_SHIFT, true); doe_t = minf(3.0, n.length() / 4.0); laatst.append("naar")
	elif x < .72: tik_(KEY_E); doe_t = 1.0; laatst.append("E:%s" % str(S._wat()[0] if S._wat().size() else ""))
	elif x < .84 and not rust: muis(MOUSE_BUTTON_LEFT if r.randf() < .6 else MOUSE_BUTTON_RIGHT); doe_t = .5; laatst.append("klik")
	elif x < .90: var k: int = [KEY_G, KEY_P, KEY_M, KEY_C, KEY_F, KEY_B][r.randi() % 6]; tik_(k); laatst.append(OS.get_keycode_string(k))
	else:      # naar een plek waar iets te doen is, en daar aan de slag
		gereisd = 3; var P = S.Pl; var Sl = S.Slager.Sl; var l := [Vector3(-3.5, 0, 33), Vector3(300, 0, 58), Vector3(410, 0, 26), Vector3(120, 0, 61), P.DEUR, P.KLANT, P.LUIK, P.KEUKEN, P.TAFEL, P.BBQ, P.RUBY, P.VDEUR, P.DIXI, Sl.DEUR, Sl.BALIE, Sl.STROOM, Sl.HAAK, Sl.LAAD, Sl.SLEUTEL, Vector3(35.4, 0, 16.8), Vector3(39.4, 0, 6.6), Vector3(300, 0, -21), Vector3(-7.5, 0, 25.3)]
		var c: Vector3 = l[r.randi() % l.size()] + Vector3(r.randf_range(-.8, .8), 0, r.randf_range(-.8, .8)); 
		if OS.has_environment("STAD"): var B = g.wereld.Kaartdata.laad(); var q: Vector2 = B._pd(r.randi() % B.pad_.size(), 0); c = Vector3(q.x, 0, q.y)
		S.reis(c); laatst.append("reis %s" % c.round()); straks.append([.6, -5]); doe_t = 1.6
	if S.kaart.groot: S.kaart.open(false)
func _bewaak(d: float) -> void:
	var U = g.buurt; var V = g.verkeer; var S = g.spel; var film: bool = S.film.bezig; var nu := {}; var jp := Vector2(g.jebbe.position.x, g.jebbe.position.z); gereisd -= 1; var stil: bool = film or gereisd > 0 or g.rijder.fade > .3
	if not g.jebbe.position.is_finite(): mis("speler oneindig", ""); return
	if jp0 != Vector3.INF and jp0.x < 14000.0 and g.jebbe.position.x < 14000.0 and not stil and not V.rijdt and not vorig.has("rijdt") and g.jebbe.position.distance_to(jp0) > .9 + 14.0 * d: mis("speler verspringt", "%.1f m" % g.jebbe.position.distance_to(jp0))
	if V.rijdt: nu["rijdt"] = true
	jp0 = g.jebbe.position
	if not stil:
		var cp: Vector3 = g.cam.global_position; var c2: Vector3 = g.wereld.duw_stil(cp, .015); if c2.distance_to(cp) > .015: mis("camera in muur", "%.2f m op %s, rijdt %s" % [c2.distance_to(cp), cp.snapped(Vector3.ONE * .1), V.rijdt != null])
		if cp.y < g.wereld.hoogte(cp) + .03: mis("camera onder grond", "%.2f op %s, rijdt %s" % [cp.y - g.wereld.hoogte(cp), cp.snapped(Vector3.ONE * .1), V.rijdt != null])
		if not V.rijdt and not vorig.has("rijdt") and not g.jebbe.ligt():
			var s2: Vector3 = g.wereld.duw_stil(g.jebbe.position + Vector3(0, .9, 0), .10); if Vector2(s2.x, s2.z).distance_to(jp) > .12: mis("speler in muur", "%.2f m op %s" % [Vector2(s2.x, s2.z).distance_to(jp), jp])
			for a in U.stil_auto(): var l: Vector2 = V._lokaal(a, jp); var di: float = minf(a.M.W - absf(l.x), a.M.L - absf(l.y)); if di > .12 and g.roof.bezig == null: mis("speler in auto", "%.2f m" % di)
		if V.rijdt:
			for h in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var a = V.rijdt; var z: Vector2 = a.midden() + Vector2(-a.fwd.y, a.fwd.x) * a.M.W * .8 * h.x + a.fwd * a.M.L * .8 * h.y; var z2: Vector3 = g.wereld.duw_stil(Vector3(z.x, 1.0, z.y), .05); var di2 := Vector2(z2.x, z2.z).distance_to(z); if di2 > .35 and not (a.zacht and a.zacht.actief): mis("eigen auto in muur", "deuk %.2f " % (0.0 if a.zacht == null else Array(a.zacht.D).reduce(func(m, x): return maxf(m, x.length()), 0.0)) + "%.2f m op %s, %.0f km/u" % [di2, z, a.vel.length() * 3.6])
	var namen := {}
	for w in U.lopers: nu[w] = {"s": "loper", "p": w.p, "n": w.mens.naam, "h": w.n.position.y, "z": w.n.visible}
	for w in U.fietsers: nu[w] = {"s": "fietser", "p": w.c, "n": w.x.mens.naam if w.x and w.x.mens else "?", "z": true}
	for w in U.slacht: nu[w] = {"s": "ligt", "p": w.p, "n": w.naam, "z": true}
	for w in V.wagens: nu[w] = {"s": "auto", "p": w.midden(), "n": "", "z": true}
	for w in nu:
		if w is String: continue
		var q: Dictionary = nu[w]
		if not q.p.is_finite(): mis("oneindig " + q.s, q.n); continue
		var af: float = q.p.distance_to(jp)
		if w is Object and q.s == "loper" and w.deel.has("leven"):
			var k: String = str(w.deel.leven); if namen.has(k): mis("dubbel bewoner", k)
			namen[k] = 1
		if vorig.has(w):
			var o: Dictionary = vorig[w]; var st: float = o.p.distance_to(q.p); var mx: float = {"loper": 9.0, "fietser": 14.0, "ligt": 16.0, "auto": 60.0}[q.s] * d + .12
			if st > mx and not stil and af < 60.0: mis("verspringt " + q.s, "%s %.2f m van %s naar %s, afstand %.0f %s" % [q.n, st, o.p, q.p, af, w.deel.keys() if q.s == "loper" else ""])
			if q.s == "loper" and o.z and not q.z and not film and af < 40.0 and _zie(q.p): mis("onzichtbaar", "%s %s" % [q.n, w.deel.keys()])
		elif not stil and af < 45.0 and f > 200 and _zie(q.p) and q.z and not (q.s == "auto" and w.los):      # nieuw: moet uit iets anders voortkomen
			var uit := false
			for o in vorig: if not o is String and vorig[o].p.distance_to(q.p) < 3.5 and (not nu.has(o) or vorig[o].s == "auto"): uit = true; break
			if not uit and not _deur(q.p) and g.wereld.straal(g.cam.global_position, Vector3(q.p.x, 1.4, q.p.y)) > .97: mis("uit het niets " + q.s, "%s op %.0f m %s" % [q.n, af, w.deel.keys() if q.s == "loper" else ""])
		if q.s == "fietser" and af < 60.0 and not film:
			for a in U.stil_auto(): var l: Vector2 = V._lokaal(a, q.p); var di: float = minf(a.M.W - absf(l.x), a.M.L - absf(l.y)); if di > .15: mis("fiets in een auto", "%s %.2f m diep, speler erin %s, los %s, fiets %.1f m/s" % [q.n, di, a == V.rijdt, a.los, w.v])
		if q.s == "loper" and af < 60.0 and not film and not w.deel.has("film"):
			if absf(q.h - g.wereld.hoogte(Vector3(q.p.x, 0, q.p.y))) > .35 and w.n.visible: mis("zweeft", "%s %.2f op %s h %.2f af %.0f v %.1f %s" % [q.n, q.h - g.wereld.hoogte(Vector3(q.p.x, 0, q.p.y)), q.p, w.h, w.af, w.v, w.deel.keys()])
			for a in U.stil_auto():
				var l: Vector2 = V._lokaal(a, q.p); var di: float = minf(a.M.W - absf(l.x), a.M.L - absf(l.y)); if di > .15: mis("in een auto", "%s %.2f m diep, speler erin %s, %s" % [q.n, di, a == V.rijdt, w.deel.keys()])
			var sch: Vector3 = g.wereld.duw_stil(Vector3(q.p.x, .9, q.p.y), .10); if Vector2(sch.x, sch.z).distance_to(q.p) > .12 and w.n.visible: mis("in een muur", "%s %.2f m op %s %s" % [q.n, Vector2(sch.x, sch.z).distance_to(q.p), q.p.round(), w.deel.keys()])
	for w in U.slacht: gezien["neer"] = gezien.get("neer", {}); gezien.neer[w.get_instance_id()] = 1; if w.dood: gezien["dood"] = gezien.get("dood", {}); gezien.dood[w.get_instance_id()] = 1
	if film: gezien["film"] = gezien.get("film", {}); gezien.film[S.film.naam] = 1
	if V.rijdt: gezien["auto"] = gezien.get("auto", {}); gezien.auto[V.rijdt.id] = 1
	if not stil:
		for o in vorig:
			if o is String or nu.has(o): continue
			var q: Dictionary = vorig[o]; if q.p.distance_to(jp) > 45.0 or not q.z or not _zie(q.p): continue
			var ok := false
			for w in nu.keys(): if w != null and not w is String and not vorig.has(w) and nu[w].p.distance_to(q.p) < 3.5: ok = true; break
			if not ok and not _deur(q.p) and g.wereld.straal(g.cam.global_position, Vector3(q.p.x, 1.4, q.p.y)) > .97: mis("verdwijnt " + q.s, "%s op %.0f m, plek %s" % [q.n, q.p.distance_to(jp), q.p])
	vorig = nu
func _deur(p: Vector2) -> bool:
	if p.distance_to(Vector2(33.9, 18.8)) < 2.0: return true      # de winkeldeur
	for k in g.wereld.deuren: for q in g.wereld.deuren[k]: if (q.p as Vector2).distance_to(p) < 4.0: return true
	return false
