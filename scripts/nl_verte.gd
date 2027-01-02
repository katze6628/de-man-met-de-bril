extends Node3D
## Alles wat te ver weg is om echt te bouwen: de wijk op de horizon, elzenrijen, windmolens, hoogspanning, een kerktoren.
## Het klopt met de echte wereld: loop ernaartoe en het staat er. Een vak dat echt gebouwd is, verdwijnt hier.
const RX := 13; const RZ := 7
const DIJK := Vector2i(5, 0)
var w; var mm := {}; var kast := {}; var mid := Vector2i(9999, 9999); var vers := false; var t := 0.0; var stof: ShaderMaterial; static var vorm := {}
class B:
	var p := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array()
	func q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, s: int, u0 := Vector2.ZERO, u1 := Vector2.ONE, los := 0.0) -> void:
		var nn := (c - a).cross(b - a).normalized()
		for i in [0, 1, 2, 0, 2, 3]: p.append([a, b, c, d][i]); n.append(nn); u.append([u0, Vector2(u1.x, u0.y), u1, Vector2(u0.x, u1.y)][i]); u2.append(Vector2(s, los))
	func d3(a: Vector3, b: Vector3, c: Vector3, s: int, m := Vector3.INF) -> void:
		var nn := (c - a).cross(b - a).normalized()
		for x in [a, b, c]: p.append(x); n.append(nn if m == Vector3.INF else (x - m).normalized()); u.append(Vector2(x.x + x.z, x.y)); u2.append(Vector2(s, 0))
	func doos(a: Vector3, e: Vector3, s: int, los := 0.0) -> void:
		var x := [a, Vector3(e.x, a.y, a.z), Vector3(e.x, a.y, e.z), Vector3(a.x, a.y, e.z)]; var y := x.map(func(v): return Vector3(v.x, e.y, v.z))
		for i in 4: var j := (i + 1) % 4; q(x[j], x[i], y[i], y[j], s, Vector2.ZERO, Vector2(x[i].distance_to(x[j]), e.y - a.y), los)
		q(y[0], y[3], y[2], y[1], s, Vector2.ZERO, Vector2.ONE, los)
	func koker(a: Vector3, b: Vector3, r0: float, r1: float, k: int, s: int, los := 0.0) -> void:
		var d := (b - a).normalized(); var e := d.cross(Vector3(.31, .2, .93)).normalized(); var f := d.cross(e)
		for i in k: var h := TAU * i / k; var g := TAU * (i + 1) / k; var A := e * cos(h) + f * sin(h); var C := e * cos(g) + f * sin(g); q(a + A * r0, a + C * r0, b + C * r1, b + A * r1, s, Vector2.ZERO, Vector2.ONE, los)
	func klaar() -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[0] = p; a[1] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
