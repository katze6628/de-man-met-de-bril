extends Control
## Navigatie: zoeken op echt adres of postcode, een route over de echte wegen, en aanwijzingen op het scherm en met een stem.
## De adressen komen uit de BAG (assets/kaart/adres.res.dat), de wegen uit het rijnet van nl_kaartdata. Hoort bij de grote kaart (M).
const Wereld := preload("res://scripts/nl_wereld.gd"); const O_ := preload("res://scripts/nl_menudelen.gd"); const Stem := preload("res://scripts/nl_stem.gd"); const T := preload("res://scripts/nl_figurentekst.gd")
var g; var spel; var kaart; var klaar := false; var straat: Array = []; var post: Array = []; var toev: Array = []; var A: PackedByteArray; var XY: PackedByteArray; var N := 0; var GB: PackedByteArray; var vak := {}; var eerste := PackedInt32Array(); var perpost := {}
var doel := Vector2.INF; var naam := ""; var weg: PackedVector2Array = []; var acties: Array = []; var ai := 0; var lengte := 0.0; var t := 0.0; var gezegd := {}; var herreken := 0.0; var invoer: LineEdit; var lijst: Array = []; var keus := 0; var ft: Font; var vet: Font; var over := 0.0; var volgende := 0.0; var taak := -1
static var _ruw: PackedByteArray
func start(m, s) -> void:
	g = m; spel = s; ft = O_.letter(); vet = O_.letter(true); set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	invoer = LineEdit.new(); add_child(invoer); invoer.placeholder_text = "Zoek adres of postcode, bijvoorbeeld: Oudestraat 212"; invoer.visible = false; invoer.add_theme_font_size_override("font_size", 19); invoer.text_changed.connect(func(_x): _zoek()); invoer.text_submitted.connect(func(_x): _kies(keus)); invoer.max_length = 60
	taak = WorkerThreadPool.add_task(_laad)
func _laad() -> void:
	var f := FileAccess.open("res://assets/kaart/adres.res.dat", FileAccess.READ); if f == null: return
	var n := f.get_32(); var b := f.get_buffer(f.get_length() - 4).decompress(n, FileAccess.COMPRESSION_ZSTD); if b.size() != n: return
	var lj := b.decode_u32(0); var la := b.decode_u32(4); var lx := b.decode_u32(8); var j: Dictionary = JSON.parse_string(b.slice(12, 12 + lj).get_string_from_utf8()); A = b.slice(12 + lj, 12 + lj + la); XY = b.slice(12 + lj + la, 12 + lj + la + lx); GB = b.slice(12 + lj + la + lx); straat = j.straat; post = j.post; toev = j.toev; N = int(j.n); vak = j.vak
	eerste.resize(straat.size() + 1); eerste.fill(-1); eerste[straat.size()] = N
	for i in N:
		var s := A.decode_u16(i * 8); if eerste[s] < 0: eerste[s] = i
		var p := A.decode_u16(i * 8 + 6); (perpost[p] if perpost.has(p) else _nieuw(p)).append(i)
	for s in range(straat.size() - 1, -1, -1): if eerste[s] < 0: eerste[s] = eerste[s + 1]
	klaar = true
