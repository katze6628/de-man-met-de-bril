extends Node3D
## Rijdend verkeer. Elke auto volgt met zijn voorwielen een echte rijlijn; de achteras wordt meegetrokken, zoals in het echt.
## Wielen draaien precies zo ver als ze over de grond afleggen en staan elk op hun eigen stukje wegdek.
## Richtingen: 0 noord (-Z), 1 oost (+X), 2 zuid (+Z), 3 west (-X). Rechts rijden; rechts van richting d is richting d+1.
const Ambu := preload("res://scripts/nl_ambulance.gd"); const Auto := preload("res://scripts/nl_auto.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const Borden := preload("res://scripts/nl_borden.gd")
const D := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
const RING := 9.4; const RA := 7.0; const YC := 13.927      # rijlijn op de rotonde, straal van op- en afrit, afstand van het middelpunt daarvan
const STAP := .5
const KLEUR := [Color(.42, .43, .44), Color(.025, .025, .028), Color(.62, .62, .60), Color(.07, .085, .11), Color(.16, .165, .17), Color(.045, .09, .20), Color(.32, .035, .035), Color(.30, .28, .23), Color(.10, .16, .13)]
class Wagen:
	var denk_t := 0.0; var spoed := false; var halt := {}; var chauf_weg := false; var zij := 0.0; var zij_doel := 0.0      # ambulance: rijdt ergens heen en stopt daar
	var id := 0; var t := 0; var M: Dictionary; var pad: Dictionary; var plan: Array = []; var s := 0.0; var v := 0.0; var a := 0.0; var a_doel := 0.0
	var f := Vector2.ZERO; var r := Vector2.ZERO; var fwd := Vector2(0, -1); var tan_ := Vector2(0, -1); var stuur := 0.0; var gier := 0.0; var basis := 2.7; var neus := .8
	var factor := 1.0; var trek := 1.7; var toegang := false; var wacht := 0.0; var stil := 0.0; var nood := 0.0; var toeter := 0.0; var voor_jebbe := false; var knip := 0; var knip_t := 0.0; var denk := 0; var door := 0; var straf := 0.0
	var n: Node3D; var lijf: Node3D; var romp: MeshInstance3D; var remn: MeshInstance3D; var rem := 0.0; var kl := []; var wiel := []; var hoek := [0.0, 0.0, 0.0, 0.0]; var wy := [0.0, 0.0, 0.0, 0.0]; var wp := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var y := 0.0; var yv := 0.0; var duik := 0.0; var duik_v := 0.0; var rol := 0.0; var rol_v := 0.0; var lamp: SpotLight3D; var nevel: GPUParticles3D; var band_g: AudioStreamPlayer3D; var motor_g: AudioStreamPlayer3D; var hi := true; var af := 0.0
	# vrij rijden en schade
	var los := false; var speler := false; var bestuurd := true; var geschrokken := false; var vel := Vector2.ZERO; var pos := Vector2.ZERO; var gw := 0.0; var massa := 1100.0; var traag := 1600.0; var gas := 0.0; var rem_ := 0.0; var hand := false; var slip := 0.0; var scheef := 0.0; var motor := 1.0; var klap := 0.0; var stoom := false; var klep := 0.0; var geduwd := false; var kapot_t := 0.0; var toeren := 0.0
	var zacht = null; var schrik := 0.0; var chauf = null; var chauf_n := ""; var chauf_jas := Color(); var slot := false; var kijk := 0.0; var houd := 0.0; var deur_n = null; var deur_a := 0.0; var deur_d := 0.0; var deur_m := []; var a_v := 0.0; var a_z := 0.0; var weg := 0; var wieluit := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var wiel_weg := [false, false, false, false]; var sleep := 0.0; var bak := 0; var toer_as := 0.0; var stand := 1; var koppel := 1.0; var wisselt := 0.0; var naar := 1; var draait := true; var spin := 0.0; var bloed: Array = []; var binnen = null; var vastp := {}; var rood_t := 0.0; var net_op := 0.0; var knip_e := 0; var knip_bocht := 0.0; var wbloed := [0.0, 0.0, 0.0, 0.0]; var wspoor := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; var hob := [0.0, 0.0, 0.0, 0.0]; var om_e := 0.0; var om_w := 0.0; var vastk := false; var sinds := 1.0; var afslag := false; var start_na := 0.0
	var dp: Array = []; var dk: Array = []; var sterren: Array = []; var ruit := [0.0, 0.0, 0.0]; var kort := [0.0, 0.0, 0.0, 0.0]; var mats: Array = []; var rood; var licht_kapot := [false, false]; var kleur := Color.WHITE; var kent := 0; var op_afstand := false; var net_id := 0; var chauf_van := 0; var eigen := false; var los_p := Vector2.INF; var los_n := 0; var mee_m = null; var mee_van := 0
	func midden() -> Vector2: return pos if los else f + fwd * M.voor
var botsen; var rijdt = null; var wagens: Array = []; var wereld; var buurt = null; var jebbe; var sfx; var aantal := 20; var druk := 1.0; var nat := 0.0; var klok := 0.0; var teller := 0; var paden := {}; var botst := {}; var dichtbij: Array = []; var r := RandomNumberGenerator.new(); var volg_id := 0; var kijk: Camera3D
var opgeruimd := 0; var geraakt := Callable(); var g_band; var g_motor; var g_toeter; var nevel_mesh: QuadMesh; var nevel_mat: ParticleProcessMaterial; var knip_mesh: SphereMesh
func start(w, j, c: Camera3D) -> void:
	wereld = w; jebbe = j; kijk = c; w.verkeer = self; r.randomize(); g_band = load("res://assets/geluid/band.res"); g_motor = load("res://assets/geluid/motor.res"); g_toeter = load("res://assets/geluid/toeter.res")
	knip_mesh = SphereMesh.new(); knip_mesh.radius = .05; knip_mesh.height = .07; knip_mesh.radial_segments = 10; knip_mesh.rings = 5; knip_mesh.material = Auto.mat("knipper")
	var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(.5, 0); gt.width = 64; gt.height = 64
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = gt; m.albedo_color = Color(.80, .83, .86, .085); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.roughness = 1.0; m.proximity_fade_enabled = true; m.proximity_fade_distance = .3; nevel_mesh = QuadMesh.new(); nevel_mesh.size = Vector2(.55, .55); nevel_mesh.material = m
	nevel_mat = ParticleProcessMaterial.new(); nevel_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; nevel_mat.emission_box_extents = Vector3(.75, .05, .15); nevel_mat.direction = Vector3(0, .5, 1); nevel_mat.spread = 25; nevel_mat.initial_velocity_min = .6; nevel_mat.initial_velocity_max = 1.8; nevel_mat.gravity = Vector3(0, -1.2, 0); nevel_mat.scale_min = .6; nevel_mat.scale_max = 1.7; var cu := Curve.new(); cu.add_point(Vector2(0, .4)); cu.add_point(Vector2(1, 1.6)); var ct := CurveTexture.new(); ct.curve = cu; nevel_mat.scale_curve = ct
	var g2 := Gradient.new(); g2.set_color(0, Color(1, 1, 1, .9)); g2.set_color(1, Color(1, 1, 1, 0)); var g3 := GradientTexture1D.new(); g3.gradient = g2; nevel_mat.color_ramp = g3
	botsen = load("res://scripts/nl_botsen.gd").new(); botsen.start(self); wereld.geluid = sfx; vul()
func vul() -> void:
	for i in 400:
		if _tel() < aantal: _nieuw(true)
# ------------------------------------------------------------------ wegennet
const KN := 100000      # knooppunten van Bolle beginnen hier te tellen
static func rechts(d: int) -> Vector2: return D[(d + 1) % 4]
static func plek(k: Vector2i) -> Vector2: return Wereld.Kaartdata.B.plek(k) if k.x >= KN else Vector2(k.x * 60.0, (k.y + .5) * 120.0)
static func ring(k: Vector2i) -> bool: return k.x < KN and posmod(k.x + 4, 13) == 5
static func arm(k: Vector2i, d: int) -> bool:
	if k.x >= KN: return Wereld.Kaartdata.B.arm(k, d)
	if d % 2 == 1: return true
	return Wereld.soort(k.x, k.y if d == 0 else k.y + 1) != "polder"
static func buur(k: Vector2i, d: int) -> Vector2i: return Wereld.Kaartdata.B.buur(k, d) if k.x >= KN else k + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][d]
static func straat(k: Vector2i, d: int) -> String: return Wereld.Kaartdata.B.straat(k, d) if k.x >= KN else "weg" if d % 2 == 1 else Wereld.soort(k.x, k.y if d == 0 else k.y + 1)
static func naast(st: String) -> float: return {"weg": 1.65, "hoofd": 1.65, "laan": 1.65, "bedrijf": 1.5}.get(st, 1.25)
static func hard(st: String) -> float: return {"weg": 11.5, "hoofd": 12.0, "laan": 14.5, "bedrijf": 9.0}.get(st, 7.4)
static func zone(k: Vector2i) -> float: return 15.0 if ring(k) else 10.0
static func _pad(punten: PackedVector2Array, vmax: float) -> Dictionary:
	## gelijkmatig verdelen en per punt de snelheid die de bocht toelaat
	var cum := [0.0]
	for i in range(1, punten.size()): cum.append(cum[i - 1] + punten[i].distance_to(punten[i - 1]))
	var L: float = cum[-1]; var n := maxi(2, int(ceil(L / STAP))); var p := PackedVector2Array(); var j := 0; var vm := PackedFloat32Array()
	for i in n + 1:
		var x := L * i / n
		while j < cum.size() - 2 and cum[j + 1] < x: j += 1
		p.append(punten[j].lerp(punten[j + 1], clampf((x - cum[j]) / maxf(cum[j + 1] - cum[j], .0001), 0, 1)))
	for i in n + 1:
		var q := clampi(i, 2, n - 2) if n > 4 else 1; var a := p[q] - p[maxi(q - 2, 0)]; var b := p[mini(q + 2, n)] - p[q]; var k := absf(a.angle_to(b)) / maxf(.1, (a.length() + b.length()) * .5); vm.append(minf(vmax, sqrt(2.3 / maxf(k, .001))))
	return {"p": p, "vm": vm, "L": L, "st": L / n}
