extends RefCounted
## De bovenkanten van de grote torens. De romp komt uit de echte kaart; alles boven de snede is hier getekend, met klokken, galmgaten en een spits. Ze zijn van heel ver te zien.
const Bw := preload("res://scripts/nl_bouw.gd"); const Oud := preload("res://scripts/nl_oudestad.gd"); const X := Vector3.RIGHT; const Y := Vector3.UP; const Z := Vector3.BACK
# naam: [plek x (plan), plek z, hoogte van de grond, hoogte van de snede, halve maat a, halve maat b, richting, steenkleur]
const T := preload("res://scripts/nl_torenplek.gd")
static func alle(ouder: Node3D, w) -> void:
	for n in T.T:
		var q: Array = T.T[n]; var b = Bw.Bouw.new(); _toren(b, n, q[3], q[4], q[5], q[2]); var k: Vector4 = q[7]
		var x = w._i(ouder, b.klaar(), Vector3(q[0] + 6000.0, 0, q[1]), q[6], {"steen": k, "pan_i": Vector4(.10, .105, .12, 1), "verf_i": Vector4(.05, .10, .08, 1)}); x.name = n
	var x = w._i(ouder, stadsbrug(), Vector3(7081.0, 0, -48.0), .609, {"steen": Vector4(.5, .5, .5, 1), "pan_i": Vector4(.1, .1, .1, 1), "verf_i": Vector4(.1, .1, .1, 1)}); x.name = "stadsbrug"
## De Stadsbrug: vier heftorens, elk met twee vergulde wielen en een grijs tegengewicht. Oorsprong: het midden van de brug.
static func stadsbrug() -> ArrayMesh:
	var b = Bw.Bouw.new()
	## De beweegbare overspanning heeft een stalen ligger onder het vlakke wegdek.
	b.doos("antraciet", Y * 6.3, Vector3(36.6, .9, 18.0))
	for z in [-7.8, 7.8]: b.doos("staal", Vector3(0, 5.65, z), Vector3(36.6, .5, .45))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Vector3(sx * 18.0, 0, -7.8 if sz < 0.0 else 9.5)
			## De voeten staan onder het dek. Twee zijstijlen laten een echte
			## loopdoorgang in de lengterichting van de stoep vrij.
			b.doos("beton", c + Y * 2.9, Vector3(3.0, 5.8, 3.1))
			for s in [-1.0, 1.0]: b.doos("wit", c + Z * s * 1.65 + Y * 12.9, Vector3(.75, 13.2, .55))
			for h in [10.5, 16.0, 19.2]: b.doos("wit", c + Y * h, Vector3(.85, .48, 3.9))
			b.doos("wit", c + Y * 19.1, Vector3(1.0, 1.25, 4.1))
			b.doos("staal", c + Z * sz * 1.55 + Y * 16.0, Vector3(1.8, 3.8, .9))
			b.doos("wit", c + Z * sz * 1.65 + Y * 18.0, Vector3(2.25, .75, 1.15))
			for s in [-1.0, 1.0]:
				var w: Vector3 = c + X * s * .9 + Y * 21.3
				b.ring("goud", w, Z, 1.25, .12, 22, 6)
				for i in 8: b.doos("goud", w, Vector3(2.3, .08, .08), Basis(Z, PI * i / 8.0))
				b.rond("goud", w - Z * .25, w + Z * .25, .25, .25, 12)
	## het brugwachtershuisje op de pier: een ronde witte toren met een glazen band
	var k := Vector3(18.0, 0, -18.0)
	b.doos("beton", k + Y * 2.8, Vector3(5.0, 5.6, 5.0))
	b.rond("wit", k + Y * 3.5, k + Y * 10.6, 1.65, 2.4, 12)
	b.rond("antraciet", k + Y * 10.6, k + Y * 12.6, 2.3, 2.45, 12)
	b.rond("helder", k + Y * 10.6, k + Y * 12.6, 2.46, 2.55, 12, false)
	for i in 12:
		var a := TAU * i / 12.0
		b.rond("wit", k + Vector3(cos(a) * 2.46, 10.6, sin(a) * 2.46), k + Vector3(cos(a) * 2.55, 12.6, sin(a) * 2.55), .045, .045, 6)
	b.rond("wit", k + Y * 12.6, k + Y * 13.0, 2.9, 2.9, 16)
	b.rond("zink", k + Y * 13.0, k + Y * 13.6, 2.95, 1.6, 16)
	return b.klaar()