func _nieuw(p: int) -> Array: perpost[p] = []; return perpost[p]
func plek(i: int) -> Vector2: return Vector2(XY.decode_float(i * 8) + 6000.0, XY.decode_float(i * 8 + 4))
func nummer(i: int) -> String: return "%d%s" % [A.decode_u16(i * 8 + 2), toev[A.decode_u16(i * 8 + 4)]]
func adres(i: int) -> String: var s: Array = straat[A.decode_u16(i * 8)]; return "%s %s" % [s[0], nummer(i)]
func postcode(i: int) -> String: var p: String = post[A.decode_u16(i * 8 + 6)]; return "%s %s" % [p.left(4), p.substr(4)] if p.length() == 6 else p
func plaats(i: int) -> String: return straat[A.decode_u16(i * 8)][1]
# ------------------------------------------------------------------ zoeken
static func plat(s: String) -> String: return s.to_lower().replace("é", "e").replace("ë", "e").replace("ï", "i").replace("è", "e").replace("ö", "o").replace("'", "").replace(".", "").replace("-", " ").strip_edges()
func zoek(tekst: String) -> Array: return _zoek_ruw(tekst).filter(func(r): return binnen(r[2]))
static func binnen(p: Vector2) -> bool: return p.x >= 3870.0 and p.y <= Wereld.Kaartdata.SNIJ      # alleen Kampfen en Iesselmuden
func _zoek_ruw(tekst: String) -> Array:
	## [naam, onderschrift, plek]: eerst wat precies klopt, dan wat zo begint
	var u: Array = []; if not klaar: return u
	var q := plat(tekst); if q.length() < 2: return u
	var nr := ""; var r := RegEx.create_from_string("^(.*\\D)\\s*(\\d+)\\s*([a-z0-9 ]*)$").search(q); var pc := RegEx.create_from_string("^(\\d{4})\\s*([a-z]{0,2})\\s*(\\d*)\\s*([a-z0-9]*)$").search(q)
	if pc != null and pc.get_string(1).length() == 4:
		var p6 := (pc.get_string(1) + pc.get_string(2)).to_upper(); var hn := pc.get_string(3); var ach := pc.get_string(4)
		for p in post.size():
			if not str(post[p]).begins_with(p6) or not perpost.has(p): continue
			for i in perpost[p]:
				if hn == "" or str(A.decode_u16(i * 8 + 2)) == hn and (ach == "" or toev[A.decode_u16(i * 8 + 4)].to_lower().begins_with(ach)): u.append([adres(i), "%s %s" % [postcode(i), plaats(i)], plek(i)])
				if hn == "" and p6.length() == 6 or u.size() > 9: break
			if u.size() > 9: return u
		return u
	if r != null: q = r.get_string(1).strip_edges(); nr = r.get_string(2)
	var ach := r.get_string(3).strip_edges() if r != null else ""; var goed: Array = [[], [], []]
	for s in straat.size():
		var n := plat(straat[s][0]); var w := 0 if n == q else (1 if n.begins_with(q) else (2 if n.contains(q) else 3)); if w < 3: goed[w].append(s)
	for s in goed[0] + goed[1] + goed[2]:
		if nr == "":
			var i: int = (eerste[s] + eerste[s + 1]) / 2; if eerste[s] < eerste[s + 1]: u.append([straat[s][0], "%s, %d adressen" % [straat[s][1], eerste[s + 1] - eerste[s]], plek(i)])
		else:
			for i in range(eerste[s], eerste[s + 1]):
				if u.size() < 10 and str(A.decode_u16(i * 8 + 2)) == nr and (ach == "" or plat(toev[A.decode_u16(i * 8 + 4)]).begins_with(ach)): u.append([adres(i), "%s %s" % [postcode(i), plaats(i)], plek(i)])
		if u.size() > 9: return u
	return u
func rond(c: Vector2, h: float) -> Array:
	## adressen in beeld; per straat staan ze bij elkaar, dus alles nalopen is snel genoeg als je het onthoudt
	if _rc.distance_to(c) < 25.0 and absf(_rh - h) < 2.0: return _rl
	_rc = c; _rh = h; _rl = []; var x0 := c.x - 6000.0 - h - 30.0; var x1 := x0 + h * 2.0 + 60.0; var z0 := c.y - h - 30.0; var z1 := z0 + h * 2.0 + 60.0
	for i in N: var x := XY.decode_float(i * 8); if x > x0 and x < x1: var z := XY.decode_float(i * 8 + 4); if z > z0 and z < z1: _rl.append(i)
	return _rl
var _rc := Vector2.INF; var _rh := 0.0; var _rl: Array = []
func dichtst(p: Vector2, ver := 60.0) -> int:
	## het adres dat het dichtst bij deze plek ligt
	var b := -1; var d := ver * ver; if not klaar: return -1
	for i in N:
		var x := XY.decode_float(i * 8) + 6000.0 - p.x; if absf(x) > ver: continue
		var z := XY.decode_float(i * 8 + 4) - p.y; var a := x * x + z * z; if a < d: d = a; b = i
	return b
func _zoek() -> void: lijst = zoek(invoer.text); keus = 0
func _kies(i: int) -> void:
	if i < 0 or i >= lijst.size(): return
	var q: Array = lijst[i]; naar(q[2], q[0]); kaart.mid = q[2]; kaart.zoom = maxf(kaart.zoom, 1.6); invoer.release_focus(); lijst = []