func baan(k: Vector2i, d: int) -> Dictionary:
	if k.x >= KN: return Wereld.Kaartdata.B.baan(k, d, get_script())
	## rijstrook van knooppunt k in richting d naar het volgende
	var key := Vector4i(k.x, k.y, d, -1)
	if not paden.has(key):
		var st := straat(k, d); var o := rechts(d) * naast(st); var b := buur(k, d); var p0: Vector2 = plek(k) + D[d] * zone(k) + o; var p1: Vector2 = plek(b) - D[d] * zone(b) + o; var q := _pad(PackedVector2Array([p0, p1]), hard(st))
		if st in ["70", "30", "nieuw"]:
			for i in q.p.size():
				var z: float = q.p[i].y
				if absf(absf(z - roundf(z / 120.0) * 120.0) - Wereld.DREMPEL) < 2.6: q.vm[i] = 4.6      # drempel
		q.merge({"van": k, "naar": b, "d": d, "knoop": false, "st_": st, "stop": 99.0}); paden[key] = q
	return paden[key]
func kruising(k: Vector2i, d: int, e: int) -> Dictionary:
	if k.x >= KN: return Wereld.Kaartdata.B.kruising(k, d, e, get_script())
	## rijlijn over knooppunt k, binnenkomend in richting d, weg in richting e
	var key := Vector4i(k.x, k.y, d, e)
	if paden.has(key): return paden[key]
	var c := plek(k); var o0 := rechts(d) * naast(straat(k, (d + 2) % 4)); var o1 := rechts(e) * naast(straat(k, e)); var pt := PackedVector2Array(); var q: Dictionary
	if ring(k):
		var c0: Vector2 = -D[d] * YC + rechts(d) * (1.65 + RA); var c1: Vector2 = D[e] * YC + rechts(e) * (1.65 + RA); pt.append(c - D[d] * 15.0 + rechts(d) * 1.65)
		var h0 := (-rechts(d)).angle(); var h1 := (-c0).angle(); var lin := 0.0
		for i in 13: pt.append(c + c0 + Vector2.from_angle(lerp_angle(h0, h1, i / 12.0)) * RA)
		for i in range(1, pt.size()): lin += pt[i].distance_to(pt[i - 1])
		var a0 := c0.angle(); var a1 := c1.angle(); var sw := fposmod(a0 - a1, TAU); var n := int(ceil(sw / .06))      # linksom = afnemende hoek in (x, z)
		for i in range(1, n): pt.append(c + Vector2.from_angle(a0 - sw * i / n) * RING)
		h0 = (-c1).angle(); h1 = (-rechts(e)).angle()
		for i in 13: pt.append(c + c1 + Vector2.from_angle(lerp_angle(h0, h1, i / 12.0)) * RA)
		pt.append(c + D[e] * 15.0 + rechts(e) * 1.65); q = _pad(pt, 6.2); q.merge({"in": a0, "sw": sw, "lin": lin, "stop": .5})
	else:
		var bocht := posmod(e - d, 4)
		if bocht == 0: pt.append_array([c - D[d] * 10.0 + o0, c + D[e] * 10.0 + o1])
		else:
			var K := o0 + o1; pt.append(c - D[d] * 10.0 + o0)
			if bocht == 1:      # rechtsaf: eerst doorrijden, dan pas insturen, anders gaat de achterband over de stoep
				var A: Vector2 = K - D[d] * 4.5; var B: Vector2 = K + D[e] * 8.2
				for i in 25: pt.append(c + A.bezier_interpolate(K - D[d] * 1.5, K + D[e] * 2.8, B, i / 24.0) - rechts(e) * .42 * pow(sin(PI * clampf((i / 24.0 - .25) / .75, 0, 1)), 2.0))
			else:
				var m: Vector2 = K - D[d] * 7.0 + D[e] * 7.0
				for i in 17: pt.append(c + m + Vector2.from_angle(lerp_angle((-D[e]).angle(), D[d].angle(), i / 16.0)) * 7.0)
			pt.append(c + D[e] * 10.0 + o1)
		var sn := hard(straat(k, e)) if d % 2 == 0 or bocht else 11.5; q = _pad(pt, sn if bocht == 0 else 6.5); q.merge({"stop": 10.0 - (9.5 if d % 2 == 0 else 5.0)})
	q.merge({"van": k, "naar": k, "d": d, "e": e, "knoop": true, "ring": ring(k), "rang": (3 if posmod(e - d, 4) != 3 else 2) if d % 2 == 1 else (1 if posmod(e - d, 4) != 3 else 0)}); paden[key] = q
	return q
