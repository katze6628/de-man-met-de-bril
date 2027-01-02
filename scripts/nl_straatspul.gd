extends RefCounted
## Wat er in het echt ook staat: bankjes, prullenbakken, paaltjes, speeltoestellen, hekken, muurtjes, rails, goten en struiken.
const X := Vector3.RIGHT; const Y := Vector3.UP; const Z := Vector3.BACK
const NAMEN := ["bank", "afvalbak", "picknick", "speel", "paaltje", "zuil", "brievenbus", "vlag", "bloembak", "kunst", "container", "stoplicht", "bovenleiding", "fontein", "stijl", "struik", "schoorsteen", "lijst", "muurtje", "hekwerk", "brughek", "scherm", "rails", "slagboom", "halte"]
static func bouw(b, n: String, v: int) -> void:
	match n:
		"bank":
			for i in 4: b.doos("hout", Vector3(0, .46, -.16 + i * .115), Vector3(1.8, .04, .095))
			for i in 3: b.doos("hout", Vector3(0, .62 + i * .13, -.25 - i * .035), Vector3(1.8, .095, .035), Basis(X, -.22))
			for s in [-.7, .7]: b.doos("antraciet", Vector3(s, .22, 0), Vector3(.06, .44, .42)); b.doos("antraciet", Vector3(s, .68, -.31), Vector3(.05, .52, .04), Basis(X, -.22))
		"afvalbak": b.rond("mast", Vector3(0, 0, 0), Vector3(0, 1.0, 0), .03, .03, 8); b.doos("loofdonker" if v == 1 else "antraciet", Vector3(0, .72, .20), Vector3(.40, .62, .36)); b.doos("zwart", Vector3(0, .93, .385), Vector3(.26, .10, .01))
		"picknick":
			b.doos("hout", Vector3(0, .76, 0), Vector3(1.8, .05, .75))
			for s in [-1, 1]: b.doos("hout", Vector3(0, .45, s * .70), Vector3(1.8, .05, .27)); b.doos("hout", Vector3(s * .65, .38, 0), Vector3(.08, .76, .10)); b.doos("hout", Vector3(s * .65, .42, 0), Vector3(.07, .08, 1.5))
		"speel":
			match v:
				0:      # wipkip, met een blik alsof hij alles heeft gezien
					b.rond("staal", Vector3.ZERO, Vector3(0, .42, 0), .07, .07, 10); b.doos("deksel", Vector3(0, .62, 0), Vector3(.10, .42, .85)); b.doos("rood", Vector3(0, .95, -.38), Vector3(.10, .42, .24), Basis(X, .3)); b.doos("knol", Vector3(0, 1.03, -.55), Vector3(.06, .08, .16)); b.doos("zwart", Vector3(0, .86, .12), Vector3(.28, .05, .30)); b.rond("staal", Vector3(-.22, 1.0, -.25), Vector3(.22, 1.0, -.25), .015, .015, 8)
				1:      # glijbaan
					for s in [-.35, .35]: b.rond("staal", Vector3(s, 0, -1.1), Vector3(s, 2.4, -.9), .03, .03, 8); b.doos("staal", Vector3(s * .9, 1.0, .55), Vector3(.04, .16, 3.0), Basis(X, .55))
					for i in 6: b.rond("staal", Vector3(-.35, .28 + i * .27, -1.08 + i * .02), Vector3(.35, .28 + i * .27, -1.08 + i * .02), .018, .018, 6)
					b.doos("staal", Vector3(0, .95, .55), Vector3(.62, .02, 3.0), Basis(X, .55)); b.doos("rood", Vector3(0, 1.72, -.82), Vector3(.72, .05, .4))
				_:      # schommel
					for s in [-1.5, 1.5]: for e in [-.8, .8]: b.rond("mast", Vector3(s, 0, e), Vector3(s, 2.3, 0), .04, .04, 8)
					b.rond("mast", Vector3(-1.6, 2.3, 0), Vector3(1.6, 2.3, 0), .045, .045, 8)
					for s in [-.6, .6]: b.doos("rubber", Vector3(s, .5, 0), Vector3(.45, .04, .2)); for e in [-.2, .2]: b.rond("staal", Vector3(s + e, .5, 0), Vector3(s + e, 2.28, 0), .008, .008, 5, false)
		"paaltje": b.rond("antraciet", Vector3.ZERO, Vector3(0, .92, 0), .055, .055, 10); b.rond("wit", Vector3(0, .74, 0), Vector3(0, .82, 0), .058, .058, 10, false); b.rond("rood", Vector3(0, .60, 0), Vector3(0, .68, 0), .058, .058, 10, false)
		"zuil": b.rond("mast", Vector3.ZERO, Vector3(0, 3.0, 0), .60, .60, 24); b.rond("antraciet", Vector3(0, 3.0, 0), Vector3(0, 3.2, 0), .70, .62, 24); b.rond("creme", Vector3(0, .5, 0), Vector3(0, 2.8, 0), .612, .612, 24, false)
		"brievenbus": b.doos("antraciet", Vector3(0, .28, 0), Vector3(.10, .56, .10)); b.doos("rood", Vector3(0, .95, 0), Vector3(.86, .82, .42)); b.doos("zwart", Vector3(0, 1.16, .212), Vector3(.62, .04, .01))
		"vlag": b.rond("wit", Vector3.ZERO, Vector3(0, 7.5, 0), .06, .035, 10); b.rond("knol", Vector3(0, 7.5, 0), Vector3(0, 7.6, 0), .05, .05, 8)
		"bloembak":
			b.doos("betonlicht", Vector3(0, .28, 0), Vector3(1.1, .56, 1.1)); var r := RandomNumberGenerator.new(); r.seed = 4
			for i in 90: _blad(b, "haag", r, Vector3(r.randf_range(-.48, .48), r.randf_range(.5, .95), r.randf_range(-.48, .48)), .09)
		"kunst":      # niemand weet wat het voorstelt, de gemeente ook niet
			b.doos("betonlicht", Vector3(0, .3, 0), Vector3(1.0, .6, 1.0)); b.rond("staal", Vector3(0, .6, 0), Vector3(.5, 2.1, .1), .16, .10, 12); b.ring("staal", Vector3(.1, 2.0, 0), Vector3(.3, .2, 1).normalized(), .72, .11, 26, 8); b.doos("staal", Vector3(-.45, 1.4, .1), Vector3(.12, 1.7, .12), Basis(Z, .5))
		"container": b.doos("deksel", Vector3(0, .62, 0), Vector3(1.4, 1.24, 1.1)); b.doos("antraciet", Vector3(0, 1.28, 0), Vector3(1.46, .08, 1.16)); b.doos("zwart", Vector3(0, 1.0, .555), Vector3(.5, .18, .01))
		"stoplicht":
			b.rond("mast", Vector3.ZERO, Vector3(0, 3.2, 0), .06, .05, 10); b.doos("zwart", Vector3(0, 2.75, .12), Vector3(.30, .92, .16))
			for i in 3: b.rond(["loofdonker", "knol", "rood"][i], Vector3(0, 2.46 + i * .29, .20), Vector3(0, 2.46 + i * .29, .215), .10, .10, 14)
		"bovenleiding": b.rond("mast", Vector3.ZERO, Vector3(0, 7.2, 0), .12, .09, 10); b.doos("mast", Vector3(0, 6.4, 1.6), Vector3(.07, .07, 3.2)); b.rond("mast", Vector3(0, 7.1, 0), Vector3(0, 6.45, 3.0), .02, .02, 6)
		"fontein": b.rond("betonlicht", Vector3.ZERO, Vector3(0, .5, 0), 1.7, 1.7, 26); b.rond("water", Vector3(0, .50, 0), Vector3(0, .505, 0), 1.5, 1.5, 24); b.rond("betonlicht", Vector3(0, .4, 0), Vector3(0, 1.5, 0), .18, .12, 12); b.rond("betonlicht", Vector3(0, 1.4, 0), Vector3(0, 1.55, 0), .25, .6, 18)
		"stijl": b.doos("hout", Vector3(0, .5, 0), Vector3(.10, 1.0, .10))
		"struik":
			var r := RandomNumberGenerator.new(); r.seed = v * 31 + 3; var h: float = [.85, 1.15, .6][v]; var k: String = ["haag", "beuk", "haag"][v]
			for i in 7: b.rond("bast", Vector3.ZERO, Vector3(r.randf_range(-.35, .35), h * r.randf_range(.5, .85), r.randf_range(-.35, .35)), .012, .006, 4, false)
			for i in 230: var a := r.randf() * TAU; var d := sqrt(r.randf()) * .5; _blad(b, k, r, Vector3(cos(a) * d, h * (.12 + .88 * r.randf()) * (1.0 - d * .55), sin(a) * d), .065)
		"schoorsteen": b.doos("steen", Vector3(0, .1, 0), Vector3(.62, 1.6, .50)); b.doos("beton", Vector3(0, .93, 0), Vector3(.72, .07, .60)); for i in 2: b.rond("dorpel", Vector3(-.14 + i * .28, .9, 0), Vector3(-.14 + i * .28, 1.2, 0), .085, .075, 8)
		"lijst":      # een stuk van een meter langs de bovenrand van de gevel: goot, daklijst of windveer
			match v:
				0: b.doos("wit", Vector3(0, -.10, .13), Vector3(1, .17, .24)); b.doos("zink", Vector3(0, 0, .14), Vector3(1, .03, .28))
				1: b.doos("wit", Vector3(0, -.08, .04), Vector3(1, .26, .10)); b.doos("zink", Vector3(0, .06, .02), Vector3(1, .03, .16))
				2: b.doos("wit", Vector3(0, -.04, .05), Vector3(1, .17, .05))
		"muurtje": b.doos("steen", Vector3(.5, .55, 0), Vector3(1.0, 1.3, .22)); b.doos("betonlicht", Vector3(.5, 1.23, 0), Vector3(1.0, .06, .30))
		"hekwerk":
			for y in [.12, 1.0]: b.doos("antraciet", Vector3(.5, y, 0), Vector3(1.0, .035, .035))
			for i in 8: b.doos("antraciet", Vector3(.0625 + i * .125, .55, 0), Vector3(.014, .95, .014))
			b.doos("antraciet", Vector3(0, .53, 0), Vector3(.05, 1.08, .05))
		"brughek":
			## witte glazen leuning in plaats van de dichte zwarte spijlen op de Stadsbrug
			b.doos("helder", Vector3(.5, .61, 0), Vector3(.99, .85, .025))
			for y in [.12, 1.13]: b.doos("wit", Vector3(.5, y, 0), Vector3(1.0, .055, .065))
			b.doos("wit", Vector3(0, .58, 0), Vector3(.065, 1.16, .075))
		"scherm": b.doos("hout", Vector3(.5, 1.6, 0), Vector3(1.0, 3.2, .10)); b.doos("betonlicht", Vector3(0, 1.6, 0), Vector3(.12, 3.3, .16))
		"rails":
			for s in [-1, 1]: b.doos("staal", Vector3(.5, .14, s * .75), Vector3(1.0, .13, .07))
			for i in 2: b.doos("betonlicht", Vector3(.25 + i * .5, .03, 0), Vector3(.24, .10, 2.5))
		"slagboom": b.doos("mast", Vector3(0, .5, 0), Vector3(.3, 1.0, .3)); b.doos("wit", Vector3(1.6, .95, 0), Vector3(3.2, .09, .05)); for i in 4: b.doos("rood", Vector3(.6 + i * .75, .95, 0), Vector3(.36, .095, .055))
		"halte": b.rond("mast", Vector3.ZERO, Vector3(0, 2.6, 0), .03, .03, 8); b.doos("blauw", Vector3(0, 2.4, .04), Vector3(.45, .45, .03)); b.doos("creme", Vector3(0, 1.4, .05), Vector3(.32, .45, .03))
