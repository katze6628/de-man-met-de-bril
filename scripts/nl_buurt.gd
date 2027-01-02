extends Node3D
## Fietsers en voetgangers in de wijk. Fietsers volgen fietspaden en straten; hun zwaartepunt volgt de lijn en de wielen gaan daar
## net buitenom, zodat ze vanzelf eerst tegensturen, dan overhellen en bij lage snelheid gaan slingeren. Net als echt.
const Verkeer := preload("res://scripts/nl_verkeer.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const Fiets := preload("res://scripts/nl_fiets.gd"); const Mens := preload("res://scripts/nl_mens.gd"); const Bw := preload("res://scripts/nl_bouw.gd"); const F := preload("res://scripts/fighter.gd"); const M := preload("res://scripts/moves.gd")
const D := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
const RING := 16.3; const H := 1.05; const G := 9.81
class Fietser:
	var denk_t := 0.0
	var nid := 0; var baas := 0; var doel := {}; var zaad := 0      # samen spelen: nummer, wie hem uitrekent (0 = ik)
	var id := 0; var x; var pad: Dictionary; var plan: Array = []; var s := 0.0; var v := 0.0; var v0 := 4.4; var a := 0.0; var a_doel := 0.0; var f := Vector2.ZERO; var r := Vector2.ZERO; var fwd := Vector2(0, -1); var c := Vector2.ZERO
	var leun := 0.0; var uit := 0.0; var stuur := 0.0; var wijk := 0.0; var wijk_v := 0.0; var wijk_doel := 0.0; var wijk_z := 0.0; var wijk_vast := 0.0; var klok := 0.0; var fase := 0.0; var gear := 4.9; var uitrol := 0.0; var uitrol_t := 5.0; var sta := 0.0; var zit := 1.0; var af := 0.0; var denk := 0; var rem := false; var bel := 0.0; var belt := 0.0; var beleefd := true; var app := false; var app_t := 0.0; var kijk := 0.0; var h := 0.0; var u := PackedVector2Array(); var om_jebbe := false; var trapt := true; var voorgaan := false; var tik: AudioStreamPlayer3D; var stil := 0.0; var hf := 0.0; var hr := 0.0; var teller := 0; var schuin := 0.0; var tel_t := 0.0
class Loper:
	var nid := 0; var baas := 0; var doel := {}
	var id := 0; var mens; var n: Node3D; var punten: PackedVector2Array; var i := 0; var plan := {}; var p := Vector2.ZERO; var v := 0.0; var v0 := 1.3; var dir := Vector2(0, -1); var fase := randf(); var loop := 0.0; var af := 0.0; var k: Vector2i; var sx := 1; var sz := 1; var kant := 0; var wacht := 0.0; var over := false; var opzij := 0.0; var kijk := 0.0; var h := 0.0; var soort := ""; var hond; var plu: Node3D; var klok := randf() * 20.0; var gang := "loop"; var teller := 0; var u := PackedVector2Array(); var vast := false; var voorgaan := false; var deel := {}; var stil := 0.0; var stop_t := 0.0; var bezig := 20.0; var dt_ := 0.0
const Stem := preload("res://scripts/nl_stem.gd"); var praat_t := 3.0; const Slacht := preload("res://scripts/nl_slachtoffer.gd"); const Botsen := preload("res://scripts/nl_botsen.gd")
var slacht: Array = []; var wrakken: Array = []; var sfx; var gevallen := Callable()
var fietsers: Array = []; var lopers: Array = []; var wereld; var jebbe; var verkeer; var kijk: Camera3D; var r := RandomNumberGenerator.new(); var paden := {}; var teller := 0; var klok := 0.0; var nat := 0.0; var aantal_f := 8; var aantal_l := 8; var id := 0; var g_bel; var g_tik; var geraakt := Callable(); var dichtbij: Array = []; var volgorde: Array = []
var stoplicht = null
func start(w, j, c: Camera3D, vk) -> void:
	zoek.start(self); wereld = w; jebbe = j; kijk = c; verkeer = vk; vk.buurt = self; w.buurt = self; r.randomize(); g_bel = load("res://assets/geluid/bel.res"); g_tik = load("res://assets/geluid/ratel.res"); volgorde = Mens.LOPERS.duplicate(); volgorde.shuffle(); vul()
func vul() -> void:
	for i in 500:
		if fietsers.size() < aantal_f: _nieuwe_fietser(true)
	for i in 300:
		if lopers.filter(func(q): return not q.vast).size() < aantal_l: _nieuwe_loper(true)
var schuld      # nl_schuld: wie er niet meer is
func _naam() -> String:
	var vol := volgorde.size()
	for i in vol:
		var n: String = volgorde.pop_front(); volgorde.push_back(n)
		if _kan(n) and not lopers.any(func(q): return q.mens.naam == n) and (i > vol / 2 or not fietsers.any(func(q): return q.x.mens.naam == n)): return n
	if druk < .5: return ""
	for i in vol:      # overdag mag een gezicht vaker voorkomen, maar niet van iemand die nu zelf op straat of thuis is
		var n: String = volgorde.pop_front(); volgorde.push_back(n)
		if _kan(n) and not lopers.any(func(q): return q.mens.naam == n and q.af < 70.0): return n
	return ""
var achterin := {}      # wie er nu ergens in een kofferbak ligt, loopt niet ook op straat
func _kan(n: String) -> bool: return not achterin.has(n) and (schuld == null or schuld.leeft(n)) and (leven == null or not leven.WIE.has(n) or leven.vrij(n) or leven.deuren.is_empty())
func _vol() -> float: return schuld.aantal() if schuld else 1.0      # elke dode maakt de straat leger
# ------------------------------------------------------------------ fietspaden
static func rechts(d: int) -> Vector2: return D[(d + 1) % 4]
static func naast(st: String) -> float: return {"weg": 7.7, "hoofd": 6.25, "laan": 6.25, "bedrijf": 2.3}.get(st, 1.72)
static func zone(k: Vector2i) -> float: return 21.0 if Verkeer.ring(k) else 14.0
static func _pad(p0: PackedVector2Array, glad: int) -> Dictionary:
	var cum := [0.0]
	for i in range(1, p0.size()): cum.append(cum[i - 1] + p0[i].distance_to(p0[i - 1]))
	var L: float = cum[-1]; var n := maxi(4, int(ceil(L / .25))); var p := PackedVector2Array(); var j := 0
	for i in n + 1:
		var x := L * i / n
		while j < cum.size() - 2 and cum[j + 1] < x: j += 1
		p.append(p0[j].lerp(p0[j + 1], clampf((x - cum[j]) / maxf(cum[j + 1] - cum[j], .0001), 0, 1)))
	for k in glad:
		var q := p.duplicate()
		for i in range(2, n - 1): q[i] = p[i] * .5 + (p[i - 1] + p[i + 1]) * .25
		p = q
	var ka := PackedFloat32Array(); ka.resize(n + 1); var st := 0.0
	for i in range(1, n + 1): st += p[i].distance_to(p[i - 1])
	L = st; st = L / n
	for i in range(2, n - 1): ka[i] = (p[i] - p[i - 2]).angle_to(p[i + 2] - p[i]) / maxf(.05, (p[i + 2] - p[i - 2]).length() * .5)
	for q in 3:
		var kb := ka.duplicate()
		for i in range(1, n): kb[i] = ka[i] * .5 + (ka[i - 1] + ka[i + 1]) * .25
		ka = kb
	return {"p": p, "k": ka, "L": L, "st": st}
func baan(k: Vector2i, d: int) -> Dictionary:
	if k.x >= 200000: return Wereld.Kaartdata.B.fbaan(k, d, self)
	var key := Vector4i(k.x, k.y, d, -1)
	if not paden.has(key):
		var st := Verkeer.straat(k, d); var o := rechts(d) * naast(st); var b := Verkeer.buur(k, d); var q := _pad(PackedVector2Array([Verkeer.plek(k) + D[d] * zone(k) + o, Verkeer.plek(b) - D[d] * zone(b) + o]), 0); q.merge({"van": k, "naar": b, "d": d, "knoop": false, "st_": st}); paden[key] = q
	return paden[key]
func kruising(k: Vector2i, d: int, e: int) -> Dictionary:
	if k.x >= 200000: return Wereld.Kaartdata.B.fkruising(k, d, e, self)
	var key := Vector4i(k.x, k.y, d, e)
	if paden.has(key): return paden[key]
	var c := Verkeer.plek(k); var a := naast(Verkeer.straat(k, (d + 2) % 4)); var b := naast(Verkeer.straat(k, e)); var o0 := rechts(d) * a; var o1 := rechts(e) * b; var pt := PackedVector2Array(); var q: Dictionary; var z := zone(k)
	pt.append(c - D[d] * z + o0)
	if Verkeer.ring(k):
		var q0: Vector2 = -D[d] * sqrt(RING * RING - a * a) + o0; var q1: Vector2 = D[e] * sqrt(RING * RING - b * b) + o1; var sw := fposmod(q0.angle() - q1.angle(), TAU); var n := int(ceil(sw / .05))
		for i in n + 1: pt.append(c + Vector2.from_angle(q0.angle() - sw * i / n) * RING)
		pt.append(c + D[e] * z + o1); q = _pad(pt, 26)
	elif d == e: pt.append(c + D[e] * z + o1); q = _pad(pt, 6)
	else:
		var K := o0 + o1; var R := 2.5 if posmod(e - d, 4) == 1 else 3.0; var m: Vector2 = K - D[d] * R + D[e] * R
		for i in 9: pt.append(c + m + Vector2.from_angle(lerp_angle((-D[e]).angle(), D[d].angle(), i / 8.0)) * R)
		pt.append(c + D[e] * z + o1); q = _pad(pt, 10)
	# waar steekt deze lijn de rijbaan over?
	var stop := -1.0; var over := Vector2.ZERO
	if not Verkeer.ring(k):
		for i in q.p.size():
			if absf(q.p[i].y - c.y) < 4.3:
				if stop < 0: stop = i * q.st
				over = q.p[i]
	q.merge({"van": k, "naar": k, "d": d, "e": e, "knoop": true, "stop": stop, "over": over}); paden[key] = q; return q
func _verder(w: Fietser) -> void:
	while w.plan.size() < 3:
		var l: Dictionary = w.plan[-1] if w.plan.size() else w.pad
		if l.knoop: w.plan.append(baan(l.van, l.e)); continue
		if l.naar.x >= 200000: w.plan.append(kruising(l.naar, l.da, Wereld.Kaartdata.B.fkeus(l, r))); continue
		var k: Vector2i = l.naar; var keus := []; var som := 0.0
		for e in 4:
			if e == (l.d + 2) % 4 or not Verkeer.arm(k, e): continue
			var g := 1.0
			if not Verkeer.ring(k): g = (2.4 if e == l.d else 1.0) if e % 2 == 1 else .7
			keus.append([e, g]); som += g
		var x := r.randf() * som
		for q in keus:
			x -= q[1]
			if x <= 0 or q == keus[-1]: w.plan.append(kruising(k, l.d, q[0])); break
# ------------------------------------------------------------------ komen en gaan
func _goede_plek(q: Vector2, begin: bool) -> bool:
	var p := Vector2(jebbe.position.x, jebbe.position.z); var af := q.distance_to(p)
	if af < (9.0 if begin else 45.0) or af > 118.0 or not wereld.vakken.has(Vector2i(roundi(q.x / 60.0), roundi(q.y / 120.0))): return false
	if not begin and af < 105.0 and kijk.is_position_in_frustum(Vector3(q.x, 1, q.y)) and verkeer._zicht(q): return false
	for w in fietsers: if w.f.distance_to(q) < 7.0: return false
	for w in lopers: if w.p.distance_to(q) < 3.0: return false
	for w in verkeer.wagens: if w.midden().distance_to(q) < 7.0: return false
	return true
func _nieuwe_fietser(begin := false) -> bool:
	var p := Vector2(jebbe.position.x, jebbe.position.z); var k := Vector2i(roundi(p.x / 60.0) + r.randi_range(-2, 2), floori(p.y / 120.0) + r.randi_range(-1, 1)); var d := r.randi() % 4
	if p.x > 3870.0:
		var q_: Array = Wereld.Kaartdata.laad().fstrook(p, r); if q_.is_empty(): return false
		k = q_[0]; d = q_[1]
	elif not Verkeer.arm(k, d): return false
	if _vol() <= 0.0: return false
	var b := baan(k, d); if b.L < 8.0: return false
	var ri_: Vector2 = D[d] if p.x < 3870.0 else Vector2.ZERO; var s: float = int(r.randf_range(2.0, b.L - 4.0) / b.st) * b.st; var i_ := int(s / b.st + .5); var q: Vector2 = b.p[i_]; if p.x > 3870.0: ri_ = (b.p[mini(i_ + 1, b.p.size() - 1)] - b.p[maxi(i_ - 1, 0)]).normalized()
	if not _goede_plek(q, begin): return false
	var n := _naam()
	if n == "": return false
	var w := maak_fietser(n, r.randi() & 0x7fffffff); w.v0 = {"truus": 3.8, "henk": 4.0, "daan": 5.5, "sanne": 5.0}.get(n, 4.4) * r.randf_range(.92, 1.1); w.pad = b; w.s = s; w.v = w.v0 * .9; w.c = q; w.f = q; w.fwd = ri_; w.r = q - ri_ * Fiets.BASIS; w.beleefd = r.randf() < .7; w.app = n in ["mei", "daan", "sanne", "naomi"] and r.randf() < .45; w.app_t = r.randf_range(2, 9); w.fase = r.randf() * TAU; w.klok = r.randf() * 50; w.uitrol_t = r.randf_range(2, 10); w.x.trap = r.randf() * TAU
	_verder(w); fietsers.append(w); w.hf = Wereld.hoogte(Vector3(w.f.x, 0, w.f.y)); w.hr = w.hf; _zet_fiets(w, .016); return true
func maak_fietser(n: String, zaad: int) -> Fietser:
	var w := Fietser.new(); id += 1; w.id = id; w.teller = id; w.denk = id % 6; w.denk_t = w.denk * .0167; w.zaad = zaad; w.x = Fiets.new(); add_child(w.x); w.x.maak(n, zaad); w.x.set_meta("naam", n); w.x.set_meta("zaad", zaad)
	w.tik = AudioStreamPlayer3D.new(); w.tik.stream = g_tik; w.tik.unit_size = 2.0; w.tik.max_distance = 22; w.tik.volume_db = -60; w.tik.bus = "Omgeving"; w.x.add_child(w.tik); w.tik.play(r.randf()); return w
var bn      # nl_buurtnet: dezelfde mensen bij de andere speler
func _blijft(p: Vector2) -> bool: return bn != null and bn.ander_bij(p, 100.0)      # de andere speler staat er nog bij
func _weg(w) -> void:
	if w is Fietser: w.x.queue_free(); fietsers.erase(w)
	else: w.n.queue_free(); lopers.erase(w)
# ------------------------------------------------------------------ elk beeld
var nieuw_t := 0.0
func tik(dt: float) -> void:
	if dt <= 0: return
	klok += dt; teller += 1; var jp := Vector2(jebbe.position.x, jebbe.position.z); dichtbij.clear()
	geweld_t = maxf(0.0, geweld_t - dt); _aanrijdingen(); _slachtoffers(dt)
	for w in fietsers.duplicate():
		w.af = w.f.distance_to(jp)
		if w.baas != 0: bn.fietser(w, dt); _zet_fiets(w, dt); if w.af < 6.0: dichtbij.append(w)
		if w.baas != 0: continue
		if (w.af > 150.0 or not wereld.vakken.has(Vector2i(roundi(w.f.x / 60.0), roundi(w.f.y / 120.0))) or (w.stil > 40.0 and w.af > 30.0 and not kijk.is_position_in_frustum(Vector3(w.f.x, 1, w.f.y)))) and not _blijft(w.f): _weg(w); continue
		w.denk_t -= dt
		if w.denk_t <= 0.0: w.denk_t = maxf(w.denk_t + .1, 0.0); _denk_fiets(w)      # tien keer per seconde, hoe snel het beeld ook is
		_rij_fiets(w, dt); _zet_fiets(w, dt)
		if w.af < 6.0: dichtbij.append(w)
		if w.v > 1.4 and w.af < 1.6 and jebbe and not verkeer.rijdt and not jebbe.ligt():      # te laat gezien: stuurt in zijn heup
			var q := Geometry2D.get_closest_point_to_segment(jp, w.r, w.f + w.fwd * .34)
			if q.distance_to(jp) < .52 and (jp - w.c).dot(w.fwd) > .25: var dr := Vector3(w.fwd.x, 0, w.fwd.y); jebbe.vel += dr * w.v * .45; jebbe.stoot(dr, clampf(w.v * .12, .2, .6), true); w.v *= .25; w.a = -3.0; w.sta = .01; _bel(w)
	for w in lopers.duplicate():
		w.af = w.p.distance_to(jp)
		if w.deel.has("film"): continue      # speelt net een scene: niet doorlopen en niet opruimen
		if w.baas != 0: bn.loper(w, dt); if w.af < 6.0: dichtbij.append(w)
		if w.baas != 0: continue
		if (w.af > (125.0 if not w.vast else 95.0) or w.p.x < 14000.0 and not wereld.vakken.has(Vector2i(roundi(w.p.x / 60.0), roundi(w.p.y / 120.0)))) and not (_blijft(w.p) and not w.vast): _weg(w); continue
		_loop(w, dt)
		if not w.vast and w.af < 50.0 and w.v < .3 and (teller + w.id) % 4 == 0 and stil_auto().size():      # wie stilstaat terwijl er langzaam een auto tegenaan rolt, stapt opzij
			var u := stap(w.p, w.p, .20, false); if u.distance_to(w.p) > .02: w.p = u; w.n.position.x = u.x; w.n.position.z = u.y
		if w.af < 6.0: dichtbij.append(w)
	zoek.tik()
	_praten(dt)
	var nf := 0; var eigen_f = null
	for w in fietsers: nf += 1 if w.af < 150.0 else 0; if w.baas == 0: eigen_f = w
	if nf < ceili(aantal_f * _vol() * druk): _nieuwe_fietser()
	elif nf > aantal_f and eigen_f and bn and not bn.aan(): _weg(eigen_f)
	var n := 0
	for w in lopers: n += 0 if w.vast or w.deel.has("leven") or w.af > 150.0 else 1
	nieuw_t -= dt      # een mens maken kost rekentijd: nooit twee vlak na elkaar, en rustiger als je hard rijdt
	if n < ceili(aantal_l * _vol() * druk) and nieuw_t <= 0.0: nieuw_t = .06 if verkeer.rijdt == null or verkeer.rijdt.vel.length() < 14.0 else .3; _nieuwe_loper()
	if teller % 40 == 7: _vaste_mensen()
func _praten(dt: float) -> void:
	## wie vlakbij is zegt af en toe iets. Een tegelijk, en niet als er net iets ergs gebeurd is
	praat_t -= dt
	if praat_t > 0.0 or geweld_t > 0.0 or not sfx or verkeer.rijdt and jebbe.last_v.length() > 6.0: return
	var jp := Vector2(jebbe.position.x, jebbe.position.z); var b = null; var d := 7.5
	for w in lopers: if w.n.visible and Stem.Z.has(w.mens.naam) and not w.deel.has("kijkt") and w.p.distance_to(jp) < d: d = w.p.distance_to(jp); b = w
	for w in fietsers: if Stem.Z.has(w.x.mens.naam) and w.c.distance_to(jp) < d * .8: d = w.c.distance_to(jp) / .8; b = w
	for s in slacht: if s.p.distance_to(jp) < 14.0: return
	if b == null: praat_t = .4; return
	if schuld and schuld.rouw(b.mens.naam if b is Loper else b.x.mens.naam, b.n if b is Loper else b.x): praat_t = randf_range(9.0, 18.0); return
	if leven and b is Loper and b.deel.has("leven") and (leven.spel.praatjes.gesprek != "" or leven.spel.praatjes.zegt(b.deel.leven, b.n) or leven.groet(b.deel.leven, b.n)): praat_t = randf_range(6.0, 10.0); return
	var ok: bool = Stem.praat(b.mens.naam, b.n, 1.62) if b is Loper else Stem.praat(b.x.mens.naam, b.x, 1.62)
	praat_t = randf_range(6.0, 12.0) if ok else 2.0
func _zuinig(af: float, p: Vector3) -> int:
	## wie ver weg of buiten beeld is, hoeft niet elk beeld opnieuw uitgerekend
	if af > 7.0 and not kijk.is_position_in_frustum(p): return 6
	return 1 if af < 22.0 else (2 if af < 45.0 else 4)
func _voorspel(w: Fietser) -> void:
	## waar is deze fietser over 0, een half, 1, ... seconde
	w.u.clear(); var pad: Dictionary = w.pad; var i := -1; var x := w.s; var v := w.v if w.v > .3 else (0.0 if w.sta > 0 and not w.voorgaan else 1.2)
	for n in 10:
		while x > pad.L and i < w.plan.size() - 1: x -= pad.L; i += 1; pad = w.plan[i]
		w.u.append(pad.p[clampi(int(x / pad.st), 0, pad.p.size() - 1)]); x += v * .5
func _denk_fiets(w: Fietser) -> void:
	_verder(w); _voorspel(w); var D_ := 5.0 + w.v * 2.2; var a := .85 if w.v < 1.6 else minf(.85, 1.9 / w.v); a *= 1.0 - pow(w.v / w.v0, 6.0); w.rem = false; w.om_jebbe = false; w.wijk_doel = w.wijk_doel if w.wijk_vast > .25 else 0.0
	var pad: Dictionary = w.pad; var i := -1; var x0 := -w.s; var x := .3; var jp := Vector2(jebbe.position.x, jebbe.position.z); var bij := []
	for q in fietsers: if q != w and q.c.distance_to(w.c) < D_ + 2.5: bij.append([q.c, .75, q.fwd * q.v, 1, q])
	for q in lopers: if q.p.distance_to(w.c) < D_ + 2.0: bij.append([q.p, .55, q.dir * q.v, 2, q])
	for q in slacht: if q.p.distance_to(w.c) < D_ + 2.0: bij.append([q.p, .85, Vector2.ZERO, 2, q])
	if w.af < D_ + 2.5 and not verkeer.rijdt: bij.append([jp, .55, Vector2(jebbe.last_v.x, jebbe.last_v.z), 3, jebbe])
	for q in verkeer.wagens:
		if q.midden().distance_to(w.c) < D_ + 3.5:
			for z in [-1.35, 0.0, 1.35]: bij.append([q.midden() + q.fwd * z, 1.12, q.fwd * q.v, 4, q])
	# rijbaan oversteken: wachten tot er een gat is. Wie lang staat, krijgt van iemand een handgebaar en mag voor
	w.voorgaan = false
	var kn: Dictionary = pad if pad.knoop else w.plan[0]
	if kn.stop >= 0:
		var tot: float = (kn.stop - w.s if pad.knoop else pad.L - w.s + kn.stop) - .45
		if stoplicht != null and tot > .1 and tot < w.v * w.v / 2.4 + 2.5 and w.c.x > 3870.0 and w.id % 7 != 0 and stoplicht.rood(w.c, w.fwd): a = minf(a, _stop(w.v, tot)); w.stil = minf(w.stil, 20.0)      # een op de zeven fietst gewoon door
		if tot > -.35 and tot < w.v * w.v / 2.4 + 2.5 and not vrij(kn.p[int(kn.stop / kn.st)], kn.over, (1.6 + 8.5 / clampf(w.v + .8, 1.6, 3.4)) * clampf(1.15 - w.stil / 45.0, .55, 1.0)): a = minf(a, _stop(w.v, tot)); w.voorgaan = w.stil > 12.0; w.kijk = 50.0 * sin(klok * 1.7 + w.id)
	while x < D_:
		while x - x0 > pad.L:
			x0 += pad.L; i += 1
			if i >= w.plan.size(): break
			pad = w.plan[i]
		if i >= w.plan.size(): break
		var j := clampi(int((x - x0) / pad.st), 0, pad.p.size() - 1); var p: Vector2 = pad.p[j]; var kr := absf(pad.k[j]); var vm := sqrt(1.75 / maxf(kr, .002))
		if vm < w.v: a = minf(a, -clampf((w.v * w.v - vm * vm) / (2.0 * maxf(x - .3, .4)), 0, 3.0))
		var ta: Vector2 = (pad.p[mini(j + 1, pad.p.size() - 1)] - pad.p[maxi(j - 1, 0)]).normalized(); var ri := Vector2(-ta.y, ta.x); var klaar := false
		for q in bij:
			var o: Vector2 = q[0] + q[2] * clampf(x / maxf(w.v, 1.5), 0, 1.6) * (0.0 if q[3] == 4 and q[2].length() < .5 else .8); var d: Vector2 = o - p - ri * w.wijk; var zij := d.dot(ri); var mee: float = q[2].dot(ta)
			if absf(d.dot(ta)) > .45 or absf(zij) > .33 + q[1]: continue
			var gat := x - 1.15 - (1.25 if q[3] in [2, 3] else .6)
			if mee > .8 and q[3] != 3:      # zelfde kant op: erachter blijven
				a = minf(a, .8 * (1.0 - pow((1.0 + w.v * .8 + w.v * (w.v - mee) / 2.0) / maxf(gat, .2), 2.0))); klaar = true; break
			# eromheen als er plek is, anders remmen
			var nodig: float = .50 + q[1]; var links: float = zij + w.wijk - nodig; var rechts_: float = zij + w.wijk + nodig; var ziel := links if absf(links) < absf(rechts_) or rechts_ > .75 else rechts_; var ruim := 1.0 if w.stil < 2.5 and w.wijk_doel == 0.0 and absf(w.wijk) < .8 else 1.55; if absf(ziel) > ruim: ziel = links if absf(links) < ruim else rechts_
			var om_auto: bool = q[3] == 4 and (w.stil > 2.5 or w.wijk_vast > 0.0 and absf(w.wijk) > .2) and (q[4].vel.length() if q[4].los else q[4].v) < .3      # die auto gaat niet weg: eromheen
			if om_auto: ruim = 2.8; ziel = links if absf(links) < absf(rechts_) else rechts_
			if (q[3] != 4 or om_auto) and absf(ziel) < ruim and (x > 2.2 or w.stil > 2.5 or w.wijk_vast > 0.0):
				w.wijk_doel = ziel; w.wijk_vast = 1.0
			else:
				a = minf(a, _stop(w.v, gat)); w.rem = true
			if q[3] == 3:
				w.om_jebbe = true
				if w.belt <= 0.0 and x < 9.0: w.belt = r.randf_range(3, 7); _bel(w)
			klaar = true; break
		if klaar: break
		x += .5
	w.a_doel = clampf(a, -4.2, .9)
func _stop(v: float, gat: float) -> float:
	if gat < .25: return -4.0
	var n := v * v / (2.0 * maxf(gat - .15, .1)); return -n if n > .75 else (.5 if v < .7 and gat > 1.0 else (-.05 if v > .8 else (.25 if gat > .6 else -.6)))
func vrij(a: Vector2, b: Vector2, tijd: float) -> bool:
	## komt er de komende seconden een auto over dit stukje?
	var m := (a + b) * .5
	for w in verkeer.wagens:
		if w.f.distance_to(m) > 95.0: continue
		if w.los:
			if w.vel.length() > .8:
				for n in int(tijd / .4) + 1:
					var p: Vector2 = w.pos + w.vel * n * .4
					if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < 2.8: return false
			continue
		var pad: Dictionary = w.pad; var i := -1; var x: float = w.s; var v: float = maxf(w.v, 0.0)
		if v < .35 and w.stil > 4.0: continue      # die staat al een tijd, waarschijnlijk op ons te wachten: een van beiden moet de eerste zijn
		if v < .35 and (not w.toegang or w.a_doel < .2) and (w.midden().distance_to(m) > 5.0 or w.stil > 2.0): continue      # staat zelf te wachten
		v = maxf(v, 2.2) if not pad.knoop else maxf(v, 3.0)
		for n in int(tijd / .4) + 1:
			while x > pad.L and i < w.plan.size() - 1: x -= pad.L; i += 1; pad = w.plan[i]
			var p: Vector2 = pad.p[clampi(int(x / pad.st), 0, pad.p.size() - 1)]; var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			if p.distance_to(q) < 3.0: return false
			x += v * .4
	return true
func _bel(w: Fietser) -> void:
	var q := AudioStreamPlayer3D.new(); q.stream = g_bel; q.unit_size = 5.0; q.bus = "Omgeving"; q.pitch_scale = .92 + .04 * (w.id % 5); w.x.add_child(q); q.position.y = 1; q.finished.connect(q.queue_free); q.play()
func _klem(w: Fietser) -> bool:
	## het voorwiel staat tegen een stilstaande auto: geen centimeter verder
	var z: Vector2 = w.f + w.fwd * .40
	for a in stil_auto():
		var l: Vector2 = verkeer._lokaal(a, z); var d := minf(a.M.W + .06 - absf(l.x), a.M.L + .06 - absf(l.y))
		if d <= 0.0: continue
		var m: Vector2 = verkeer._lokaal(a, z + w.fwd * .05); if minf(a.M.W + .06 - absf(m.x), a.M.L + .06 - absf(m.y)) > d: return true
	return false
func _rij_fiets(w: Fietser, dt: float) -> void:
	w.klok += dt; w.belt -= dt; var x = w.x
	# af en toe even uitrollen, zoals iedereen doet
	w.uitrol_t -= dt
	if w.v < 1.5: w.uitrol = 0.0
	if w.uitrol_t < 0:
		if w.uitrol > 0: w.uitrol = 0; w.uitrol_t = r.randf_range(4, 13)
		elif w.v > w.v0 * .93: w.uitrol = 1; w.uitrol_t = r.randf_range(.9, 2.6)
		else: w.uitrol_t = 1.0
	var doel := w.a_doel if not (w.uitrol > 0 and w.a_doel > -.2) else minf(w.a_doel, -.13); var mag: bool = w.zit < .55 and w.sta > 0
	if w.sta > 0.0 and doel > .2: w.tel_t += dt
	else: w.tel_t = 0
	if w.sta > 0.0:      # staat stil met een voet aan de grond; pas na een kwart seconde weg
		if w.tel_t > .28: w.sta = 0.0
		else: doel = minf(doel, 0)
	if w.sta <= 0.0 and w.zit < .9: doel = minf(doel, .75)
	w.a = move_toward(w.a, doel, (9.0 if doel < w.a else 2.6) * dt); var v1 := maxf(0, w.v + w.a * dt)
	if v1 > 0.0 and w.af < 60.0 and _klem(w): v1 = 0.0; w.v = 0.0; w.a = 0.0
	if v1 < .22 and w.a_doel < .15 and w.sta <= 0: v1 = move_toward(v1, 0, dt * 1.5)
	var ds := (w.v + v1) * .5 * dt; w.v = v1; w.s += ds; w.stil = w.stil + dt if w.v < .1 else 0.0
	if w.v < .16 and w.a_doel < .2 and w.stil + dt > 0: w.sta = maxf(w.sta, .001) + dt
	w.zit = move_toward(w.zit, 0.0 if w.sta > 0 or (w.v < .55 and w.a_doel < -.2) else 1.0, dt * (3.0 if w.sta > 0 or w.a_doel < 0 else 1.5))
	while w.s > w.pad.L: w.s -= w.pad.L; w.pad = w.plan.pop_front(); _verder(w)
	var p: PackedVector2Array = w.pad.p; var u: float = w.s / w.pad.st; var j := clampi(int(u), 0, p.size() - 2); var fr := clampf(u - j, 0, 1); var t := (p[j + 1] - p[j]).normalized(); var ri := Vector2(-t.y, t.x); var ka: float = lerpf(w.pad.k[j], w.pad.k[j + 1], fr)
	# uitwijken als gedempte veer; de zijwaartse versnelling daarvan vraagt ook om overhellen
	w.wijk_vast -= dt; w.wijk_z = lerpf(w.wijk_z, w.wijk_doel, 1.0 - exp(-dt * 2.2)); var wa := (w.wijk_z - w.wijk) * 3.4 - w.wijk_v * 3.2; wa = clampf(wa, -1.5, 1.5) * clampf(w.v / 2.0, 0, 1); w.wijk_v += wa * dt; w.wijk_v *= clampf(w.v * 2.0, 0, 1) if w.v < .5 else 1.0; w.wijk += w.wijk_v * dt
	# slingeren: bij lage snelheid meer. o = hoek, z = de bijbehorende uitwijking van het lijf
	var am := (.0045 + .040 * exp(-w.v / 1.15)) * smoothstep(.12, .7, w.v) * (1.35 if w.x.telefoon > .5 else 1.0); var w1 := 3.3; var w2 := 5.4; var s1 := sin(w.klok * w1 + w.fase); var s2 := sin(w.klok * w2 + w.fase * 2.3); var ph := am * (s1 * .65 + s2 * .35); var zw := -G * am * (s1 * .65 / (w1 * w1) + s2 * .35 / (w2 * w2))
	var wil := atan((w.v * w.v * ka + wa) / G) + ph; w.leun = lerpf(w.leun, wil, 1.0 - exp(-dt * 7.0)) if w.v > .35 and w.sta <= 0 else lerpf(w.leun, -.115 * (1.0 - w.zit), 1.0 - exp(-dt * 7.0))
	w.c = p[j].lerp(p[j + 1], fr) + ri * (w.wijk + (zw if w.v > .35 else 0.0)); var uit := zw - H * tan(w.leun) + w.wijk if w.v > .35 and w.sta <= 0 else w.uit
	w.uit = move_toward(w.uit, uit, maxf(w.v, 0) * (.42 if w.wijk_vast <= 0 else .62) * dt + (0.0 if w.v < .2 else .001 * dt)); var nf := p[j].lerp(p[j + 1], fr) + ri * w.uit; var du := nf - w.f; w.f = nf
	w.fwd = (w.f - w.r).normalized(); w.r = w.f - w.fwd * Fiets.BASIS; var st: float = w.fwd.angle_to(du) if du.length() > .0004 and du.dot(w.fwd) > 0 else w.stuur; w.stuur = lerpf(w.stuur, clampf(st, -.75, .75), 1.0 - exp(-dt * 13.0))
	# trappen: versnelling kiezen, rondtrappen, uitrollen of klaarzetten voor vertrek
	var wens := 3.6 if w.v < 2.0 else (5.9 if w.v > 5.2 else 4.8)
	if absf(wens - w.gear) > .1 and randf() < dt * 1.2: w.gear = wens
	w.trapt = w.a_doel > -.08 and w.sta <= 0 and w.uitrol <= 0 and w.v > .05
	if w.trapt: x.trap = fposmod(x.trap + ds / w.gear * TAU, TAU)
	elif w.sta > 0 or w.v < .4: x.trap = lerp_angle(x.trap, .85, 1.0 - exp(-dt * 5.0))
	else:
		var naar := roundf((x.trap - PI / 2) / PI) * PI + PI / 2; x.trap = lerpf(x.trap, naar + (0.0 if absf(w.leun) < .06 else 0.0), 1.0 - exp(-dt * 3.0))      # trappers vlak
	x.wiel = fposmod(x.wiel + ds / Fiets.WR, TAU); x.werk = lerpf(x.werk, 0.0 if not w.trapt else clampf(.75 + w.a * 1.1, .6, 1.7), 1.0 - exp(-dt * 4.0))
	# hand uitsteken, omkijken, appen
	var kn: Dictionary = w.pad if w.pad.knoop else w.plan[0]; var tot: float = w.pad.L - w.s if not w.pad.knoop else -w.s; var bo := posmod(kn.e - kn.d, 4); var hand := -1
	if w.beleefd and w.v > 1.7:
		if Verkeer.ring(kn.van): hand = 1 if w.pad.knoop and w.pad.L - w.s < 11.5 and w.pad.L - w.s > 5.5 else -1
		elif bo in [1, 3] and tot < 6.0 and tot > -5.5: hand = 1 if bo == 1 else 0
	for i in 2: x.wijs[i] = move_toward(x.wijs[i], 1.0 if hand == i and w.zit > .9 else 0.0, dt * 2.4)
	w.app_t -= dt
	if w.app and w.app_t < 0: w.app_t = r.randf_range(4, 11); w.app = true; w.teller += 1
	x.telefoon = move_toward(x.telefoon, 1.0 if w.app and w.teller % 2 == 0 and hand < 0 and not w.pad.knoop and w.v > 2.5 and w.a_doel > -.5 else 0.0, dt * 1.6); x.knik = lerpf(x.knik, 20.0 * x.telefoon, 1 - exp(-dt * 4))
	var kd := clampf(rad_to_deg(-atan2(ka * 5.0, 1.0)), -45, 45)
	if bo == 3 and not w.pad.knoop and tot < 11.0 and tot > 6.0: kd = 62.0      # over de schouder kijken voor linksaf
	if w.sta > 0: kd = w.kijk
	elif w.af < 9.0 and w.om_jebbe: var q := Vector2(jebbe.position.x, jebbe.position.z) - w.c; kd = clampf(-rad_to_deg(w.fwd.angle_to(q)), -65, 65)
	x.kijk = lerpf(x.kijk, kd * (1.0 - x.telefoon * .8), 1.0 - exp(-dt * 4.5)); w.tik.volume_db = lerpf(w.tik.volume_db, -16.0 if not w.trapt and w.v > .8 else -60.0, 1 - exp(-dt * 12)); w.tik.pitch_scale = clampf(w.v / 4.0, .4, 1.6)
func _zet_fiets(w: Fietser, dt: float) -> void:
	var x = w.x; w.hf = lerpf(w.hf, Wereld.hoogte(Vector3(w.f.x, w.hf + 1.0, w.f.y)), 1.0 - exp(-w.v * dt * 16.0)); w.hr = lerpf(w.hr, Wereld.hoogte(Vector3(w.r.x, w.hr + 1.0, w.r.y)), 1.0 - exp(-w.v * dt * 16.0))
	var m: Vector2 = w.r + w.fwd * .55; x.position = Vector3(m.x, lerpf(w.hr, w.hf, .49), m.y); x.klok += dt; x.stuur = -w.stuur * 1.08; x.hel = -w.leun; x.zit = smoothstep(0, 1, w.zit); x.slinger = rad_to_deg(w.leun) * .15
	var n := _zuinig(w.af, Vector3(m.x, 1, m.y))
	if (teller + w.denk) % n == 0:
		x.rotation = Vector3.ZERO; x.zet(true); x.mens.afstand(w.af); x.mens.ogen(dt * n)
	x.rotation = Vector3(atan((w.hf - w.hr) / Fiets.BASIS), atan2(-w.fwd.x, -w.fwd.y), x.hel); var av: float = wereld.avond; x.lamp.visible = av > .05 and w.af < 60.0 and w.id % 5 != 0; x.lamp.light_energy = av * 2.2; x.achterlicht.visible = av > .05 and w.id % 5 != 0
# ------------------------------------------------------------------ voetgangers
static func _stoep(st: String, sx: int) -> float: return {"hoofd": 8.3, "bedrijf": 4.1}.get(st, 3.55 if sx < 0 else 5.75)
func _bolle_in() -> bool: return jebbe.position.x > 3870.0
static func hoekpunt(k: Vector2i, sx: int, sz: int) -> Vector2:
	## hoek van de stoep bij knooppunt k; oneindig als daar geen stoep is
	var st := Wereld.soort(k.x, k.y + (1 if sz > 0 else 0))
	if st in ["polder", "laan"]: return Vector2.INF
	return Verkeer.plek(k) + Vector2(sx * _stoep(st, sx), sz * (19.7 if st == "hoofd" else 12.6))
func _buren(k: Vector2i, sx: int, sz: int) -> Array:
	var u := []; var c := hoekpunt(k, sx, sz); var st := Wereld.soort(k.x, k.y + (1 if sz > 0 else 0)); var m := Verkeer.plek(k)
	var a := k + Vector2i(0, sz); u.append([a, sx, -sz, PackedVector2Array([c, hoekpunt(a, sx, -sz)]), false, 1.0])
	u.append([k, -sx, sz, PackedVector2Array([c, hoekpunt(k, -sx, sz)]), true, .3])
	if st != "hoofd" and hoekpunt(k, sx, -sz) != Vector2.INF: u.append([k, sx, -sz, PackedVector2Array([c, m + Vector2(sx * 2.95, sz * 10.9), m + Vector2(sx * 2.95, -sz * 10.9), hoekpunt(k, sx, -sz)]), true, .3])
	var b := k + Vector2i(sx, 0); var e := hoekpunt(b, -sx, sz)
	if e != Vector2.INF:
		var p := PackedVector2Array([c]); var mb := Verkeer.plek(b)
		if st == "hoofd": p.append_array([m + Vector2(sx * 20.2, sz * 19.0), m + Vector2(sx * 25.6, sz * 12.6)])
		if Wereld.soort(b.x, b.y + (1 if sz > 0 else 0)) == "hoofd": p.append_array([mb + Vector2(-sx * 25.6, sz * 12.6), mb + Vector2(-sx * 20.2, sz * 19.0)])
		p.append(e); u.append([b, -sx, sz, p, false, .9])
	return u
var leven = null; var druk := 1.0      # nl_leven: bewoners met een eigen dag. druk = hoe vol het op dit uur is
func _kies(w: Loper) -> void:
	if w.p.x > 3870.0:
		var S = Wereld.Kaartdata.laad(); var bp: Array = w.deel.get("bp", []); if bp.is_empty(): aan_de_loop(w); return
		bp = S.stoep_verder(bp[0], bp[1], r, func(a, b): return vrij(a, b, 6.0)); w.deel["bp"] = bp; w.punten = S.stoep_pad(bp[0], bp[1]); w.i = 0; w.over = false; w.plan = {}; w.stop_t = 0.0; return
	if leven and leven.verder(w): return
	var l := _buren(w.k, w.sx, w.sz); var som := 0.0; var vorig: Array = w.plan.get("van", [])
	l = l.filter(func(q): return [q[0], q[1], q[2]] != vorig or l.size() == 1)
	for q in l: som += q[5]
	var x := r.randf() * som
	for q in l:
		x -= q[5]
		if x <= 0 or q == l[-1]: w.plan = {"van": [w.k, w.sx, w.sz]}; w.k = q[0]; w.sx = q[1]; w.sz = q[2]; w.punten = q[3]; w.i = 1; w.over = q[4]; w.stop_t = 0.0; return
func _maak_loper(n: String, zaad: int, soort: String) -> Loper:
	var w := Loper.new(); id += 1; w.id = id; w.teller = id; w.soort = soort; w.n = Node3D.new(); add_child(w.n); var q := RandomNumberGenerator.new(); q.seed = zaad; w.mens = Mens.new(); w.n.add_child(w.mens); var jas := [Color(.045, .06, .10), Color(.03, .03, .033), Color(.20, .035, .035), Color(.09, .11, .07), Color(.34, .28, .19), Color(.42, .27, .03), Color(.10, .17, .22), Color(.24, .10, .16)]
	var kl := [jas[q.randi() % jas.size()], float(q.randi() % 3), [Color(1, 1, 1), Color(.42, .42, .47), Color(.28, .28, .30)][q.randi() % 3]]; if n in ["jebbe", "juan"]: kl[1] = 0.0; kl[2] = Color.WHITE      # spelers dragen hun eigen kleren
	w.n.set_meta("kleding", kl); w.mens.maak(n, kl[0], kl[1], kl[2]); w.v0 = {"truus": .82, "henk": .95, "daan": 1.5}.get(n, 1.28) * q.randf_range(.93, 1.08); w.gang = "loop_moe" if n in ["truus", "henk"] else "loop"
	if soort == "hond": w.hond = load("res://scripts/nl_hond.gd").new(); w.n.add_child(w.hond); w.hond.maak(q.randi() % 3); w.v0 = minf(w.v0, 1.2)
	elif soort == "paraplu": w.plu = _paraplu([Color(.02, .02, .022), Color(.03, .05, .13), Color(.28, .02, .03), Color(.05, .13, .09)][q.randi() % 4]); w.n.add_child(w.plu)
	elif soort == "tas": Gebaar.tas(w); w.v0 *= .92
	return w
func _weg_kleding(w, jas: Color, soort: float, broek: Color) -> void:
	## andere kleren voor iemand die al bestaat
	var n: String = w.mens.naam; w.mens.free(); w.mens = Mens.new(); w.n.add_child(w.mens); w.mens.maak(n, jas, soort, broek); w.n.set_meta("kleding", [jas, soort, broek])
func _nieuwe_loper(begin := false) -> bool:
	var p := Vector2(jebbe.position.x, jebbe.position.z); var k := Vector2i(roundi(p.x / 60.0) + [0, 0, 0, 1, -1, 1, -1, 2, -2][r.randi() % 9], floori(p.y / 120.0) + r.randi_range(-1, 1)); var sx := 1 if r.randf() < .5 else -1; var sz := 1 if r.randf() < .5 else -1
	if p.x > 3870.0:
		if _vol() <= 0.0: return false
		var S = Wereld.Kaartdata.laad(); var bp: Array = S.stoep(p, r); if bp.is_empty(): return false
		var pt: PackedVector2Array = S.stoep_pad(bp[0], bp[1]); if pt.size() < 2: return false
		var j := r.randi_range(1, pt.size() - 1); var pl_ := pt[j - 1].lerp(pt[j], r.randf()); if not _goede_plek(pl_, begin): return false
		var nm_ := _naam(); if nm_ == "": return false
		var y := r.randf(); var L := _maak_loper(nm_, r.randi(), "hond" if y < .22 else ("paraplu" if y < .62 and nat > .5 else ("tas" if y > .82 else ""))); L.p = pl_; L.punten = pt; L.i = j; L.plan = {}; L.deel["bp"] = bp; L.dir = (pt[j] - pl_).normalized(); L.v = L.v0; L.loop = 1.0; L.h = Wereld.hoogte(Vector3(pl_.x, 0, pl_.y)); lopers.append(L); _houding(L, .016); L.n.position = Vector3(pl_.x, L.h, pl_.y); return true
	if hoekpunt(k, sx, sz) == Vector2.INF or _vol() <= 0.0: return false
	var l := _buren(k, sx, sz).filter(func(q): return not q[4])
	if l.is_empty(): return false
	var q: Array = l[r.randi() % l.size()]; var t := r.randf_range(.1, .9); var i := r.randi_range(1, q[3].size() - 1); var pl: Vector2 = q[3][i - 1].lerp(q[3][i], t)
	if not _goede_plek(pl, begin): return false
	var nm := _naam()
	if nm == "": return false
	var x := r.randf(); var w := _maak_loper(nm, r.randi(), "hond" if x < .26 else ("paraplu" if x < .62 and nat > .5 else "")); w.p = pl; w.k = q[0]; w.sx = q[1]; w.sz = q[2]; w.punten = q[3]; w.i = i; w.plan = {"van": [k, sx, sz]}; w.dir = (q[3][i] - pl).normalized(); w.v = w.v0; w.loop = 1.0; w.h = Wereld.hoogte(Vector3(pl.x, 0, pl.y)); lopers.append(w); _houding(w, .016); return true
func aan_de_loop(w, ander := false) -> void:
	if w.p.x > 3870.0:
		var S = Wereld.Kaartdata.laad(); var q: Array = S.dichtste_stoep(w.p, 12.0 if ander else 0.0); w.vast = false; w.deel.erase("om"); w.deel.erase("weg"); if q.is_empty(): w.vast = true; return
		var pt: PackedVector2Array = S.stoep_pad(q[0], 0); w.deel["bp"] = [q[0], 0]; w.punten = PackedVector2Array([w.p]) + pt.slice(q[1]); w.i = 1; w.over = false; w.plan = {}; zoek.vraag(w, w.punten[1]); return
	## iemand zonder plan (net uit een auto gehaald, net opgestaan): hij loopt naar de dichtstbijzijnde stoephoek en gaat van daar verder
	var c := Vector2i(roundi(w.p.x / 60.0), roundi(w.p.y / 120.0)); var b := INF; w.vast = false; w.deel.erase("om"); w.deel.erase("weg")
	for a in 25:
		for e in 4:
			var k := c + Vector2i(a % 5 - 2, a / 5 - 2); var sx := 1 if e % 2 else -1; var sz := 1 if e > 1 else -1; var h := hoekpunt(k, sx, sz); var d: float = h.distance_to(w.p) if h != Vector2.INF else INF
			if ander and d < 12.0: continue
			if d < b: b = d; w.k = k; w.sx = sx; w.sz = sz; w.punten = PackedVector2Array([w.p, h]); w.i = 1; w.over = false; w.plan = {"van": [k, sx, sz]}
	if b == INF: w.vast = true
	else: zoek.vraag(w, w.punten[1])
const NAT := -.56      # lager dan dit is de slootkant: daar loopt niemand uit zichzelf in
func stil_auto() -> Array:
	## auto's die (bijna) stilstaan, ook die waar een speler in zit; een keer per beeld uitgezocht
	if stil_n != teller: stil_n = teller; stil_l = verkeer.wagens.filter(func(q): return (q.af < 60.0 or q.spoed) and (q.vel.length() if q.los else q.v) < 1.2)
	return stil_l
const Zoekpad := preload("res://scripts/nl_zoekpad.gd"); var zoek := Zoekpad.new()
var stil_n := -1; var stil_l: Array = []
func stap(van: Vector2, naar: Vector2, r_ := .24, droog := true) -> Vector2:
	## een stap van een mens: niet door muren, niet door een stilstaande auto en niet uit zichzelf de sloot in
	var q: Vector3 = wereld.duw_stil(Vector3(naar.x, 0, naar.y), r_); var p := Vector2(q.x, q.z)
	for w in stil_auto():
		var m: Vector2 = w.midden(); if absf(m.x - p.x) > 4.0 or absf(m.y - p.y) > 4.0: continue
		var l: Vector2 = verkeer._lokaal(w, p); var X: float = w.M.W + r_; var Z: float = w.M.L + r_
		if absf(l.x) >= X or absf(l.y) >= Z: continue
		if X - absf(l.x) < Z - absf(l.y): l.x = X * (1.0 if l.x >= 0 else -1.0)
		else: l.y = Z * (1.0 if l.y >= 0 else -1.0)
		var u: Vector2 = m + Vector2(-w.fwd.y, w.fwd.x) * l.x - w.fwd * l.y; p = p.move_toward(u, maxf(.06, van.distance_to(naar) * 1.5))      # rustig eruit, geen sprong
	if not droog: return p
	var h := Wereld.droog(Vector3(p.x, 0, p.y)); if h > NAT: return p
	var h0 := Wereld.droog(Vector3(van.x, 0, van.y)); if h >= h0: return p      # wie erin geduwd is, mag er wel uit
	var d := p - van
	for a in [.5, -.5, 1.0, -1.0, 1.5, -1.5]:
		var n := van + d.rotated(a); if Wereld.droog(Vector3(n.x, 0, n.y)) >= minf(h0, NAT): return n
	return van
func _vast(w: Loper, z: Vector2, dt: float) -> void:
	## wie wel stapt maar niet vooruitkomt, staat ergens tegenaan. Dan kijkt hij om zich heen en zoekt een andere weg
	var m: float = w.deel.get("meet_t", 0.0) + dt; w.deel["meet_t"] = m
	if m < .8: return
	w.deel["meet_t"] = 0.0; var o: Vector2 = w.deel.get("meet_p", w.p + Vector2(9, 0)); w.deel["meet_p"] = w.p
	if w.v < .25 or o.distance_to(w.p) > w.v * .8 * .35 or w.deel.get("wacht", false) or w.deel.has("kijkt"): return
	if w.deel.get("weg_mis", false):      # hier komt hij niet door: iets anders gaan doen
		w.deel.erase("weg_mis"); w.deel.erase("weg"); w.deel["pech"] = w.deel.get("pech", 0) + 1
		if not w.deel.has("route") or w.deel.pech > 2: w.deel.erase("route"); w.deel["pech"] = 0; aan_de_loop(w, true)
		return
	w.deel.erase("om"); w.deel.erase("weg"); zoek.vraag(w, z)
func _om_auto(w: Loper, z: Vector2) -> Vector2:
	## staat er een auto in de weg, dan loopt hij via de hoek die het minst om is
	if w.deel.has("om"):
		if w.p.distance_to(w.deel.om) < .4 or w.stil > 3.0: w.deel.erase("om")
		else: return w.deel.om
	var naar := (z - w.p).limit_length(4.5)
	for a in stil_auto():
		var m: Vector2 = a.midden(); if m.distance_to(w.p) > 8.0: continue
		var ri := Vector2(-a.fwd.y, a.fwd.x); var X: float = a.M.W + .30; var Z: float = a.M.L + .30; var vl := func(x: float, y: float) -> PackedVector2Array: return PackedVector2Array([m + ri * x - a.fwd * y, m - ri * x - a.fwd * y, m - ri * x + a.fwd * y, m + ri * x + a.fwd * y])
		if Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([w.p, w.p + naar]), vl.call(X, Z)).is_empty(): continue
		var b := INF; var u := Vector2.INF; var kern: PackedVector2Array = vl.call(a.M.W + .12, a.M.L + .12)
		for h in vl.call(a.M.W + .55, a.M.L + .55):
			var s := stap(h, h); if s.distance_to(h) > .15 or Wereld.droog(Vector3(h.x, 0, h.y)) < NAT: continue
			var c: float = h.distance_to(w.p) + h.distance_to(z) + (0.0 if Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([w.p, h]), kern).is_empty() else 30.0)
			if h.distance_to(w.p) > .4 and c < b: b = c; u = h
		if u != Vector2.INF: w.deel["om"] = u; w.stil = 0.0; return u
	return z
