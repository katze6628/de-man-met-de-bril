extends RefCounted
## Bouwstenen voor de Nederlandse wijk. Alles in echte maten (meters), voorkant naar +Z.
const X := Vector3.RIGHT; const Y := Vector3.UP; const Z := Vector3.BACK
static var _tx = {}; static var _m = {}; static var cache = {}
static func tex(n: String) -> Texture2D:
	if not _tx.has(n): _tx[n] = load("res://assets/tx/o_%s.res" % n)
	return _tx[n]
static func _sh(n: String, p := {}) -> ShaderMaterial:
	var m = ShaderMaterial.new(); m.shader = load("res://shaders/nl_%s.gdshader" % n)
	for k in p: m.set_shader_parameter(k, p[k])
	return m
static func _vf(k: Color, ruw := .4, p := {}) -> ShaderMaterial:
	var q = {"kleur": k, "ruw": ruw, "bk": tex("beton_k"), "bn": tex("beton_n")}; q.merge(p, true); return _sh("verf", q)
static func mat(n: String) -> Material:
	if _m.has(n): return _m[n]
	var m: Material
	match n:
		"steen": m = _sh("gevel", {"tk": tex("gevel_k"), "tn": tex("gevel_n"), "to_": tex("gevel_o")})
		"wit": m = _vf(Color(.80, .79, .75), .38, {"vuil_": .35})
		"creme": m = _vf(Color(.76, .72, .60), .38, {"vuil_": .4})
		"antraciet": m = _vf(Color(.060, .065, .072), .42, {"vuil_": .2})
		"goud": m = _vf(Color(.80, .62, .26), .32, {"metaal": .7})      # de vergulde wielen van de Stadsbrug
		"deur": m = _vf(Color.WHITE, .32, {"inst": 1.0, "vuil_": .25})
		"plaat": m = _vf(Color.WHITE, .48, {"inst": 1.0, "vuil_": .5})
		"beton": m = _vf(Color(.40, .39, .37), .85, {"korrel": .8, "vuil_": .7})
		"betonlicht": m = _vf(Color(.56, .55, .52), .85, {"korrel": .6, "vuil_": .8})
		"zink": m = _vf(Color(.40, .42, .44), .45, {"metaal": .75, "vuil_": .4})
		"staal": m = _vf(Color(.36, .37, .38), .38, {"metaal": .8, "vuil_": .3})
		"mast": m = _vf(Color(.30, .33, .33), .5, {"metaal": .3, "vuil_": .4})      # RAL 7003-achtig mosgrijs
		"dorpel": m = _vf(Color(.075, .050, .045), .28, {"vuil_": .3})
		"zwart": m = _vf(Color(.022, .022, .024), .6, {"vuil_": .2})
		"rubber": m = _vf(Color(.03, .03, .03), .85, {"vuil_": .3})
		"grijsplastic": m = _vf(Color(.115, .120, .125), .5, {"vuil_": .4})
		"deksel": m = _vf(Color.WHITE, .45, {"inst": 1.0, "vuil_": .4})
		"schutting": m = _vf(Color(.33, .265, .20), .9, {"hout": .9, "plank": .145, "vuil_": .7})
		"hout": m = _vf(Color(.26, .185, .12), .85, {"hout": .8, "vuil_": .5})
		"potdeksel": m = _vf(Color(.060, .058, .055), .85, {"hout": .7, "plank": .18, "vuil_": .5})
		"golf": m = _vf(Color.WHITE, .45, {"inst": 1.0, "golf": .25, "metaal": .2, "vuil_": .6})
		"dakleer": m = _vf(Color(.10, .10, .105), .92, {"korrel": .5, "vuil_": .8})
		"tas": m = _vf(Color(.055, .075, .10), .7, {"korrel": .5, "vuil_": .2})
		"rood": m = _vf(Color(.45, .035, .03), .4)
		"blauw": m = _vf(Color(.02, .10, .32), .35)
		"pan": m = _sh("pan", {"tk": tex("pan_k"), "tn": tex("pan_n"), "to_": tex("pan_o")})
		"glas": m = _sh("ruit")
		"kasglas": m = _sh("kas")
		"knol": m = _vf(Color(.78, .60, .26), .16, {"metaal": .95, "vuil_": .05})
		"loofdonker": m = _vf(Color(.045, .13, .03), .9, {"korrel": 1.0, "vuil_": .4})
		"keper", "elleboog", "tegel", "asfalt", "fietspad", "parkeer", "aarde", "gras", "terras":
			var i: int = ["keper", "elleboog", "tegel", "asfalt", "fietspad", "parkeer", "aarde", "gras", "terras"].find(n); var b = "klinker" if i in [0, 1, 5] else "tegel"
			m = _sh("straat", {"soort": i, "tk": tex(b + "_k"), "tn": tex(b + "_n"), "to_": tex(b + "_o"), "bk": tex("beton_k"), "bn": tex("beton_n")})
		"water": m = _sh("water")
		"bast": m = _sh("bast")
		"loof": m = _sh("loof")
		"halm": m = _sh("blad")
		"riet": m = _sh("blad", {"laag": Color(.20, .15, .08), "hoog": Color(.42, .33, .19), "wind": .22, "dor": .5})
		"haag": m = _sh("blad", {"laag": Color(.075, .115, .035), "hoog": Color(.21, .27, .085), "wind": .008, "dor": .05})
		"beuk": m = _sh("blad", {"laag": Color(.16, .088, .04), "hoog": Color(.34, .185, .08), "wind": .010, "dor": .3})
		"helder": var s = StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(.55, .62, .62, .13); s.roughness = .06; s.metallic_specular = .8; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m = s
		"lamp": var s = StandardMaterial3D.new(); s.albedo_color = Color(.8, .8, .78); s.roughness = .3; s.emission_enabled = true; s.emission = Color(1, .80, .55); s.emission_energy_multiplier = 0.0; m = s
	_m[n] = m; return m