func _botsen(a: Dictionary, b: Dictionary) -> bool:
	## kruisen of raken deze twee rijlijnen elkaar?
	if a.d == b.d: return false
	var key := [a.van, a.d, a.e, b.d, b.e]
	if not botst.has(key):
		var u := false
		for i in range(int(a.stop / a.st), a.p.size(), 2):
			for j in range(int(b.stop / b.st), b.p.size(), 2):
				if a.p[i].distance_squared_to(b.p[j]) < 5.3: u = true; break
			if u: break
		botst[key] = u
	return botst[key]
func _verder(w: Wagen) -> void:
	## route: altijd minstens de volgende twee stukken weten
	while w.plan.size() < 3:
		var l: Dictionary = w.plan[-1] if w.plan.size() else w.pad
		if l.knoop: w.plan.append(baan(l.van, l.e))
		elif l.naar.x >= KN: w.plan.append(kruising(l.naar, l.da, Wereld.Kaartdata.B.keuze(l, r)))
		else:
			var k: Vector2i = l.naar; var keus := []; var som := 0.0
			for e in 4:
				if e == (l.d + 2) % 4 or not arm(k, e): continue
				var g := 1.0
				if ring(k): g = 1.0 if e != l.d else 1.4
				elif e % 2 == 1: g = 3.0 if e == l.d else 1.0
				else: g = .35 if l.d % 2 == 1 else .5
				keus.append([e, g]); som += g
			var x := r.randf() * som
			for q in keus:
				x -= q[1]
				if x <= 0 or q == keus[-1]: w.plan.append(kruising(k, l.d, q[0])); break
# ------------------------------------------------------------------ komen en gaan
func _nieuw(begin := false) -> bool:
	var p := Vector2(jebbe.position.x, jebbe.position.z); var k := Vector2i(roundi(p.x / 60.0) + r.randi_range(-3, 3), floori(p.y / 120.0) + r.randi_range(-1, 1)); var d := r.randi() % 4
	if p.x > 3870.0:
		var q_: Array = Wereld.Kaartdata.laad().strook(p, klok, r)
		if q_.is_empty(): return false
		k = q_[0]; d = q_[1]
	elif not arm(k, d): return false
	var st := straat(k, d)
	if r.randf() > {"weg": .8, "hoofd": 1.0, "laan": 1.0, "bedrijf": .5, "ring": 1.0, "polder": .8, "straat": .30, "hof": .05, "oud": .10}.get(st, .35): return false
	var b := baan(k, d); if b.L < 14.0: return false
	var s := r.randf_range(4.0, b.L - 6.0); var q: Vector2 = b.p[int(s / b.st)]; var af := q.distance_to(p)
	if af < (24.0 if begin else 62.0) or af > 185.0 or not wereld.vakken.has(Vector2i(roundi(q.x / 60.0), roundi(q.y / 120.0))): return false
	if not begin and af < 150.0 and kijk.is_position_in_frustum(Vector3(q.x, 1, q.y)) and wereld.straal(Vector3(q.x, 1, q.y), kijk.global_position) > .99 and _zicht(q): return false
	for w in wagens:
		if w.f.distance_to(q) < 17.0: return false
	if buurt:
		for w in buurt.fietsers: if w.c.distance_to(q) < 14.0: return false
		for w in buurt.lopers: if not w.vast and w.p.distance_to(q) < 16.0: return false
	var w := Wagen.new(); volg_id += 1; w.id = volg_id; w.denk = volg_id % 5; w.denk_t = w.denk * .0167; w.t = Auto.KANS[r.randi() % Auto.KANS.size()]; w.M = Auto.MAAT[w.t]; w.basis = w.M.achter - w.M.voor; w.neus = w.M.L + w.M.voor; w.pad = b; w.s = s; w.factor = r.randf_range(.86, 1.08); w.trek = r.randf_range(1.3, 2.1); w.v = b.vm[int(s / b.st)] * w.factor * .9; var ri_: Vector2 = (b.p[mini(int(s / b.st) + 1, b.p.size() - 1)] - b.p[maxi(int(s / b.st) - 1, 0)]).normalized(); w.fwd = ri_; w.tan_ = ri_; w.f = q; w.r = q - ri_ * w.basis
	_verder(w); _bouw(w); wagens.append(w)
	for i in 4:
		w.wp[i] = _wielpunt(w, i); w.wy[i] = Wereld.hoogte(Vector3(w.wp[i].x, 60.0 if b.get("dek", false) else -60.0, w.wp[i].y))
	w.y = (w.wy[0] + w.wy[1] + w.wy[2] + w.wy[3]) * .25; _zet(w, .016); return true
func _zicht(q: Vector2) -> bool:
	## staat er geen huizenrij tussen camera en deze plek?
	var a := Vector3(q.x, 1.2, q.y); var c := kijk.global_position; c.y = 1.4
	if q.x > 3870.0: return Wereld.Kaartdata.laad().zicht(a, c)
	for k in wereld.vakken:
		if Vector2(k.x * 60.0 - (a.x + c.x) * .5, k.y * 120.0 - (a.z + c.z) * .5).length() > 170.0: continue
		for b in wereld.vakken[k].d:
			if b.size.y > 4.0 and b.intersects_segment(a, c) != null: return false
	return true
func _tel() -> int:
	var n := 0
	for w in wagens: n += 0 if w.los or w.spoed else 1
	return n
func _bouw(w: Wagen, kleur = null, kent := -1) -> void:
	w.n = Node3D.new(); add_child(w.n); w.lijf = Node3D.new(); w.n.add_child(w.lijf); var c: Color = KLEUR[r.randi() % KLEUR.size()] if w.t != 2 else [Color(.66, .66, .64), Color(.62, .62, .60), Color(.20, .22, .24)][r.randi() % 3]
	if kleur != null: c = kleur
	w.kleur = c; w.romp = MeshInstance3D.new(); w.romp.mesh = Auto.romp(w.t, 0); w.lijf.add_child(w.romp); w.romp.set_instance_shader_parameter("lak", Vector4(c.r, c.g, c.b, w.t)); w.remn = MeshInstance3D.new(); w.remn.mesh = Auto.achter(w.t); w.remn.material_override = Auto.mat("achterlicht_aan"); w.lijf.add_child(w.remn)
	var L: float = w.M.L; var kn := kent if kent >= 0 else r.randi() % 8; w.kent = kn; wereld._bordje({"n": w.lijf}, Borden.vak("kent", kn), Vector3(0, w.M.kv.x, w.M.kv.y), PI, Vector2(.52, .11), false, 40.0); wereld._bordje({"n": w.lijf}, Borden.vak("kent", kn), Vector3(0, w.M.ka.x, w.M.ka.y), 0, Vector2(.52, .11), false, 40.0)
	for q in w.lijf.get_children(): if q.position != Vector3.ZERO: q.set_meta("plek", q.position)
	for z in [-1, 1]:
		var g := Node3D.new(); w.lijf.add_child(g); g.visible = false; w.kl.append(g)
		for q in [Vector3(z * w.M.lv.x, w.M.lv.y, w.M.lv.z), Vector3(z * w.M.la.x, w.M.la.y, w.M.la.z)]:
			var b := MeshInstance3D.new(); b.mesh = knip_mesh; b.position = q; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(b)
	for i in 4:
		var q := MeshInstance3D.new(); q.mesh = Auto.wiel(0, w.t); w.n.add_child(q); w.wiel.append(q)
	var o := MeshInstance3D.new(); o.mesh = Auto.schaduw(w.t); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.n.add_child(o); w.n.set_meta("schaduw", o)
	if Ambu.is_ambu(w.t, c): Ambu.kleed(w)
	w.lamp = SpotLight3D.new(); w.lamp.position = Vector3(0, w.M.lv.y, -L - .05); w.lamp.rotation.x = -.075; w.lamp.spot_range = 30; w.lamp.spot_angle = 34; w.lamp.spot_angle_attenuation = .8; w.lamp.spot_attenuation = 1.1; w.lamp.light_color = Color(1.0, .90, .74); w.lamp.light_energy = 0; w.lamp.visible = false; w.lamp.distance_fade_enabled = true; w.lamp.distance_fade_begin = 70; w.lamp.distance_fade_length = 25; w.lamp.light_volumetric_fog_energy = .8; w.lijf.add_child(w.lamp)
	w.nevel = GPUParticles3D.new(); w.nevel.amount = 44; w.nevel.lifetime = .75; w.nevel.process_material = nevel_mat; w.nevel.draw_pass_1 = nevel_mesh; w.nevel.position = Vector3(0, .16, w.M.achter + .25); w.nevel.emitting = false; w.nevel.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 18)); w.nevel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.n.add_child(w.nevel)
	for i in 2:
		var g := AudioStreamPlayer3D.new(); g.stream = [g_band, g_motor][i]; g.unit_size = 4.0; g.max_distance = 75; g.max_db = 0; g.volume_db = -60; g.bus = "Voertuigen"; g.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP; w.n.add_child(g); g.position.y = .5; g.play(r.randf() * 2.0)
		if i == 0: w.band_g = g
		else: w.motor_g = g