func _loop(w: Loper, dt: float) -> void:
	if w.deel.has("stuurt"): w.deel.stuurt.call(w, dt); return      # iemand anders bepaalt nu wat hij doet: vechten, vluchten, vastgehouden worden
	if (teller + w.id) % 11 == 0 and w.af < 45.0: _aandacht(w)
	if w.deel.has("spring"):
		var sp: Array = w.deel.spring; sp[1] -= dt; var vv: float = 4.2 * smoothstep(0.0, .15, .75 - sp[1]) * smoothstep(-.05, .2, sp[1]); w.p = stap(w.p, w.p + sp[0] * vv * dt); w.v = vv; w.klok += dt; w.deel["schrik"] = 1.0; w.n.position = Vector3(w.p.x, w.h, w.p.y); w.dir = w.dir.slerp(sp[0], 1.0 - exp(-dt * 7.0)).normalized(); w.n.rotation.y = atan2(-w.dir.x, -w.dir.y); _houding(w, dt)
		if sp[1] <= 0.0: w.deel.erase("spring"); w.stil = 0.0; w.v = 0.0
		return
	if w.deel.has("kijkt") and not is_instance_valid(w.deel.kijkt): w.deel.erase("kijkt")      # het slachtoffer is opgestaan of opgehaald
	w.klok += dt; var jp := Vector2(jebbe.position.x, jebbe.position.z); var naar := w.dir; var doel := 0.0
	if not w.vast:
		var z: Vector2 = w.punten[w.i]; var rest := z - w.p; doel = w.v0
		if rest.length() < .55 + absf(w.opzij):
			w.i += 1; w.stop_t = 0.0
			if w.i >= w.punten.size(): _kies(w)
			z = w.punten[w.i]; rest = z - w.p
		if w.af < 60.0 and (w.deel.has("om") or (teller + w.id) % 7 == 0): rest = _om_auto(w, z) - w.p
		if w.deel.has("weg"):      # een gezochte route om heg, huis of auto heen
			var l: Array = w.deel.weg
			while l.size() and w.p.distance_to(l[0]) < .38: l.pop_front()
			if l.is_empty(): w.deel.erase("weg")
			elif not w.deel.has("om"): rest = l[0] - w.p
		_vast(w, z, dt)
		naar = rest.normalized()
		if w.deel.has("kijkt"): naar = (w.deel.kijkt.p - w.p).normalized()
		if (teller + w.id) % 7 == 0:
			var bot := 0.0; w.u.clear()
			for n in 10: w.u.append(w.p + naar * minf(w.v * n * .5, rest.length() + .5))
			for q in lopers: if q != w: bot = _opzij(w, q.p, q.dir * q.v, naar, bot)
			if w.af < 5.0 and not verkeer.rijdt: bot = _opzij(w, jp, Vector2(jebbe.last_v.x, jebbe.last_v.z), naar, bot)
			w.deel["bot"] = bot
			# oversteken: eerst kijken
			w.voorgaan = w.deel.get("wacht", false) and w.stil > 10.0; w.deel["wacht"] = false
			if w.voorgaan:
				for n in 10: w.u[n] = w.p + naar * n * .6
			if w.over:
				var mid := Verkeer.plek(w.plan.van[0]); var weg_: bool = w.plan.van[1] == w.sx; var lijn := (w.p.y - mid.y) if weg_ else (w.p.x - mid.x); var rand := 4.1 if weg_ else 3.3; var zin := signf((z - w.p).y if weg_ else (z - w.p).x)
				if absf(lijn) > rand and absf(lijn) < rand + (.9 if weg_ else 1.3) and signf(lijn) != zin:
					var a := w.p; var b := w.p
					if weg_: b.y = mid.y - signf(lijn) * rand
					else: b.x = mid.x - signf(lijn) * rand
					if not vrij(a, b, 7.0) or not _fietsvrij(a, b): w.deel["wacht"] = true
				elif weg_ and absf(lijn) > 9.0 and absf(lijn) < 9.9 and signf(lijn) != zin and not _fietsvrij(w.p, w.p + naar * 3.0): w.deel["wacht"] = true      # eerst het fietspad
				elif weg_ and absf(lijn) < 6.4 and absf(lijn) > 5.7 and signf(lijn) == zin and not _fietsvrij(w.p, w.p + naar * 3.4): w.deel["wacht"] = true
		if w.deel.get("wacht", false): doel = 0.0
		doel = _omstander(w, doel)
		w.opzij = lerpf(w.opzij, w.deel.get("bot", 0.0), 1 - exp(-dt * 2.2)); var ri := Vector2(-naar.y, naar.x)
		if w.v > .2: naar = (naar + ri * (w.deel.get("bot", 0.0) - w.opzij) * .9).normalized()
		if w.af < 1.1 and (jp - w.p).dot(naar) > .3 and not w.deel.has("om"):
			if w.stil < 1.2: doel = 0.0
			else:      # hij gaat niet opzij: dan maar om hem heen
				var zi := Vector2(-naar.y, naar.x); if (jp - w.p).dot(zi) > 0.0: zi = -zi
				for y in [zi, -zi]:
					var o: Vector2 = jp + y * .95 + naar * .15; if stap(w.p, o).distance_to(o) < .15 and Wereld.droog(Vector3(o.x, 0, o.y)) > NAT: w.deel["om"] = o; w.stil = 0.0; break
		for q in lopers: if q != w and q.p.distance_to(w.p) < .95 and (q.p - w.p).dot(naar) > .2 and q.id < w.id: doel = minf(doel, .25)
	w.v = move_toward(w.v, doel, dt * 1.6); w.dir = Vector2.from_angle(lerp_angle(w.dir.angle(), naar.angle(), 1.0 - exp(-dt * 4.2))).normalized(); w.stil = w.stil + dt if w.v < .1 else 0.0
	var oud := w.p + w.dir * w.v * dt; w.p = stap(w.p, oud); w.h = lerpf(w.h, Wereld.hoogte(Vector3(w.p.x, w.h + 1.0, w.p.y)), 1 - exp(-dt * 12)); w.dt_ += dt
	if oud.distance_to(w.p) > .001 and w.v > .3: w.stil += dt * 2
	var n := _zuinig(w.af, Vector3(w.p.x, 1, w.p.y))
	w.n.position = Vector3(w.p.x, w.h, w.p.y); w.n.rotation.y = atan2(-w.dir.x, -w.dir.y)
	if (teller + w.teller) % n == 0: _houding(w, w.dt_); w.dt_ = 0.0