# deel: 0 gevel met ramen, 1 dak, 2 beton of metaal, 3 blad, 4 stam, 5 wiek (draait), 6 lampje, 7 straat, 8 weiland, 9 draad, 10 damwand
static func vormen() -> Dictionary:
	if vorm.size(): return vorm
	var b := B.new(); var L := 43.2; var D := 9.0; var g := 5.35; var n := 8.75      # een rij huizen: lengte langs z, voorkant op x = 0, achter op +D
	b.q(Vector3(0, -1.5, L), Vector3(0, -1.5, 0), Vector3(0, g, 0), Vector3(0, g, L), 0, Vector2(0, -1.5), Vector2(L, g)); b.q(Vector3(D, -1.5, 0), Vector3(D, -1.5, L), Vector3(D, g, L), Vector3(D, g, 0), 0, Vector2(0, -1.5), Vector2(L, g))
	for z in [0.0, L]: var x0 := 0.0 if z > 0 else D; b.q(Vector3(D - x0, -1.5, z), Vector3(x0, -1.5, z), Vector3(x0, g, z), Vector3(D - x0, g, z), 2); b.d3(Vector3(D - x0, g, z), Vector3(x0, g, z), Vector3(D * .5, n, z), 2)
	b.q(Vector3(-.35, g - .22, L + .1), Vector3(-.35, g - .22, -.1), Vector3(D * .5, n, -.1), Vector3(D * .5, n, L + .1), 1, Vector2.ZERO, Vector2(L, 5.6)); b.q(Vector3(D + .35, g - .22, -.1), Vector3(D + .35, g - .22, L + .1), Vector3(D * .5, n, L + .1), Vector3(D * .5, n, -.1), 1, Vector2.ZERO, Vector2(L, 5.6))
	for i in 8: b.doos(Vector3(D * .5 - .3, n - .4, i * 5.4 + .1), Vector3(D * .5 + .3, n + .75, i * 5.4 + .75), 2)
	vorm["rij"] = b.klaar(); b = B.new()
	b.doos(Vector3(0, -1.5, 0), Vector3(14, 7.0, 24), 10); vorm["loods"] = b.klaar(); b = B.new()
	var r := RandomNumberGenerator.new(); r.seed = 5      # een boom: een paar bollen blad op een stam
	b.koker(Vector3(0, -1.4, 0), Vector3(0, 3.4, 0), .16, .10, 4, 4)
	for i in 6: var a := i * 2.4; _bol(b, Vector3(cos(a) * 1.15 * float(i > 0), 3.9 + i * .72, sin(a) * 1.15 * float(i > 0)), 1.75 - i * .13, r)
	vorm["boom"] = b.klaar(); b = B.new()
	b.koker(Vector3(0, -1, 0), Vector3(0, 1.9, 0), .24, .30, 5, 4)      # knotwilg: dikke stam, bos dunne takken
	for i in 26: var a := i * 2.39996; var st := r.randf_range(.35, 1.5); b.koker(Vector3(cos(a) * .15, 1.8, sin(a) * .15), Vector3(cos(a) * st, 1.9 + r.randf_range(1.5, 2.3), sin(a) * st), .035, .012, 3, 4)
	vorm["wilg"] = b.klaar(); b = B.new()
	b.q(Vector3(-30, 0, 60), Vector3(30, 0, 60), Vector3(30, 0, -60), Vector3(-30, 0, -60), 7, Vector2(-30, 60), Vector2(30, -60)); vorm["straat"] = b.klaar(); b = B.new()
	b.q(Vector3(-30, 0, 60), Vector3(30, 0, 60), Vector3(30, 0, -60), Vector3(-30, 0, -60), 8, Vector2(-30, 60), Vector2(30, -60)); vorm["wei"] = b.klaar(); b = B.new()
	# windmolen: mast 85 m, wieken 41 m
	b.koker(Vector3(0, -1.5, 0), Vector3(0, 85, 0), 2.1, 1.2, 16, 2); b.doos(Vector3(-1.6, 84.6, -3.2), Vector3(1.6, 88, 6.4), 2); b.koker(Vector3(0, 86.3, -3.0), Vector3(0, 86.3, -5.2), 1.5, .5, 10, 5, 1.0); b.doos(Vector3(-.35, 88, 3.4), Vector3(.35, 88.7, 4.1), 6)
	for i in 3:
		var a := TAU * i / 3.0; var o := Vector3(0, 86.3, -4.2); var e := Vector3(sin(a), cos(a), 0); var z := Vector3(cos(a), -sin(a), 0); var vorige: Array = []
		for j in 8:
			var f := j / 7.0; var c: float = [.9, 1.5, 1.95, 1.7, 1.35, 1.0, .7, .12][j]; var m := o + e * lerpf(1.2, 41.0, f) + Vector3(0, 0, -1.6 * f * f); var dr := lerpf(.42, .04, f); var zz := (z * cos(dr) + Vector3(0, 0, 1) * sin(dr)); var nu: Array = [m - zz * c * .32, m + zz * c * .68, Vector3(0, 0, -1).slerp(zz.cross(e), .5) * c * .10]      # elk blad als twee vlakken op elkaar
			if vorige.size(): b.q(vorige[0], vorige[1], nu[1], nu[0], 5, Vector2.ZERO, Vector2.ONE, 1.0); b.q(vorige[1], vorige[0], nu[0], nu[1], 5, Vector2.ZERO, Vector2.ONE, 1.0)
			vorige = nu
	vorm["molen"] = b.klaar(); b = B.new()
	# hoogspanningsmast, 42 m, met drie armen en de draden naar de volgende (360 m verder langs z)
	var hoek := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]; var br := func(y: float) -> float: return lerpf(3.1, .75, clampf(y / 24.0, 0, 1)) * lerpf(1.0, .42, clampf((y - 24.0) / 18.0, 0, 1))
	var ys := [0.0, 6.5, 12.0, 16.8, 20.8, 24.0, 27.0, 30.0, 33.0, 36.0, 39.0, 42.0]
	for i in ys.size() - 1:
		var y0: float = ys[i]; var y1: float = ys[i + 1]; var b0: float = br.call(y0); var b1: float = br.call(y1)
		for j in 4: var a: Vector2 = hoek[j]; var c: Vector2 = hoek[(j + 1) % 4]; var P0 := Vector3(a.x * b0, y0 - (1.5 if i == 0 else 0.0), a.y * b0); var P1 := Vector3(a.x * b1, y1, a.y * b1); b.koker(P0, P1, .13, .13, 3, 2); b.koker(P0, Vector3(c.x * b1, y1, c.y * b1), .06, .06, 3, 2); b.koker(Vector3(c.x * b0, y0, c.y * b0), P1, .06, .06, 3, 2)
	for q in [[25.5, 6.2], [31.5, 8.0], [37.5, 5.6]]:
		for s in [-1, 1]:
			var e := Vector3(s * q[1], q[0], 0)
			for a in hoek: if a.x == s: b.koker(Vector3(a.x * br.call(q[0]), q[0] - .2, a.y * br.call(q[0])), e, .08, .06, 3, 2); b.koker(Vector3(a.x * br.call(q[0] + 2.0), q[0] + 2.0, a.y * br.call(q[0] + 2.0)), e, .07, .05, 3, 2)
			b.koker(e, e - Vector3(0, 2.2, 0), .11, .11, 4, 2); _draad(b, e - Vector3(0, 2.2, 0))
	_draad(b, Vector3(0, 42, 0), .55); vorm["mast"] = b.klaar(); b = B.new()
	# dorpskerk: toren van 26 m, spits tot 44
	b.doos(Vector3(-3.2, -1.5, -3.2), Vector3(3.2, 26, 3.2), 2); for i in 8: var a := TAU * i / 8.0 + PI / 8; var c := a + TAU / 8; b.d3(Vector3(cos(c) * 3.5, 26, sin(c) * 3.5), Vector3(cos(a) * 3.5, 26, sin(a) * 3.5), Vector3(0, 44, 0), 1)
	b.doos(Vector3(-4.6, -1.5, 3.2), Vector3(4.6, 7.5, 26), 2)
	for s in [-1, 1]: b.q(Vector3(s * 5.0, 7.2, 26.3 if s < 0 else 3.2), Vector3(s * 5.0, 7.2, 3.2 if s < 0 else 26.3), Vector3(0, 13.5, 3.2 if s < 0 else 26.3), Vector3(0, 13.5, 26.3 if s < 0 else 3.2), 1, Vector2.ZERO, Vector2(23, 8))
	b.d3(Vector3(-4.6, 7.5, 26), Vector3(4.6, 7.5, 26), Vector3(0, 13.2, 26), 2); b.koker(Vector3(0, 44, 0), Vector3(0, 46.4, 0), .10, .06, 4, 2); vorm["kerk"] = b.klaar(); b = B.new()
	# stolpboerderij: vierkant, met een dak als een piramide
	b.doos(Vector3(-8.5, -1.5, -8.5), Vector3(8.5, 2.7, 8.5), 0); var k := [Vector3(-9.1, 2.5, -9.1), Vector3(9.1, 2.5, -9.1), Vector3(9.1, 2.5, 9.1), Vector3(-9.1, 2.5, 9.1)]
	for i in 4: var o_: Vector3 = k[(i + 1) % 4]; var p_: Vector3 = k[i]; b.q(o_, p_, Vector3(p_.x * .07, 12.4, p_.z * .07), Vector3(o_.x * .07, 12.4, o_.z * .07), 1, Vector2.ZERO, Vector2(18, 13))
	b.doos(Vector3(-.6, 12, -.6), Vector3(.6, 13.6, .6), 2); vorm["stolp"] = b.klaar()
	return vorm