func _inhalen(w: Wagen) -> void:
	## de ambulance gaat om een stilstaande auto heen, als er geen tegenligger is
	var links := Vector2(w.fwd.y, -w.fwd.x); var br: float = naast(w.pad.get("st_", "70")) * 2.0; var voor := INF; var tegen := false
	for q in wagens:
		if q == w: continue
		var u: Vector2 = q.midden() - w.f; var l := u.dot(w.fwd); var z := u.dot(links) + w.zij
		if l > -5.5 and l < 24.0 and absf(z) < 1.5 and (q.vel.length() if q.los else q.v) < 1.0: voor = minf(voor, l)
		if l > -3.0 and l < 38.0 and absf(z - br) < 1.5: tegen = true
	if w.zij_doel == 0.0 and voor < 13.0 and w.stil > .8 and not tegen and not w.pad.knoop and w.pad.L - w.s > 24.0: w.zij_doel = br
	elif w.zij_doel > 0.0 and (voor == INF and w.zij > .1 or w.pad.knoop or w.pad.L - w.s < 9.0): w.zij_doel = 0.0
var trein = null; var buiten := Vector2.ZERO      # waar je voor het laatst buiten stond
func tot_halt(w: Wagen) -> float:
	## meters rijden tot de plek waar deze wagen moet stoppen
	var h: Dictionary = w.halt; var x := -w.s; var l: Array = [w.pad] + w.plan
	if trein != null and (not w.spoed or w.has_meta("race")) and w.f.x > 3870.0:      # voor een dichte overweg
		var y := -w.s; for p in l.slice(0, 3):
			if not p.has("rail"): p["rail"] = trein.snij(p)
			if p.rail >= 0.0 and y + p.rail - 4.2 > -1.2 and trein.dicht(p): return maxf(0.0, y + float(p.rail) - 4.2)
			y += p.L
	if h.is_empty(): return INF
	for p in l:
		if not p.knoop and p.van == h.van and p.d == h.d and x + h.s > -3.0: return x + float(h.s)
		x += p.L
	return INF
func _weg(w: Wagen) -> void: botsen.vergeet(w); w.n.queue_free(); wagens.erase(w); dichtbij.erase(w)
# ------------------------------------------------------------------ rijden
func tik(dt: float) -> void:
	if dt <= 0: return
	klok += dt; teller += 1; var jp := Vector2(jebbe.position.x, jebbe.position.z); dichtbij.clear(); var binnen: bool = jp.x > 14000.0
	if not binnen: buiten = jp
	for w in wagens.duplicate():
		w.af = w.f.distance_to(jp)
		if binnen and w.los and not w.speler and not w.op_afstand and w.f.distance_to(buiten) < 215.0: continue      # je bent ergens naar binnen: je auto blijft voor de deur staan
		if w.op_afstand or w.speler or w.spoed and w.af < 230.0: pass
		elif w.los and w.af < 215.0: pass      # een auto die geraakt of gebruikt is, blijft staan
		elif not wereld.vakken.has(Vector2i(roundi(w.f.x / 60.0), roundi(w.f.y / 120.0))) or w.af > 215.0 or (not w.speler and not w.los and w.stil > 30.0 and w.af > 40.0 and not _in_beeld(w)):
			if w.stil > 30.0: opgeruimd += 1
			_weg(w); continue
		if w.los:
			_vrij_rijden(w, dt); _zet(w, dt)
			if w.af < 12.0: dichtbij.append(w)
			if w.af < 9.0 and not w.speler: _raak(w)
			continue
		w.denk_t -= dt
		if w.denk_t <= 0.0 or w.nood > 0: w.denk_t = maxf(w.denk_t + .0833, 0.0); _denk(w)      # twaalf keer per seconde vooruitkijken, hoe snel het beeld ook is
		_rij(w, dt); _zet(w, dt)
		if w.af < 9.0: dichtbij.append(w); _raak(w)
	botsen.zacht_tik(dt); wereld.palen_tik(dt); var tl := _tel()
	if tl < ceili(aantal * druk): _nieuw()
	elif tl > ceili(aantal * druk) + 1 and not wagens[-1].los and not wagens[-1].spoed: _weg(wagens[-1])
func _vrij_rijden(w: Wagen, dt: float) -> void:
	if w.zacht and w.zacht.actief: return
	w.a_v = w.v
	if w.op_afstand: return      # komt over het netwerk binnen
	if not w.speler:
		w.gas = 0.0; w.kapot_t += dt; w.rem = 1.0 if w.kapot_t > .35 or not w.bestuurd else .2; w.hand = not w.bestuurd; w.stuur = lerpf(w.stuur, 0.0, 1 - exp(-dt * 3))
	else: w.rem = w.rem_
	botsen.nat = nat; botsen.stap(w, dt)
	if w.vel.length() > .05 or w.speler: botsen.botsingen(w); w.r = w.pos - w.fwd * w.M.achter; w.f = w.pos - w.fwd * w.M.voor
func uit_parkeervak(rec: Dictionary) -> Wagen:
	## een geparkeerde auto wordt een echte auto
	wereld.haal_weg(rec); var w := Wagen.new(); volg_id += 1; w.id = volg_id; w.t = rec.t; w.M = Auto.MAAT[w.t]; w.basis = w.M.achter - w.M.voor; w.neus = w.M.L + w.M.voor; w.fwd = Vector2(-sin(rec.yaw), -cos(rec.yaw)); w.tan_ = w.fwd; var m := Vector2(rec.p.x, rec.p.z); w.f = m - w.fwd * w.M.voor; w.r = m - w.fwd * w.M.achter; w.bestuurd = false; w.pad = {}; _bouw(w, rec.c, rec.k); wagens.append(w); botsen.maak_los(w); w.pos = m
	for i in 4:
		w.wp[i] = _wielpunt(w, i); w.wy[i] = Wereld.hoogte(Vector3(w.wp[i].x, w.y + 1.0, w.wp[i].y))
	w.y = (w.wy[0] + w.wy[1] + w.wy[2] + w.wy[3]) * .25; _zet(w, .016); return w
