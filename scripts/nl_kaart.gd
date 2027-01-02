extends Control
## Kaart. Klein in de hoek, groot met M. Tekent uit dezelfde regels als de wereld zelf, dus hij klopt altijd. Ook de pijl naar je doel zit hier.
const Wereld := preload("res://scripts/nl_wereld.gd"); const Pl := preload("res://scripts/nl_plekken.gd"); const Sl := preload("res://scripts/nl_slagerij.gd"); const O_ := preload("res://scripts/nl_menudelen.gd")
const KL := {"70": Color(.23, .25, .24), "30": Color(.25, .24, .23), "nieuw": Color(.22, .25, .27), "hoofd": Color(.24, .26, .22), "laan": Color(.17, .24, .15), "polder": Color(.13, .21, .11), "bedrijf": Color(.25, .25, .29)}
const PLEK := [["De Uitbuiter van Kampfen", "proberen en eten, aan de kade", Pl.DEUR, "U", Color(.80, .16, .12)], ["Het Lieve Mensje", "slagerij, Oudestraat 212", Sl.SDEUR, "S", Color(.55, .05, .20)], ["De Laatste Rit", "autosloperij, Dieselstraat 22", Vector3(4525.8, 0, -309.0), "L", Color(.62, .46, .05)], ["Iesselmuden", "het dorp", Vector3(7560.3, 0, -961.4), "I", Color(.38, .30, .52)], ["Kampfen", "de oude stad aan de Iessel", Vector3(7109.5, 0, 461.1), "K", Color(.60, .30, .12)], ["Station Kampfen", "aan de Iesselmudense kant", Vector3(7331.1, 0, -97.4), "V", Color(.10, .22, .50)]]
const TOETS := [KEY_1, KEY_6, KEY_9, KEY_I, KEY_K, KEY_V]; const TNAAM := ["1", "6", "9", "I", "K", "V"]
var g; var groot := false; var zoom := 2.6; var mid := Vector2.ZERO; var ft: Font; var vet: Font; var sleep := false
func start(m) -> void: g = m; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; ft = O_.letter(); vet = O_.letter(true)
func ik() -> Vector2:
	## waar je bent op de kaart. Binnen is een losse kamer, dan telt de voordeur
	if g.spel and g.spel.uitb and g.spel.uitb.binnen(): return Vector2(Pl.DEUR.x, Pl.DEUR.z)
	if g.spel and Sl.binnen(g.jebbe.position): return Vector2(Sl.SDEUR.x, Sl.SDEUR.z)
	if g.spel and g.spel.binnen and g.spel.binnen.st == "in": return Vector2(g.spel.binnen.buiten.x, g.spel.binnen.buiten.z)
	return Vector2(g.jebbe.position.x, g.jebbe.position.z)
func open(ja: bool) -> void:
	groot = ja; mid = ik(); mid = mid.lerp(Vector2(Pl.O.x, 0), .5) if mid.distance_to(Vector2(Pl.O.x, 0)) < 420 else mid; mouse_filter = Control.MOUSE_FILTER_STOP if ja else Control.MOUSE_FILTER_IGNORE; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ja else Input.MOUSE_MODE_CAPTURED
var gesleept := 0.0
func _wijs(p: Vector2) -> void:
	## klik op de kaart: daar gaat de navigatie heen
	var r := Rect2(70, 90, size.x - 470, size.y - 160); if not r.has_point(p): return
	var q := mid + (p - r.position - r.size * .5) / zoom; if not g.spel.navi.binnen(q): g.rijder.zeg("De navigatie werkt alleen in Kampfen en Iesselmuden.", 3.0); return
	g.spel.navi.naar(q)
var rol := 0.0; const RH := 47.0
func _lijst() -> Rect2: return Rect2(size.x - 370, 104, 330, size.y - 104 - 50)      # hier staat de taxilijst
func _regel(p: Vector2) -> int: return int((p.y - _lijst().position.y + rol) / RH)
func _taxi(n: int) -> void:
	if n < 0 or n >= PLEK.size() or g.spel.keuzes.size(): return
	if g.spel.reis(PLEK[n][2]): open(false); g.rijder.zeg("De taxi zet je af bij: %s." % PLEK[n][0], 3.0)