class Bouw:
	var d = {}
	func _s(k: String) -> Dictionary:
		if not d.has(k): d[k] = {"V": PackedVector3Array(), "N": PackedVector3Array(), "U": PackedVector2Array(), "U2": PackedVector2Array(), "T": PackedFloat32Array(), "C": PackedColorArray(), "I": PackedInt32Array()}
		return d[k]
	func vlak(k: String, a: Vector3, b: Vector3, c: Vector3, e: Vector3, n: Vector3, uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], t := Vector3.RIGHT, u2 := Vector2.ZERO, kl := Color.WHITE) -> void:
		var s = _s(k); var i: int = s.V.size()
		for q in 4:
			s.V.append([a, b, c, e][q])
			s.N.append(n)
			s.U.append(uv[q])
			s.U2.append(u2)
			s.T.append_array([t.x, t.y, t.z, 1.0])
			s.C.append(kl)
		if (b - a).cross(c - a).dot(n) > 0: s.I.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
		else: s.I.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	func doos(k: String, p: Vector3, s: Vector3, b := Basis.IDENTITY, taps := Vector2.ONE) -> void:
		## taps: hoeveel smaller de onderkant is (kliko's)
		var h = s * .5
		var pt = func(x: float, y: float, z: float) -> Vector3: var f = Vector2.ONE if y > 0 else taps; return p + b * Vector3(x * h.x * f.x, y * h.y, z * h.z * f.y)
		for q in [[X, Y, Z], [-X, Y, -Z], [Z, Y, -X], [-Z, Y, X]]:
			var u: Vector3 = q[0]; var n: Vector3 = q[2]; var c = func(i: float, j: float) -> Vector3: var w: Vector3 = u * i + Vector3.UP * j + n; return pt.call(w.x, w.y, w.z)
			vlak(k, c.call(-1, -1), c.call(1, -1), c.call(1, 1), c.call(-1, 1), (b * n), [Vector2(0, s.y), Vector2(1, s.y), Vector2(1, 0), Vector2(0, 0)], b * u)
		vlak(k, pt.call(-1, 1, 1), pt.call(1, 1, 1), pt.call(1, 1, -1), pt.call(-1, 1, -1), b * Y); vlak(k, pt.call(-1, -1, 1), pt.call(1, -1, 1), pt.call(1, -1, -1), pt.call(-1, -1, -1), b * -Y)
	func rond(k: String, a: Vector3, b: Vector3, ra: float, rb: float, n := 10, dicht := true, kl := Color.WHITE) -> void:
		var s = _s(k); var i: int = s.V.size(); var t = (b - a).normalized(); var x = t.cross(Vector3(.21, .3, .93) if absf(t.z) < .8 else Vector3(1, .2, 0)).normalized(); var y = t.cross(x)
		for q in n + 1:
			var w = TAU * q / n; var o = x * cos(w) + y * sin(w)
			for e in 2:
				s.V.append((b if e else a) + o * (rb if e else ra))
				s.N.append(o)
				s.U.append(Vector2(q / float(n), e))
				s.U2.append(Vector2.ZERO)
				s.T.append_array([t.x, t.y, t.z, 1.0])
				s.C.append(kl)
		for q in n:
			var j = i + q * 2
			s.I.append_array([j, j + 2, j + 1, j + 1, j + 2, j + 3])
		if dicht:
			for e in 2:
				var c: Vector3 = b if e else a; var nn = t if e else -t; var r = rb if e else ra; var j: int = s.V.size()
				if r < .004: continue
				for q in n:
					var w = TAU * q / n
					s.V.append(c + (x * cos(w) + y * sin(w)) * r)
					s.N.append(nn)
					s.U.append(Vector2.ZERO)
					s.U2.append(Vector2.ZERO)
					s.T.append_array([x.x, x.y, x.z, 1.0])
					s.C.append(kl)
				for q in range(1, n - 1): s.I.append_array([j, j + q + 1, j + q] if e else [j, j + q, j + q + 1])
	func buig(k: String, pts: Array, r: float, n := 7) -> void:
		for i in pts.size() - 1: rond(k, pts[i], pts[i + 1], r, r, n, i == 0 or i == pts.size() - 2)
	func ring(k: String, c: Vector3, as_: Vector3, R: float, r: float, n := 22, m := 6) -> void:
		var x = as_.cross(Vector3(.1, 1, .2)).normalized(); var y = as_.cross(x); var s = _s(k); var i: int = s.V.size()
		for q in n + 1:
			var w = TAU * q / n; var o = x * cos(w) + y * sin(w)
			for e in m + 1:
				var v = TAU * e / m
				var nn = o * cos(v) + as_ * sin(v)
				s.V.append(c + o * R + nn * r)
				s.N.append(nn)
				s.U.append(Vector2.ZERO)
				s.U2.append(Vector2.ZERO)
				s.T.append_array([o.x, o.y, o.z, 1.0])
				s.C.append(Color.WHITE)
		for q in n:
			for e in m:
				var j = i + q * (m + 1) + e
				s.I.append_array([j, j + 1, j + m + 1, j + 1, j + m + 2, j + m + 1])
	func muur(k: String, o: Vector3, u: Vector3, w: float, h: float, gaten: Array, diep := .10) -> void:
		## gevelvlak met echte openingen en dagkanten. o = linksonder, u = richting, gaten = [x, y, b, h]
		var n = u.cross(Y); var xs = [0.0, w]; var ys = [0.0, h]
		for g in gaten:
			xs.append_array([g[0], g[0] + g[2]])
			ys.append_array([g[1], g[1] + g[3]])
		xs.sort(); ys.sort()
		for i in xs.size() - 1:
			if xs[i + 1] - xs[i] < .001: continue
			var y0 = -1.0
			for j in ys.size():
				var dicht = false
				if j < ys.size() - 1 and ys[j + 1] - ys[j] > .001:
					dicht = true; var cx: float = (xs[i] + xs[i + 1]) * .5; var cy: float = (ys[j] + ys[j + 1]) * .5
					for g in gaten:
						if cx > g[0] and cx < g[0] + g[2] and cy > g[1] and cy < g[1] + g[3]:
							dicht = false
				elif j < ys.size() - 1: continue
				if dicht and y0 < 0: y0 = ys[j]
				if not dicht and y0 >= 0:
					vlak(k, o + u * xs[i] + Y * y0, o + u * xs[i + 1] + Y * y0, o + u * xs[i + 1] + Y * ys[j], o + u * xs[i] + Y * ys[j], n, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], u)
					y0 = -1.0
		for g in gaten:
			var a = o + u * g[0] + Y * g[1]; var b = a + u * g[2]; var H: Vector3 = Y * g[3]; var i_ = -n * diep
			vlak(k, a, a + i_, a + i_ + H, a + H, u, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], n); vlak(k, b, b + i_, b + i_ + H, b + H, -u, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], n)
			vlak(k, a + H, b + H, b + H + i_, a + H + i_, -Y, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], u); vlak("dorpel", a, b, b + i_, a + i_, Y, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], u)
	func kozijn(k: String, o: Vector3, u: Vector3, g: Array, vs := [], hs := [], ben := 1.0, zaad := .5, diep := .10, dorpel := true, draai := [], mat_glas := 0.0, dik := .062) -> void:
		## kozijn in een gat van muur(); vs/hs = verdeling (0..1), draai = welke vakken een draaiend raam hebben
		var n = u.cross(Y); var b = Basis(u, Y, n); var a: Vector3 = o + u * g[0] + Y * g[1] - n * (diep - .035); var w: float = g[2]; var h: float = g[3]
		for x in [dik * .5, w - dik * .5]: doos(k, a + u * x + Y * h * .5, Vector3(dik, h, .085), b)
		for y in [dik * .5, h - dik * .5]: doos(k, a + u * w * .5 + Y * y, Vector3(w - dik * 2, dik, .085), b)
		var xs = [0.0]; xs.append_array(vs); xs.append(1.0); var ys = [0.0]; ys.append_array(hs); ys.append(1.0)
		for x in vs: doos(k, a + u * w * x + Y * h * .5, Vector3(dik, h - dik * 2, .08), b)
		for i in xs.size() - 1:
			for y in hs: doos(k, a + u * w * (xs[i] + xs[i + 1]) * .5 + Y * h * y, Vector3(w * (xs[i + 1] - xs[i]) - dik, dik, .078), b)
			for j in ys.size() - 1:
				var c = a + u * w * (xs[i] + xs[i + 1]) * .5 + Y * h * (ys[j] + ys[j + 1]) * .5; var hw: float = w * (xs[i + 1] - xs[i]) * .5 - dik * (1.0 if i == 0 or i == xs.size() - 2 else .5); var hh: float = h * (ys[j + 1] - ys[j]) * .5 - dik * (1.0 if j == 0 or j == ys.size() - 2 else .5)
				if xs.size() == 2: hw = w * .5 - dik
				if ys.size() == 2: hh = h * .5 - dik
				var id = i * 10 + j
				if id in draai:
					for s in [-1, 1]:
						doos(k, c + u * s * (hw - .024) + n * .012, Vector3(.048, hh * 2, .07), b)
						doos(k, c + Y * s * (hh - .024) + n * .012, Vector3(hw * 2 - .096, .048, .07), b)
					hw -= .048; hh -= .048
				var z = -n * .015
				# een kamer per kozijn: UV telt vanaf het midden van het kozijn zou mooier zijn, maar per ruit is rijker
				vlak("glas", c + z - u * hw - Y * hh, c + z + u * hw - Y * hh, c + z + u * hw + Y * hh, c + z - u * hw + Y * hh, n, [Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)], u, Vector2(hw, hh), Color(zaad + (0.0 if hs.is_empty() else j * .13), ben, mat_glas))
		if dorpel: doos("dorpel", o + u * (g[0] + w * .5) + Y * (g[1] - .035) + n * .02, Vector3(w + .04, .07, .13), b * Basis(Vector3.RIGHT, .16))
	func dakvlak(k: String, a: Vector3, b: Vector3, c: Vector3, e: Vector3) -> void:
		## a,b = goot (links, rechts gezien vanaf buiten), c,e = nok
		var u = (b - a).normalized(); var n = (b - a).cross(c - a).normalized(); var h = (c - b).length(); var w = (b - a).length(); vlak(k, a, b, c, e, n, [Vector2(0, h), Vector2(w, h), Vector2(w, 0), Vector2(0, 0)], u)
	func klaar() -> ArrayMesh:
		var m = ArrayMesh.new(); var B_ = load("res://scripts/nl_bouw.gd")
		for k in d:
			var s: Dictionary = d[k]; var ar = []; ar.resize(Mesh.ARRAY_MAX); ar[0] = s.V; ar[1] = s.N; ar[Mesh.ARRAY_TEX_UV] = s.U; ar[Mesh.ARRAY_TEX_UV2] = s.U2; ar[Mesh.ARRAY_TANGENT] = s.T; ar[Mesh.ARRAY_COLOR] = s.C; ar[Mesh.ARRAY_INDEX] = s.I
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); m.surface_set_material(m.get_surface_count() - 1, B_.mat(k)); m.surface_set_name(m.get_surface_count() - 1, k)
		return m