func _in_beeld(w: Wagen) -> bool: return kijk.is_position_in_frustum(Vector3(w.f.x, .8, w.f.y))
func _denk(w: Wagen) -> void:
	## kijk vooruit langs de eigen rijlijn: bochten, voorgangers, voorrang en mensen
	_verder(w); var D_ := 13.0 + w.v * 1.5 + w.v * w.v / 3.2; var bij := []; var jp := Vector2(jebbe.position.x, jebbe.position.z); var jv := Vector2(jebbe.last_v.x, jebbe.last_v.z)
	for q in wagens:
		if q != w and absf(q.y - w.y) < 2.2:
			var u: Vector2 = q.midden() - w.f
			if u.length() < D_ + 5.0 and u.dot(w.fwd) > -9.0: bij.append(q)
	var pad: Dictionary = w.pad; var i := -1; var x0 := -w.s; var v0: float = pad.vm[clampi(int(w.s / pad.st), 0, pad.vm.size() - 1)] * w.factor; var a := w.trek * (1.0 - pow(w.v / maxf(v0, .5), 4.0)); a = maxf(a, -2.2); var x := .6; var klaar := false; var jh: bool = w.af < D_ + 8.0 and not rijdt; w.voor_jebbe = false; w.door = 0; var remv := 8.5 - 1.8 * nat
	# voorrang op het eerstvolgende knooppunt
	var kn: Dictionary = pad if pad.knoop else w.plan[0]; var tot: float = (kn.stop - w.s if pad.knoop else pad.L - w.s + kn.stop) - w.neus
	var terug := 3.6 if kn.d % 2 == 0 and not kn.ring else .3      # zolang de neus nog in de zijstraat staat, kan de beurt terug naar de anderen
	if w.toegang and stoplicht != null and not pad.knoop and tot > .6 and kn.van.x >= KN and not w.spoed and not stoplicht.mag(kn, w, tot): w.toegang = false      # stond nog in de rij toen het rood werd
	if w.toegang and w.stil > 2.5 and tot > -terug and w.door != 0: w.toegang = false; w.straf = klok + 1.5
	if not pad.knoop or tot > -terug:
		if (not w.toegang and klok > w.straf and tot < w.v * w.v / 3.0 + 7.0) or (w.toegang and kn.ring and tot > w.v * w.v / 9.0 + .3): w.toegang = _mag(w, kn, tot)      # bij een rotonde blijf je kijken tot je er bent
		if not w.toegang:
			w.door = -1; a = minf(a, _stop(w, tot - .25))
	var zwak := []      # fietsers en overstekers: waar zijn ze als ik daar ben?
	if buurt:
		for q in buurt.fietsers: if q.c.distance_to(w.f) < D_ + 9.0 and q.u.size() > 9: zwak.append([q.c, q.u, q.fwd, 1.2 if q.voorgaan else q.v, .95])
		for q in buurt.slacht: if q.p.distance_to(w.f) < D_ + 3.0: zwak.append([q.p, [], Vector2.ZERO, 0.0, 1.1])
		for q in buurt.wrakken: if q.P.size() and Vector2(q.P[0].x, q.P[0].z).distance_to(w.f) < D_ + 3.0: zwak.append([Vector2(q.P[0].x + q.P[1].x, q.P[0].z + q.P[1].z) * .5, [], Vector2.ZERO, 0.0, .9])
		for q in buurt.lopers:      # wie door iets anders gestuurd wordt (ziekenbroeder, agent, figuur) loopt ook gewoon op straat
			if not q.deel.has("stuurt") or q.p.distance_to(w.f) > D_ + 4.0: continue
			var u_ := []; for n_ in 10: u_.append(q.p + q.dir * minf(q.v, 3.0) * n_ * .5)
			zwak.append([q.p, u_, q.dir, q.v, .8])
		for q in buurt.lopers: if not q.vast and not q.deel.has("stuurt") and q.p.distance_to(w.f) < D_ + 5.0 and q.u.size() > 9: zwak.append([q.p, q.u, q.dir, 1.2 if q.voorgaan else q.v, .55])
	while x < D_ and not klaar:
		while x - x0 > pad.L:
			x0 += pad.L; i += 1
			if i >= w.plan.size(): klaar = true; break
			pad = w.plan[i]
		if klaar: break
		var j := clampi(int((x - x0) / pad.st), 0, pad.p.size() - 1); var p: Vector2 = pad.p[j]; var vm: float = pad.vm[j] * w.factor
		if w.spoed and (w.zij > .01 or w.zij_doel > 0.0): var rt: Vector2 = (pad.p[mini(j + 1, pad.p.size() - 1)] - pad.p[maxi(j - 1, 0)]).normalized(); p += Vector2(rt.y, -rt.x) * lerpf(w.zij, w.zij_doel, clampf(x / 9.0, 0.0, 1.0))
		if vm < w.v and x > .3:
			var nodig := (w.v * w.v - vm * vm) / (2.0 * maxf(x - .5, .5))
			if nodig > 1.25: a = minf(a, -nodig)
		for q in bij:
			var raak_ := false
			for z in ([q.f, q.r, (q.f + q.r) * .5] if q == w or not Ambu.is_ambu(q.t, q.kleur) else [q.f, q.r, (q.f + q.r) * .5, q.r - q.fwd * 3.2, q.r - q.fwd * 5.4, q.r - q.fwd * 7.4, q.f + q.fwd * 3.0]):      # ruimte voor de deuren en de brancard
				if p.distance_squared_to(z) < 3.35: raak_ = true; break
			if raak_:
				w.door = q.id; var ta: Vector2 = pad.p[mini(j + 1, pad.p.size() - 1)] - pad.p[maxi(j - 1, 0)]; var vq: float = maxf(0, q.fwd.dot(ta.normalized())) * q.v; a = minf(a, _volg(w, x + .9 - w.neus, vq)); klaar = true
		if not klaar and zwak.size() > 0:
			var tv: Vector2 = (pad.p[mini(j + 1, pad.p.size() - 1)] - pad.p[maxi(j - 1, 0)]).normalized(); var ti := maxf(0, x - w.neus) / maxf(w.v, 2.6)
			for z in zwak:
				var mee: float = z[2].dot(tv) * z[3]
				if p.distance_to(z[0]) < 1.05 + z[4] * .5 + (.25 if mee > 1.0 else 0.0):
					if mee > 1.0: a = minf(a, _volg(w, x - w.neus - .9 - .5, mee))
					else: a = minf(a, _stop(w, x - w.neus - 1.7))
					klaar = true; w.door = -2; break
				if z[3] > .25 and absf(z[2].dot(tv)) < .92:
					for n in 4:
						var ix := int((ti - .7 + n * .55) / .5)
						if ix >= 0 and ix < 10 and p.distance_to(z[1][ix]) < 1.0 + z[4] and x - w.neus > -.4: a = minf(a, _stop(w, x - w.neus - 1.3)); klaar = true; w.door = -3; break
				if klaar: break
		if jh and not klaar and (p.distance_to(jp) < 1.32 or (jv.length() > .4 and x > 2.0 and p.distance_to(jp + jv * clampf(x / maxf(w.v, 2.0), .2, 1.1)) < 1.25)):
			var gat := x - w.neus - .4; w.voor_jebbe = true; klaar = true; a = minf(a, _stop(w, gat - 1.6))
			if gat < w.v * w.v / 9.0 + .8: a = -remv
		x += 1.1
	if w.spoed: _inhalen(w)
	if trein != null or not w.halt.is_empty(): var th := tot_halt(w); if th < 90.0: a = minf(a, _stop(w, th)) if th > .3 else -3.0
	if w.nood > 0: a = -remv
	if w.af < 3.4 and w.v < 2.0 and not rijdt and klok < w.schrik: a = -4.0      # er stond net iemand voor de auto: even wachten
	if w.voor_jebbe and w.v < 2.0: w.schrik = klok + 3.5
	w.a_doel = clampf(a, -remv, w.trek)