func toets(k: int) -> bool:
	## als er getypt wordt, gaan de toetsen niet naar de kaart
	if not invoer.visible or not invoer.has_focus(): return false
	if k == KEY_ESCAPE: invoer.release_focus(); lijst = []
	elif k == KEY_DOWN: keus = mini(keus + 1, lijst.size() - 1)
	elif k == KEY_UP: keus = maxi(keus - 1, 0)
	return true
# ------------------------------------------------------------------ de route
func naar(p: Vector2, n := "") -> void:
	if not binnen(p): return
	if n == "": var i := dichtst(p); n = adres(i) if i >= 0 else "dit punt"
	doel = p; naam = n; gezegd = {}; if not _bereken(): stop(); g.rijder.zeg("Hier komt de navigatie niet. Zij ook niet.", 3.0)
	else: _zeg("start")
func stop() -> void: doel = Vector2.INF; weg = []; acties = []; ai = 0; naam = ""
func _ik() -> Vector2: return kaart.ik()
func _tak(p: Vector2) -> Array:
	## dichtste weg: [tak, meters vanaf het begin, afstand]
	var B = Wereld.Kaartdata.laad(); var b := [-1, 0.0, 9e9]
	for r in [0, 1]:
		var l: Array = B.dichtbij(p) if r == 0 else range(B.tak.size()); 
		for i in l:
			var q: PackedVector2Array = B.tak[i].p; var s := 0.0
			for n in q.size() - 1:
				var c := Geometry2D.get_closest_point_to_segment(p, q[n], q[n + 1]); var d := c.distance_to(p); if d < b[2]: b = [i, s + c.distance_to(q[n]), d]
				s += q[n].distance_to(q[n + 1])
		if b[0] >= 0: break
	return b
func _len(q: PackedVector2Array) -> float:
	var s := 0.0; for i in q.size() - 1: s += q[i].distance_to(q[i + 1])
	return s