static func _blad(b, k: String, r: RandomNumberGenerator, p: Vector3, m: float) -> void:
	var n := Vector3(r.randf_range(-1, 1), r.randf_range(.1, 1), r.randf_range(-1, 1)).normalized(); var u := n.cross(Vector3(r.randf() - .5, r.randf() - .5, r.randf() - .5)).normalized() * m; var w := n.cross(u); b.vlak(k, p - u, p - w * .75, p + u, p + w * .75, n, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], u.normalized(), Vector2.ZERO, Color(r.randf_range(.45, 1.0), r.randf(), 0))
const LOS := {"bk": "bank", "af": "afvalbak:1", "pt": "picknick", "pa": "paaltje", "bo": "paaltje", "br": "brievenbus", "rz": "zuil", "ku": "kunst", "ft": "fontein", "vm": "vlag", "bb": "bloembak", "bm": "bovenleiding", "sb": "slagboom", "co": "container", "hp": "halte", "ka": "kast", "ab": "abri", "fr": "nietje"}
const BREED := {"bk": Vector3(.9, .5, .3), "pt": Vector3(.9, .7, .8), "rz": Vector3(.6, 3, .6), "ku": Vector3(.5, 2, .5), "ft": Vector3(1.7, .5, 1.7), "bb": Vector3(.55, .5, .55), "co": Vector3(.7, 1.2, .55), "ka": Vector3(.6, 1.1, .25), "br": Vector3(.43, 1.3, .2), "vr": Vector3(.06, 3, .06), "vm": Vector3(.06, 5, .06), "bm": Vector3(.12, 6, .12), "pa": Vector3(.055, .9, .055)}
static func zet(S, w, k: Vector2i, v: Dictionary, o: Dictionary, q: RandomNumberGenerator) -> void:
	for c in LOS:
		for a in o.get(c, []):
			if await w._adem(v): return
			var p: Vector3 = S._op(a[0], a[1], k); var yaw: float = a[2]; var B := Basis(Vector3.UP, yaw)
			if c == "fr": for i in 4: w._mm(v, "nietje", Transform3D(B, p + B * Vector3(-1.2 + i * .8, 0, 0)))
			else: w._mm(v, LOS[c], Transform3D(B, p))
			if BREED.has(c): var h: Vector3 = BREED[c]; var r := Vector3(absf(B.x.x) * h.x + absf(B.z.x) * h.z, 0, absf(B.x.z) * h.x + absf(B.z.z) * h.z); w._dicht(v, p - r, p + r + Vector3(0, h.y, 0))
	for a in o.get("sp", []): var p: Vector3 = S._op(a[0], a[1], k); w._mm(v, "speel:%d" % (absi(roundi(a[0] * 7.0 + a[1])) % 3), Transform3D(Basis(Vector3.UP, a[2]), p)); w._dicht(v, p - Vector3(.25, 0, .25), p + Vector3(.25, 1.0, .25))
	for a in o.get("pp", []): var p: Vector3 = S._op(a[0], a[1], k); w._mm(v, "stijl", Transform3D(Basis.from_scale(Vector3(1, a[2], 1)), p))
	for a in o.get("m", []): lijn(S, w, k, v, a, ["muurtje", "hekwerk", "scherm"][int(a[4])], 1.0)
	for a in o.get("k", []):      # leuning op de brug: op de hoogte van het dek
		var x := Vector3(a[0] - (k.x - 100) * 60.0, a[4] + S._brug_verschuif(a[0], a[1]), a[1] - k.y * 120.0); var y := Vector3(a[2] - (k.x - 100) * 60.0, a[5] + S._brug_verschuif(a[2], a[3]), a[3] - k.y * 120.0); var L := x.distance_to(y); var c := maxi(1, roundi(L)); var d := (y - x) / c
		for i in c:
			var p := x + d * i
			var b: Vector2 = S.brug_positie(p.x + (k.x - 100) * 60.0, p.z + k.y * 120.0)
			var op_brug := b.x > -135.0 and b.x < 105.0 and absf(b.y) < 14.0
			if op_brug:
				var dek: Vector2 = S.dek(p.x + (k.x - 100) * 60.0, p.z + k.y * 120.0)
				if dek.x > 0.0 and dek.x < 16.0: p.y = dek.y
			w._mm(v, "brughek" if op_brug else "hekwerk", Transform3D(Basis(d, Vector3.UP, d.normalized().cross(Vector3.UP).normalized()), p))
	for a in o.get("r", []): lijn(S, w, k, v, a, "rails", 1.0)
static func lijn(S, w, k: Vector2i, v: Dictionary, a: Array, n: String, maat: float) -> void:
	var x: Vector3 = S._op(a[0], a[1], k); var y: Vector3 = S._op(a[2], a[3], k); if a.size() > 5: x.y = a[4]; y.y = a[5]
	var L := x.distance_to(y); if L < .1: return
	var c := maxi(1, roundi(L / maat)); var d := (y - x) / c
	for i in c: w._mm(v, n, Transform3D(Basis(d / maat, Vector3.UP, d.normalized().cross(Vector3.UP).normalized()), x + d * i))