static func _zijden(a: float, b: float) -> Array: return [[Z, X, b, a], [-Z, -X, b, a], [X, -Z, a, b], [-X, Z, a, b]]
static func _galm(b, no: Vector3, u: Vector3, af: float, y: float, br: float, h: float, x := 0.0) -> void:
	var c := no * (af + .02) + u * x + Y * (y + h * .5); var bs := Basis(u, Y, no); b.doos("zwart", c, Vector3(br, h, .10), bs)
	for i in int(h / .45): b.doos("dorpel", c + Y * (-h * .5 + .25 + i * .45) + no * .05, Vector3(br, .06, .16), bs * Basis(X, .5))
	for s in [-1.0, 1.0]: b.doos("betonlicht", c + u * s * (br * .5 + .12) + no * .05, Vector3(.24, h + .3, .22), bs); b.doos("betonlicht", c + u * s * br * .24 + Y * (h * .5 + br * .22) + no * .05, Vector3(br * .62, .22, .22), bs * Basis(Z, -s * .75))
static func _band(b, a: float, c: float, y: float, h := .4, uit := .25) -> void: b.doos("betonlicht", Y * y, Vector3(a * 2 + uit * 2, h, c * 2 + uit * 2))
static func _haan(b, y: float, h := 3.0) -> void: b.rond("staal", Y * y, Y * (y + h), .08, .03, 8); b.rond("knol", Y * (y + .5), Y * (y + .95), .22, .22, 12); b.doos("knol", Y * (y + h + .1), Vector3(.75, .42, .05)); b.doos("staal", Y * (y + h * .65), Vector3(1.1, .06, .06))
static func _toren(b, n: String, y: float, a: float, c: float, g: float) -> void:
	match n:
		"peperbus":      # achtkante lantaarn met een koepel als een strooibus
			_band(b, a, c, y, .7, .5); for q in _zijden(a, c): Oud._klok(b, q[0] * (q[2] + .05) + Y * (y - 5.2), q[0], 1.6); for s in [-2.1, 2.1]: _galm(b, q[0], q[1], q[2], y - 15.5, 1.7, 7.0, s); _galm(b, q[0], q[1], q[2], y - 28.0, 1.6, 6.0, s)
			for q in _zijden(a, c): b.doos("betonlicht", q[0] * (q[2] + .25) + Y * (y + 1.0), Vector3(q[3] * 2 + .8, .16, .22), Basis(q[1], Y, q[0])); for i in 9: b.doos("betonlicht", q[0] * (q[2] + .25) + q[1] * (-q[3] + q[3] * 2 * i / 8.0) + Y * (y + .6), Vector3(.18, .8, .18))
			var r := minf(a, c) * .84; Oud._acht(b, "steen", Y * y, r, 11.0)
			for i in 8: var h := TAU * i / 8 + PI / 4; var no := Vector3(cos(h), 0, sin(h)); _galm(b, no, Y.cross(no), r * .925, y + 2.2, 1.7, 6.2)
			Oud._acht(b, "betonlicht", Y * (y + 11.0), r + .5, .6); var rr := [r + .15, r + .45, r + .2, r * .86, r * .62, r * .36, r * .26]
			for i in 6: Oud._acht(b, "zink", Y * (y + 11.6 + i * 1.25), rr[i], 1.25, rr[i + 1])
			var t := y + 19.1; for i in 8: var h := TAU * i / 8 + PI / 8; b.doos("wit", Vector3(cos(h) * r * .24, t + 1.3, sin(h) * r * .24), Vector3(.2, 2.6, .2))
			Oud._acht(b, "zink", Y * (t + 2.6), r * .34, .9, r * .30); Oud._acht(b, "zink", Y * (t + 3.5), r * .30, 1.3, .15); _haan(b, t + 4.7)
		"poort":      # twee dikke torens aan de buitenkant, een traptoren aan de stadskant, een hoog dak met een klokkentorentje
			var m := Vector3(-1.85, 0, -.95); var hx := 5.15; var hz := 5.6; var kl := y + 9.8
			b.doos("betonlicht", m + Y * (y + .1), Vector3(hx * 2 + .7, .5, hz * 2 + .7)); b.doos("betonlicht", m + Y * (y - 6.4), Vector3(hx * 2 + .3, .35, hz * 2 + .3))
			for q in [[Z, X, hz, hx], [-Z, -X, hz, hx], [X, -Z, hx, hz], [-X, Z, hx, hz]]:
				for i in 6: b.doos("steen", m + q[0] * (q[2] + .12) + q[1] * (-q[3] + q[3] * 2 * (i + .5) / 6.0) + Y * (y + .9), Vector3(.85, 1.2, .4), Basis(q[1], Y, q[0]))
			var n0 := Vector2(hx - .5, hz - .5); var t := Vector2(1.5, 1.2); var d0 := m + Y * (y + .3)
			for q in [[Vector3(-n0.x, 0, n0.y), Vector3(n0.x, 0, n0.y), Vector3(t.x, 9.6, t.y), Vector3(-t.x, 9.6, t.y)], [Vector3(n0.x, 0, -n0.y), Vector3(-n0.x, 0, -n0.y), Vector3(-t.x, 9.6, -t.y), Vector3(t.x, 9.6, -t.y)], [Vector3(n0.x, 0, n0.y), Vector3(n0.x, 0, -n0.y), Vector3(t.x, 9.6, -t.y), Vector3(t.x, 9.6, t.y)], [Vector3(-n0.x, 0, -n0.y), Vector3(-n0.x, 0, n0.y), Vector3(-t.x, 9.6, t.y), Vector3(-t.x, 9.6, -t.y)]]: b.dakvlak("pan", d0 + q[0], d0 + q[1], d0 + q[2], d0 + q[3])
			for q in [[-6.75, 4.45, 2.95, 0.0, 11.5], [3.05, 4.45, 2.95, 0.0, 11.5], [-5.95, -5.75, 1.45, 8.0, 7.0], [1.6, -6.3, 1.15, 2.6, 5.5]]:
				var p := Vector3(q[0], 0, q[1]); var r: float = q[2]; var y1: float = y + q[3]
				if q[3] > 0.0: Oud._acht(b, "steen", p + Y * (y - 7.0), r, 7.0 + q[3])
				Oud._acht(b, "betonlicht", p + Y * y1, r + .22, .45); Oud._acht(b, "steen", p + Y * (y1 + .45), r + .12, 1.3); Oud._acht(b, "betonlicht", p + Y * (y1 + 1.75), r + .3, .25); Oud._spits(b, "pan", p + Y * (y1 + 2.0), r + .25, q[4]); b.rond("staal", p + Y * (y1 + 1.8 + q[4]), p + Y * (y1 + 3.6 + q[4]), .05, .02, 6); b.rond("knol", p + Y * (y1 + 2.2 + q[4]), p + Y * (y1 + 2.55 + q[4]), .17, .17, 10)
				for i in 4: var h := TAU * i / 4 + .3; b.doos("zwart", p + Vector3(cos(h), 0, sin(h)) * r * .97 + Y * (y - 3.2), Vector3(.22, 1.7, .34), Basis(Y, -h)); b.doos("zwart", p + Vector3(cos(h + .8), 0, sin(h + .8)) * r * .97 + Y * (y - 9.5), Vector3(.22, 1.7, .34), Basis(Y, -h - .8))
			Oud._acht(b, "betonlicht", m + Y * (kl - .5), 1.75, 3.4); for q in _zijden(1.62, 1.62): Oud._klok(b, m + q[0] * 1.66 + Y * (kl + 1.4), q[0], .95)
			for i in 8: var h := TAU * i / 8 + PI / 8; b.doos("wit", m + Vector3(cos(h) * 1.25, kl + 3.9, sin(h) * 1.25), Vector3(.2, 2.0, .2))
			Oud._acht(b, "zink", m + Y * (kl + 4.9), 1.75, .5, 1.3); Oud._spits(b, "zink", m + Y * (kl + 5.4), 1.3, 4.6); b.rond("staal", m + Y * (kl + 9.8), m + Y * (kl + 11.6), .06, .02, 8); b.doos("knol", m + Y * (kl + 11.6), Vector3(.7, .4, .05))
			for s in [1.0, -1.0]:      # de doorgang aan beide kanten, dicht: hij is al jaren van iemand anders
				var no: Vector3 = Z * s; var u: Vector3 = X * s; var c0 := m + no * (hz + .06); var bs := Basis(u, Y, no); b.doos("zwart", c0 + Y * (g + 2.3), Vector3(3.6, 4.6, .16), bs)
				for i in 9: var h := PI * (i + .5) / 9.0; b.doos("betonlicht", c0 + u * cos(h) * 1.98 + Y * (g + 4.5 + sin(h) * 1.98) + no * .06, Vector3(.42, .74, .34), bs * Basis(Z, h)); b.doos("zwart", c0 + u * cos(h) * .9 + Y * (g + 4.5 + sin(h) * .9), Vector3(1.8, .74, .15), bs * Basis(Z, h))
				for k in [-1.0, 1.0]: b.doos("betonlicht", c0 + u * k * 1.98 + Y * (g + 2.2) + no * .06, Vector3(.42, 4.5, .34), bs)
				for x in [-2.6, 0.0, 2.6] if s < 0 else [0.0]: _galm(b, no, u, hz + .06 + m.z * s, y - 5.4, 1.0, 3.4, x + m.x * s); _galm(b, no, u, hz + .06 + m.z * s, y - 12.8, 1.0, 3.8, x + m.x * s)
				Oud._klok(b, c0 + Y * (y - .9), no, 1.0)
		"bovenkerk":      # vierkant, een stenen balustrade, een achtkant en een scherpe spits
			for q in _zijden(a, c): for s in [-1.9, 1.9]: _galm(b, q[0], q[1], q[2], y - 9.5, 1.5, 7.2, s); _galm(b, q[0], q[1], q[2], y - 21.5, 1.4, 6.6, s)
			for q in _zijden(a, c): Oud._klok(b, q[0] * (q[2] + .06) + Y * (y - 11.6), q[0], 1.5)
			_band(b, a, c, y, .6, .5); _band(b, a, c, y - 10.6 - 3.2, .4, .2); for sx in [-1, 1]: for sz in [-1, 1]: b.doos("betonlicht", Vector3(sx * a, y + 1.6, sz * c), Vector3(.9, 3.4, .9)); Oud._spits(b, "betonlicht", Vector3(sx * a, y + 3.3, sz * c), .7, 2.6, 4, PI / 4)
			for q in _zijden(a, c): b.doos("betonlicht", q[0] * (q[2] + .1) + Y * (y + 1.3), Vector3(q[3] * 2, .18, .26), Basis(q[1], Y, q[0])); for i in 11: b.doos("betonlicht", q[0] * (q[2] + .1) + q[1] * (-q[3] + q[3] * 2 * (i + .5) / 11.0) + Y * (y + .75), Vector3(.16, 1.0, .16))
			var r := minf(a, c) * .74; Oud._acht(b, "steen", Y * y, r, 6.2); for i in 8: var h := TAU * i / 8 + PI / 4; var no := Vector3(cos(h), 0, sin(h)); _galm(b, no, Y.cross(no), r * .925, y + 1.2, 1.1, 3.6)
			Oud._acht(b, "betonlicht", Y * (y + 6.2), r + .3, .4); Oud._spits(b, "zink", Y * (y + 6.6), r + .1, 14.5); _haan(b, y + 20.8, 2.4)
		"nieuwe":      # houten lantaarn in lagen, met een ui en een omgang. In het echt hing er ooit een koe aan
			for q in _zijden(a, c): Oud._klok(b, q[0] * (q[2] + .06) + Y * (y - 2.6), q[0], 1.35); for s in [-1.4, 1.4]: _galm(b, q[0], q[1], q[2], y - 10.5, 1.2, 4.6, s)
			_band(b, a, c, y, .6, .6); for q in _zijden(a, c): b.doos("wit", q[0] * (q[2] + .4) + Y * (y + 1.2), Vector3(q[3] * 2 + 1, .14, .14), Basis(q[1], Y, q[0])); for i in 13: b.doos("wit", q[0] * (q[2] + .4) + q[1] * (-q[3] + q[3] * 2 * i / 12.0) + Y * (y + .75), Vector3(.10, .9, .10))
			var r := minf(a, c) * .72; Oud._acht(b, "betonlicht", Y * y, r, 6.5); for i in 8: var h := TAU * i / 8 + PI / 4; var no := Vector3(cos(h), 0, sin(h)); b.doos("zwart", no * r * .93 + Y * (y + 3.4), Vector3(1.4, 4.2, .1), Basis(Y.cross(no), Y, no))
			Oud._acht(b, "zink", Y * (y + 6.5), r + .4, 1.4, r * .72); for i in 8: var h := TAU * i / 8 + PI / 8; b.doos("wit", Vector3(cos(h) * r * .62, y + 10.1, sin(h) * r * .62), Vector3(.3, 4.4, .3))
			b.rond("knol", Y * (y + 8.8), Y * (y + 9.9), .85, .55, 16); Oud._acht(b, "zink", Y * (y + 12.3), r * .74, .4); var rr := [r * .7, r * .86, r * .8, r * .5, r * .22, .12]; for i in 5: Oud._acht(b, "zink", Y * (y + 12.7 + i * 1.1), rr[i], 1.1, rr[i + 1])
			_haan(b, y + 18.0, 3.4)
		"dorp":
			for q in _zijden(a, c): _galm(b, q[0], q[1], q[2], y - 4.6, 1.5, 2.8)
			_band(b, a, c, y, .35, .3); Oud._spits(b, "pan", Y * (y + .15), sqrt(2.0) * minf(a, c) + .45, 9.5, 4, PI / 4); _haan(b, y + 9.3, 1.7)
		"buiten":
			for q in _zijden(a, c): for s in [-2.0, 2.0]: _galm(b, q[0], q[1], q[2], y - 9.0, 1.5, 6.0, s)
			_band(b, a, c, y, .5, .3); var r := sqrt(2.0) * minf(a, c); Oud._spits(b, "pan", Y * y, r + .2, 9.0, 4, PI / 4); Oud._acht(b, "zink", Y * (y + 7.2), 1.5, 2.6, 1.3); Oud._spits(b, "zink", Y * (y + 9.8), 1.5, 4.0); _haan(b, y + 13.6, 2.2)