func _opzij(w: Loper, p: Vector2, v: Vector2, naar: Vector2, bot: float) -> float:
	var d := p - w.p; var x := d.dot(naar); var ri := Vector2(-naar.y, naar.x); var z := d.dot(ri)
	if x < .1 or x > 4.5 or absf(z) > .75 or v.dot(naar) > w.v * .8: return bot
	return .48 if z <= 0.05 else -.48
func _fietsvrij(a: Vector2, b: Vector2) -> bool:
	for q in fietsers:
		if q.c.distance_to(a) > 24.0: continue
		for p in q.u.slice(0, 8): if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < 1.0: return false
	return true
func _aandacht(w: Loper) -> void:
	## waar kijkt iemand nu naar: gevaar eerst, dan een ongeluk, dan mensen, en anders gewoon voor zich uit of om zich heen
	var p := w.p; var best = null; var g := 0.0; var ogen := Vector3(0, 1.5, 0)
	for a in verkeer.wagens:
		var v: Vector2 = a.vel if a.los else a.fwd * a.v; var d: Vector2 = p - a.midden(); var af := d.length()
		if af > 26.0 or v.length() < 2.0: continue
		var komt := v.dot(d) / maxf(af, .1); var k := (komt * 1.6 + v.length() * .5) / (af + 3.0)
		if k > maxf(g, .55): g = k; best = Vector3(a.midden().x, 1.1, a.midden().y)
	if w.deel.has("kijkt") and is_instance_valid(w.deel.kijkt): var s = w.deel.kijkt; if g < 1.2: best = Vector3(s.p.x, .25, s.p.y); g = 1.2
	var jp := Vector2(jebbe.position.x, jebbe.position.z); var jd := jp.distance_to(p)
	if not verkeer.rijdt and jd < 9.0 and jp != p:
		var jv := Vector2(jebbe.last_v.x, jebbe.last_v.z).length(); var k := (.55 + jv * .25 + (.8 if geweld_t > 0 else 0.0)) * (1.0 - jd / 11.0); if k > g and (w.id + int(w.klok / 3.7)) % 4 != 0: g = k; best = Vector3(jp.x, 1.55, jp.y)
	for q in lopers:
		if q == w: continue
		var d: float = q.p.distance_to(p)
		if d < 5.5 and (q.p - p).dot(w.dir) > 0 and .42 * (1.0 - d / 7.0) > g and (w.id * 7 + int(w.klok / 2.1)) % 3 == 0: g = .42 * (1.0 - d / 7.0); best = Vector3(q.p.x, 1.5, q.p.y)
	if best == null and int(w.klok / 4.3 + w.id * 1.7) % 5 == 0: var a := w.dir.angle() + sin(w.id * 5.1 + floorf(w.klok / 4.3)) * 1.1; best = Vector3(p.x + cos(a) * 9.0, 1.2 + (w.id % 3) * .9, p.y + sin(a) * 9.0)      # gevel, tuin, lucht
	w.deel["let_op"] = best
	# opzij springen voor een auto die op je af komt. Niet iedereen is snel genoeg
	if w.deel.has("spring") or w.vast and w.soort != "": return
	for a in verkeer.wagens:
		var v: Vector2 = a.vel if a.los else a.fwd * a.v; var sn := v.length(); if sn < 4.0 or not a.los: continue
		var d: Vector2 = p - a.midden(); var r_ := v / sn; var x: float = d.dot(r_) - a.M.L; var z: float = d.dot(Vector2(-r_.y, r_.x)); var tt: float = x / sn
		if x > 0 and absf(z) < a.M.W + .7 and tt < 1.5 and tt > .25 and not w.deel.has("gezien%d" % a.id):
			w.deel["gezien%d" % a.id] = true; var traag := .30 if w.mens.naam in ["truus", "henk"] else .72
			if randf() < traag * smoothstep(.35, 1.0, tt) * lerpf(.95, .45, smoothstep(9.0, 24.0, sn)) + .05: w.deel["spring"] = [Vector2(-r_.y, r_.x) * (1.0 if z >= 0 else -1.0), .75]; if sfx: Stem.speel("roep_" + w.mens.naam, w.n, 1.5, -6.0)