func _stuk(q: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
	var u := PackedVector2Array(); var s := 0.0; var om := a > b
	if om: var c := a; a = b; b = c
	for i in q.size() - 1:
		var d := q[i].distance_to(q[i + 1]); if d < .001: continue
		if s + d >= a and s <= b:
			if u.is_empty(): u.append(q[i].lerp(q[i + 1], clampf((a - s) / d, 0, 1)))
			u.append(q[i].lerp(q[i + 1], clampf((b - s) / d, 0, 1)))
		s += d
	if om: u.reverse()
	return u
static func _erin(d: float, k: int, open: Array) -> void:
	var lo := 0; var hi := open.size()
	while lo < hi:
		var m := (lo + hi) / 2
		if open[m][0] > d: lo = m + 1
		else: hi = m
	open.insert(lo, [d, k])
func _bereken() -> bool:
	var B = Wereld.Kaartdata.laad(); var p := _ik(); if p.x < 3870.0: p = B.plek_[0] if B.plek_.size() else p
	var a := _tak(p); var z := _tak(doel); if a[0] < 0 or z[0] < 0: return false
	var Ta: Dictionary = B.tak[a[0]]; var Tz: Dictionary = B.tak[z[0]]; var La := _len(Ta.p); var Lz := _len(Tz.p); 
	var K := func(T_: Dictionary, L: float) -> float: return L / maxf(float(T_.K[5]), 3.0)
	if a[0] == z[0] and (Ta.r == 0 or z[1] >= a[1]): weg = _stuk(Ta.p, a[1], z[1]); _acties([[a[0], a[1] <= z[1]]]); return true
	var D := {}; var van := {}; var open: Array = []; var push := _erin.bind(open)
	D[Ta.b] = K.call(Ta, La - a[1]); van[Ta.b] = [-1, a[0], true]; push.call(D[Ta.b], Ta.b)
	if Ta.r == 0: var d: float = K.call(Ta, a[1]) + (6.0 if g.verkeer.rijdt else 0.0); if d < D.get(Ta.a, 9e9): D[Ta.a] = d; van[Ta.a] = [-1, a[0], false]; push.call(d, Ta.a)
	var eind := -1; var best := 9e9; var om := false; var dicht := {}
	while open.size():
		var q: Array = open.pop_back(); var k: int = q[1]; if dicht.has(k): continue
		if q[0] >= best: break
		dicht[k] = 1
		if k == Tz.a: var d: float = q[0] + K.call(Tz, z[1]); if d < best: best = d; eind = k; om = true
		if k == Tz.b and Tz.r == 0: var d: float = q[0] + K.call(Tz, Lz - z[1]); if d < best: best = d; eind = k; om = false
		for x in B.arm_[k]:
			var E: Dictionary = B.tak[x[0]]; if x[1] == 1 and E.r != 0: continue
			var n: int = E.b if x[1] == 0 else E.a; if dicht.has(n): continue
			if not E.has("L"): E["L"] = _len(E.p)
			var d: float = q[0] + K.call(E, E.L) + 1.5; if d < D.get(n, 9e9): D[n] = d; van[n] = [k, x[0], x[1] == 0]; push.call(d, n)
	if eind < 0: return false
	var l: Array = []; var k := eind
	while k >= 0: l.push_front([van[k][1], van[k][2]]); k = van[k][0]
	weg = _stuk(Ta.p, a[1], La if l[0][1] else 0.0)
	for i in range(1, l.size()):
		var q: PackedVector2Array = B.tak[l[i][0]].p.duplicate(); if not l[i][1]: q.reverse()
		weg.append_array(q.slice(1))
	weg.append_array(_stuk(Tz.p, 0.0 if om else Lz, z[1]).slice(1)); l.append([z[0], om]); _acties(l); return true
func _acties(l: Array) -> void:
	## waar moet je iets doen: [plek langs de route, soort, straat]
	var B = Wereld.Kaartdata.laad(); acties = []; ai = 0; lengte = _len(weg); var s := 0.0; var gem := PackedFloat32Array([0.0])
	for i in weg.size() - 1: s += weg[i].distance_to(weg[i + 1]); gem.append(s)
	for i in l.size() - 1:
		var E: Dictionary = B.tak[l[i][0]]; var kn: int = E.b if l[i][1] else E.a; var U: Dictionary = B.tak[l[i + 1][0]]; var q: PackedVector2Array = E.p; var w: PackedVector2Array = U.p; var m: int = q.size(); var n: int = w.size()
		var ri: Vector2 = (q[m - 1] - q[maxi(0, m - 6)]) if l[i][1] else (q[0] - q[mini(m - 1, 5)]); var ru: Vector2 = (w[mini(n - 1, 5)] - w[0]) if l[i + 1][1] else (w[maxi(0, n - 6)] - w[n - 1]); var h := rad_to_deg(ri.angle_to(ru)); var na := 0
		for x in B.arm_[kn]:
			if x[1] == 0 or B.tak[x[0]].r == 0: na += 1
		var srt := "" if absf(h) < 28.0 or na < 2 and B.arm_[kn].size() < 3 else ("rechts" if h > 0 else "links"); if absf(h) > 158.0: srt = "keer"
		if srt == "" and E.n != U.n and U.n != "" and B.arm_[kn].size() > 2 and absf(h) > 14.0: srt = "aanhouden_r" if h > 0 else "aanhouden_l"
		if srt != "":
			var b := 0; var bd := 9e9; var c: Vector2 = B.plek_[kn]
			for j in weg.size(): var d := weg[j].distance_squared_to(c); if d < bd: bd = d; b = j
			if acties.is_empty() or gem[b] - float(acties[-1][0]) > 6.0: acties.append([gem[b], srt, U.n])
	acties.append([lengte, "er", naam])
func na(dt: float) -> void:
	position = Vector2.ZERO; size = get_viewport_rect().size
	invoer.visible = kaart.groot and klaar and spel.keuzes.is_empty(); if invoer.visible: invoer.position = Vector2(200, 30); invoer.size = Vector2(minf(560.0, size.x - 700.0), 42)
	elif lijst.size(): lijst = []
	if doel != Vector2.INF:
		t -= dt; herreken -= dt
		if t <= 0.0: t = .2; _volg()
	queue_redraw()
func _volg() -> void:
	var p := _ik(); var b := 0.0; var bd := 9e9; var s := 0.0
	for i in weg.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, weg[i], weg[i + 1]); var d := c.distance_to(p) + absf(s - (lengte - over)) * .002; if d < bd: bd = d; b = s + c.distance_to(weg[i])
		s += weg[i].distance_to(weg[i + 1])
	over = lengte - b
	if p.distance_to(doel) < 14.0 or over < 9.0 and bd < 14.0: _zeg("er"); g.rijder.zeg("Je bent er: %s." % naam, 4.0); stop(); return
	if bd > 38.0 and herreken <= 0.0: herreken = 4.0; gezegd = {}; _zeg("om" if randf() < .75 else "om2"); _bereken(); return
	ai = 0
	while ai < acties.size() - 1 and float(acties[ai][0]) < b - 2.0: ai += 1
	volgende = float(acties[ai][0]) - b; var v: float = g.verkeer.rijdt.vel.length() if g.verkeer.rijdt else 1.5; var k: String = acties[ai][1]; var id := "%d" % int(acties[ai][0])
	if g.verkeer.rijdt == null or k == "er": return
	if volgende < 9.0 + v * 2.2 and not gezegd.has(id + "n"): gezegd[id + "n"] = 1; gezegd[id + "v"] = 1; _zeg(k)
	elif volgende < 130.0 and volgende > 60.0 and v > 5.0 and not gezegd.has(id + "v"): gezegd[id + "v"] = 1; _zeg("straks_" + ("rechts" if k in ["rechts", "aanhouden_r"] else "links" if k != "keer" else "keer"))