const Straatspul := preload("res://scripts/nl_straatspul.gd"); const Oud := preload("res://scripts/nl_oudestad.gd")
static func stuk(n: String) -> ArrayMesh:
	if not cache.has(n):
		var b = Bouw.new(); var a = n.split(":"); var v = int(a[1]) if a.size() > 1 else 0
		match a[0]:
			"huis70": _huis70(b, v)
			"huis30": _huis30(b, v)
			"huisnieuw": _huisnieuw(b, v)
			"portiek": _portiek(b, v)
			"winkel": _winkel(b, v)
			"loods": _loods(b, v)
			"kerk": Oud.kerk(b)
			"poort": Oud.poort(b)
			"station": Oud.station(b)
			"bus": Oud.bus(b)
			"museum": Oud.museum(b)
			"muurtoren": Oud.muurtoren(b)
			"klok": Oud.klok(b)
			"dorpskerk": Oud.dorpskerk(b)
			"brugtoren": Oud.brugtoren(b)
			"poort2": Oud.poort2(b)
			"kas": Oud.kas(b, v)
			"boom": _boom(b, v)
			_ when (a[0] as String).begins_with("pand"): Oud.pand(b, v, int((a[0] as String).substr(4)) * .1)
			_ when a[0] in Straatspul.NAMEN: Straatspul.bouw(b, a[0], v)
			_: _klein(b, a[0], v)
		cache[n] = b.klaar()
	return cache[n]

static func _deur(b: Bouw, o: Vector3, g: Array, soort: int, zaad: float) -> void:
	## voordeur in kozijn, met bovenlicht en brievenbus
	var x: float = g[0]; var w: float = g[2]; var h: float = g[3]; var dh = 2.10; b.kozijn("wit", o, X, g, [], [dh / h], 1.0, zaad, .10, false, [], .0)
	var c = o + Vector3(x + w * .5, g[1] + dh * .5 + .015, -.075); b.doos("deur", c, Vector3(w - .13, dh - .06, .05)); b.doos("beton", o + Vector3(x + w * .5, g[1] - .02, .06), Vector3(w + .1, .10, .34))
	match soort:
		0:
			for i in 3:
				b.doos("zwart", c + Vector3(0, .62 - i * .34, .012), Vector3(w * .46, .22, .05))
				b.vlak("glas", c + Vector3(-w * .21, .53 - i * .34, .040), c + Vector3(w * .21, .53 - i * .34, .040), c + Vector3(w * .21, .71 - i * .34, .040), c + Vector3(-w * .21, .71 - i * .34, .040), Z, [Vector2(-.2, -.09), Vector2(.2, -.09), Vector2(.2, .09), Vector2(-.2, .09)], X, Vector2(.2, .09), Color(zaad, 1, 1))
		1:
			b.doos("zwart", c + Vector3(0, .42, .012), Vector3(w * .60, .86, .05)); b.vlak("glas", c + Vector3(-w * .27, .02, .040), c + Vector3(w * .27, .02, .040), c + Vector3(w * .27, .82, .040), c + Vector3(-w * .27, .82, .040), Z, [Vector2(-.25, -.4), Vector2(.25, -.4), Vector2(.25, .4), Vector2(-.25, .4)], X, Vector2(.25, .4), Color(zaad, 1, 1))
			for i in 2: b.doos("deur", c + Vector3((i - .5) * w * .38, -.55, .02), Vector3(w * .28, .62, .04))
		_:
			b.vlak("glas", c + Vector3(w * .16, -.75, .032), c + Vector3(w * .30, -.75, .032), c + Vector3(w * .30, .85, .032), c + Vector3(w * .16, .85, .032), Z, [Vector2(-.07, -.8), Vector2(.07, -.8), Vector2(.07, .8), Vector2(-.07, .8)], X, Vector2(.07, .8), Color(zaad, 1, 1))
	b.doos("staal", c + Vector3(-w * .36, -.02, .045), Vector3(.025, .20, .02)); b.doos("staal", c + Vector3(-w * .36 + .05, .03, .075), Vector3(.12, .02, .02)); b.doos("staal", c + Vector3(0, -.12, .035), Vector3(.27, .06, .015))
	b.doos("wit", o + Vector3(x - .16, g[1] + 1.45, .012), Vector3(.05, .09, .02)); b.doos("zwart", o + Vector3(x + w + .22, g[1] + 1.95, .05), Vector3(.10, .20, .10)); b.doos("lamp", o + Vector3(x + w + .22, g[1] + 1.90, .055), Vector3(.07, .10, .105))
static func _hwa(b: Bouw, x: float, z: float, h: float) -> void:
	b.rond("zink", Vector3(x, .05, z + .06), Vector3(x, h, z + .06), .04, .04, 9, false)
	for y in [.5, 2.4, 4.3]: b.ring("zink", Vector3(x, y, z + .06), Y, .042, .008, 10, 4)
static func _goot(b: Bouw, W: float, y: float, z: float, k := "wit", diep := .30) -> void:
	b.doos(k, Vector3(W * .5, y - .08, z), Vector3(W, .18, diep)); b.doos("zink", Vector3(W * .5, y + .02, z), Vector3(W, .03, diep + .03))