static func _draad(b, a: Vector3, zak := 1.0) -> void:
	## doorhangende draad naar de volgende mast; de breedte maakt de shader, minstens een beeldpunt
	for i in 18:
		var f := i / 18.0; var g := (i + 1) / 18.0; var A := a + Vector3(0, -34.0 * zak * f * (1 - f), 360.0 * f); var C := a + Vector3(0, -34.0 * zak * g * (1 - g), 360.0 * g)
		for x in [[A, -1], [C, -1], [C, 1], [A, -1], [C, 1], [A, 1]]: b.p.append(x[0]); b.n.append(Vector3.UP); b.u.append(Vector2(x[1], 0)); b.u2.append(Vector2(9, 0))
static func _bol(b, m: Vector3, s: float, r: RandomNumberGenerator) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0; var v: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	v = v.map(func(q): return m + q.normalized() * s * r.randf_range(.72, 1.18))
	for f in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]: b.d3(v[f[0]], v[f[2]], v[f[1]], 3, m - Vector3(0, .6, 0))
# ------------------------------------------------------------------ wat staat waar
static func baken(k: Vector2i) -> String:
	if k.x >= 75: return ""
	## grote dingen in de polder. Ook de echte wereld vraagt dit op, voor de botsing
	var a := posmod(k.x + 4, 13); var b := posmod(k.y + 2, 7)
	if k == DIJK or a <= 8 and b <= 4 or a == 5: return ""
	if a == 12 and posmod(k.y, 3) == 0: return "mast"
	if a == 10 and b in [1, 4, 6]: return "molen"
	if a == 2 and b == 6: return "kerk"
	if a == 9 and b == 3 or a == 7 and b == 5: return "stolp"
	return ""