func _stop(w: Wagen, gat: float) -> float:
	if gat < .15: return -maxf(3.0, w.v * w.v / .6)
	var n := w.v * w.v / (2.0 * gat)
	return -n if n > 1.15 else (w.trek if gat > 6.0 else (.55 if w.v < .8 and gat > .7 else (-n if w.v > .5 else -.4)))
func _volg(w: Wagen, gat: float, vq: float) -> float:
	var s_ := 1.9 + maxf(0, w.v * 1.15 + w.v * (w.v - vq) / (2.0 * sqrt(w.trek * 2.2))); return w.trek * (1.0 - pow(w.v / maxf(w.pad.vm[0], 5.0), 4.0) - pow(s_ / maxf(gat, .25), 2.0))
var stoplicht = null      # nl_stoplicht: rood is rood, behalve met zwaailicht
func _mag(w: Wagen, kn: Dictionary, tot: float) -> bool:
	if stoplicht != null and kn.van.x >= KN and not w.spoed and not stoplicht.mag(kn, w, tot): return false
	for q in wagens:
		if q == w: continue
		if q.los:      # die houdt zich nergens aan: alleen afwachten als hij eraan komt
			if q.vel.length() > 1.5 and (q.pos + q.vel * 1.5).distance_to(plek(kn.van)) < 9.0: return false
			continue
		var qk: Dictionary = q.pad if q.pad.knoop else q.plan[0]; var in_: bool = q.toegang and qk.van == kn.van
		if not in_ and q.pad.knoop == false and q.pad.van == kn.van and q.s < q.M.L * 2.0 + .5:      # nog net niet weg van het knooppunt
			if q.pad.d == kn.e and not kn.ring and q.s - q.basis - .9 < 0 and kn.d != (q.pad.d): return false
			continue
		if qk.van != kn.van: continue
		if kn.ring:
			if not in_: continue
			var ver_: float = clampf(((q.s if q.pad.knoop else 0.0) - qk.lin) / RING, 0.0, qk.sw); var rest: float = qk.sw - ver_; var d := fposmod((qk["in"] - ver_) - kn["in"], TAU)      # hoe ver nog tot mijn oprit
			var weg: float = d * RING - 3.0 + maxf(0, qk.lin - (q.s if q.pad.knoop else q.s - q.pad.L))
			if weg < 5.0 + maxf(q.v, 2.0) * 3.8 and rest > d - .05 and qk.d != kn.d: return false
		elif in_:
			if _botsen(kn, qk): return false
		elif qk.rang > kn.rang and q.v > 1.0 and _botsen(kn, qk):
			if (q.pad.L - q.s if not q.pad.knoop else 0.0) / q.v < (6.2 if kn.d % 2 == 0 else 4.6): return false
	return true
func _voor_de_neus(w: Wagen) -> bool:
	## staat er iemand tegen de bumper? Dan kruipt de auto niet verder
	for q in buurt.fietsers: if q.af < 65.0: for z in [q.f, q.c, q.r]: if _neus(w, z): return true
	for q in buurt.lopers: if q.af < 65.0 and _neus(w, q.p): return true
	return false
func _neus(w: Wagen, z: Vector2) -> bool: var l := _lokaal(w, z); return absf(l.x) < w.M.W + .22 and l.y < -w.M.L + .5 and l.y > -w.M.L - .42
func _rij(w: Wagen, dt: float) -> void:
	w.nood = maxf(0, w.nood - dt); w.a = move_toward(w.a, w.a_doel, (45.0 if w.a_doel < -5.0 else (9.0 if w.a_doel < w.a else 3.5)) * dt); var v1 := maxf(0, w.v + w.a * dt)
	if v1 > 0.0 and v1 < 3.0 and w.af < 60.0 and buurt and _voor_de_neus(w): v1 = 0.0; w.v = 0.0; w.a = 0.0
	if v1 < .06 and w.a_doel < .2: v1 = 0; w.a = maxf(w.a, -.3) if w.v < .01 else w.a
	var ds := (w.v + v1) * .5 * dt; w.v = v1; w.s += ds; w.stil = 0.0 if w.v > .3 else w.stil + dt
	while w.s > w.pad.L:
		w.s -= w.pad.L; var was: Dictionary = w.pad; w.pad = w.plan.pop_front(); _verder(w)
		if was.knoop: w.toegang = false
	var p: PackedVector2Array = w.pad.p; var u: float = w.s / w.pad.st; var j := clampi(int(u), 0, p.size() - 2); var oud := w.fwd; w.f = p[j].lerp(p[j + 1], clampf(u - j, 0, 1)); var t0: Vector2 = p[j + 1] - p[j]; var t1: Vector2 = (p[j + 2] - p[j + 1]) if j + 2 < p.size() else t0; w.tan_ = t0.normalized().slerp(t1.normalized(), clampf(u - j, 0, 1) * .5) if absf(t0.angle_to(t1)) < 1.0 else t0.normalized()
	if w.zij != w.zij_doel: w.zij = move_toward(w.zij, w.zij_doel, w.v * dt * .34)
	if w.zij != 0.0: w.f += Vector2(w.tan_.y, -w.tan_.x) * w.zij
	# de achteras wordt getrokken en kan niet zijwaarts: dat geeft vanzelf de echte bocht
	w.fwd = (w.f - w.r).normalized(); w.r = w.f - w.fwd * w.basis; w.gier = lerpf(w.gier, oud.angle_to(w.fwd) / dt, 1 - exp(-dt * 12)); w.stuur = lerpf(w.stuur, w.fwd.angle_to(w.tan_), 1 - exp(-dt * 14))
	# richtingaanwijzer
	var kn: Dictionary = w.pad if w.pad.knoop else w.plan[0]; var kant := 0; var tot: float = 0.0 if w.pad.knoop else w.pad.L - w.s
	if tot < 32.0:
		if kn.ring:
			var rest: float = kn.sw - clampf(((w.s if w.pad.knoop else 0.0) - kn.lin) / RING, 0, kn.sw)
			if (rest < 1.25 and w.pad.knoop) or posmod(kn.e - kn.d, 4) == 1: kant = 1
			elif posmod(kn.e - kn.d, 4) == 3: kant = -1
		else: kant = [0, 1, 0, -1][posmod(kn.e - kn.d, 4)]
	if kant != w.knip: w.knip = kant; w.knip_t = 0
	w.knip_t += dt
	# iemand op de weg: eerst wachten, dan toeteren
	if w.voor_jebbe and w.v < .4:
		w.wacht += dt
		if w.wacht > w.toeter: w.toeter = w.wacht + randf_range(3.5, 8.0); toet(w)
	else:
		w.wacht = 0; w.toeter = randf_range(2.0, 4.0)
func toet(w: Wagen) -> void:
	if not g_toeter: return
	var q := AudioStreamPlayer3D.new(); q.stream = g_toeter; q.unit_size = 9.0; q.bus = "Voertuigen"; q.pitch_scale = .86 + .06 * (w.id % 5); w.n.add_child(q); q.finished.connect(q.queue_free); q.play()
func _wielpunt(w: Wagen, i: int) -> Vector2:
	var q := Auto.wielplek(w.t, i); return w.midden() - w.fwd * q.z + Vector2(-w.fwd.y, w.fwd.x) * q.x