func _zeg(k: String) -> void:
	if g.verkeer.rijdt == null and k != "start" and k != "er": return
	Stem.speel("fg_navi_" + k, g.cam, .0, -4.0)
# ------------------------------------------------------------------ tekenen
const PIJL := {"rechts": 90.0, "links": -90.0, "keer": 180.0, "aanhouden_r": 38.0, "aanhouden_l": -38.0}; const ZIN := {"rechts": "rechtsaf", "links": "linksaf", "keer": "omkeren", "aanhouden_r": "rechts aanhouden", "aanhouden_l": "links aanhouden", "er": "bestemming"}
static func af(m: float) -> String: return "%.1f km" % (m / 1000.0) if m > 950.0 else "%d m" % (roundi(m / 10.0) * 10)
func _draw() -> void:
	if spel == null or spel.film.bezig or g.menu.open_: return
	if kaart.groot: _lijst(); return
	if doel == Vector2.INF or acties.is_empty(): return
	var r := Rect2(size.x * .5 - 210, 18, 420, 74); draw_style_box(O_.vlak(Color(.02, .10, .08, .88), 12), r); var a: Array = acties[ai]; var c := r.position + Vector2(44, 37); draw_set_transform(c, 0.0)
	if a[1] == "er": draw_circle(Vector2.ZERO, 15, O_.ACC, true, -1, true); draw_circle(Vector2.ZERO, 6, Color.WHITE, true, -1, true)
	else:
		var h := deg_to_rad(PIJL[a[1]]); var u := Vector2(sin(h), -cos(h)); draw_polyline(PackedVector2Array([Vector2(0, 21), Vector2.ZERO, u * 13.0]), Color.WHITE, 7.0, true); draw_colored_polygon(PackedVector2Array([u * 25.0, u * 9.0 + u.orthogonal() * 12.0, u * 9.0 - u.orthogonal() * 12.0]), Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	draw_string(vet, r.position + Vector2(86, 33), "%s  %s" % [af(maxf(volgende, 0.0)), ZIN[a[1]]], HORIZONTAL_ALIGNMENT_LEFT, 320, 24, Color.WHITE); draw_string(ft, r.position + Vector2(86, 57), str(a[2]) if a[2] != "" else "een weg zonder naam", HORIZONTAL_ALIGNMENT_LEFT, 230, 17, O_.ZACHT); draw_string(ft, r.position + Vector2(300, 57), "nog " + af(over), HORIZONTAL_ALIGNMENT_RIGHT, 106, 17, O_.ACC)
func _lijst() -> void:
	if doel != Vector2.INF: draw_string(vet, Vector2(780, 58), "Naar %s, %s     rechtermuis: stoppen" % [naam, af(over if over > 0.0 else lengte)], HORIZONTAL_ALIGNMENT_LEFT, maxf(100.0, size.x - 1170.0), 17, O_.ACC)
	for i in lijst.size():
		var r := Rect2(200, 76 + i * 46, invoer.size.x, 44); draw_style_box(O_.vlak(Color(.10, .13, .15, .97) if i != keus else Color(.16, .26, .24, .98), 6), r); draw_string(vet, r.position + Vector2(14, 20), lijst[i][0], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, 17, O_.WIT); draw_string(ft, r.position + Vector2(14, 37), lijst[i][1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, 13, O_.ZACHT)
func klik(p: Vector2) -> bool:
	for i in lijst.size(): if Rect2(200, 76 + i * 46, invoer.size.x, 44).has_point(p): _kies(i); return true
	return false