func _gui_input(e: InputEvent) -> void:
	if groot and e is InputEventMouse and _lijst().grow_side(SIDE_RIGHT, 40).has_point(e.position):
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: rol += RH
			elif e.button_index == MOUSE_BUTTON_WHEEL_UP: rol -= RH
			elif e.button_index == MOUSE_BUTTON_LEFT: accept_event(); _taxi(_regel(e.position))
		queue_redraw(); return
	if not groot: return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: zoom = minf(zoom * 1.15, 14.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: zoom = maxf(zoom / 1.15, .07)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: sleep = true; gesleept = 0.0; g.spel.navi.invoer.release_focus()
			else:
				if sleep and gesleept < 6.0 and not g.spel.navi.klik(e.position): _wijs(e.position)
				sleep = false
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed: g.spel.navi.stop()
	elif e is InputEventMouseMotion and sleep: mid -= e.relative / zoom; gesleept += e.relative.length()
	accept_event()
func _process(_d: float) -> void:
	position = Vector2.ZERO; size = get_viewport_rect().size; var kan: bool = not groot and not g.spel.film.bezig; g.tekst.visible = kan; g.spel.hud.visible = kan; queue_redraw()
func _draw() -> void:
	if g == null or g.spel == null or g.tour != "" or g.spel.film.bezig or g.menu.open_: return
	_pijl()
	if groot: _groot()
	else: _klein()
func _tegels(r: Rect2, c: Vector2, z: float) -> void:
	## alleen de echte plaatsen (Kampfen, Iesselmuden); de rest van de kaart is leeg land
	var h := r.size * .5 / z
	if c.x + h.x > 3870.0: _bolle(r, c, z); return
	draw_rect(r, KL.polder)
var stad: Texture2D = null; const SM := 2.0      # de echte plaatsen als een plaatje, twee meter per beeldpunt
func _bolle(r: Rect2, c: Vector2, z: float) -> void:
	var S = Wereld.Kaartdata.laad(); var gr: Array = S.gr
	if stad == null: stad = load("res://assets/kaart/kaart.png")
	draw_rect(r, KL.polder); var h := r.size * .5 / z; var v := Rect2(c - h, h * 2.0); var a := Rect2(gr[0] + 6000.0, gr[1], stad.get_width() * SM, minf(stad.get_height() * SM, Wereld.Kaartdata.SNIJ - gr[1])); var u := v.intersection(a)
	if u.has_area(): draw_texture_rect_region(stad, Rect2(r.position + (u.position - v.position) * z, u.size * z), Rect2((u.position - a.position) / SM, u.size / SM))
	if z > 2.4: _scherp(r, c, z)
	if z > 1.7: _gebouwen(r, c, z)
	if z < 1.3: return
	var P := func(p: Vector2) -> Vector2: return r.position + r.size * .5 + (p - c) * z
	var gehad := {}
	for i_ in S.dichtbij(c):      # straatnamen, elke straat een keer in beeld
		var T: Dictionary = S.tak[i_]; if T.n == "" or gehad.has(T.n): continue
		if T.k == "hof" and z < 3.0: continue
		var p: Vector2 = P.call(T.m); var b: float = ft.get_string_size(T.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; if not r.grow(-b * .6).has_point(p) or T.p.size() * 3.0 * z < b * .8: continue
		gehad[T.n] = 1
		var i: int = T.p.size() / 2; var w: float = (T.p[mini(i + 3, T.p.size() - 1)] - T.p[maxi(i - 3, 0)]).angle(); if absf(w) > PI * .5: w -= signf(w) * PI
		draw_set_transform(p, w); draw_string_outline(ft, Vector2(-b * .5, 4), T.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, .8)); draw_string(ft, Vector2(-b * .5, 4), T.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(.92, .92, .88)); draw_set_transform(Vector2.ZERO)
const GKL := [Color(.44, .27, .20), Color(.33, .27, .23), Color(.30, .33, .38), Color(.37, .33, .34), Color(.55, .38, .20)]
func _gebouwen(r: Rect2, c: Vector2, z: float) -> void:
	## elk huis met zijn echte omtrek, en van dichtbij het huisnummer en de postcode
	var N_ = g.spel.navi; if not N_.klaar: return
	var h := r.size * .5 / z; var o := r.position + r.size * .5; var lo := c - h - Vector2(6000.0, 0); var hi := c + h - Vector2(6000.0, 0); var B: PackedByteArray = N_.GB
	var vk_: Array = []
	for kx in range(floori(lo.x / 240.0), floori(hi.x / 240.0) + 1): for kz in range(floori(lo.y / 240.0), floori(hi.y / 240.0) + 1): vk_.append(Vector2i(kx, kz))
	for v_ in vk_:
		var kx: int = v_.x; var kz: int = v_.y; var q = N_.vak.get("%d,%d" % [kx, kz]); if q == null: continue
		var i := int(q[0]); var b := Vector2(kx * 240.0 + 6000.0, kz * 240.0)
		for _n in int(q[1]):
			var m := B[i]; var k := B[i + 1]; i += 2; var p := PackedVector2Array(); p.resize(m); var in_ := false
			for j in m: var w := Vector2(b.x + B.decode_s16(i) / 20.0, b.y + B.decode_s16(i + 2) / 20.0); i += 4; p[j] = o + (w - c) * z; in_ = in_ or r.has_point(p[j])
			if not in_: continue
			var t := Geometry2D.triangulate_polygon(p); if t.is_empty(): continue
			for j in m: p[j] = p[j].clamp(r.position, r.end)
			if Geometry2D.triangulate_polygon(p).size() < 3: continue
			draw_colored_polygon(p, GKL[k])
			if z > 2.6: p.append(p[0]); draw_polyline(p, Color(.10, .08, .07, .9), 1.0, true)
	if z < 3.4: return
	var gezien := {}
	for i in N_.rond(c, maxf(h.x, h.y)):
		var p: Vector2 = o + (N_.plek(i) - c) * z; if not r.grow(-14).has_point(p): continue
		var vk := Vector2i(p / Vector2(24, 13)); if gezien.has(vk): continue
		gezien[vk] = 1; var tk: String = N_.nummer(i); var g_ := 11 if z < 6.0 else 14; draw_string_outline(ft, p + Vector2(-20, 4), tk, HORIZONTAL_ALIGNMENT_CENTER, 40, g_, 4, Color(0, 0, 0, .8)); draw_string(ft, p + Vector2(-20, 4), tk, HORIZONTAL_ALIGNMENT_CENTER, 40, g_, Color(1, .95, .78))
		if z > 7.0: draw_string(ft, p + Vector2(-34, 17), N_.postcode(i), HORIZONTAL_ALIGNMENT_CENTER, 68, 10, Color(.80, .86, .90, .85))
func _route(r: Rect2, c: Vector2, z: float) -> void:
	var w: PackedVector2Array = g.spel.navi.weg; if w.size() < 2: return
	var o := r.position + r.size * .5; var l := PackedVector2Array(); var rr := r.grow(-2)
	for i in w.size():
		var p := o + (w[i] - c) * z
		if rr.has_point(p):
			if l.is_empty() or l[-1].distance_to(p) > 2.0 or i == w.size() - 1: l.append(p)
		else:
			if l.size() > 1: _lijn(l)
			l = PackedVector2Array()
	if l.size() > 1: _lijn(l)
	var e: Vector2 = (o + (g.spel.navi.doel - c) * z).clamp(rr.position, rr.end); draw_circle(e, 8, Color(0, 0, 0, .7), true, -1, true); draw_circle(e, 6, Color(.20, .62, 1.0), true, -1, true); draw_circle(e, 2.5, Color.WHITE, true, -1, true)
func _lijn(l: PackedVector2Array) -> void: draw_polyline(l, Color(.02, .10, .22, .85), 8.0, true); draw_polyline(l, Color(.22, .64, 1.0), 4.5, true)
const GROND := [Color(.40, .38, .34), Color(.56, .56, .55), Color(.16, .33, .46), Color(.50, .22, .18), Color(.44, .43, .40), Color(.20, .30, .14), Color(.29, .25, .22), Color(.15, .25, .11), Color(.28, .32, .16)]
var scherp := {}; var sch_n := 0
func _scherp(r: Rect2, c: Vector2, z: float) -> void:
	## van dichtbij: de ondergrond op een halve meter nauwkeurig, per vak van 60 bij 120 m
	var B = Wereld.Kaartdata.laad(); var h := r.size * .5 / z; var o := r.position + r.size * .5; sch_n = 3
	if scherp.size() > 160: scherp.clear()
	for kx in range(roundi((c.x - h.x) / 60.0), roundi((c.x + h.x) / 60.0) + 1):
		for kz in range(roundi((c.y - h.y) / 120.0), roundi((c.y + h.y) / 120.0) + 1):
			var k := Vector2i(kx, kz)
			if not scherp.has(k):
				if sch_n <= 0: continue
				sch_n -= 1; var v = B._va(kx * 60.0 - B.OX, kz * 120.0); var im := Image.create_empty(120, 240, false, Image.FORMAT_RGB8)
				if v.r.is_empty(): im.fill(GROND[clampi(v.een, 0, 8)])
				else:
					var d := PackedByteArray(); d.resize(86400); var kl := PackedByteArray(); for q in GROND: kl.append_array([q.r8, q.g8, q.b8])
					for i in 28800: var j: int = mini(v.r[i] & 15, 8) * 3; var m := i * 3; d[m] = kl[j]; d[m + 1] = kl[j + 1]; d[m + 2] = kl[j + 2]
					im = Image.create_from_data(120, 240, false, Image.FORMAT_RGB8, d)
				scherp[k] = ImageTexture.create_from_image(im)
			var a := Rect2(o + (Vector2(kx * 60.0 - 30.0, kz * 120.0 - 60.0) - c) * z, Vector2(60, 120) * z); var u := a.intersection(r); if u.has_area(): draw_texture_rect_region(scherp[k], u, Rect2((u.position - a.position) / z * 2.0, u.size / z * 2.0))
func _speler(p: Vector2, yaw: float, k: Color, s := 1.0) -> void: var f := Vector2(-sin(yaw), -cos(yaw)); var z := f.orthogonal(); draw_colored_polygon(PackedVector2Array([p + f * 12 * s, p - f * 8 * s + z * 8 * s, p - f * 3 * s, p - f * 8 * s - z * 8 * s]), k); draw_polyline(PackedVector2Array([p + f * 12 * s, p - f * 8 * s + z * 8 * s, p - f * 3 * s, p - f * 8 * s - z * 8 * s, p + f * 12 * s]), Color(0, 0, 0, .8), 1.5, true)
func _punten(r: Rect2, c: Vector2, z: float, namen: bool) -> void:
	var P := func(p: Vector2) -> Vector2: return r.position + r.size * .5 + (p - c) * z
	var rand := r.grow(-12)
	for q in PLEK:
		var p: Vector2 = P.call(Vector2(q[2].x, q[2].z)); var in_ := rand.has_point(p)
		if not in_ and (namen or q[3] != "U"): continue
		p = p.clamp(rand.position, rand.end); var R := 12.0 if namen else 7.5; draw_circle(p, R + 2, Color(0, 0, 0, .7), true, -1, true); draw_circle(p, R, q[4], true, -1, true); draw_string(vet, p + Vector2(-R, R * .45), q[3], HORIZONTAL_ALIGNMENT_CENTER, R * 2, int(R * 1.3), Color.WHITE)
		if namen: draw_string_outline(vet, p + Vector2(18, 5), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0, 0, 0, .85)); draw_string(vet, p + Vector2(18, 5), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	var d = g.spel.doel()
	if d != null:
		var p: Vector2 = P.call(Vector2(d.x, d.z)).clamp(rand.position, rand.end); var a := 14.0 + 3.0 * sin(g.klok * 4.0); draw_arc(p, a if namen else a * .7, 0, TAU, 26, O_.ACC, 3, true)
	for i in g.net.spelers:
		var s = g.net.spelers[i]
		if not s.klaar: continue
		var p: Vector2 = P.call(s.p).clamp(rand.position, rand.end); draw_circle(p, 6.5, Color(0, 0, 0, .7), true, -1, true); draw_circle(p, 5, Color(.35, .75, 1), true, -1, true)
		if namen: draw_string_outline(ft, p + Vector2(10, 5), s.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, .85)); draw_string(ft, p + Vector2(10, 5), s.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(.7, .9, 1))
	_speler(P.call(ik()), g.jebbe.yaw, O_.ACC, 1.0 if namen else .75)