func _zet(w: Wagen, dt: float) -> void:
	## alles op de weg zetten: vier wielen op hun eigen hoogte, de carrosserie verend erboven
	var m := w.midden(); var yaw := atan2(-w.fwd.x, -w.fwd.y); w.n.position = Vector3(m.x, 0, m.y); w.n.rotation.y = yaw
	var dicht := w.af < 34.0
	if dicht != w.hi:
		w.hi = dicht
		if w.mats.is_empty(): w.romp.mesh = Auto.romp(w.t, 0 if dicht else 1)
		for q in w.wiel: q.mesh = Auto.wiel(0 if dicht else 1, w.t)
	if w.af > 70.0:      # ver weg: alleen het hoognodige
		var hv := Wereld.hoogte(Vector3(m.x, w.y + 1.0, m.y)); w.y = lerpf(w.y, hv, 1 - exp(-dt * 6)); w.duik = 0; w.rol = 0; w.lijf.position.y = w.y; w.lijf.rotation = Vector3.ZERO
		if (teller + w.id) % 3 == 0: for i in 4:
			w.wy[i] = w.y; w.hoek[i] = fposmod(w.hoek[i] + w.v * dt * 3.0 / w.M.R, TAU); w.wiel[i].basis = Basis(Vector3.RIGHT, -w.hoek[i]) * Basis(Vector3.UP, PI if i % 2 == 0 else 0.0); w.wiel[i].position = Auto.wielplek(w.t, i) + Vector3(0, w.y, 0)
		(w.n.get_meta("schaduw") as Node3D).position.y = w.y; _licht(w); return
	var tn := tan(w.stuur); var kn := w.basis; var tot := 0.0
	for i in 4:
		var p := _wielpunt(w, i); var st := 0.0; var x: float = (-1.0 if i % 2 == 0 else 1.0) * (w.M.W - .115)
		if i < 2 and absf(tn) > .0005: st = atan(tn / (1.0 - x * tn / kn))      # binnenste wiel stuurt verder in (Ackermann)
		var ri := w.fwd.rotated(st); var af: float = w.om_w * w.M.R * dt if i < 2 and w.speler and w.spin > .3 else (p - w.wp[i]).dot(ri); w.wp[i] = p; w.hoek[i] = fposmod(w.hoek[i] + (af if not (w.los and w.hand and i > 1) else 0.0) / w.M.R, TAU)
		var h: float = Wereld.hoogte(Vector3(p.x, w.y + 1.0, p.y))
		if w.af < 40.0: h = maxf(h, .5 * (Wereld.hoogte(Vector3(p.x + ri.x * .10, w.y + 1.0, p.y + ri.y * .10)) + Wereld.hoogte(Vector3(p.x - ri.x * .10, w.y + 1.0, p.y - ri.y * .10))))
		if w.af < 60.0 and (w.v != 0.0 or w.hob[i] > 0.0):      # over iets heen: een lichaam, een fiets of een omgevallen paal tilt het wiel op
			var ob := hobbel(w, p); w.hob[i] = move_toward(w.hob[i], ob, dt * 3.0 + absf(af) * .6)
			if ob > .02 and w.los and w.hob[i] < ob and w.vel.length() > .2: w.vel -= w.vel.normalized() * minf(9.81 * .25 * absf(af) * .5 / maxf(w.vel.length(), .6), .25)
			h += w.hob[i]
		w.wy[i] = lerpf(w.wy[i], h, 1.0 - exp(-absf(af) * 22.0)); tot += w.wy[i]
		if w.wbloed[i] > .02 and absf(af) > 0.0: _bandspoor(w, i, p, ri, absf(af))
		w.wiel[i].transform = Transform3D(Basis(Vector3.UP, -st) * Basis(Vector3.RIGHT, -w.hoek[i]) * Basis(Vector3.UP, PI if x < 0 else 0.0), Vector3(x, w.wy[i] + w.M.R, w.M.voor if i < 2 else w.M.achter))
		if w.zacht: var uw: Vector3 = w.wieluit[i]; w.wiel[i].transform = Transform3D(Basis(Vector3.FORWARD, clampf(-uw.x * 1.1, -.45, .45)) * Basis(Vector3.UP, clampf(uw.z * .5 * signf(x), -.4, .4)) * w.wiel[i].basis, w.wiel[i].position + Vector3(uw.x, 0, uw.z))
	var g: float = tot * .25; var hel: float = atan(((w.wy[0] + w.wy[1]) - (w.wy[2] + w.wy[3])) * .5 / w.basis); var schuin: float = atan(((w.wy[1] + w.wy[3]) - (w.wy[0] + w.wy[2])) * .5 / 1.5)
	(w.n.get_meta("schaduw") as Node3D).transform = Transform3D(Basis.from_euler(Vector3(hel, 0, schuin)), Vector3(0, g, 0))
	if w.zacht:      # wiel kwijt: die hoek zakt op de grond
		var zk := [0.0, 0.0, 0.0, 0.0]
		for i in 4: zk[i] = .19 if w.wiel_weg[i] else 0.0
		g -= (zk[0] + zk[1] + zk[2] + zk[3]) * .25; hel -= ((zk[0] + zk[1]) - (zk[2] + zk[3])) * .5 / w.basis; schuin -= ((zk[1] + zk[3]) - (zk[0] + zk[2])) * .5 / 1.5
	var dd := minf(dt, .034); var zij := w.v * w.gier      # + = naar rechts draaien (x, z)
	w.a_z = lerpf(w.a_z, w.a, 1 - exp(-dt * 9.0))
	for k in 2:
		var h := dd * .5; w.yv += ((g - w.y) * 210.0 - w.yv * 21.0) * h; w.y += w.yv * h; w.duik_v += ((hel + clampf(w.a_z, -9, 5) * .0030 - w.duik) * 190.0 - w.duik_v * 21.0) * h; w.duik += w.duik_v * h; w.rol_v += ((schuin + clampf(zij, -9, 9) * .0042 - w.rol) * 190.0 - w.rol_v * 21.0) * h; w.rol += w.rol_v * h
	w.y = clampf(w.y, g - .06, g + .06); w.lijf.transform = Transform3D(Basis.from_euler(Vector3(w.duik, 0, w.rol)), Vector3(0, w.y, 0))
	_licht(w)
	if w.los:
		w.band_g.volume_db = linear_to_db(maxf(.0005, pow(clampf(w.vel.length() / 16.0, 0, 1.3), 1.5) * (.4 + .4 * nat))); w.motor_g.volume_db = -60.0 if not w.speler else w.motor_g.volume_db
		if w.op_afstand and w.bestuurd: w.motor_g.pitch_scale = lerpf(w.motor_g.pitch_scale, clampf(w.toeren / 1400.0, .5, 4.6), 1 - exp(-dt * 10)); w.motor_g.volume_db = linear_to_db(.14 + .10 * clampf(w.a, 0, 3.0) + .06 * w.toeren / 3000.0)      # de ander rijdt hier: je hoort zijn motor
		return
	var sn := clampf(w.v / 13.0, 0, 1.2); w.band_g.volume_db = linear_to_db(maxf(.0005, pow(sn, 1.5) * (.55 + .45 * nat))); w.band_g.pitch_scale = .72 + .45 * sn; var toer := 1.0 + fmod(w.v, 4.6) / 4.6 * .75 if w.v > 1.0 else .8 + .2 * w.v; w.motor_g.pitch_scale = lerpf(w.motor_g.pitch_scale, .75 * toer, 1 - exp(-dt * 5)); w.motor_g.volume_db = linear_to_db(.10 + .16 * clampf(w.a, 0, 2.0) * .5 + .05 * sn)