static func plek(s: String) -> Vector3: return {"mast": Vector3(15, -.45, 0), "molen": Vector3(14, -.45, 0), "kerk": Vector3(15, -.45, -12), "stolp": Vector3(15, -.45, 10)}[s]
func start(wereld) -> void:
	w = wereld; stof = ShaderMaterial.new(); stof.shader = load("res://shaders/nl_verte.gdshader")
	for s in vormen():
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = vorm[s]; var x := MultiMeshInstance3D.new(); x.multimesh = m; x.material_override = stof; x.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if s in ["molen", "mast", "kerk", "stolp"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 140, 10000)); add_child(x); mm[s] = x
static func _in(d: Dictionary, s: String, p: Vector3, yaw: float, sc: Vector3, k: Color, c: Color) -> void:
	if not d.has(s): d[s] = PackedFloat32Array()
	var co := cos(yaw); var si := sin(yaw); d[s].append_array([co * sc.x, 0, si * sc.z, p.x, 0, sc.y, 0, p.y, -si * sc.x, 0, co * sc.z, p.z, k.r, k.g, k.b, k.a, c.r, c.g, c.b, c.a])
func _vak(k: Vector2i) -> Dictionary:
	var W = w.get_script(); var s: String = W.soort(k.x, k.y); var d := {}; var o := Vector3(k.x * W.CX, 0, k.y * W.CZ); var q: RandomNumberGenerator = w._rng(k, 77); var zd := q.randf()
	match s:
		"polder":
			_in(d, "wei", o + Vector3(0, -.46, 0), 0, Vector3.ONE, Color(zd, 0, 0), Color(0, 0, 0, zd))
			if posmod(k.x, 2) == 0: for i in 9: _in(d, "wilg", o + Vector3(-3.4, -.45, -38 + i * 9.4), q.randf() * TAU, Vector3.ONE * q.randf_range(.9, 1.2), Color.WHITE, Color(0, 0, 0, 0))
		"laan", "hoofd":
			_in(d, "straat", o, 0, Vector3.ONE, Color(.07, .07, .072), Color(1, 0, 0, zd))
			for i in 6: for e in [-1, 1]: _in(d, "boom", o + Vector3(e * 9.2, 0, -36.0 + i * 13.0 + (5.0 if e < 0 else 0.0)), q.randf() * TAU, Vector3.ONE * q.randf_range(1.2, 1.5), Color.WHITE, Color(0, 0, 0, 0))
			if s == "hoofd": for e in [-1, 1]: for i in 2: _in(d, "rij", o + Vector3(e * 15.5, 0, -36.5 + i * 40.0 + (31.2 if e < 0 else 0.0)), 0.0 if e > 0 else PI, Vector3(1.22, 1.45, .722), Color(.40, .33, .22, 1.0), Color(.12, .12, .12, q.randf()))
		"bedrijf":
			_in(d, "straat", o, 0, Vector3.ONE, Color(.16, .16, .16), Color(0, 0, 0, zd)); var r: RandomNumberGenerator = w._rng(k, 1)
			for e in [-1, 1]:
				for i in 3: var c: Color = [Color(.42, .44, .45), Color(.16, .24, .33), Color(.55, .54, .50), Color(.25, .30, .27)][r.randi() % 4]; var z := -44.0 + i * 30.0; _in(d, "loods", o + Vector3(e * 16.0, 0, z + (24.0 if e < 0 else 0.0)), 0.0 if e > 0 else PI, Vector3.ONE, c, Color(.2, .2, .2, r.randf())); if r.randf() < .3: pass
		_:
			_in(d, "straat", o, 0, Vector3.ONE, Color(.155, .062, .046) if s != "nieuw" else Color(.13, .125, .12), Color(0, 0, 0, zd))
			for kant in [-1, 1]:
				var qs: RandomNumberGenerator = w._rng(k, kant); var Bh: float = {"70": 5.4, "30": 5.9, "nieuw": 5.7}[s]; var Dh: float = {"70": 8.8, "30": 8.6, "nieuw": 10.0}[s]; var n := int(43.6 / Bh); var st: Color = {"70": W.STEEN, "30": W.STEEN30, "nieuw": W.STEENN}[s][qs.randi() % (6 if s == "70" else 3)]; var pn: Color = {"70": W.PAN[qs.randi() % 3], "30": W.PAN[3 if qs.randf() < .7 else 1], "nieuw": W.PAN[2]}[s]
				for h in 2: var z0: float = -46.0 if h == 0 else 46.0 - n * Bh; var fx: float = kant * ((4.5 if kant < 0 else 6.5) + 4.0); _in(d, "rij", o + Vector3(fx, 0, z0 + (n * Bh if kant < 0 else 0.0)), 0.0 if kant > 0 else PI, Vector3(Dh / 9.0, {"70": 1.0, "30": .96, "nieuw": 1.04}[s], n * Bh / 43.2), Color(st.r, st.g, st.b, 8.0 / n), Color(pn.r, pn.g, pn.b, q.randf()))
			for i in 3: _in(d, "boom", o + Vector3(4.3 if i % 2 else -4.3, 0, -30.0 + i * 30.0), q.randf() * TAU, Vector3.ONE * q.randf_range(1.0, 1.3), Color.WHITE, Color(0, 0, 0, 0))
	return d