func _klein() -> void:
	var r := Rect2(24, size.y - 24 - 170, 230, 170); draw_rect(r.grow(3), Color(0, 0, 0, .55)); _tegels(r, ik(), 1.25); _route(r, ik(), 1.25); _punten(r, ik(), 1.25, false); draw_rect(r, Color(1, 1, 1, .25), false, 1.5); draw_string_outline(ft, r.position + Vector2(8, 20), "M  kaart", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, .8)); draw_string(ft, r.position + Vector2(8, 20), "M  kaart", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, .75))
func _groot() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .72)); var r := Rect2(70, 90, size.x - 470, size.y - 160); _tegels(r, mid, zoom); _route(r, mid, zoom); _punten(r, mid, zoom, true); draw_rect(r, Color(1, 1, 1, .25), false, 2); draw_string(vet, Vector2(70, 66), "Kaart", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, O_.WIT); var x := size.x - 370; var y := 56.0
	draw_string(vet, Vector2(x, y), "Taxi", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, O_.ACC); y += 28; draw_string(ft, Vector2(x, y), "Klik of druk op de toets. Wiel: scrollen", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, O_.ZACHT); y += 42
	var vak := _lijst(); rol = clampf(rol, 0.0, maxf(0.0, PLEK.size() * RH - vak.size.y)); var muis := get_local_mouse_position()
	for i in PLEK.size():
		var q: Array = PLEK[i]; y = roundi(vak.position.y + 24 + i * RH - rol)
		if y - 24 < vak.position.y - 1 or y + RH - 26 > vak.end.y + 1: continue      # past niet helemaal: dan maar even scrollen
		if vak.has_point(muis) and _regel(muis) == i: draw_style_box(O_.vlak(Color(1, 1, 1, .10), 6), Rect2(x - 8, y - 25, 340, RH - 2))
		draw_style_box(O_.vlak(Color(1, 1, 1, .10), 6), Rect2(x, y - 22, 32, 32)); draw_string(vet, Vector2(x, y), TNAAM[i], HORIZONTAL_ALIGNMENT_CENTER, 32, 18, O_.WIT)
		draw_string(vet, Vector2(x + 46, y - 5), q[0], HORIZONTAL_ALIGNMENT_LEFT, 280, 18, O_.WIT); draw_string(ft, Vector2(x + 46, y + 12), "%s, %d m" % [q[1], roundi(Vector2(q[2].x, q[2].z).distance_to(ik()))], HORIZONTAL_ALIGNMENT_LEFT, 280, 13, O_.ZACHT)
	if PLEK.size() * RH > vak.size.y:      # schuifbalkje: er staat meer
		var deel := vak.size.y / (PLEK.size() * RH); var bx := vak.end.x + 6; draw_rect(Rect2(bx, vak.position.y, 5, vak.size.y), Color(1, 1, 1, .10)); draw_rect(Rect2(bx, vak.position.y + rol * deel, 5, vak.size.y * deel), O_.ACC)
	draw_string(ft, Vector2(70, size.y - 36), "Klik: route erheen      Rechtermuis: route weg      Slepen: verschuiven      Wiel: zoomen tot op het huisnummer      M of Esc: sluiten", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, O_.ZACHT)