static func _kap(b: Bouw, W: float, D: float, y: float, hoek: float, over: float, kop := true) -> float:
	var r = tan(deg_to_rad(hoek)); var nok = y + (D * .5) * r; var z0 = over; var z1 = -D - over; var ye = y - over * r
	b.dakvlak("pan", Vector3(0, ye, z0), Vector3(W, ye, z0), Vector3(W, nok, -D * .5), Vector3(0, nok, -D * .5)); b.dakvlak("pan", Vector3(W, ye, z1), Vector3(0, ye, z1), Vector3(0, nok, -D * .5), Vector3(W, nok, -D * .5))
	for i in int(W / .45) + 1: b.rond("pan", Vector3(i * .45, nok + .02, -D * .5), Vector3(minf(W, (i + 1) * .45 + .02), nok + .035, -D * .5), .125, .115, 8, true)      # nokvorsten
	if kop:
		for s in [0, 1]:
			var x = W * s; var n = X if s else -X; var q = func(yy: float, zz: float) -> Vector3: return Vector3(x, yy, zz)
			b.vlak("steen", q.call(0, 0), q.call(0, -D), q.call(y, -D), q.call(y, 0), n); b.vlak("steen", q.call(y, 0), q.call(y, -D), q.call(nok, -D * .5), q.call(nok, -D * .5), n)
			for e in [[z0, 1.0], [z1, -1.0]]:
				var a = Vector3(x + (.02 if s else -.02), ye - .06, e[0])
				var c = Vector3(x + (.02 if s else -.02), nok - .06, -D * .5)
				var d = c - a
				b.doos("wit", (a + c) * .5, Vector3(.04, d.length(), .17), Basis(X, atan2(d.z, d.y)))      # windveren
	return nok
static func _schoorsteen(b: Bouw, x: float, z: float, y: float, h := 1.0) -> void:
	b.doos("steen", Vector3(x, y + h * .5 - .5, z), Vector3(.62, h + 1.0, .50)); b.doos("beton", Vector3(x, y + h + .03, z), Vector3(.72, .07, .60))
	for i in 2: b.rond("dorpel", Vector3(x - .14 + i * .28, y + h, z), Vector3(x - .14 + i * .28, y + h + .28, z), .085, .075, 8)
	b.doos("zink", Vector3(x, y - .18, z + .27), Vector3(.7, .10, .10))
static func _dakkapel(b: Bouw, x: float, W: float, yv: float, zf: float, r: float, k: String, zaad: float) -> void:
	var h = 1.45; var o = Vector3(x, yv, zf); var dp = h / r + .3; b.kozijn(k, o + Z * .06, X, [.08, .10, W - .16, h - .28], [.5] if W < 2.6 else [.33, .67], [], 0.0, zaad, .08, false, [0, 10])
	b.doos(k, o + Vector3(W * .5, .04, 0), Vector3(W, .14, .16)); b.doos(k, o + Vector3(W * .5, h - .09, .10), Vector3(W + .30, .20, .42)); b.doos("dakleer", o + Vector3(W * .5, h + .02, -dp * .5 + .1), Vector3(W + .30, .05, dp + .3))
	for s in [0, 1]: b.doos("antraciet" if k != "wit" else "zink", o + Vector3(W * s, h * .5, -dp * .5), Vector3(.08, h, dp))
	b.doos("zink", o + Vector3(W * .5, -.03, .12), Vector3(W + .1, .03, .30))
static func _achter(b: Bouw, W: float, D: float, h: float, k: String, z: float) -> void:
	var o = Vector3(W, 0, -D); var g = [[.45, .05, 2.4, 2.35], [3.5, .95, W - 4.0, 1.45], [.6, 3.55, 1.7, 1.45], [W - 2.2, 3.55, 1.5, 1.45]]; b.muur("steen", o, -X, W, h, g)
	b.kozijn(k, o, -X, g[0], [.5], [], 1.0, z + .3, .10, false, [0]); b.kozijn(k, o, -X, g[1], [], [], 1.0, z + .4, .10, true); b.kozijn(k, o, -X, g[2], [.5], [], 0.0, z + .5, .10, true, [0]); b.kozijn(k, o, -X, g[3], [.55], [], 0.0, z + .6, .10, true, [10])

static func _huis70(b: Bouw, v: int) -> void:
	## doorzonwoning, jaren zeventig: brede pui, luifel over de volle breedte, kunststof of houten kozijnen
	var W = 5.4; var D = 8.8; var h = 5.45; var o = Vector3.ZERO; var z = .11 + v * .17; var k: String = ["wit", "wit", "creme", "wit"][v % 4]; var L = v % 2 == 0
	var dx = .38 if L else W - 1.38; var rx = 1.75 if L else .40; var g = [[dx, .06, 1.0, 2.42], [rx, .42, 3.25, 2.06], [.42, 3.52, 1.55, 1.40], [2.65, 3.52, 2.35, 1.40]]
	b.muur("steen", o, X, W, h, g); _deur(b, o, g[0], v % 3, z); b.kozijn(k, o, X, g[1], [.30] if L else [.70], [] if v % 3 else [.76], 1.0, z, .10, true, [0] if L else [10]); b.kozijn(k, o, X, g[2], [.5], [], 0.0, z + .1, .10, true, [0]); b.kozijn(k, o, X, g[3], [.33, .67], [], 0.0, z + .2, .10, true, [0, 20])
	b.doos(k, Vector3(W * .5, 2.72, .33), Vector3(W, .24, .74)); b.doos("zink", Vector3(W * .5, 2.855, .33), Vector3(W, .025, .78)); b.doos("wit", Vector3(W * .5, 2.60, .30), Vector3(W, .02, .66))      # luifel
	b.doos("beton", Vector3(W * .5, .02, .02), Vector3(W, .10, .05)); _hwa(b, .08, 0, h); _goot(b, W, h + .08, .14, k); _goot(b, W, h + .08, -D - .14, k); var nok = _kap(b, W, D, h + .05, 38, .30); _achter(b, W, D, h, k, z)
	_schoorsteen(b, W - .55, -D * .5 - .55, nok - .2, .75)
	if v == 1 or v == 2: _dakkapel(b, 1.3, 2.8, h + .75, -.55, tan(deg_to_rad(38)), k, z + .7)
	if v == 3:
		b.doos("zwart", Vector3(3.2, h + 1.55, -1.75), Vector3(.94, .08, 1.35), Basis(X, deg_to_rad(38)))
		b.doos("helder", Vector3(3.2, h + 1.60, -1.74), Vector3(.8, .03, 1.2), Basis(X, deg_to_rad(38)))
static func _huis30(b: Bouw, v: int) -> void:
	## jaren dertig: erker, bovenlichten met kleine ruitjes, diepe portiek, breed overstek en oranje pannen
	var W = 5.9; var D = 8.6; var h = 5.70; var o = Vector3.ZERO; var z = .07 + v * .19; var L = v % 2 == 0; var dx = .42 if L else W - 1.42; var ex = 2.15 if L else .45; var ew = 3.25
	var g = [[dx, .12, 1.0, 2.55], [ex + .15, .2, ew - .3, 2.4], [dx + .02, 3.75, .95, 1.45], [ex + .30, 3.60, 2.6, 1.62]]
	b.muur("steen", o, X, W, h, g, .11); _deur(b, o, g[0], 1, z); b.kozijn("wit", o, X, g[2], [], [.68], 0.0, z + .2, .11, true); b.kozijn("wit", o, X, g[3], [.27, .73], [.70], 0.0, z + .25, .11, true, [0, 20])
	var d = .85; var eh = 2.72; var eo = Vector3(ex, 0, d); var eg = [.12, .72, ew - .24, 1.80]; b.muur("steen", eo, X, ew, eh, [eg], .09); b.kozijn("wit", eo, X, eg, [.26, .74], [.74], 1.0, z + .1, .09, true, [])
	for s in [0, 1]:
		var so = Vector3(ex + (ew if s else 0.0), 0, d if s else 0.0)
		var su = -Z if s else Z
		var sg = [.12, .72, d - .24, 1.80]
		b.muur("steen", so, su, d, eh, [sg], .09)
		b.kozijn("wit", so, su, sg, [], [.74], 1.0, z + .1, .09, true)
	b.doos("wit", Vector3(ex + ew * .5, eh + .10, d * .5), Vector3(ew + .36, .22, d + .36)); b.doos("zink", Vector3(ex + ew * .5, eh + .225, d * .5), Vector3(ew + .38, .03, d + .38))
	for y in [2.78, 3.42]: b.doos("betonlicht", Vector3(W * .5, y + (.0 if y > 3 else .02), .012), Vector3(W, .14, .03))      # speklagen
	b.doos("wit", Vector3(dx + .5, 2.86, .26), Vector3(1.5, .10, .60)); b.doos("zink", Vector3(dx + .5, 2.92, .26), Vector3(1.54, .02, .64)); b.doos("betonlicht", Vector3(dx + .5, .03, .30), Vector3(1.3, .12, .6))
	b.doos("dorpel", Vector3(W * .5, .16, .010), Vector3(W, .32, .025)); _hwa(b, .10, 0, h); _goot(b, W, h + .10, .30, "wit", .62); _goot(b, W, h + .10, -D - .2, "wit", .42); var nok = _kap(b, W, D, h + .05, 48, .42); _achter(b, W, D, h, "wit", z); _schoorsteen(b, .5 if L else W - .5, -D * .5 + .5, nok - .5, 1.0)
	if v % 2 == 0: _dakkapel(b, 1.75, 2.4, h + .85, -.62, tan(deg_to_rad(48)), "wit", z + .8)