func vastes(k: Vector2i) -> Dictionary:
	## dingen die altijd hier vandaan komen, ook van dichtbij
	var d := {}; var s := baken(k); if s == "": return d
	var W = w.get_script(); var o := Vector3(k.x * W.CX, 0, k.y * W.CZ); var q: RandomNumberGenerator = w._rng(k, 78); _in(d, s, o + plek(s), {"molen": .9, "kerk": .3, "mast": 0.0, "stolp": .12}[s], Vector3.ONE, {"molen": Color(.70, .71, .72), "mast": Color(.34, .35, .35), "kerk": Color(.27, .14, .10), "stolp": Color(.25, .13, .09)}[s], {"kerk": Color(.055, .06, .068, 1), "stolp": Color(.23, .19, .13, .4)}.get(s, Color(.3, .3, .3, q.randf()))); return d
func tik(p: Vector3, alles := false) -> void:
	var W = w.get_script(); var c := Vector2i(roundi(p.x / W.CX), roundi(p.z / W.CZ)); t -= 1.0
	if c != mid: mid = c; vers = false
	if p.x > 3870.0:
		if ondergrond_g == null: ondergrond_g = w.Kaartdata.ondergrond(); add_child(ondergrond_g); stad = load("res://scripts/nl_verstad.gd").new(); add_child(stad)
		stad.tik(w, p, alles)
	var t0 := Time.get_ticks_usec(); var klaar := true
	if not vers:
		for dx in range(-RX, RX + 1):
			for dz in range(-RZ, RZ + 1):
				var k := c + Vector2i(dx, dz)
				if kast.has(k): continue
				if not alles and Time.get_ticks_usec() - t0 > 600: klaar = false; break
				kast[k] = [{}, {}]      # de oude wijk in de verte is weg: er wordt niets meer gebouwd
			if not klaar: break
		if klaar: vers = true; t = 0.0; if kast.size() > 900: for k in kast.keys(): if absi(k.x - c.x) > RX + 3 or absi(k.y - c.y) > RZ + 2: kast.erase(k)
	if _bezig.size() and not alles: _zet_een(); return
	if vers and t <= 0.0:
		var st := _staan(); if st == gezien: t = 12.0; return
		gezien = st; t = 12.0; _bezig = mm.keys(); _bc = c
		if alles: while _bezig.size(): _zet_een()
var ondergrond_g = null; var stad = null; var gezien := {}
func _staan() -> Dictionary:
	var bezig := {}; for q in w.rij: bezig[q[0]] = true
	var u := {"mid": mid}; for k in w.vakken: if not bezig.has(k): u[k] = true
	return u
var _bezig: Array = []; var _bc := Vector2i.ZERO
func _zet_een() -> void:
	## een soort per beeld opnieuw vullen
	var s: String = _bezig.pop_back(); var b := PackedFloat32Array(); var vast: bool = s in ["molen", "mast", "kerk", "stolp"]
	for dx in range(-RX, RX + 1):
		for dz in range(-RZ, RZ + 1):
			var k := _bc + Vector2i(dx, dz); var q = kast.get(k); if q == null: continue
			if vast:
				if q[1].has(s): b.append_array(q[1][s])
			elif q[0].has(s) and not gezien.has(k): b.append_array(q[0][s])
	var m: MultiMesh = mm[s].multimesh; var n: int = b.size() / 20
	if m.instance_count != n: m.instance_count = n
	if n: m.buffer = b