var geweld_t := 0.0; var geweld_p := Vector2.ZERO
func geweld(p: Vector2) -> void: geweld_t = 9.0; geweld_p = p
const Gebaar := preload("res://scripts/nl_gebaar.gd")
func _houding_zit(w: Loper, dt: float) -> void:
	## op een bankje: rug tegen de leuning, handen op schoot
	var m = w.mens; var ma: float = m.maat; m.afstand(w.af); var kp = w.deel.get("let_op"); m.ogen(dt, w.n.transform.affine_inverse() * (kp as Vector3) if kp != null else null); var geb: bool = w.deel.has("geb"); if geb: Gebaar.tik(w, dt)
	var kd := 14.0 * sin(w.klok * .21 + w.id); var ad := sin(w.klok * 1.5); if kp != null: var kl := Vector2(kp.x, kp.z) - w.p; kd = clampf(-rad_to_deg(w.dir.angle_to(kl)) * .82, -78, 78) if kl.length() > .3 else 0.0
	w.kijk = lerpf(w.kijk, kd, 1 - exp(-dt * 2.4)); m.romp(Vector3(0, .575, .05), Vector3(7, 0, 0), Vector3(ad * .4 - 2.0, w.kijk * .08, 0), Vector3(ad * .7 - 5.0, w.kijk * .14, 0), Vector3(2.0, w.kijk, 0) + (Gebaar.hoofd(w) if geb else Vector3.ZERO))
	var mond: Vector3 = m.loc[4] * ma if m.loc[4] != Vector3.ZERO else m.schouder(1) + Vector3(-.15, .15, 0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; m.been(i, Vector3(s * (.11 + .02 * (w.id % 3)), .088, -.42 - .05 * (w.id % 2) * i), Vector3(s * .12, 1.0, -1), Basis(Vector3.UP, -s * .14)); var h := Vector3(s * .12, .655, -.27) * ma; var hb = Mens.handstand(i, Vector3(-s * .25, -.12, -1), Vector3(0, -1, 0)); var pl := Vector3(s, -.5, .4)
		if geb: var gz: Array = Gebaar.hand(w, i, h, pl, hb, mond); h = gz[0]; pl = gz[1]; hb = gz[2]
		m.arm(i, h, pl, hb)
	if w.deel.has("schrik"): w.deel.schrik = maxf(0.0, w.deel.schrik - dt * .55)
	m.greep(false); m.klaar(); if geb: Gebaar.na(w)
func _houding_kniel(w: Loper, dt: float) -> void:
	## op de knieen bij iemand die ligt, met de handen op de wond
	var kn: float = smoothstep(0.0, 1.0, w.deel.kniel); var m = w.mens; var ma: float = m.maat; m.afstand(w.af); var T_: Transform3D = Transform3D(Basis(Vector3.UP, atan2(-w.dir.x, -w.dir.y)), Vector3(w.p.x, w.h, w.p.y)); var pt: Vector3 = w.deel.get("werk", T_ * Vector3(0, .2, -.6)); var l: Vector3 = T_.affine_inverse() * pt; m.ogen(dt, l)
	var J: PackedVector3Array = m.J; var druk_ := sin(w.klok * 2.7) * .5 + .5; var bg := kn * lerpf(14.0, 34.0, clampf((-l.z - .25) / .45, 0, 1)); m.romp(Vector3(0, lerpf(J[0].y, .50, kn), .06 * kn) * ma, Vector3(-bg * .45, 0, 0), Vector3(-bg * .5 - druk_ * 1.5 * kn, 0, 0), Vector3(-bg * .5 - druk_ * 1.5 * kn, 0, 0), Vector3(-26.0 * kn, sin(w.klok * .7) * 6.0, 0))
	var mond: Vector3 = m.loc[4] * ma
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; m.been(i, Vector3(s * .10, .085, 0).lerp(Vector3(s * .12, .11, .40), kn) * ma, Vector3(s * .12, .15 - .75 * kn, -1), Basis(Vector3.UP, -s * .1) * Basis(Vector3.RIGHT, -1.25 * kn))
		var rust: Vector3 = m.schouder(i) + Vector3(s * .05, -.50, -.05) * ma; var doel_: Vector3 = l + Vector3(s * .075, .10 + .02 * druk_ * (1.0 if i else .4), .03 * sin(w.klok * 1.9 + i * 2.0)); var sch: Vector3 = m.schouder(i); if doel_.distance_to(sch) > .54 * ma: doel_ = sch + (doel_ - sch).normalized() * .54 * ma
		m.arm(i, rust.lerp(doel_, kn), Vector3(s, -.3, .5), Mens.handstand(i, Vector3(-s * .2, -.35, -1), Vector3(0, -1, 0)) if kn > .5 else null)
	m.greep(false); m.klaar()
func _houding(w: Loper, dt: float) -> void:
	if not w.deel.has("h0"): w.deel["h0"] = 1; w.h = Wereld.hoogte(Vector3(w.p.x, 0, w.p.y))      # meteen op de grond, ook boven op de terp
	if w.deel.get("kniel", 0.0) > .02: _houding_kniel(w, dt); return
	if w.soort == "zit":
		if not w.deel.has("gw") and not w.deel.has("spring"): _houding_zit(w, dt); return
		w.soort = ""; w.vast = false      # opgesprongen
	var geb: bool = w.deel.has("geb"); if geb: Gebaar.tik(w, dt)
	var m = w.mens; var ma: float = m.maat; m.afstand(w.af); var kp = w.deel.get("let_op"); m.ogen(dt, w.n.transform.affine_inverse() * (kp as Vector3) if kp != null else null); w.loop = move_toward(w.loop, 1.0 if w.v > .12 else 0.0, dt * 3.5); var e := w.loop * w.loop * (3 - 2 * w.loop); var J: PackedVector3Array = m.J
	var a := F._loopbeeld(w.gang, w.fase); var k := clampf(sqrt(maxf(w.v, .3) / (1.45 if w.gang == "loop" else 1.0)), .62, 1.15); w.fase = fposmod(w.fase + w.v * dt / (a[M.COUNT].z * k * ma), 1.0); var c := []
	for i in M.COUNT: c.append((M.RELAX[i] as Vector3).lerp(a[i], e))
	# ieder zijn eigen manier van lopen en staan
	if not w.deel.has("stijl"): var hz := absi(hash(w.id * 31 + 7)); w.deel["stijl"] = [.70 + (hz % 60) * .01, ((hz / 64) % 100) * .06 - 3.0, .85 + ((hz / 7) % 40) * .01, (hz / 11) % 100 * .0628]
	var sl: Array = w.deel.stijl; var gs := sin(w.klok * .31 + sl[3]); gs = signf(gs) * smoothstep(.1, .6, absf(gs)) * (1.0 - e); c[M.HR].y *= sl[2]; c[M.HR].z *= sl[2]; c[M.CH].x += sl[1] * .5; c[M.HD].x -= sl[1] * .4
	c[M.HP].x += .026 * gs; c[M.HR].z += 3.2 * gs; c[M.CH].z -= 2.4 * gs; c[M.HP].y -= .006 * absf(gs)      # gewicht van het ene op het andere been
	for i in 2: c[M.LH + i].z = c[M.LH + i].z * lerpf(1.0, sl[0], e) + (1.0 - e) * sin(w.klok * .43 + sl[3] + i * 2.0) * .012
	if w.deel.has("buig"): var bg: float = w.deel.buig; c[M.HR].x -= 20.0 * bg; c[M.SP].x -= 24.0 * bg; c[M.CH].x -= 16.0 * bg; c[M.HD].x -= 6.0 * bg; c[M.HP].z += .12 * bg; c[M.HP].y -= .05 * bg
	var sw := Vector3(sin(w.klok * 1.1), sin(w.klok * .73 + 1), sin(w.klok * .9 + 2)); var hp: Vector3 = Vector3(0, J[0].y, 0) + c[M.HP] + Vector3(sw.x * .010 * (1 - e), 0, 0); var hr := Mens.eu(c[M.HR]); var maxh := 9.0; var vo := []
	for i in 2:
		var f: Vector3 = c[M.LF + i]; f.z *= lerpf(1.0, k, e); vo.append(f); var hj: Vector3 = hp + hr * (J[11 + i * 3] - J[0]); maxh = minf(maxh, sqrt(maxf(.05, .69 - Vector2(hj.x - f.x, hj.z - f.z).length_squared())) + .085 + f.y * .5 + (hp.y - hj.y))
	hp.y = minf(hp.y, maxh + .05 * e); var dh := (hp - Vector3(0, J[0].y, 0)) * .85; var jl := Vector2(jebbe.position.x, jebbe.position.z) - w.p; var kd := 0.0; var kw := 0.0
	var kl := Vector2(kp.x, kp.z) - w.p if kp != null else Vector2.ZERO
	if kl.length() > .4: kd = -rad_to_deg(w.dir.angle_to(kl)) * .82; kw = clampf(rad_to_deg(atan2(kp.y - 1.5 * ma, kl.length())), -28, 18) * .7      # hoofd draait minder ver dan de ogen
	elif w.deel.get("wacht", false): kd = 62.0 * sin(w.klok * 1.5)
	if absf(kd) > 78.0: kd = 0.0 if absf(kd) > 115.0 else signf(kd) * 78.0
	w.kijk = lerpf(w.kijk, kd, 1 - exp(-dt * (2.2 + (w.id % 4) * .9))); var ho: Vector3 = c[M.HD]; m.romp(hp * ma, c[M.HR] + sw * .7, c[M.SP] + Vector3(sin(w.klok * 1.7) * .5, w.kijk * .06, 0), c[M.CH] + Vector3(sin(w.klok * 1.7) * .9, w.kijk * .12, 0), ho + Vector3(kw, w.kijk, 0) + (Gebaar.hoofd(w) if geb else Vector3.ZERO))
	var hsl := false
	if not w.deel.has("hsv") and leven and leven.spel.herstel and not leven.spel.herstel.l.has(m.naam): w.deel["hsv"] = []
	if leven and leven.spel.herstel and (leven.spel.herstel.l.has(m.naam) or w.deel.has("hs")): leven.spel.herstel.kleed(w); hsl = w.deel.hsn.size() > 0 or w.deel.hsw.size() > 0
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var pt := lerpf(0.0, a[M.COUNT][i], e); var fy := .10 if i == 0 else -.12; m.been(i, (vo[i] + Vector3(0, .085, 0)) * ma, Basis(Vector3.UP, fy * .7) * Vector3(s * .10, .15, -1), Basis(Vector3.UP, fy) * Basis(Vector3.RIGHT, pt)); var h: Vector3 = (c[M.LH + i] + dh) * ma; var pl: Vector3 = m.B[2] * c[M.LE + i]; var hb = null
		h.x = s * maxf(absf(h.x), .25 * ma + .03)
		match w.soort:
			"paraplu":
				if i == 1: h = m.schouder(1) + m.B[2] * Vector3(.0, -.27, -.27) * ma + Vector3(0, a[M.HP].y * .3, 0); pl = Vector3(.5, -1, .3); hb = Mens.handstand(1, Vector3(-.75, .10, -.65), Vector3(-.65, 0, .75)); w.plu.position = h + Vector3(-.055, .03, -.055) * ma; w.plu.rotation = Vector3(-.06 + sin(w.klok * 1.3) * .012, 0, .05 + sin(w.klok * 1.9) * .015)
			"hond":
				if i == 1 and w.hond: h = h.lerp(m.schouder(1) + Vector3(.09, -.44, -.17) * ma, .75); w.deel["hand"] = h
			"rook":
				if i == 1: var q := fposmod(w.klok, 9.0); var b := smoothstep(.6, 1.7, q) * (1.0 - smoothstep(3.0, 4.1, q)); h = (m.schouder(1) + Vector3(.02, -.36, -.27) * ma).lerp(m.loc[4] * ma + Vector3(.055, -.055, -.155) * ma if m.loc[4] != Vector3.ZERO else h, b); pl = Vector3(.5, -1, .4); hb = Mens.handstand(1, Vector3(-.35, .75, -.35).lerp(Vector3(-.55, .8, .15), b), Vector3(-.3, .2, 1)); w.deel["rook"] = b
				else: h = m.schouder(0) + Vector3(.13, -.36, -.22) * ma; pl = Vector3(-.8, -.8, .2); hb = Mens.handstand(0, Vector3(1, .05, -.15), Vector3(0, 0, 1))
			"armen":      # armen over elkaar
				var b2: Vector3 = m.loc[2] * ma; h = b2 + m.B[2] * (Vector3(.115, .055, -.225) if i == 0 else Vector3(-.105, .015, -.255)) * ma; pl = Vector3(s * 1.0, -.75, -.1); hb = Mens.handstand(i, Vector3(-s, .22, .12), Vector3(0, .0, 1))
		if w.deel.get("arm_om") != null and i == (0 if (w.n.transform.affine_inverse() * (w.deel.arm_om as Vector3)).x < 0.0 else 1): h = w.n.transform.affine_inverse() * (w.deel.arm_om as Vector3); var sch: Vector3 = m.schouder(i); if h.distance_to(sch) > .52 * ma: h = sch + (h - sch).normalized() * .52 * ma      # hand om de arm van wie haar helpt
		if w.deel.has("trekt"): h = w.n.transform.affine_inverse() * (w.deel.trekt as Vector3) + Vector3(s * .10, 0, 0); pl = Vector3(s, -.6, .3); hb = Mens.handstand(i, Vector3(-s * .4, .1, -1), Vector3(-s, 0, 0))      # houdt haar tas vast
		if w.deel.has("draagt"):      # een doos voor de buik
			h = Vector3(s * .175, 1.02 * ma, -.33 * ma); pl = Vector3(s, -.8, .3); hb = Mens.handstand(i, Vector3(-s * .35, .1, -1), Vector3(-s, .15, .1)); if i == 0: w.deel.draagt.position = Vector3(0, 1.04 * ma, -.40 * ma)
		if w.deel.has("duwt"): h = Vector3(s * .25, 1.02 * ma, -.47 * ma); pl = Vector3(s, -.6, .4); hb = Mens.handstand(i, Vector3(0, -.2, -1), Vector3(0, -1, 0))      # handen aan de brancard
		var oml: float = 1.0 - e; var mond: Vector3 = m.loc[4] * ma if m.loc[4] != Vector3.ZERO else m.schouder(1) + Vector3(-.15, .15, 0)
		if w.soort == "" and w.deel.has("kijkt") and oml > .6 and w.stil < 9999.0:      # iemand ziet wat er ligt: hand voor de mond, bellen, of handen in de zij
			w.deel["reactie"] = minf(1.0, w.deel.get("reactie", 0.0) + dt * 1.3); var re: float = smoothstep(0.0, 1.0, w.deel.reactie)
			match w.id % 3:
				0: if i == 1: h = h.lerp(mond + m.B[4] * Vector3(.015, -.005, -.155) * ma, re); pl = Vector3(.6, -1, .1); hb = Mens.handstand(1, Vector3(-.75, .62, .1), Vector3(-.1, .1, 1)) if re > .5 else null
				1: if i == 1: h = h.lerp(mond + m.B[4] * Vector3(.115, .035, -.045) * ma, re); pl = Vector3(.8, -.8, .2); hb = Mens.handstand(1, Vector3(-.15, .95, .15), Vector3(-1, 0, 0)) if re > .5 else null
				2: h = h.lerp(m.heupkop(i) + Vector3(s * .10, .12, -.02) * ma, re); pl = Vector3(s, -.1, .5)
		if w.deel.get("hef", 0.0) > 0.0 and (i == 1 or w.deel.get("hef2", false)): var hf: float = smoothstep(0.0, 1.0, w.deel.hef); h = h.lerp(m.schouder(i) + (Vector3(.16, .30, .10) if not w.deel.hef2 else Vector3(s * .06, .46, -.10)) * ma, hf); pl = Vector3(s, -.3, .2); hb = Mens.handstand(i, Vector3(0, 1, 0), Vector3(0, 0, -1)) if hf > .5 else hb
		if w.deel.get("buikgreep", 0.0) > 0.0: h = h.lerp(m.loc[1] * ma + m.B[1] * Vector3(s * .06, -.03 + i * .05, -.20) * ma, w.deel.buikgreep); pl = Vector3(s, -.4, .2); hb = Mens.handstand(i, Vector3(-s, .15, 0), Vector3(0, 0, 1)) if w.deel.buikgreep > .5 else hb
		if i == 1 and w.deel.get("stoot", 0.0) > 0.0: h = h.lerp(m.schouder(1) + Vector3(-.12, .06, -.60) * ma, w.deel.stoot); pl = Vector3(.8, -.5, .3)
		if w.deel.get("graai", 0.0) > 0.0: h = h.lerp(mond + Vector3(s * .10 + sin(w.klok * 17.0 + i * 2.0) * .07, -.06 + cos(w.klok * 13.0 + i) * .06, -.13) * ma, w.deel.graai); pl = Vector3(s, -.5, .1)
		if w.deel.get("schrik", 0.0) > 0.0: h = h.lerp(m.schouder(i) + Vector3(s * .06, .02, -.34) * ma, smoothstep(0.0, .5, w.deel.schrik)); hb = Mens.handstand(i, Vector3(0, 1, -.2), Vector3(0, .1, -1)) if w.deel.schrik > .5 else hb
		if geb: var gz: Array = Gebaar.hand(w, i, h, pl, hb, mond); h = gz[0]; pl = gz[1]; hb = gz[2]
		if hsl: var hz: Array = leven.spel.herstel.houding(w, i, h, e); if hz.size(): h = hz[0]; pl = hz[1]; hb = hz[2]
		m.arm(i, h, pl, hb)
	if w.deel.has("schrik"): w.deel.schrik = maxf(0.0, w.deel.schrik - dt * .55)
	m.greep(w.soort == "hond" or w.soort == "paraplu"); m.klaar()
	if geb or w.deel.has("bezem"): Gebaar.na(w)
	if w.deel.has("tas"): Gebaar.tas_mee(w)
	if hsl: leven.spel.herstel.plaats(w)
	if w.hond: w.hond.volg(w, dt)
	if w.soort == "rook" and w.deel.has("vuur"): w.deel.vuur.position = m.loc[10] * ma + m.B[10] * Vector3(.062, -.075, -.045) * ma; w.deel.vuur.get_child(0).emitting = w.af < 25
static func _paraplu(k: Color) -> Node3D:
	var n := Node3D.new(); var b = Bw.Bouw.new(); b.rond("staal", Vector3(0, -.10, 0), Vector3(0, .80, 0), .005, .005, 6); b.rond("zwart", Vector3(0, -.13, 0), Vector3(0, .02, 0), .013, .013, 8); b.rond("staal", Vector3(0, .80, 0), Vector3(0, .87, 0), .004, .002, 5); var R := .54
	for i in 8:
		var a := TAU * i / 8; var a2 := TAU * (i + 1) / 8
		for j in 5:
			var q := func(w: float, t: float) -> Vector3: var bol := R * sin(t * 1.25) / sin(1.25); var z := .80 - .24 * (1.0 - cos(t * 1.25)) / (1.0 - cos(1.25)); return Vector3(cos(w) * bol, z, sin(w) * bol)
			var t0 := j / 5.0; var t1 := (j + 1) / 5.0; var p0: Vector3 = q.call(a, t0); var p1: Vector3 = q.call(a2, t0); var p2: Vector3 = q.call(a2, t1); var p3: Vector3 = q.call(a, t1); var nn := (p2 - p0).cross(p3 - p1).normalized(); nn *= signf(nn.y); b.vlak("plaat", p0, p1, p2, p3, nn); b.vlak("plaat", p3 - Vector3(0, .002, 0), p2 - Vector3(0, .002, 0), p1 - Vector3(0, .002, 0), p0 - Vector3(0, .002, 0), -nn)
		b.rond("staal", Vector3(0, .54, 0), Vector3(cos(a) * .27, .735, sin(a) * .27), .0018, .0018, 4, false)
	var mi := MeshInstance3D.new(); mi.mesh = b.klaar(); n.add_child(mi); mi.set_instance_shader_parameter("verf_i", Vector4(k.r, k.g, k.b, 0)); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; return n
# ------------------------------------------------------------------ vaste gezichten: de roker bij het portiek en de buurvrouw bij de deur
func _vaste_mensen() -> void:
	var c := Vector2i(roundi(jebbe.position.x / 60.0), roundi(jebbe.position.z / 120.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var k := c + Vector2i(dx, dz)
			if not wereld.vakken.has(k) or lopers.any(func(q): return q.vast and q.deel.get("vak") == k): continue
			var st := Wereld.soort(k.x, k.y); var q := RandomNumberGenerator.new(); q.seed = hash(Vector3i(k.x, k.y, 901)); var p := Vector2.ZERO; var soort := ""; var dir := Vector2(1, 0)
			if st == "hoofd": p = Vector2(13.7, -20.9 + 40.0 * (q.randi() % 2) + 1.6); soort = "rook"; dir = Vector2(-1, 0)
			elif st in ["70", "30", "nieuw"] and q.randf() < .6: var kant := -1 if q.randf() < .5 else 1; p = Vector2(kant * ((4.5 if kant < 0 else 6.5) + 1.7), q.randf_range(-36, 36)); soort = "armen"; dir = Vector2(-kant, 0)
			else: continue
			p += Vector2(k.x * 60.0, k.y * 120.0)
			if p.distance_to(Vector2(jebbe.position.x, jebbe.position.z)) > 80.0 or (teller > 60 and (p.distance_to(Vector2(jebbe.position.x, jebbe.position.z)) < 25.0 or p.distance_to(Vector2(jebbe.position.x, jebbe.position.z)) < 62.0 and kijk.is_position_in_frustum(Vector3(p.x, 1.0, p.y)))): continue      # nooit waar je bij staat uit het niets
			var wie_: String = ["henk", "mehmet", "naomi"][q.randi() % 3] if soort == "rook" else ["truus", "anja"][q.randi() % 2]
			if schuld and not schuld.leeft(wie_) or leven and (k == Vector2i.ZERO or not leven.vrij(wie_)): continue
			var na: Vector3 = wereld.duw_stil(Vector3(p.x, 0, p.y), .34); var w := _maak_loper(wie_, q.randi(), soort); w.vast = true; w.deel["vak"] = k; w.p = Vector2(na.x, na.z); w.dir = dir; w.loop = 0.0; w.h = Wereld.hoogte(na); w.fase = 0.0; lopers.append(w)
			if soort == "rook": sigaret(w)
func sigaret(w) -> void:
	var s := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .004; cm.bottom_radius = .004; cm.height = .07; cm.radial_segments = 6; s.mesh = cm; s.rotation = Vector3(1.2, .4, 0); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(.85, .83, .78); s.material_override = sm; w.n.add_child(s); w.deel["vuur"] = s
	var g := GPUParticles3D.new(); g.amount = 26; g.lifetime = 3.2; var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(.2, 1, 0); pm.spread = 9; pm.initial_velocity_min = .16; pm.initial_velocity_max = .26; pm.gravity = Vector3(.03, .03, .02); pm.scale_min = .5; pm.scale_max = 1.0; pm.turbulence_enabled = true; pm.turbulence_noise_strength = .25; pm.turbulence_noise_scale = 3.0; pm.color_ramp = verkeer.nevel_mat.color_ramp; var qm := QuadMesh.new(); qm.size = Vector2(.09, .09); qm.material = verkeer.nevel_mesh.material; g.process_material = pm; g.draw_pass_1 = qm; g.position = Vector3(0, .035, 0); s.add_child(g)
# ------------------------------------------------------------------ Jebbe loopt ertegenaan
func duw(p: Vector3, r_: float) -> Vector3:
	var gr := Wereld.grond(p)
	for w in dichtbij:
		if p.y - gr > 1.7: continue
		var q := Vector2(p.x, p.z)
		if w is Loper:
			var d: Vector2 = q - w.p; var R := .22 + r_
			if d.length() < R and d.length() > .001: q = w.p + d.normalized() * R
		else:
			var c := Geometry2D.get_closest_point_to_segment(q, w.r - w.fwd * .30, w.f + w.fwd * .34); var d: Vector2 = q - c; var R := .19 + r_
			if d.length() < R and d.length() > .001: q = c + d.normalized() * R
		p.x = q.x; p.z = q.y
	return p

# ------------------------------------------------------------------ aanrijdingen
func _aanrijdingen() -> void:
	for a in verkeer.wagens:
		var sn: float = a.vel.length() if a.los else a.v
		if sn < .9 or a.op_afstand: continue
		for w in fietsers.duplicate():
			if w.f.distance_squared_to(a.f) > 60.0: continue
			var hit := false
			for z in [w.f + w.fwd * .34, w.c, w.r - w.fwd * .34, (w.f + w.c) * .5]: if _tegen(a, z, .16): hit = true; break
			if hit: omver(w, a)
		for w in lopers.duplicate():
			if w.p.distance_squared_to(a.f) < 45.0 and _tegen(a, w.p, .20): omver(w, a)
static func _tegen(a, p: Vector2, m: float) -> bool: var u: Vector2 = p - a.midden(); return absf(u.dot(Vector2(-a.fwd.y, a.fwd.x))) < a.M.W + m and absf(u.dot(a.fwd)) < a.M.L + m
func omver(w, a, duw := Vector3.ZERO):
	if bn: bn.neem(w)
	var fiets: bool = w is Fietser
	## van fietser of voetganger naar slap lichaam; de auto doet de rest
	var s = Slacht.new(); add_child(s); s.nr = w.id; var mv := Vector2.ZERO; var eigen: Vector2
	if a: mv = a.vel if a.los else a.fwd * a.v
	if w is Fietser:
		eigen = w.fwd * w.v; var v3 := Vector3(eigen.x, 0, eigen.y) + duw; w.x.rotation.z = w.x.hel; w.x.zet(true); w.x.rotation = Vector3(0, atan2(-w.fwd.x, -w.fwd.y), w.x.hel); var tf: Transform3D = w.x.global_transform; tf.origin.y = w.x.position.y; s.maak(w.x.mens, Transform3D(w.x.basis, w.x.position), func(_p): return v3, verkeer, sfx); var k := Slacht.Wrak.new(); add_child(k); w.x.get_parent().remove_child(w.x); k.add_child(w.x); w.x.lamp.visible = false; w.x.telnode.visible = false; k.maak(w.x, Transform3D(w.x.basis, w.x.position), v3, verkeer, sfx); wrakken.append(k); w.tik.stop(); fietsers.erase(w)
	else:
		eigen = w.dir * w.v; var v3 := Vector3(eigen.x, 0, eigen.y) + duw; s.maak(w.mens, w.n.transform, func(_p): return v3, verkeer, sfx)
		if w.hond: var h = w.hond; w.n.remove_child(h); s.add_child(h); s.set_meta("hond", h)
		if leven: leven.spel.herstel.val(w, s)
		if w.plu: w.plu.queue_free()
		w.n.queue_free(); lopers.erase(w)
	if w is Loper and w.deel.has("leven"): s.set_meta("leven", w.deel.leven)
	if w is Loper and w.deel.has("naaste"): s.set_meta("naaste", w.deel.naaste); s.set_meta("stem", s.naam); s.naam = "naaste"
	slacht.append(s)
	if a: s.auto_v = (mv - eigen).length(); a.set_meta("raakte", true)
	if a and a.speler and leven: leven.spel.praatjes.zag("aanrijden", s.p, s.naam)
	if sfx: s.gil = Stem.speel(("fiets_" if fiets else "roep_") + s.get_meta("stem", s.naam), s, .8, 2.0)      # van de fiets gereden: gillen
	if a and not a.speler and not a.los: a.nood = 9.0
	if a and gevallen.is_valid(): gevallen.call(s, a)
	return s
func _slachtoffers(dt: float) -> void:
	for s in slacht.duplicate():
		s.tik(dt, jebbe.position)
		if s.baas != 0: continue
		if s.gebeld > 0.0 and (s.rest > 1.0 or s.t > 8.0): s.gebeld += dt
		elif s.rest > 1.0 and s.t > 26.0 and lopers.any(func(q): return q.deel.get("kijkt") == s): s.gebeld = .1      # een omstander belt
		if (s.gebeld > 55.0 and s.af > 32.0 and not (leven and leven.spel.ambu.bezig_met(s))) or s.af > 170.0 and not _blijft(s.p) or s.meegenomen:
			slacht.erase(s); s.queue_free()
			for q in lopers: if q.deel.get("kijkt") == s: q.deel.erase("kijkt")
	for k in wrakken.duplicate():
		if k.baas != 0: continue
		k.tik(dt)
		if k.t > 5.0 and not _blijft(Vector2(k.P[0].x, k.P[0].z)) and Vector2(jebbe.position.x, jebbe.position.z).distance_to(Vector2(k.P[0].x, k.P[0].z)) > 120.0: wrakken.erase(k); k.queue_free()
func _omstander(w: Loper, doel: float) -> float:
	## wie dichtbij een ongeluk loopt, gaat kijken
	if geweld_t > 0.0 and w.p.distance_to(geweld_p) < 7.0 and not w.deel.has("spring") and w.klok > w.deel.get("bang", -9.0):      # wie erbij staat wijkt terug
		w.deel["bang"] = w.klok + 2.5 + (w.id % 3); w.deel["spring"] = [(w.p - geweld_p).normalized() if w.p.distance_to(geweld_p) > .1 else -w.dir, .75]
	if w.deel.has("kijkt"):
		var s = w.deel.kijkt
		if not is_instance_valid(s): w.deel.erase("kijkt"); return doel
		var d: float = s.p.distance_to(w.p); w.stil = 0.0; return 0.0 if d < 2.7 + (w.id % 4) * .5 + (4.0 if geweld_t > 0 else 0.0) else minf(1.6, w.v0 * 1.25)
	if slacht.size() and (teller + w.id) % 31 == 0 and not w.over:
		for s in slacht:
			if s.p.distance_to(w.p) < 24.0 and s.rest > .6: w.deel["kijkt"] = s; break
	return doel