static func _huisnieuw(b: Bouw, v: int) -> void:
	## vinexwoning: donkere steen, hoge smalle ramen, antraciet kozijnen
	var W = 5.7; var D = 10.0; var h = 5.75; var o = Vector3.ZERO; var z = .05 + v * .21; var L = v % 2 == 0; var dx = .40 if L else W - 1.45
	var g = [[dx, .05, 1.05, 2.50], [1.95 if L else .40, .05, 1.55, 2.50], [3.95 if L else 2.35, .05, 1.25, 2.50], [.55, 3.30, 1.05, 2.05], [2.45, 3.30, 1.05, 2.05], [4.20, 3.30, 1.05, 2.05]]
	b.muur("steen", o, X, W, h, g, .14); _deur(b, o, g[0], 2, z)
	for i in range(1, 6): b.kozijn("antraciet", o, X, g[i], [], [.30] if i > 2 else [], 1.0 if i < 3 else 0.0, z + i * .11, .14, i > 2, [1] if i > 2 else [], 0.0, .055)
	for i in range(3, 6):      # frans hekje
		for q in 9: b.rond("antraciet", Vector3(g[i][0] + .04 + q * .121, 3.36, .05), Vector3(g[i][0] + .04 + q * .121, 4.30, .05), .007, .007, 5, false)
		for y in [3.36, 4.30]: b.doos("antraciet", Vector3(g[i][0] + .525, y, .05), Vector3(1.10, .035, .02))
	b.doos("antraciet", Vector3(dx + .52, 2.72, .42), Vector3(1.6, .08, .9)); _hwa(b, .08, 0, h); _goot(b, W, h + .06, .10, "antraciet", .18); _goot(b, W, h + .06, -D - .1, "antraciet", .18); _kap(b, W, D, h + .05, 42, .16); _achter(b, W, D, h, "antraciet", z)
	b.doos("zwart", Vector3(W * .5, h + 2.35, -2.45), Vector3(3.1, .05, 1.70), Basis(X, deg_to_rad(42)))
	for i in 4: b.doos("staal", Vector3(W * .5 - 1.55 + i * 1.033, h + 2.38, -2.43), Vector3(.02, .03, 1.70), Basis(X, deg_to_rad(42)))      # zonnepanelen
static func _portiek(b: Bouw, v: int) -> void:
	## portiekflat, jaren zestig: vier lagen boven bergingen, betonnen balkons, glazen trappenhuis
	var W = 15.6; var D = 9.6; var bg = 1.05; var vh = 2.80; var h = bg + vh * 4 + .35; var g = []; var kz = []; var m = W * .5
	for l in 4:
		var y = bg + l * vh
		for s in [0, 1]:
			var a = [0.55, 3.55] if s == 0 else [W - 3.15, W - 6.35]; g.append([a[0], y + .85, 2.6, 1.50]); kz.append([[.35], [0], l * .23 + s * .4]); g.append([a[1], y + .12, 2.8, 2.23]); kz.append([[.34], [0], l * .23 + s * .4 + .05])
	for i in 4:
		g.append([[1.0, 4.4, 10.2, 13.6][i], .30, .9, .42])
		kz.append([[], [], .9])
	g.append([m - 1.15, .05, 2.3, h - .9]); b.muur("steen", Vector3.ZERO, X, W, h, g, .12)
	for i in g.size() - 1: b.kozijn("wit", Vector3.ZERO, X, g[i], kz[i][0], [], 1.0, .03 + kz[i][2], .12, i < 16 and i % 2 == 0, kz[i][1], 1.0 if i >= 16 else 0.0)
	var t: Array = g[-1]; b.kozijn("wit", Vector3.ZERO, X, t, [.5], [.20, .32, .44, .56, .68, .80, .92], 1.0, .77, .12, false, [], .35); b.doos("deur", Vector3(m, 1.10, -.06), Vector3(1.1, 2.1, .06)); b.doos("beton", Vector3(m, 2.45, .55), Vector3(3.0, .16, 1.3)); b.doos("beton", Vector3(m, .02, .7), Vector3(2.8, .10, 1.4))
	for l in 4:
		var y = bg + l * vh
		for s in [0, 1]:
			var x = 4.95 if s == 0 else W - 4.95; b.doos("betonlicht", Vector3(x, y - .02, .68), Vector3(3.2, .18, 1.36)); b.doos("plaat", Vector3(x, y + .56, 1.30), Vector3(3.1, .80, .03)); b.doos("staal", Vector3(x, y + 1.04, 1.30), Vector3(3.2, .05, .06))
			for q in [-1, 1]:
				b.doos("staal", Vector3(x + q * 1.57, y + .5, .68), Vector3(.03, .90, 1.25))
				b.doos("staal", Vector3(x + q * 1.57, y + .5, 1.30), Vector3(.05, 1.05, .05))
			if (l + s + v) % 3 == 0: b.doos("wit", Vector3(x + .7, y + .45, .75), Vector3(.5, .75, .5))      # die ene koelkast op het balkon
			if (l * 2 + s + v) % 4 == 1: b.rond("wit", Vector3(x - 1.2, y + 1.45, 1.35), Vector3(x - 1.17, y + 1.47, 1.42), .30, .33, 14)      # schotel
		b.doos("betonlicht", Vector3(W * .5, y - .02, .005), Vector3(W, .16, .025))
	for s in [0, 1]: b.vlak("steen", Vector3(W * s, 0, 0), Vector3(W * s, 0, -D), Vector3(W * s, h, -D), Vector3(W * s, h, 0), X if s else -X)
	var bgk = []
	for l in 4:
		for i in 4:
			bgk.append([1.0 + i * 3.8, bg + l * vh + .85, 2.0, 1.45])
	b.muur("steen", Vector3(W, 0, -D), -X, W, h, bgk, .1)
	for i in bgk.size(): b.kozijn("wit", Vector3(W, 0, -D), -X, bgk[i], [.5], [], 1.0, .1 + i * .07, .1)
	b.doos("dakleer", Vector3(W * .5, h - .1, -D * .5), Vector3(W, .1, D)); b.doos("wit", Vector3(W * .5, h + .05, .04), Vector3(W + .1, .30, .16)); b.doos("wit", Vector3(W * .5, h + .05, -D - .04), Vector3(W + .1, .30, .16)); _hwa(b, .15, 0, h); _hwa(b, W - .15, 0, h); b.doos("beton", Vector3(m, h + .5, -D * .5), Vector3(2.2, 1.3, 2.2))