func toets(k: int) -> bool:
	if g.spel.navi and g.spel.navi.toets(k): return true
	if k == KEY_M and not g.menu.open_:
		if not groot and g.spel.keuzes.size(): g.rijder.zeg("Eerst even antwoord geven.", 2.0); return true      # anders kies je met een cijfer ineens een taxi
		open(not groot); return true
	if not groot: return false
	if k == KEY_ESCAPE: open(false)
	elif k in TOETS and g.spel.keuzes.size(): return false      # het cijfer is voor het gesprek
	elif k in TOETS:
		var n := TOETS.find(k)
		_taxi(n)
	return true
func _pijl() -> void:
	## naar het doel van de missie: in beeld een stip met afstand, uit beeld een pijl aan de rand
	var d = g.spel.doel()
	if d == null or groot: return
	var af := Vector2(d.x, d.z).distance_to(ik())
	if af < 4.0: return
	var c: Camera3D = g.cam; var p: Vector3 = d + Vector3(0, 2.0, 0); var l: Vector3 = c.global_transform.affine_inverse() * p; var achter := l.z > -.1; var q := Vector2.ZERO if achter else c.unproject_position(p); var t := "%d m" % roundi(af); var k: Color = O_.ACC
	if not achter and Rect2(Vector2(50, 50), size - Vector2(100, 100)).has_point(q): draw_circle(q, 7, Color(0, 0, 0, .6), true, -1, true); draw_circle(q, 5, k, true, -1, true); draw_string_outline(vet, q + Vector2(-40, -14), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, 6, Color(0, 0, 0, .8)); draw_string(vet, q + Vector2(-40, -14), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, k); return
	var ri := Vector2(l.x, absf(l.z) if achter else -l.y).normalized(); var h := size * .5 - Vector2(60, 60); var s := minf(h.x / maxf(absf(ri.x), .001), h.y / maxf(absf(ri.y), .001)); q = size * .5 + ri * s; var z := ri.orthogonal(); draw_colored_polygon(PackedVector2Array([q + ri * 18, q + z * 10, q - z * 10]), k); draw_string_outline(vet, q - ri * 24 + Vector2(-40, 5), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, 6, Color(0, 0, 0, .8)); draw_string(vet, q - ri * 24 + Vector2(-40, 5), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, k)