func _licht(w: Wagen) -> void:
	## remlicht, knipperlicht, koplampen en opspattend water
	if w.los: _licht_los(w); return
	w.remn.material_override = Auto.mat("remlicht" if w.a_doel < -.9 or w.v < .05 else "achterlicht_aan"); var aan := fmod(w.knip_t, .72) < .40; w.kl[0].visible = w.knip == -1 and aan; w.kl[1].visible = w.knip == 1 and aan; var av: float = wereld.avond; w.lamp.visible = av > .05 and w.af < 95.0; w.lamp.light_energy = av * 5.5; w.nevel.emitting = nat > .3 and w.v > 5.5 and w.af < 55.0; w.nevel.amount_ratio = clampf((w.v - 4.5) / 8.0, .1, 1.0)
func _licht_los(w: Wagen) -> void:
	var av: float = wereld.avond; var aan := w.bestuurd or w.speler
	if w.rood: w.remn.material_override = w.rood; w.rood.set_shader_parameter("gloed_e", (2.6 if w.rem > .1 else .3) if aan else 0.0)
	else: w.remn.material_override = Auto.mat(("remlicht" if w.rem > .1 else "achterlicht_aan") if aan else "achterlicht")
	if w.geschrokken or w.knip_e != 0: w.knip_t += get_process_delta_time()
	var kn := fmod(w.knip_t, .72) < .40; w.kl[0].visible = kn and (w.geschrokken or w.knip_e == -1); w.kl[1].visible = kn and (w.geschrokken or w.knip_e == 1); w.lamp.visible = av > .05 and aan and not (w.licht_kapot[0] and w.licht_kapot[1]) and w.af < 95; w.lamp.light_energy = av * (5.5 if not (w.licht_kapot[0] or w.licht_kapot[1]) else 2.5); w.nevel.emitting = nat > .3 and absf(w.v) > 5.5; w.nevel.amount_ratio = clampf((absf(w.v) - 4.5) / 14.0, .1, 1.0)
	if w.mats.size() and not aan: w.mats[3].set_shader_parameter("gloed_e", 0.0)
func hobbel(w: Wagen, p: Vector2) -> float:
	var u := 0.0
	if buurt:
		for s in buurt.slacht:
			if s.op_afstand or s.p.distance_squared_to(p) > 2.6: continue
			for i in 15:
				var q: Vector3 = s.mens.P[i]; var d := Vector2(q.x, q.z).distance_to(p); var r: float = s.mens.DIK[i] * s.mens.maat; if d < r + .10: u = maxf(u, r * 1.15 * (1.0 - .5 * d / (r + .10)))
		for k in buurt.wrakken:
			for l in k.L.slice(0, 1) + k.L.slice(3, 4):
				var a := Vector2(k.P[l[0]].x, k.P[l[0]].z); var b := Vector2(k.P[l[1]].x, k.P[l[1]].z)
				if a.distance_squared_to(p) < 6.0 and p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < .30: u = maxf(u, .055)
	return maxf(u, wereld.paal_onder(p)) if wereld.liggend.size() else u
# bandensporen van bloed: een vaste voorraad vlakjes, de oudste wordt hergebruikt
var spoor_mm: MultiMesh; var spoor_n := 0
func _bandspoor(w: Wagen, i: int, p: Vector2, ri: Vector2, ds: float) -> void:
	if p.distance_to(w.wspoor[i]) < .24: return
	if not spoor_mm:
		spoor_mm = MultiMesh.new(); spoor_mm.transform_format = MultiMesh.TRANSFORM_3D; spoor_mm.use_colors = true; var pl := PlaneMesh.new(); pl.size = Vector2(.17, .27); spoor_mm.mesh = pl; spoor_mm.instance_count = 400; for j in 400: spoor_mm.set_instance_transform(j, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
		var x := MultiMeshInstance3D.new(); x.multimesh = spoor_mm; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(-4000, -5, -4000), Vector3(8000, 20, 8000)); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type spatial; render_mode depth_draw_never;\n#include \"res://shaders/nl_tex.gdshaderinc\"\nvarying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; } void fragment(){ vec2 u=UV; float blok=step(.16,abs(fract(u.x*4.)-.5))*step(.12,abs(fract(u.y*5.+u.x*1.2)-.5)); float rand=smoothstep(0.,.08,u.x)*smoothstep(1.,.92,u.x); float a=COLOR.a*rand*mix(.35,1.,blok)*smoothstep(.15,.55,fbm(w.xz*26.)+COLOR.a*.35); ALBEDO=vec3(.085,.006,.005); ROUGHNESS=.28; SPECULAR=.5; ALPHA=clamp(a,0.,.95); }"; m.render_priority = 1; x.material_override = m; add_child(x)
	w.wspoor[i] = p; var y := Wereld.hoogte(Vector3(p.x, w.y + 1.0, p.y)) + .006; spoor_mm.set_instance_transform(spoor_n, Transform3D(Basis(Vector3.UP, atan2(-ri.x, -ri.y)), Vector3(p.x, y, p.y))); spoor_mm.set_instance_color(spoor_n, Color(1, 1, 1, clampf(w.wbloed[i], 0, 1))); spoor_n = (spoor_n + 1) % 400; w.wbloed[i] = maxf(0.0, w.wbloed[i] * .90 - .006)
# ------------------------------------------------------------------ Jebbe en de auto's
func _lokaal(w: Wagen, p: Vector2) -> Vector2: var u := p - w.midden(); return Vector2(u.dot(Vector2(-w.fwd.y, w.fwd.x)), -u.dot(w.fwd))
func _raak(w: Wagen) -> void:
	if w.v < 1.6 or rijdt or jebbe.ligt() or not geraakt.is_valid(): return
	var q := _lokaal(w, Vector2(jebbe.position.x, jebbe.position.z))
	if absf(q.x) < w.M.W + .26 and q.y > -w.M.L - .34 and q.y < -w.M.L + 1.1: w.nood = 6.0; w.a = minf(w.a, -5.0); geraakt.call(w, Vector3(w.fwd.x, 0, w.fwd.y) * w.v, q.x)
func duw(p: Vector3, r_: float) -> Vector3:
	var gr := Wereld.grond(p)
	for w in dichtbij:
		if p.y - gr > w.M.h or w == rijdt: continue
		var q := _lokaal(w, Vector2(p.x, p.z)); var X: float = w.M.W + r_; var Z: float = w.M.L + r_
		if absf(q.x) >= X or absf(q.y) >= Z: continue
		if X - absf(q.x) < Z - absf(q.y): q.x = X * (1.0 if q.x >= 0 else -1.0)
		else: q.y = Z * (1.0 if q.y >= 0 else -1.0)
		var u: Vector2 = w.midden() + Vector2(-w.fwd.y, w.fwd.x) * q.x - w.fwd * q.y; p.x = u.x; p.z = u.y
	return p
func straal(a: Vector3, b: Vector3) -> float:
	var f := 1.0; var gr := Wereld.grond(a); a.y -= gr; b.y -= gr
	for w in dichtbij:
		if w == rijdt: continue
		var A := _lokaal(w, Vector2(a.x, a.z)); var B := _lokaal(w, Vector2(b.x, b.z)); var h = AABB(Vector3(-w.M.W - .15, -.2, -w.M.L - .15), Vector3(w.M.W * 2 + .3, w.M.h + .35, w.M.L * 2 + .3)).intersects_segment(Vector3(A.x, a.y, A.y), Vector3(B.x, b.y, B.y))
		if h != null: f = minf(f, Vector3(A.x, a.y, A.y).distance_to(h) / maxf(.01, a.distance_to(b)))
	return f