static func _winkel(b: Bouw, v: int) -> void:
	## strook winkels onder een luifel; v 0 = kleine winkel, 1 = supermarkt
	var W = 7.2 if v == 0 else 21.6; var D = 12.0 if v == 0 else 24.0; var h = 4.3 if v == 0 else 5.2; var g = [[.5, .05, W - 1.0, 2.75]]; b.muur("steen", Vector3.ZERO, X, W, h, g, .12)
	if v == 0: b.kozijn("antraciet", Vector3.ZERO, X, g[0], [.17, .58], [], 1.0, .33, .12, false)
	else: b.kozijn("antraciet", Vector3.ZERO, X, g[0], [.10, .20, .30, .40, .50, .60, .70, .80, .90], [.78], 1.0, .41, .12, false)
	b.doos("beton", Vector3(W * .5, 3.05, .95), Vector3(W, .16, 1.95)); b.doos("plaat", Vector3(W * .5, 3.10, 1.94), Vector3(W, .34, .05)); b.doos("antraciet", Vector3(W * .5, 3.68, .05), Vector3(W * .72, .62, .10))
	for i in int(W / 7.2) + 1: b.rond("staal", Vector3(clampf(i * 7.2, .1, W - .1), 0, 1.75), Vector3(clampf(i * 7.2, .1, W - .1), 3.0, 1.75), .045, .045, 10)
	for s in [0, 1]: b.vlak("steen", Vector3(W * s, 0, 0), Vector3(W * s, 0, -D), Vector3(W * s, h, -D), Vector3(W * s, h, 0), X if s else -X)
	b.muur("steen", Vector3(W, 0, -D), -X, W, h, [[1.0, .05, 1.0, 2.15]], .1); b.doos("deur", Vector3(W - 1.5, 1.1, -D + .06), Vector3(1.0, 2.1, .06)); b.doos("dakleer", Vector3(W * .5, h - .12, -D * .5), Vector3(W, .1, D)); b.doos("antraciet", Vector3(W * .5, h + .02, .02), Vector3(W + .06, .22, .12)); b.doos("staal", Vector3(W * .6, h + .45, -D * .5), Vector3(1.6, 1.0, 1.1)); b.doos("staal", Vector3(W * .3, h + .35, -D * .35), Vector3(.9, .8, .9)); _hwa(b, .12, 0, h)
static func _loods(b: Bouw, v: int) -> void:
	## bedrijfsloods: damwandprofiel, overheaddeuren, kantoortje van baksteen
	var W = 24.0; var D = 28.0; var h = 6.8
	for q in [[Vector3(0, 0, 0), X, W], [Vector3(W, 0, 0), -Z, D], [Vector3(W, 0, -D), -X, W], [Vector3(0, 0, -D), Z, D]]:
		var gt = [[9.2, .0, 4.0, 4.5], [15.0, .0, 4.0, 4.5], [21.0, .0, 1.0, 2.2]] if q[1] == X else ([[2.0, 4.6, 20.0, 1.0]] if absf(q[1].z) > .5 else []); b.muur("golf", q[0], q[1], q[2], h, gt, .12)
		if absf(q[1].z) > .5: b.kozijn("staal", q[0], q[1], gt[0], [.1, .2, .3, .4, .5, .6, .7, .8, .9], [], 1.0, .2, .12, false)
	for x in [11.2, 17.0]:
		for i in 8: b.doos("plaat", Vector3(x, .29 + i * .56, -.08), Vector3(3.95, .545, .05))
		for i in 3: b.vlak("glas", Vector3(x - 1.5 + i * 1.1, 2.62, -.05), Vector3(x - .7 + i * 1.1, 2.62, -.05), Vector3(x - .7 + i * 1.1, 2.98, -.05), Vector3(x - 1.5 + i * 1.1, 2.98, -.05), Z, [Vector2(-.4, -.18), Vector2(.4, -.18), Vector2(.4, .18), Vector2(-.4, .18)], X, Vector2(.4, .18), Color(.6, 1, .6))
		for s in [-1, 1]: b.rond("rood" if s < 0 else "rood", Vector3(x + s * 2.35, 0, .35), Vector3(x + s * 2.35, .9, .35), .07, .07, 10)
	b.doos("deur", Vector3(21.5, 1.1, -.08), Vector3(.95, 2.15, .05)); b.doos("zink", Vector3(W * .5, h + .05, -D * .5), Vector3(W + .1, .22, D + .1)); b.doos("beton", Vector3(W * .5, .15, .01), Vector3(W + .04, .30, .06))
	var ko = Vector3(-.0, 0, 3.6); var kg = [[.6, .9, 2.8, 1.5], [4.0, .9, 2.8, 1.5]]; b.muur("steen", ko, X, 8.0, 3.4, kg, .1)
	for i in 2:
		b.kozijn("antraciet", ko, X, kg[i], [.5], [], 1.0, .3 + i * .2, .1, true)
		b.vlak("steen", Vector3(8, 0, 3.6), Vector3(8, 0, 0), Vector3(8, 3.4, 0), Vector3(8, 3.4, 3.6), X)
		b.vlak("steen", Vector3(0, 0, 3.6), Vector3(0, 0, 0), Vector3(0, 3.4, 0), Vector3(0, 3.4, 3.6), -X)
		b.doos("antraciet", Vector3(4, 3.42, 1.8), Vector3(8.2, .16, 3.9))
		b.doos("deur", Vector3(8.03, 1.1, 1.6), Vector3(.05, 2.1, .95))
		b.doos("antraciet", Vector3(W * .5 + 3.5, 5.55, .04), Vector3(7.0, .95, .08))

static func warm() -> void:
	## alles een keer bouwen bij het opstarten (ongeveer een seconde), anders hapert het onderweg
	for q in [["huis70", 4], ["huis30", 4], ["huisnieuw", 4], ["portiek", 3], ["winkel", 2], ["boom", 4], ["heg", 3], ["beuk", 3], ["fiets", 3]]:
		for i in q[1]: stuk("%s:%d" % [q[0], i])
	for n in ["loods", "schuur", "abri", "riet", "gras"]: stuk(n)
static func _tak(b: Bouw, r: RandomNumberGenerator, a: Vector3, d: Vector3, l: float, s: float, n: int, k: float) -> void:
	var p = a; var st = 3 if n > 2 else 2; var s0 = s
	for i in st:
		var q = p + d * l / st; var s1 = maxf(.0035, s0 * (1.0 - .16)); b.rond("bast", p, q, s0, s1, 9 if n > 3 else (6 if n > 1 else 3), false, Color(1.0 - n / 6.0, 0, 0)); p = q; s0 = s1; d = (d + Vector3(r.randf_range(-.16, .16), r.randf_range(-.02, .12), r.randf_range(-.16, .16)) * k).normalized()
	if n <= 0: return
	var aantal = 3 if n > 1 else 7; var x = d.cross(Vector3(.3, .2, .9)).normalized(); var h0 = r.randf() * TAU
	for i in aantal:
		var u = h0 + TAU * i / aantal + r.randf_range(-.4, .4); var sp = r.randf_range(.35, .80); var dd = (d * cos(sp) + (x * cos(u) + d.cross(x) * sin(u)) * sin(sp)).normalized(); dd = (dd + Y * .10).normalized(); _tak(b, r, p if i < 2 else p - d * l * r.randf_range(.1, .5), dd, l * r.randf_range(.62, .84), s0 * r.randf_range(.55, .74), n - 1, k)
static func _boom(b: Bouw, v: int) -> void:
	var r = RandomNumberGenerator.new(); r.seed = 40 + v
	if v < 3: _tak(b, r, Vector3(0, -.1, 0), Vector3(r.randf_range(-.04, .04), 1, r.randf_range(-.04, .04)).normalized(), 2.6, .125 + .02 * v, 5, 1.0)      # straatboom in de winter
	else:      # knotwilg aan de sloot
		b.rond("bast", Vector3(0, -.2, 0), Vector3(.10, 1.0, .04), .30, .24, 11, false, Color(0, 0, 0)); b.rond("bast", Vector3(.10, 1.0, .04), Vector3(.04, 1.9, 0), .24, .34, 11, true, Color(0, 0, 0))
		for i in 46:
			var a = r.randf() * TAU
			var e = Vector3(cos(a) * r.randf_range(.2, 1.0), 1.2, sin(a) * r.randf_range(.2, 1.0)).normalized()
			_tak(b, r, Vector3(.04 + cos(a) * .22, 1.82, sin(a) * .22), e, r.randf_range(1.3, 2.3), .018, 1, .5)
static func _klein(b: Bouw, n: String, v: int) -> void:
	var r = RandomNumberGenerator.new(); r.seed = v * 7 + n.length()
	match n:
		"schuur":
			b.muur("potdeksel" if v else "steen", Vector3.ZERO, X, 2.6, 2.25, [[.35, .05, .95, 2.05]], .08); b.doos("deur", Vector3(.825, 1.06, -.05), Vector3(.9, 2.0, .05))
			for q in [[Vector3(2.6, 0, 0), -Z, 3.0], [Vector3(2.6, 0, -3), -X, 2.6], [Vector3(0, 0, -3), Z, 3.0]]: b.muur("potdeksel" if v else "steen", q[0], q[1], q[2], 2.25, [])
			b.doos("dakleer", Vector3(1.3, 2.30, -1.5), Vector3(2.8, .10, 3.2)); b.doos("wit", Vector3(1.3, 2.28, .11), Vector3(2.84, .18, .03))
		"schutting":      # scherm 180x180 met betonpaal
			b.doos("schutting", Vector3(.92, .98, 0), Vector3(1.78, 1.70, .035))
			for y in [.35, .98, 1.6]: b.doos("hout", Vector3(.92, y, -.035), Vector3(1.78, .09, .03)); 
			b.doos("betonlicht", Vector3(0, .95, 0), Vector3(.10, 1.95, .10)); b.doos("betonlicht", Vector3(.92, .08, 0), Vector3(1.78, .24, .04)); b.doos("hout", Vector3(.92, 1.86, 0), Vector3(1.86, .04, .11))
		"kliko":      # 240 liter, 58 x 74 x 107 cm
			b.doos("grijsplastic", Vector3(0, .52, .02), Vector3(.56, .90, .66), Basis.IDENTITY, Vector2(.84, .78)); b.doos("grijsplastic", Vector3(0, .955, .02), Vector3(.585, .05, .70)); b.doos("deksel", Vector3(0, 1.005, .03), Vector3(.58, .06, .73), Basis(X, .05)); b.rond("grijsplastic", Vector3(-.24, 1.0, -.38), Vector3(.24, 1.0, -.38), .017, .017, 7); b.doos("grijsplastic", Vector3(0, .97, -.35), Vector3(.10, .05, .08))
			for s in [-1, 1]:
				b.rond("rubber", Vector3(s * .245, .10, -.27), Vector3(s * .295, .10, -.27), .10, .10, 14)
				b.rond("grijsplastic", Vector3(s * .294, .10, -.27), Vector3(s * .300, .10, -.27), .06, .05, 10)
			b.doos("wit", Vector3(0, .72, .348), Vector3(.13, .10, .004), Basis(X, -.08))
		"lichtmast":      # conische mast van 4 meter met paaltoparmatuur
			b.rond("mast", Vector3(0, 0, 0), Vector3(0, .9, 0), .062, .060, 12); b.rond("mast", Vector3(0, .9, 0), Vector3(0, 4.0, 0), .050, .032, 12); b.doos("mast", Vector3(0, .62, .058), Vector3(.07, .32, .01)); b.rond("mast", Vector3(0, 3.95, 0), Vector3(0, 4.12, 0), .06, .10, 14); b.rond("lamp", Vector3(0, 4.12, 0), Vector3(0, 4.30, 0), .125, .19, 18); b.rond("mast", Vector3(0, 4.30, 0), Vector3(0, 4.38, 0), .25, .15, 18); b.doos("wit", Vector3(0, 2.0, .043), Vector3(.05, .10, .003))
		"mast8":      # weg: 8 meter met uithouder
			b.rond("mast", Vector3.ZERO, Vector3(0, 1.2, 0), .085, .085, 12); b.rond("mast", Vector3(0, 1.2, 0), Vector3(0, 7.8, 0), .07, .045, 12); b.buig("mast", [Vector3(0, 7.8, 0), Vector3(0, 8.0, .12), Vector3(0, 8.1, .4), Vector3(0, 8.14, 1.0)], .035); b.doos("mast", Vector3(0, 8.15, 1.35), Vector3(.24, .09, .68)); b.doos("lamp", Vector3(0, 8.10, 1.38), Vector3(.18, .03, .5))
		"abri":      # bushokje
			for x in [-1.9, 1.9]:
				for z in [-.65, .55]:
					b.doos("staal", Vector3(x, 1.2, z), Vector3(.07, 2.4, .07))
			b.doos("antraciet", Vector3(0, 2.44, -.02), Vector3(4.2, .12, 1.75)); b.doos("lamp", Vector3(0, 2.37, -.1), Vector3(2.6, .02, .10))
			for i in 3:
				b.doos("helder", Vector3(-1.22 + i * 1.22, 1.20, -.66), Vector3(1.18, 1.9, .012))
				b.doos("staal", Vector3(-1.83 + i * 1.22, 1.2, -.66), Vector3(.04, 2.0, .04))
			b.doos("helder", Vector3(-1.9, 1.2, -.05), Vector3(.012, 1.9, 1.05)); b.doos("antraciet", Vector3(1.9, 1.18, -.05), Vector3(.14, 1.95, 1.25))
			for i in 3: b.doos("hout", Vector3(-.4, .47, -.46 + i * .13), Vector3(2.3, .035, .10))
			for x in [-1.4, .6]: b.doos("staal", Vector3(x, .23, -.33), Vector3(.05, .46, .30))
			b.doos("zwart", Vector3(1.45, .42, .75), Vector3(.36, .84, .36))
		"paal": b.rond("staal", Vector3.ZERO, Vector3(0, 2.75, 0), .030, .030, 10)
		"kast": b.doos("mast", Vector3(0, .58, 0), Vector3(1.15, 1.1, .42)); b.doos("mast", Vector3(0, 1.15, 0), Vector3(1.22, .05, .50)); b.doos("zwart", Vector3(0, .58, .212), Vector3(.012, 1.0, .004)); b.doos("betonlicht", Vector3(0, .03, 0), Vector3(1.2, .10, .46))
		"band": b.doos("betonlicht", Vector3(0, -.06, 0), Vector3(.18, .15, 1.0))
		"fiets":      # gewone stadsfiets
			var ach = Vector3(0, .35, .56); var voor = Vector3(0, .35, -.56); var tr = Vector3(0, .29, .10); var za = Vector3(0, .86, .27); var bal = Vector3(0, .82, -.38); var bo = Vector3(0, .68, -.415)
			for w in [ach, voor]:
				b.ring("rubber", w, X, .335, .019, 26, 6); b.ring("staal", w, X, .312, .009, 24, 4); b.rond("staal", w - X * .035, w + X * .035, .022, .022, 8)
				for i in 14:
					var a = TAU * i / 14
					b.rond("staal", w + X * (.02 if i % 2 else -.02), w + Vector3(0, cos(a), sin(a)) * .31, .0012, .0012, 3, false)
				for i in 9:
					var a = -.35 + i * .30 if w == ach else -1.35 + i * .24; var q0 = w + Vector3(0, cos(a), sin(a)) * .365; var q1 = w + Vector3(0, cos(a + .28), sin(a + .28)) * .365
					b.doos("zwart", (q0 + q1) * .5, Vector3(.055, .004, .112), Basis(X, a + .14))
			for q in [[tr, za, .016], [tr, bo, .017], [za - Y * .16, bal - Y * .04, .015], [bal, bo, .019], [za - Y * .04, za + Vector3(0, .13, .035), .012]]: b.rond("deur", q[0], q[1], q[2], q[2], 9)
			for s in [-.055, .055]:
				b.rond("deur", tr + X * s * .6, ach + X * s, .010, .010, 7)
				b.rond("deur", za - Y * .06 + X * s * .4, ach + X * s, .008, .008, 7)
				b.buig("deur", [bo + X * s * .5, voor + Vector3(s, .20, .05), voor + X * s], .011)
			b.rond("staal", bal, bal + Vector3(0, .17, .05), .013, .013, 8); var st = bal + Vector3(0, .17, .05); b.buig("staal", [st + Vector3(-.28, -.02, .30), st + Vector3(-.27, .02, .12), st + Vector3(-.12, .02, -.03), st, st + Vector3(.12, .02, -.03), st + Vector3(.27, .02, .12), st + Vector3(.28, -.02, .30)], .011)
			for s in [-1, 1]: b.rond("rubber", st + Vector3(s * .28, -.02, .19), st + Vector3(s * .285, -.022, .32), .017, .017, 8)
			b.doos("zwart", za + Vector3(0, .16, .05), Vector3(.13, .055, .25), Basis(X, -.05)); b.doos("zwart", za + Vector3(0, .165, .15), Vector3(.21, .06, .12)); b.doos("zwart", (tr + ach) * .5 + Vector3(.055, .01, 0), Vector3(.025, .13, .56), Basis(X, .13)); b.ring("staal", tr + X * .045, X, .085, .006, 18, 4)
			for s in [-1, 1]:
				b.rond("staal", tr + X * s * .07, tr + Vector3(s * .075, -.12 * s, .11 * s), .008, .008, 6)
				b.doos("rubber", tr + Vector3(s * .12, -.12 * s, .11 * s), Vector3(.09, .02, .06))
			for s in [-.06, 0.0, .06]: b.rond("staal", Vector3(s, .74, .33), Vector3(s, .74, .78), .005, .005, 5); 
			for s in [-.06, .06]: b.rond("staal", Vector3(s, .74, .62), ach + X * s, .005, .005, 5)
			b.rond("staal", ach + Vector3(-.05, 0, 0), Vector3(-.17, .02, .66), .008, .008, 6); b.doos("lamp", bal + Vector3(0, .02, -.075), Vector3(.05, .05, .05)); b.doos("rood", Vector3(0, .69, .80), Vector3(.05, .05, .03))
			if v == 1:
				for s in [-1, 1]:
					b.doos("zwart", Vector3(s * .17, .55, .58), Vector3(.13, .33, .36))      # fietstassen
			if v == 2: b.doos("hout", st + Vector3(0, -.02, -.22), Vector3(.40, .22, .30))      # krat voorop
		"hekpaal": b.rond("hout", Vector3(0, -.1, 0), Vector3(0, 1.15, 0), .055, .05, 8); b.rond("staal", Vector3(0, 1.0, 0), Vector3(0, 1.0, 5.4), .004, .004, 4, false); b.rond("staal", Vector3(0, .6, 0), Vector3(0, .6, 5.4), .004, .004, 4, false)
		"nietje": b.buig("staal", [Vector3(0, 0, -.35), Vector3(0, .72, -.35), Vector3(0, .82, -.25), Vector3(0, .82, .25), Vector3(0, .72, .35), Vector3(0, 0, .35)], .024, 9)
		"gras":
			for i in 9: _halm(b, "halm", r, Vector3(r.randf_range(-.09, .09), 0, r.randf_range(-.09, .09)), r.randf_range(.05, .13), .006)
		"riet":
			for i in 8: _halm(b, "riet", r, Vector3(r.randf_range(-.2, .2), -.2, r.randf_range(-.2, .2)), r.randf_range(1.0, 1.9), .012, .16)
		"heg", "beuk":      # een halve meter haag, blad voor blad
			var k = "haag" if n == "heg" else "beuk"; var H = [.95, 1.35, .6][v]; var dd = .42
			b.doos(k, Vector3(.25, H * .48, 0), Vector3(.49, H * .92, dd * .82), Basis.IDENTITY)
			var sk: Dictionary = b.d[k]
			for i in sk.C.size(): sk.C[i] = Color(.30, .5, 1)
			for i in int(900 * H):
				var p: Vector3; var nn: Vector3; var q = r.randf() * (H * 2 + dd + H * .8)
				if q < H:
					p = Vector3(r.randf() * .5, q, dd * .5)
					nn = Z
				elif q < H * 2: p = Vector3(r.randf() * .5, q - H, -dd * .5); nn = -Z
				elif q < H * 2 + dd: p = Vector3(r.randf() * .5, H, q - H * 2 - dd * .5); nn = Y
				else:
					nn = X if r.randf() < .5 else -X
					p = Vector3(.25 + nn.x * .25, r.randf() * H, r.randf_range(-.5, .5) * dd)
				p += Vector3(r.randf_range(-.02, .02), r.randf_range(-.03, .03), r.randf_range(-.04, .05) * (nn.z if nn.z else 1.0)); nn = (nn + Vector3(r.randf_range(-.8, .8), r.randf_range(-.5, .9), r.randf_range(-.8, .8))).normalized(); var u = nn.cross(Vector3(r.randf_range(-1, 1), 1, r.randf_range(-1, 1))).normalized() * r.randf_range(.024, .042); var w = nn.cross(u)
				b.vlak(k, p - u, p - w * .75, p + u, p + w * .75, nn, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], u.normalized(), Vector2.ZERO, Color(r.randf_range(.45, 1.0), r.randf(), 0))
static func _halm(b: Bouw, k: String, r: RandomNumberGenerator, p: Vector3, h: float, w: float, buiging := .5) -> void:
	var a = r.randf() * TAU; var d = Vector3(cos(a), 0, sin(a)); var x = Vector3(-d.z, 0, d.x) * w; var z = r.randf(); var q = p; var n = 3; var s = b._s(k); var i: int = s.V.size()
	for j in n + 1:
		var u = j / float(n); q = p + Y * h * u + d * h * buiging * u * u * r.randf_range(.6, 1.1)
		for e in [-1, 1]:
			s.V.append(q + x * e * (1.0 - u * .9))
			s.N.append((d + Y * .4).normalized())
			s.U.append(Vector2.ZERO)
			s.U2.append(Vector2.ZERO)
			s.T.append_array([1, 0, 0, 1])
			s.C.append(Color(u, z, 0))
	for j in n:
		var c = i + j * 2
		s.I.append_array([c, c + 1, c + 2, c + 1, c + 3, c + 2])
