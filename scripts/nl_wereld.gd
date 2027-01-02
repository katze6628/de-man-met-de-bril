extends Node3D
## Open Nederlandse wijk. Vakken van 60 x 120 meter worden gemaakt terwijl je loopt en opgeruimd als je weg bent.
## Zelfde plek = zelfde huizen: alles volgt uit de coordinaten.
const Bw := preload("res://scripts/nl_bouw.gd"); const Borden := preload("res://scripts/nl_borden.gd"); const Auto := preload("res://scripts/nl_auto.gd")
const Plekken := preload("res://scripts/nl_plekken.gd"); const Slagerij := preload("res://scripts/nl_slagerij.gd"); const Sloperij := preload("res://scripts/nl_sloperij.gd"); const Batterij := preload("res://scripts/nl_batterij.gd"); const Dijk := preload("res://scripts/nl_dijk.gd"); const Haper := preload("res://scripts/nl_haper.gd"); const Verte := preload("res://scripts/nl_verte.gd"); const Koe := preload("res://scripts/nl_koe.gd"); const CX := 60.0; const CZ := 120.0
const STEEN := [Color(.30, .165, .115), Color(.36, .255, .165), Color(.40, .33, .22), Color(.255, .150, .125), Color(.33, .215, .155), Color(.44, .40, .33)]      # partijen baksteen: rood, geelbruin, geel, paarsrood, bruin, grijsgeel
const STEEN30 := [Color(.33, .150, .095), Color(.29, .135, .095), Color(.36, .18, .11)]; const STEENN := [Color(.155, .125, .115), Color(.24, .19, .165), Color(.40, .37, .33)]
const PAN := [Color(.120, .110, .108), Color(.165, .085, .060), Color(.095, .095, .105), Color(.27, .115, .060)]
const DEUR := [Color(.055, .115, .085), Color(.27, .035, .035), Color(.045, .075, .16), Color(.72, .71, .67), Color(.10, .10, .105), Color(.30, .33, .33), Color(.42, .27, .05), Color(.17, .10, .06)]
const LAK := [Color(.42, .43, .44), Color(.025, .025, .028), Color(.62, .62, .60), Color(.07, .085, .11), Color(.16, .165, .17), Color(.045, .09, .20), Color(.32, .035, .035), Color(.30, .28, .23), Color(.10, .16, .13)]
const Kaartdata := preload("res://scripts/nl_kaartdata.gd"); var raster_b := {}; var schuin := {}      # doos -> de echte, gedraaide rechthoek [midden, as, halve lengte, halve breedte]
var vakken = {}; var rij: Array = []; var deuren := {}      # vak -> voordeuren, zie nl_leven
var speler = Vector3.ZERO; var bord_m: StandardMaterial3D; var licht_m: StandardMaterial3D; var avond = 0.0; var lampen: Array = []; var ver = 1; var verkeer = null; var buurt = null; var r = RandomNumberGenerator.new()
func _ready() -> void:
	bord_m = StandardMaterial3D.new(); bord_m.albedo_texture = Borden.textuur(self); bord_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; bord_m.alpha_scissor_threshold = .4; bord_m.roughness = .35; bord_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	licht_m = bord_m.duplicate(); licht_m.emission_enabled = true; licht_m.emission_texture = bord_m.albedo_texture; licht_m.emission = Color.WHITE; licht_m.emission_energy_multiplier = 0.0; licht_m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	var g = MeshInstance3D.new(); var p = PlaneMesh.new(); p.size = Vector2(3000, 3000); g.mesh = p; g.material_override = Bw.mat("gras"); g.position.y = -1.5; add_child(g); g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
static func soort(cx: int, cz: int) -> String:
	if cx >= 65: return "bolle"
	var a = posmod(cx + 4, 13); var b = posmod(cz + 2, 7)
	if a == 5: return "hoofd" if b <= 4 else "laan"      # de hoofdweg loopt door de polder door
	if a > 8 or b > 4: return "polder"
	if a == 8: return "bedrijf"
	if a == 4 and b == 2: return "70"
	return ["70", "30", "nieuw", "70", "30"][posmod(a * 7 + b * 3 + cx / 13, 5)]
var verte
const VAST := [Plekken.VAK, Dijk.VAK]      # duur om te bouwen en er is er maar een van: die blijven staan
signal verder; var _alles := false; var _t0 := 0; var _tot := 1000; var _loopt := false; var midden := Vector2i(99999, 0); var _ver := -1; var _weg: Array = []
func _adem(v: Dictionary) -> bool:
	## tussen twee stukken bouwwerk: is de tijd van dit beeld op, wacht dan op het volgende. Waar = het vak is intussen opgeruimd, stop maar
	if _alles or Time.get_ticks_usec() - _t0 < _tot: return false
	await verder
	return not is_instance_valid(v.n) or v.n.is_queued_for_deletion() or v.get("weg", false)
func _bouwrij() -> void:
	_loopt = true
	while rij.size():
		var q: Array = rij[0]
		var u_ := Time.get_ticks_usec(); var bn_: int = Engine.get_process_frames()
		if vakken.has(q[0]): await q[1].call()
		if bn_ == Engine.get_process_frames() and Time.get_ticks_usec() - u_ > 2500: Haper.deel["stap " + q[1].get_method()] = Time.get_ticks_usec() - u_
		var i := rij.find(q)
		if i >= 0: rij.remove_at(i)
		if not _alles and Time.get_ticks_usec() - _t0 >= _tot: await verder
	_loopt = false
func tik(p: Vector3, alles := false) -> void:
	if verte == null: verte = Verte.new(); add_child(verte); verte.start(self); alles = true; _voorraad()
	speler = p; var c = Vector2i(roundi(p.x / CX), roundi(p.z / CZ))
	if c != midden or ver != _ver or alles: midden = c; _ver = ver; _kies(c, alles)
	elif _nog.size() and rij.size() < 3: _nieuw(_nog.pop_front())
	Haper.merk("vak nieuw/weg"); _t0 = Time.get_ticks_usec(); _tot = Haper.rest(.62); _alles = alles
	if _loopt: verder.emit()
	elif rij.size(): _bouwrij()
	while alles and rij.size():      # in een keer klaar: ook wat onderweg stilstond
		if _loopt: verder.emit()
		else: _bouwrij()
	_alles = false; _opruimen(alles); Haper.gebruikt(Time.get_ticks_usec() - _t0); Haper.merk("bouw")
	verte.tik(p, alles); Haper.merk("verte"); Koe.tik(p, get_process_delta_time())
func _voorraad() -> void:
	## alle losse bouwstukken een keer maken bij het laden, anders hapert het de eerste keer dat je er een tegenkomt
	for q in ["huis70", "huis30", "huisnieuw"]: for i in 4: Bw.stuk("%s:%d" % [q, i])
	for n in ["portiek:0", "portiek:1", "portiek:2", "winkel:0", "winkel:1", "loods", "boom:0", "boom:1", "boom:2", "boom:3", "riet:0", "riet:1", "hekpaal", "kliko", "kast", "paal", "nietje", "fiets:0", "fiets:1", "fiets:2", "abri"]: Bw.stuk(n)
	for n in Auto.NAAM: for l in 2: _automesh(n, l)
	for s in ["hoofd", "bedrijf", "polder", "laan", "70", "30", "nieuw"]: _grond(s)
var _nog: Array = []
func _kies(c: Vector2i, alles: bool) -> void:
	var nodig = {}
	for dx in range(-2 - ver, 3 + ver):
		for dz in range(-1 - ver / 2, 2 + ver / 2):
			nodig[c + Vector2i(dx, dz)] = Vector2(dx * .5, dz).length()
	for k in nodig.keys().duplicate(): if k.x * CX <= Kaartdata.GRENS_X: nodig.erase(k)      # de oude wijk is weg
	for k in vakken.keys():
		if (absi(k.x - c.x) > 3 + ver or absi(k.y - c.y) > 2 + ver / 2 or k.x * CX <= Kaartdata.GRENS_X) and not (k.x * CX > Kaartdata.GRENS_X and k in VAST and not rij.any(func(q): return q[0] == k)):
			for b in vakken[k].d: autos.erase(b); palen.erase(b); schuin.erase(b)
			for b in vakken[k].get("c", []): schuin.erase(b)
			if vakken[k].get("taak", -1) >= 0: Kaartdata.B.wees.append(vakken[k].taak)
			vakken[k]["weg"] = true; _weg.append(vakken[k].n); vakken.erase(k); raster.clear()
			rij = rij.filter(func(q): return q[0] != k)
	var ks = nodig.keys(); ks.sort_custom(func(a, b): return nodig[a] < nodig[b]); _nog = ks.filter(func(k): return not vakken.has(k))
	if alles and _ver >= 0 and not vakken.has(VAST[0]): for k in VAST: if not vakken.has(k): _nog.append(k)
	if alles: for k in _nog: _nieuw(k)
	if alles: _nog = []
func _opruimen(alles: bool) -> void:
	## een vak weghalen kost ook tijd: stukje voor stukje, van achteren
	while _weg.size():
		var n: Node3D = _weg[0]
		if not is_instance_valid(n): _weg.pop_front(); continue
		if alles: n.queue_free(); _weg.pop_front(); continue
		while n.get_child_count():
			if Time.get_ticks_usec() - _t0 > _tot: return
			n.get_child(n.get_child_count() - 1).free()
		n.queue_free(); _weg.pop_front()
func _nieuw(k: Vector2i) -> void:
	var n = Node3D.new(); n.position = Vector3(k.x * CX, 0, k.y * CZ); add_child(n); var s = soort(k.x, k.y); vakken[k] = {"n": n, "s": s, "d": [], "mm": {}}
	var v: Dictionary = vakken[k]
	if s == "bolle": Kaartdata.laad().vak(self, k, v); return
	var gm = _i(n, _grond(s), Vector3.ZERO, 0); gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match s:
		"hoofd": rij.append([k, _hoofd.bind(k, v)]); rij.append([k, _hoofd2.bind(k, v)])
		"bedrijf":
			rij.append([k, _bedrijf.bind(k, v)])
			if k == Plekken.VAK: rij.append([k, Plekken.bouw.bind(self, v)])
			if k == Slagerij.OUD: Plekken._bord(v, "Slagerij Het Lieve Mensje is verhuisd.\nOudestraat 212, Kampfen. De mensen zijn meeverhuisd.", Vector3(15.8, 2.2, 0), -PI / 2, 44, Color(.45, .02, .03))
			if k == Sloperij.OUD: Plekken._bord(v, "Autosloperij De Laatste Rit is verhuisd.\nDieselstraat 22, Haatland. Kom met de auto, ga te voet.", Vector3(15.8, 2.2, 0), -PI / 2, 44, Color(.62, .46, .04))
		"polder": rij.append([k, _polder.bind(k, v) if k != Dijk.VAK else Dijk.bouw.bind(self, v)])
		"laan": rij.append([k, _laan.bind(k, v)])
		_:
			for z in [-1, 1]:
				for h in 2:
					rij.append([k, _huizenrij.bind(k, v, s, z, h)])
		
	if not s in ["hoofd", "bedrijf", "polder", "laan"]: rij.append([k, _straat.bind(k, v)])
	rij.append([k, _kruisweg.bind(k, v, s)]); rij.append([k, _mm_klaar.bind(k, v)])
# ------------------------------------------------------------------ hulpjes
func _rng(k: Vector2i, z: int) -> RandomNumberGenerator: var q = RandomNumberGenerator.new(); q.seed = hash(Vector3i(k.x, k.y, z)); return q
func _i(o: Node3D, m: Mesh, p: Vector3, yaw: float, inst := {}, ver_ := 0.0, van := 0.0) -> MeshInstance3D:
	var n = MeshInstance3D.new(); n.mesh = m; n.position = p; n.rotation.y = yaw; o.add_child(n)
	for q in inst: n.set_instance_shader_parameter(q, inst[q])
	if ver_ > 0:
		n.visibility_range_end = ver_
		n.visibility_range_end_margin = 3.0
	if van > 0: n.visibility_range_begin = van
	return n
func _z(v: Dictionary, n: String, p: Vector3, yaw := 0.0, inst := {}, ver_ := 0.0) -> MeshInstance3D:
	var x := _i(v.n, Bw.stuk(n), p, yaw, inst, ver_)
	if n == "kliko" or n.begins_with("fiets"):      # kan omvallen (nl_los.gd)
		x.set_meta("los", "kliko" if n == "kliko" else "fiets")
		if not v.has("los"): v["los"] = []
		v.los.append(x)
	return x
func _kl(c: Color, a := 0.0) -> Vector4: var l = c; return Vector4(l.r, l.g, l.b, a)
func _mm(v: Dictionary, n: String, t: Transform3D) -> void:
	if not v.mm.has(n): v.mm[n] = []
	v.mm[n].append(t)
func _mm_klaar(k: Vector2i, v: Dictionary) -> void:      # per soort en per stukje in de rij, zodat het nooit hapert
	for n in v.mm: rij.insert(1, [k, _mm_soort.bind(k, v, n)])
func _mm_soort(k: Vector2i, v: Dictionary, n: String) -> void:
	var gras: bool = n.begins_with("gras") or n.begins_with("riet"); var groep = {}      # gras in stukken van 15 m, zodat de verte niets kost
	for t in v.mm[n]:
		var g = Vector2i(floori(t.origin.x / 15.0), floori(t.origin.z / 15.0)) if gras else Vector2i(0, floori(t.origin.z / 60.0))
		if not groep.has(g): groep[g] = []
		groep[g].append(t)
	v.mm.erase(n)
	for g in groep: rij.insert(1, [k, _mm_groep.bind(v, n, groep[g], gras)])
func _mm_groep(v: Dictionary, n: String, l: Array, gras: bool) -> void:
	var m = MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = Bw.stuk(n); m.instance_count = l.size(); var c = Vector3.ZERO
	for t in l: c += t.origin
	c /= l.size()
	var bf := PackedFloat32Array(); bf.resize(l.size() * 12); var j := 0
	for t in l:
		var B: Basis = t.basis; var o_: Vector3 = t.origin - c; bf[j] = B.x.x; bf[j + 1] = B.y.x; bf[j + 2] = B.z.x; bf[j + 3] = o_.x; bf[j + 4] = B.x.y; bf[j + 5] = B.y.y; bf[j + 6] = B.z.y; bf[j + 7] = o_.y; bf[j + 8] = B.x.z; bf[j + 9] = B.y.z; bf[j + 10] = B.z.z; bf[j + 11] = o_.z; j += 12
	m.buffer = bf
	var x = MultiMeshInstance3D.new(); x.multimesh = m; x.position = c; v.n.add_child(x)
	if gras:
		x.visibility_range_end = 34.0 if n.begins_with("gras") else 90.0
		x.visibility_range_end_margin = 5.0
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
func _dicht(v: Dictionary, a: Vector3, b: Vector3) -> void:
	var o: Vector3 = v.n.position; var mn := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)); var mt := (a - b).abs()
	if o.x > Kaartdata.GRENS_X: mt.y += mn.y + 5.0; mn.y = -5.0      # Bolle is niet vlak, en niet elke vraag kent de hoogte
	v.d.append(AABB(o + mn, mt)); raster.clear()
static var bm = {}
func _bordje(v: Dictionary, vak: Rect2, p: Vector3, yaw: float, maat: Vector2, licht := false, ver_ := 90.0, stof: Material = null) -> void:
	var k = "%s%s%s" % [vak, maat, licht]
	if not bm.has(k):
		var b = QuadMesh.new()
		b.size = maat
		var ar = b.get_mesh_arrays()
		var u: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV]
		for i in u.size():
			u[i] = (vak.position + u[i] * vak.size) / 2048.0
			ar[Mesh.ARRAY_TEX_UV] = u
			var m = ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
			bm[k] = m
	var n = _i(v.n, bm[k], p, yaw, {}, ver_); n.material_override = stof if stof != null else (licht_m if licht else bord_m)
	if maat.y < .9 and maat.x < 1.0 and not licht:
		var a = MeshInstance3D.new()
		a.mesh = bm[k]
		a.material_override = _achterkant()
		a.rotation.y = PI
		a.position.z = -.004
		n.add_child(a)
var _ak: StandardMaterial3D
func _achterkant() -> StandardMaterial3D:
	if not _ak:
		_ak = bord_m.duplicate()
		_ak.albedo_color = Color(.42, .43, .44)
		_ak.emission_enabled = false
		var im = _ak.albedo_texture
		_ak.albedo_texture = im
		_ak.metallic = .6
	return _ak
func _paal(v: Dictionary, p: Vector3, yaw: float, i: int, tweede := -1) -> void:
	var n0: int = v.n.get_child_count(); _z(v, "paal", p, yaw, {}, 80.0)
	var f = Basis(Vector3.UP, yaw) * Vector3(0, 0, .035)
	_bordje(v, Borden.vak("rond", i), p + f + Vector3(0, 2.42, 0), yaw, Vector2(.60, .60))
	if tweede >= 0:
		_bordje(v, Borden.vak("rond", tweede), p + f + Vector3(0, 1.78, 0), yaw, Vector2(.5, .5))
	_dicht(v, p - Vector3(.05, 0, .05), p + Vector3(.05, 2.5, .05)); _paal_erbij(v, n0, p, 2.7, 2.2, .35)
func _lamp(v: Dictionary, p: Vector3, hoog := false, yaw := 0.0) -> void:
	var n0: int = v.n.get_child_count(); var mast = _z(v, "mast8" if hoog else "lichtmast", p, yaw, {}, 160.0); mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;      # anders houdt de kap zijn eigen licht tegen
	_dicht(v, p - Vector3(.08, 0, .08), p + Vector3(.08, 3, .08)); var l = SpotLight3D.new(); l.position = p + (Vector3(0, 8.0, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.38) if hoog else Vector3(0, 4.12, 0)); l.rotation.x = -PI / 2; l.spot_angle = 68; l.spot_angle_attenuation = .7; l.spot_range = 17 if hoog else 12; l.spot_attenuation = .9; l.light_color = Color(1.0, .80, .55) if not hoog else Color(1, .86, .66); l.light_energy = 0.0; l.set_meta("e", 4.8 if hoog else 2.6); l.shadow_enabled = false; l.shadow_blur = 1.2; l.distance_fade_enabled = true; l.distance_fade_begin = 55; l.distance_fade_length = 20; l.distance_fade_shadow = 16; l.light_volumetric_fog_energy = .9; l.visible = avond > .02; l.light_energy = l.get_meta("e") * avond; v.n.add_child(l); l.add_to_group("nl_lamp"); _paal_erbij(v, n0, p, 8.2 if hoog else 4.3, 7.0 if hoog else 5.0, 2.6 if hoog else 1.5)
func _auto(v: Dictionary, p: Vector3, yaw: float, q: RandomNumberGenerator, soort_ := -1) -> void:
	var t = soort_ if soort_ >= 0 else Auto.KANS[q.randi() % Auto.KANS.size()]; var n: String = Auto.NAAM[t]; var M: Dictionary = Auto.MAAT[t]; var c: Color = LAK[q.randi() % LAK.size()] if t != 2 else [Color(.66, .66, .64), Color(.62, .62, .60), Color(.20, .22, .24)][q.randi() % 3]
	for l in 2:
		var m: ArrayMesh = _automesh(n, l)
		var i = _i(v.n, m, p, yaw, {"lak": Vector4(c.r, c.g, c.b, t)}, 26.0 if l == 0 else 210.0, 0.0 if l == 0 else 26.0)
		if l == 0:
			i.visibility_range_end_margin = 0
	var L: float = M.L; var k = q.randi() % 8; var wp: Vector3 = v.n.position + p
	if genomen.has(Vector2i(roundi(wp.x * 2), roundi(wp.z * 2))):      # deze is al weggereden
		for i in 2: v.n.get_child(v.n.get_child_count() - 1).free()
		return
	var n0: int = v.n.get_child_count() - 2; var b = Basis(Vector3.UP, yaw); _bordje(v, Borden.vak("kent", k), p + b * Vector3(0, M.kv.x, M.kv.y), yaw + PI, Vector2(.52, .11), false, 40.0); _bordje(v, Borden.vak("kent", k), p + b * Vector3(0, M.ka.x, M.ka.y), yaw, Vector2(.52, .11), false, 40.0)
	var h = Vector3(.95, 0, L + .05) if absf(sin(yaw)) < .5 else Vector3(L + .05, 0, .95)
	if wp.x > Kaartdata.GRENS_X: var u_ := Vector2(sin(yaw), cos(yaw)); h = Vector3(absf(u_.x) * (L + .05) + absf(u_.y) * .95, 0, absf(u_.y) * (L + .05) + absf(u_.x) * .95)
	_dicht(v, p - h, p + h + Vector3(0, M.h, 0))
	if wp.x > Kaartdata.GRENS_X: schuin[v.d[-1]] = [Vector2(wp.x, wp.z), Vector2(sin(yaw), cos(yaw)), L + .05, .95]
	var nd = []
	for i in range(n0, v.n.get_child_count()): nd.append(v.n.get_child(i))
	autos[v.d[-1]] = {"p": wp, "yaw": yaw, "t": t, "c": c, "k": k, "nodes": nd, "v": v, "box": v.d[-1]}
var genomen = {}; var autos = {}
func geparkeerd(doos: AABB): return autos.get(doos)
func haal_weg(rec: Dictionary) -> void:
	genomen[Vector2i(roundi(rec.p.x * 2), roundi(rec.p.z * 2))] = 1; autos.erase(rec.box); schuin.erase(rec.box); rec.v.d.erase(rec.box); raster.clear()
	for n in rec.nodes: if is_instance_valid(n): n.queue_free()
static func _automesh(n: String, l: int) -> ArrayMesh: return Auto.heel(n, l)
func _boompje(v: Dictionary, p: Vector3, q: RandomNumberGenerator, s := 1.0) -> void: var n = _z(v, "boom:%d" % (q.randi() % 3), p, q.randf() * TAU, {}, 0.0); n.scale = Vector3.ONE * s * q.randf_range(.88, 1.15); n.visibility_range_end = 260; _dicht(v, p - Vector3(.13, 0, .13), p + Vector3(.13, 3, .13))
func _gras(v: Dictionary, q: RandomNumberGenerator, x0: float, x1: float, z0: float, z1: float, dicht := 9.0, y := .02, s := 1.0) -> void:
	for i in int(absf(x1 - x0) * absf(z1 - z0) * dicht): _mm(v, "gras:%d" % (i % 3), Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * s * q.randf_range(.7, 1.35)), Vector3(q.randf_range(x0, x1), y, q.randf_range(z0, z1))))
func _heg(v: Dictionary, a: Vector3, b: Vector3, n: String) -> void:
	var L = a.distance_to(b)
	var d = (b - a) / L
	var c = int(round(L / .5))
	if c < 1:
		return
	for i in c: _mm(v, n, Transform3D(Basis(d * (L / c / .5), Vector3.UP, d.cross(Vector3.UP)), a + d * L * i / c))
	var h = d.cross(Vector3.UP).abs() * .22; _dicht(v, a - h, b + h + Vector3(0, 1, 0))
# ------------------------------------------------------------------ grond
static var gr = {}
func _grond(s: String) -> ArrayMesh:
	var k = s if s in ["hoofd", "bedrijf", "polder", "laan"] else "woon"
	if gr.has(k): return gr[k]
	var b = Bw.Bouw.new(); var R = -.07
	var p = func(m: String, x0: float, x1: float, z0: float, z1: float, y := 0.0) -> void: b.vlak(m, Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), Vector3.UP)
	var rand = func(x: float, z0: float, z1: float, n: Vector3, y: float = -.07) -> void: b.vlak("betonlicht", Vector3(x, y, z0), Vector3(x, y, z1), Vector3(x, .0, z1), Vector3(x, .0, z0), n)      # zijkant van de trottoirband
	var band = func(x: float, w: float, z0: float, z1: float) -> void: p.call("betonlicht", x, x + w, z0, z1, .0)
	# kruisende weg (halve weg aan elke kant van het vak): stoep, berm, fietspad, berm, asfalt
	var gat: float = {"woon": 2.5, "hoofd": 3.25, "laan": 3.25, "bedrijf": 3.0, "polder": 0.0}[k]
	for e in [-1, 1]:
		var Q = func(m: String, x0: float, x1: float, a: float, c: float, y: float) -> void: p.call(m, x0, x1, minf(e * a, e * c), maxf(e * a, e * c), y)
		if not k in ["hoofd", "laan"]:
			Q.call("asfalt", -30, 30, 56.8, 60, R)
			for s2 in [[-30.0, -gat - 1.0], [gat + 1.0, 30.0]] if gat > 0 else [[-30.0, 30.0]]:
				var xa: float = s2[0] + (HOEK if gat > 0 and s2[0] > 0 else 0.0); var xb: float = s2[1] - (HOEK if gat > 0 and s2[1] < 0 else 0.0)
				Q.call("gras", xa, xb, 53.4, 56.62, .01); Q.call("betonlicht", xa, xb, 56.62, 56.8, .01); b.vlak("betonlicht", Vector3(xa, R, e * 56.8), Vector3(xb, R, e * 56.8), Vector3(xb, .01, e * 56.8), Vector3(xa, .01, e * 56.8), Vector3(0, 0, e))
				Q.call("gras", s2[0], s2[1], 48.4, 51.2, .01)
				if k != "polder": Q.call("tegel", s2[0], s2[1], 46.4, 48.4, 0)
			Q.call("fietspad", -30, 30, 51.2, 53.4, -.005)
			if gat > 0:
				_hoeken(b, gat, e, "keper" if k == "woon" else "asfalt")
				Q.call("keper" if k == "woon" else "asfalt", -gat - 1.0, gat + 1.0, 53.4, 56.8, -.035)
				Q.call("keper" if k == "woon" else "asfalt", -gat - 1.0, gat + 1.0, 46.4, 51.2, -.02)
	match k:
		"woon":
			for z in [-DREMPEL, DREMPEL]: _drempel(b, z)
			p.call("keper", -2.2, 2.2, -46.4, 46.4, R); 
			for x in [-2.5, 2.2]: p.call("tegel", x, x + .3, -46.4, 46.4, R)      # goot
			band.call(-2.68, .18, -46.4, 46.4); rand.call(-2.5, -46.4, 46.4, Vector3.RIGHT); p.call("tegel", -4.5, -2.68, -46.4, 46.4, 0); p.call("parkeer", 2.5, 4.5, -46.4, 46.4, R); band.call(4.5, .18, -46.4, 46.4); rand.call(4.5, -46.4, 46.4, Vector3.LEFT); p.call("tegel", 4.68, 6.5, -46.4, 46.4, 0)
			for s2 in [-1, 1]:
				p.call("aarde", minf(s2 * (4.5 if s2 < 0 else 6.5), s2 * 30), maxf(s2 * (4.5 if s2 < 0 else 6.5), s2 * 30), -46.4, 46.4, -.012)
				p.call("tegel", minf(s2 * 28.6, s2 * 30.0), maxf(s2 * 28.6, s2 * 30.0), -46.4, 46.4, .0)
		"hoofd", "laan":
			p.call("asfalt", -3.25, 3.25, -42, 42, R)
			for s2 in [-1, 1]:
				var f = func(m: String, a: float, c: float, y: float) -> void: p.call(m, minf(s2 * a, s2 * c), maxf(s2 * a, s2 * c), -42, 42, y)
				band.call(3.25 if s2 > 0 else -3.43, .18, -42, 42); rand.call(s2 * 3.25, -42, 42, Vector3(-s2, 0, 0)); f.call("gras", 3.43, 5.2, .01); f.call("fietspad", 5.2, 7.3, -.005); f.call("tegel" if k == "hoofd" else "gras", 7.3, 9.3, 0.0 if k == "hoofd" else .01)
			for i in 14: p.call("wit", -.05, .05, -40.5 + i * 6.0, -37.5 + i * 6.0, R + .004)
			if k == "laan":
				for s2 in [-1, 1]:
					p.call("gras", minf(s2 * 9.3, s2 * 30.0), maxf(s2 * 9.3, s2 * 30.0), -42, 42, .01)
					b.vlak("beton", Vector3(s2 * 30.0, -1.3, -47), Vector3(s2 * 30.0, -1.3, 47), Vector3(s2 * 30.0, .01, 47), Vector3(s2 * 30.0, .01, -47), Vector3(s2, 0, 0))
			else:
				p.call("parkeer", -23, -9.3, -36, 36, -.02)
				p.call("tegel", -27.0, -23, -36, 36, 0)
				p.call("elleboog", -30, -27.0, -42, 42, -.01)
				p.call("gras", -23, -9.3, -42, -36, .01)
				p.call("gras", -23, -9.3, 36, 42, .01)
				p.call("gras", 9.3, 30, -42, 42, .01)
				for i in 25:
					p.call("wit", -23, -18.2, -35.5 + i * 2.9, -35.42 + i * 2.9, -.016)
					p.call("wit", -14.1, -9.5, -35.5 + i * 2.9, -35.42 + i * 2.9, -.016)
				for i in 2: p.call("tegel", 9.3, 16.2, -21.8 + i * 40.0, -20.0 + i * 40.0, .015)
			# kruispunt wordt een rotonde
			for e in [-1, 1]:
				var c = Vector3(0, 0, e * 60.0); var H = func(m: String, r0: float, r1: float, y: float) -> void:
					for i in 48:
						var a = PI * i / 48.0; var a2 = PI * (i + 1) / 48.0; var d = Vector3(cos(a), 0, -sin(a) * e); var d2 = Vector3(cos(a2), 0, -sin(a2) * e); b.vlak(m, c + d * r0 + Vector3.UP * y, c + d * r1 + Vector3.UP * y, c + d2 * r1 + Vector3.UP * y, c + d2 * r0 + Vector3.UP * y, Vector3.UP)
				H.call("gras", 0, 5.0, .10); H.call("betonlicht", 5.0, 5.2, .10); H.call("elleboog", 5.2, 7.0, .0); H.call("asfalt", 7.0, 12.0, R); 
				var Q = func(m: String, x0: float, x1: float, a: float, c2: float, y: float) -> void: p.call(m, x0, x1, minf(e * a, e * c2), maxf(e * a, e * c2), y)
				# armen en vulling om de rotonde
				for s2 in [-1, 1]:
					var x0 = minf(s2 * 11.0, s2 * 30.0); var x1 = maxf(s2 * 11.0, s2 * 30.0); Q.call("asfalt", x0, x1, 56.8, 60, R - .002); 
					Q.call("gras", minf(s2 * 14.26, s2 * 30), maxf(s2 * 14.26, s2 * 30), 44.8, 56.8, -.02); _bocht(b, s2, e); Q.call("gras", minf(s2 * 3.43, s2 * 30), maxf(s2 * 3.43, s2 * 30), 42, 44.8, -.015); Q.call("fietspad", minf(s2 * 5.2, s2 * 7.3), maxf(s2 * 5.2, s2 * 7.3), 42, 45.4, -.008); Q.call("fietspad", minf(s2 * 13.6, s2 * 30), maxf(s2 * 13.6, s2 * 30), 51.2, 53.4, -.008)
					for q in [[42.0, 42.5], [44.9, 45.75]]:      # trottoirband langs de toerit, open waar de fietsers oversteken
						Q.call("betonlicht", minf(s2 * 3.25, s2 * 3.43), maxf(s2 * 3.25, s2 * 3.43), q[0], q[1], 0.0); b.vlak("betonlicht", Vector3(s2 * 3.25, -.07, e * q[0]), Vector3(s2 * 3.25, -.07, e * q[1]), Vector3(s2 * 3.25, 0, e * q[1]), Vector3(s2 * 3.25, 0, e * q[0]), Vector3(-s2, 0, 0))
					if k == "hoofd":
						Q.call("tegel", minf(s2 * 7.3, s2 * 20.2), maxf(s2 * 7.3, s2 * 20.2), 40, 42, .012); Q.call("tegel", minf(s2 * 25.2, s2 * 30), maxf(s2 * 25.2, s2 * 30), 46.4, 48.4, .012); Q.call("tegel", minf(s2 * 3.43, s2 * 5.2), maxf(s2 * 3.43, s2 * 5.2), 39.3, 41.3, .014)
						b.vlak("tegel", Vector3(s2 * 20.2, .012, e * 42), Vector3(s2 * 25.2, .012, e * 48.4), Vector3(s2 * 25.2, .012, e * 46.4), Vector3(s2 * 20.2, .012, e * 40), Vector3.UP)
				Q.call("asfalt", -3.25, 3.25, 42, 49.5, R)
				_fietsring(b, e)
				if k == "hoofd":
					for i in 7: p.call("wit", -3.1 + i * .95, -2.6 + i * .95, minf(e * 39.3, e * 41.3), maxf(e * 39.3, e * 41.3), R + .004)      # zebra
				for i in 5:
					var x9 = -e * (.55 + i * .5); var z9 = e * (60 - .55 - i * .5); b.vlak("wit", Vector3(x9 - .2, R + .004, e * 42.15), Vector3(x9 + .2, R + .004, e * 42.15), Vector3(x9, R + .004, e * 41.6), Vector3(x9, R + .004, e * 41.6), Vector3.UP); b.vlak("wit", Vector3(-e * 17.9, R + .004, z9 - .2), Vector3(-e * 17.9, R + .004, z9 + .2), Vector3(-e * 18.5, R + .004, z9), Vector3(-e * 18.5, R + .004, z9), Vector3.UP)
				for i in 5:      # haaientanden, alleen op de strook naar de rotonde toe
					var x = -e * (.55 + i * .5); b.vlak("wit", Vector3(x - .2, R + .004, e * 45.9), Vector3(x + .2, R + .004, e * 45.9), Vector3(x, R + .004, e * 45.3), Vector3(x, R + .004, e * 45.3), Vector3.UP)
					var zz = e * (60 - .55 - i * .5); var xx = -e * 14.1
					b.vlak("wit", Vector3(xx, R + .004, zz - .2), Vector3(xx, R + .004, zz + .2), Vector3(xx - e * .6, R + .004, zz), Vector3(xx - e * .6, R + .004, zz), Vector3.UP)
		"bedrijf":
			p.call("asfalt", -3.0, 3.0, -46.4, 46.4, R)
			for s2 in [-1, 1]:
				band.call(3.0 if s2 > 0 else -3.18, .18, -46.4, 46.4)
				rand.call(s2 * 3.0, -46.4, 46.4, Vector3(-s2, 0, 0))
				p.call("tegel", minf(s2 * 3.18, s2 * 5), maxf(s2 * 3.18, s2 * 5), -46.4, 46.4, 0)
				p.call("gras", minf(s2 * 5, s2 * 7.5), maxf(s2 * 5, s2 * 7.5), -46.4, 46.4, .01)
				p.call("elleboog", minf(s2 * 7.5, s2 * 30), maxf(s2 * 7.5, s2 * 30), -46.4, 46.4, -.01)
		"polder":      # weiland een halve meter lager, met sloten eromheen
			var y = -.45; var wy = -1.0
			for e in [-1, 1]: 
				var z = func(a: float) -> float: return e * a
				b.vlak("gras", Vector3(-30, .01, z.call(48.4)), Vector3(30, .01, z.call(48.4)), Vector3(30, wy - .2, z.call(46.6)), Vector3(-30, wy - .2, z.call(46.6)), Vector3(0, .8, -e * .6).normalized()); b.vlak("gras", Vector3(-30, wy - .2, z.call(44.4)), Vector3(30, wy - .2, z.call(44.4)), Vector3(30, y, z.call(43.0)), Vector3(-30, y, z.call(43.0)), Vector3(0, .8, e * .6).normalized())
				p.call("gras", -2.2, 2.2, minf(z.call(43.0), z.call(48.5)), maxf(z.call(43.0), z.call(48.5)), -.05)
			for x in [-30, 0]: 
				for s2 in [0, 1]:
					if x == -30 and s2 == 0: continue
					b.vlak("gras", Vector3(x + (2.6 if s2 else -2.6), y, 43), Vector3(x + (2.6 if s2 else -2.6), y, -43), Vector3(x + (1.2 if s2 else -1.2), wy - .2, -43), Vector3(x + (1.2 if s2 else -1.2), wy - .2, 43), Vector3(-.6 if s2 else .6, .8, 0))
			b.vlak("gras", Vector3(27.4, y, 43), Vector3(27.4, y, -43), Vector3(28.8, wy - .2, -43), Vector3(28.8, wy - .2, 43), Vector3(.6, .8, 0)); p.call("gras", -27.4, -2.6, -43, 43, y); p.call("gras", 2.6, 27.4, -43, 43, y); p.call("water", -30, 30, -47, 47, wy)
	gr[k] = b.klaar(); return gr[k]
const HOEK := 3.4; const DREMPEL := 23.0
static func rotrand(x: float) -> float:
	## buitenrand van het asfalt om de rotonde, met vloeiende toeritten (straal 4 m)
	if x < 5.44: return 14.26 - sqrt(maxf(0, 16.0 - (7.25 - x) * (7.25 - x)))
	if x < 10.70: return sqrt(144.0 - x * x)
	return 7.25 - sqrt(maxf(0, 16.0 - (14.26 - x) * (14.26 - x)))
func _bocht(b, s2: int, e: int) -> void:
	var xs = []
	for i in 9: xs.append(3.25 + 2.19 * pow(i / 8.0, 1.8))
	for i in range(1, 15): xs.append(5.44 + 5.26 * i / 14.0)
	for i in range(1, 9): xs.append(14.26 - 3.56 * pow(1.0 - i / 8.0, 1.0))
	for i in xs.size() - 1:
		var x0: float = xs[i]; var x1: float = xs[i + 1]; var r0 = rotrand(x0); var r1 = rotrand(x1); var P_ = func(x: float, d: float, y: float) -> Vector3: return Vector3(s2 * x, y, e * (60.0 - d))
		var n = Vector2(-(r1 - r0), x1 - x0).normalized() * .16; var a0 = Vector2(x0, r0) + n; var a1 = Vector2(x1, r1) + n
		b.vlak("gras", P_.call(a0.x, 15.2, -.015), P_.call(a1.x, 15.2, -.015), P_.call(a1.x, minf(a1.y, 15.2), -.015), P_.call(a0.x, minf(a0.y, 15.2), -.015), Vector3.UP)
		b.vlak("betonlicht", P_.call(a0.x, a0.y, -.008), P_.call(a1.x, a1.y, -.008), P_.call(x1, r1, -.008), P_.call(x0, r0, -.008), Vector3.UP)
		b.vlak("betonlicht", P_.call(x0, r0, -.075), P_.call(x1, r1, -.075), P_.call(x1, r1, -.008), P_.call(x0, r0, -.008), Vector3(-n.x * s2, 0, n.y * e).normalized())
		if x0 < 5.44 or x0 >= 10.69:
			var c0 = maxf(3.1, sqrt(maxf(0, 143.0 - x0 * x0))); var c1 = maxf(3.1, sqrt(maxf(0, 143.0 - x1 * x1)))
			if r0 > c0 or r1 > c1: b.vlak("asfalt", P_.call(x0, minf(c0, r0), -.071), P_.call(x1, minf(c1, r1), -.071), P_.call(x1, r1, -.071), P_.call(x0, r0, -.071), Vector3.UP)
static func ring_h(x: float, d: float) -> float:
	## hoogte van het fietspad om de rotonde: zakt naar de rijbaan waar het een toerit kruist
	return lerpf(-.066, -.003, clampf((minf(absf(x), absf(d)) - 3.25) / .9, 0, 1))
func _fietsring(b, e: int) -> void:
	var n = 96
	for i in n:
		var a0 = PI * i / n; var a1 = PI * (i + 1) / n; var q = []
		for a in [a0, a1]:
			for r_ in [15.2, 17.4]: var x = cos(a) * r_; var d = sin(a) * r_; q.append(Vector3(x, ring_h(x, d), e * (60.0 - d)))
		b.vlak("fietspad", q[0], q[1], q[3], q[2], Vector3.UP)
	for i in 6:      # blokmarkering over de toeritten
		for r_ in [15.05, 17.55]:
			var t = -2.75 + i * 1.1; var d = sqrt(r_ * r_ - t * t); b.vlak("wit", Vector3(t - .25, -.060, e * (60 - d - .22)), Vector3(t + .25, -.060, e * (60 - d - .22)), Vector3(t + .25, -.060, e * (60 - d + .22)), Vector3(t - .25, -.060, e * (60 - d + .22)), Vector3.UP)
			if t > 0:
				for s2 in [-1, 1]: b.vlak("wit", Vector3(s2 * d - .22, -.060, e * (60 - t - .25)), Vector3(s2 * d + .22, -.060, e * (60 - t - .25)), Vector3(s2 * d + .22, -.060, e * (60 - t + .25)), Vector3(s2 * d - .22, -.060, e * (60 - t + .25)), Vector3.UP)
func _hoeken(b, gat: float, e: int, k: String) -> void:
	## afgeronde hoeken waar de zijstraat op de weg uitkomt
	for s2 in [-1, 1]:
		var c = Vector3(s2 * (gat + 1.0 + HOEK), 0, e * 53.4); var o = Vector3(s2 * (gat + 1.0), -.035, e * 56.8)
		for i in 10:
			var d = []
			for j in 2:
				var t = PI / 2 * (i + j) / 10.0
				d.append(Vector3(-s2 * cos(t), 0, e * sin(t)))
			var g = Vector3(0, .01, 0); var l = Vector3(0, -.035, 0)
			b.vlak("gras", c + g, c + d[0] * (HOEK - .16) + g, c + d[1] * (HOEK - .16) + g, c + g, Vector3.UP); b.vlak("betonlicht", c + d[0] * (HOEK - .16) + g, c + d[0] * HOEK + g, c + d[1] * HOEK + g, c + d[1] * (HOEK - .16) + g, Vector3.UP)
			b.vlak("betonlicht", c + d[0] * HOEK + l, c + d[1] * HOEK + l, c + d[1] * HOEK + g, c + d[0] * HOEK + g, (d[0] + d[1]).normalized()); b.vlak(k, c + d[0] * HOEK + l, c + d[1] * HOEK + l, o, o, Vector3.UP)
	for i in 7:
		for az in [51.05, 53.55]: b.vlak("wit", Vector3(-3.25 + i * 1.0, .002, e * az - .2), Vector3(-2.75 + i * 1.0, .002, e * az - .2), Vector3(-2.75 + i * 1.0, .002, e * az + .2), Vector3(-3.25 + i * 1.0, .002, e * az + .2), Vector3.UP)
	var w = gat + 1.0 + HOEK
	b.vlak("betonlicht", Vector3(-w, -.07, e * 56.95), Vector3(w, -.07, e * 56.95), Vector3(w, -.035, e * 56.8), Vector3(-w, -.035, e * 56.8), Vector3(0, .97, e * .2).normalized())
static func drempel_h(z: float) -> float:
	var d = absf(absf(z) - DREMPEL)
	return 0.0 if d > 2.4 else .04 * (1.0 + cos(PI * d / 2.4))
func _drempel(b, z: float) -> void:
	for i in 16:
		var z0 = z - 2.4 + 4.8 * i / 16.0; var z1 = z0 + .3; var y0 = -.068 + drempel_h(z0); var y1 = -.068 + drempel_h(z1); var n = Vector3(0, .3, -(y1 - y0)).normalized()
		b.vlak("elleboog", Vector3(-2.5, y1, z1), Vector3(2.5, y1, z1), Vector3(2.5, y0, z0), Vector3(-2.5, y0, z0), n)
		for x in [-2.5, 2.5]: b.vlak("betonlicht", Vector3(x, -.07, z0), Vector3(x, -.07, z1), Vector3(x, y1, z1), Vector3(x, y0, z0), Vector3(signf(x), 0, 0))
		if i in [2, 3, 12, 13]:
			for j in 5: b.vlak("wit", Vector3(-2.1 + j * .9, y1 + .004, z1), Vector3(-1.65 + j * .9, y1 + .004, z1), Vector3(-1.65 + j * .9, y0 + .004, z0), Vector3(-2.1 + j * .9, y0 + .004, z0), n)
# ------------------------------------------------------------------ palen die omvallen
# Een paal is een gewoon vast blok tot een auto er hard genoeg tegenaan rijdt. Dan breekt hij bij de voet en scharniert om, met de snelheid van de klap.
var palen := {}; var omver := {}; var vallend: Array = []; var geluid = null
func _paal_erbij(v: Dictionary, n0: int, p: Vector3, L: float, breek: float, dv: float) -> void:
	var nd := []
	for i in range(n0, v.n.get_child_count()): nd.append([v.n.get_child(i), v.n.get_child(i).transform])
	var P := {"nodes": nd, "p": p, "L": L, "breek": breek, "dv": dv, "v": v, "th": 0.0, "om": 0.0, "ri": Vector2(1, 0), "schuif": Vector2.ZERO, "sv": Vector2.ZERO, "t": 0.0}; var w: Vector3 = v.n.position + p; var k := Vector2i(roundi(w.x * 2), roundi(w.z * 2)); P["k"] = k
	if omver.has(k): var o: Array = omver[k]; v.d.pop_back(); raster.clear(); P.th = PI / 2 - .02; P.ri = o[0]; P.schuif = o[1]; _paal_zet(P); _paal_uit(P); liggend.append(P)
	else: palen[v.d[-1]] = P
var liggend: Array = []
func val_om(doos: AABB, ri: Vector2, snelheid: float) -> void:
	if not palen.has(doos): return
	var P: Dictionary = palen[doos]; palen.erase(doos); P.v.d.erase(doos); raster.clear(); P.ri = ri.normalized(); P.om = clampf(snelheid * .75 / maxf(P.L * .35, 1.0), 1.0, 7.0); P.sv = P.ri * minf(snelheid * .30, 4.0); vallend.append(P)
func _paal_uit(P: Dictionary) -> void:
	for q in P.nodes: if is_instance_valid(q[0]) and q[0] is SpotLight3D: q[0].remove_from_group("nl_lamp"); q[0].visible = false; q[0].light_energy = 0.0
func _paal_zet(P: Dictionary) -> void:
	var as_ := Vector3(P.ri.y, 0, -P.ri.x).normalized(); var B := Basis(as_, P.th); var o: Vector3 = P.p + Vector3(P.schuif.x, .06 * sin(P.th), P.schuif.y)
	for q in P.nodes: if is_instance_valid(q[0]): q[0].transform = Transform3D(B, o) * Transform3D(Basis(), -P.p) * (q[1] as Transform3D)
func palen_tik(dt: float) -> void:
	for P in vallend.duplicate():
		if not is_instance_valid(P.v.n): vallend.erase(P); continue
		P.t += dt; P.om += 1.5 * 9.81 / P.L * sin(P.th) * dt; P.th += P.om * dt; P.sv *= exp(-dt * 3.5); P.schuif += P.sv * dt
		if P.t > .05: _paal_uit(P)
		if P.th >= PI / 2 - .02:
			P.th = PI / 2 - .02
			if geluid and absf(P.om) > .5: geluid.speel("metaal", P.v.n.position + P.p + Vector3(P.ri.x, 0, P.ri.y) * P.L * .7, clampf(-10 + absf(P.om) * 2.5, -8, 3), .75 if P.L > 4 else 1.1)
			P.om = -P.om * .22
			if absf(P.om) < .35 and P.sv.length() < .1: P.om = 0.0; _paal_zet(P); vallend.erase(P); liggend.append(P); omver[P.k] = [P.ri, P.schuif]; continue
		_paal_zet(P)
	for P in liggend.duplicate(): if not is_instance_valid(P.v.n): liggend.erase(P)
func paal_onder(p: Vector2) -> float:
	## hoogte van een omgevallen paal op deze plek, voor de wielen
	for P in liggend:
		if not is_instance_valid(P.v.n): continue      # dat stuk straat is net opgeruimd
		var a := Vector2(P.v.n.position.x + P.p.x + P.schuif.x, P.v.n.position.z + P.p.z + P.schuif.y)
		if a.distance_squared_to(p) > 90.0: continue
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, a + P.ri * P.L)); if d < .16: return .09 * (1.0 - d / .16 * .6)
	return 0.0
static func grond(p: Vector3) -> float: return Kaartdata.h(p) if p.x > Kaartdata.GRENS_X else 0.0      # waar de speler op staat; de oude wijk is voor hem vlak
static func droog(p: Vector3) -> float:
	## om te weten of je de sloot of het water in loopt: lager dan NAT is nat. In de echte stad zegt de hoogte niets, daar telt de kaart
	if p.x <= Kaartdata.GRENS_X: return hoogte(p)
	return -1.2 if Kaartdata.laad().ruw(p.x - Kaartdata.OX, p.z) == 2 else 0.0
static func hoogte(p: Vector3) -> float:
	if p.x > Kaartdata.GRENS_X: return Kaartdata.h(p)
	var c = Vector2i(roundi(p.x / CX), roundi(p.z / CZ)); var x = p.x - c.x * CX; var z = p.z - c.y * CZ; var az = absf(z); var ax = absf(x); var s = soort(c.x, c.y)
	if s == "hoofd" or s == "laan":
		var d = Vector2(x, az - 60).length()
		if d < 5.2: return .10
		if d < 7: return 0.0
		if d < 12 or az > 56.8: return -.07
		if d > 15.2 and d < 17.4: return ring_h(x, 60 - az)
		if ax < 3.25: return -.07
		return -.07 if ax < 14.26 and 60 - az < rotrand(ax) else 0.0
	if az > 56.8: return -.07
	if c == Dijk.VAK and s == "polder": return maxf(Dijk.h(x, z), -.45 if az < 43 else (0.0 if az > 48.4 or ax > 2.2 else lerpf(-.45, 0.0, clampf((az - 43) / 3.0, 0, 1))))
	if s == "polder" and az < 43:      # weiland, met een sloot in het midden en aan de rand
		var sl := minf(ax, 30.0 - ax); return -.45 if sl > 2.6 else lerpf(-1.2, -.45, clampf((sl - 1.2) / 1.4, 0, 1))
	if s == "polder" and ax > 2.2 and az < 48.4: return lerpf(-.45, -1.2, clampf((az - 43.0) / 1.4, 0, 1)) if az < 45.5 else lerpf(-1.2, 0.0, clampf((az - 46.6) / 1.8, 0, 1))
	if s == "polder": return -.45 if az < 43 else (0.0 if az > 48.4 or ax > 2.2 else lerpf(-.45, 0.0, clampf((az - 43) / 3.0, 0, 1)))
	var g = 3.0 if s == "bedrijf" else 2.5
	if az > 53.4:
		if ax < g + 1.0: return -.035
		return -.035 if ax < g + 1.0 + HOEK and Vector2(ax - g - 1.0 - HOEK, az - 53.4).length() > HOEK else .01
	if az > 51.2: return -.005
	if az > 46.4: return -.02 if ax < g + 1.0 else 0.0
	if s == "bedrijf": return -.07 if ax < 3.0 else 0.0
	return (-.07 + (drempel_h(z) if x < 2.5 else 0.0)) if x > -2.5 and x < 4.5 else 0.0
# ------------------------------------------------------------------ inrichting
func _huizenrij(k: Vector2i, v: Dictionary, s: String, kant: int, helft: int) -> void:
	var q = _rng(k, kant * 10 + helft); var qs = _rng(k, kant); var B: float = {"70": 5.4, "30": 5.9, "nieuw": 5.7}[s]; var D: float = {"70": 8.8, "30": 8.6, "nieuw": 10.0}[s]; var n = int(43.6 / B); var st: Color = {"70": STEEN, "30": STEEN30, "nieuw": STEENN}[s][qs.randi() % (6 if s == "70" else 3)]; var pn: Color = {"70": PAN[qs.randi() % 3], "30": PAN[3 if qs.randf() < .7 else 1], "nieuw": PAN[2]}[s]
	var stoep = 4.5 if kant < 0 else 6.5; var fx = kant * (stoep + 4.0); var yaw = -kant * PI / 2; var z0 = (-46.0 if helft == 0 else 46.0 - n * B); var pl: Color = [Color(.62, .61, .56), Color(.26, .30, .30), Color(.50, .42, .26), Color(.72, .71, .68), Color(.17, .24, .30)][qs.randi() % 5]
	for i in n:
		if await _adem(v): return
		var z = z0 + i * B; var var_ = q.randi() % 4; var o = Vector3(fx, 0, z + (B if kant < 0 else 0.0)); var de: Color = DEUR[q.randi() % DEUR.size()]
		if s == "70" and qs.randf() < .5: de = DEUR[(k.x * 3 + k.y + 80) % DEUR.size()]      # huurwoningen: allemaal dezelfde deur
		var hz = _z(v, "huis%s:%d" % [s, var_], o, yaw, {"steen": Vector4(st.r, st.g, st.b, fposmod(k.x * .37 + kant * .2, 1.0)), "verf_i": _kl(de), "ruit_i": Vector4(q.randf(), 0, 0, 0), "pan_i": _kl(pn)})
		if k == Vector2i.ZERO:      # hier wonen mensen met een naam: onthoud waar hun deur zit
			var lx: float = .88 if var_ % 2 == 0 else B - .88; var dz: float = z + (B - lx if kant < 0 else lx); var mid := Vector2(k.x * CX, k.y * CZ)
			if not deuren.has(k) or deuren[k].size() and not is_instance_valid(deuren[k][0].huis): deuren[k] = []
			deuren[k].append({"p": mid + Vector2(fx - kant * .42, dz), "s": mid + Vector2(kant * (stoep - .95), dz), "bel": mid + Vector2(fx - kant * .035, dz + (.74 if kant < 0 else -.74) * (1 if var_ % 2 == 0 else -1)), "kant": kant, "recht": absf(dz - z - .88) < .1, "huis": hz})
		_tuin(v, q, kant, stoep, fx, z, B, s, de); _achtertuin(v, q, kant, fx + kant * D, z, B)
	_dicht(v, Vector3(fx, 0, z0), Vector3(kant * 28.6, 9, z0 + n * B))
func _tuin(v: Dictionary, q: RandomNumberGenerator, kant: int, stoep: float, fx: float, z: float, B: float, s: String, de: Color) -> void:
	var a = kant * stoep; var t = q.randi() % 5; var mx = (a + fx) * .5; var g: String = ["terras", "tegel", "gras", "aarde", "terras"][t]; var k = "tuin%s%.1f" % [g, B]
	if not gr.has(k):
		var b = Bw.Bouw.new()
		b.vlak(g, Vector3(-2, .004, B), Vector3(2, .004, B), Vector3(2, .004, 0), Vector3(-2, .004, 0), Vector3.UP)
		b.vlak("tegel", Vector3(-2, .012, .9 + 1.0), Vector3(2, .012, .9 + 1.0), Vector3(2, .012, .55), Vector3(-2, .012, .55), Vector3.UP)
		gr[k] = b.klaar()
	_i(v.n, gr[k], Vector3(mx, 0, z), 0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if g == "gras": _gras(v, q, a, fx, z + 2.0, z + B, 12)
	var h = q.randi() % 6; var x0 = a + kant * .25
	if h < 2: _heg(v, Vector3(x0, 0, z + 2.0), Vector3(x0, 0, z + B), "heg:0" if h == 0 else "beuk:0")
	elif h == 2: _heg(v, Vector3(x0, 0, z + 2.0), Vector3(x0, 0, z + B), "heg:2")
	elif h == 3 and s == "30": pass
	if q.randf() < .55: _heg(v, Vector3(a + kant * .5, 0, z + .1), Vector3(fx - kant * .3, 0, z + .1), "heg:2" if q.randf() < .6 else "beuk:2")
	if g == "aarde":
		for i in 4:
			var p = Vector3(q.randf_range(minf(a, fx) + .7, maxf(a, fx) - .5), 0, z + q.randf_range(2.4, B - .4))
			_mm(v, ["heg:0", "beuk:2", "heg:2"][q.randi() % 3], Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3(q.randf_range(.8, 1.5), q.randf_range(.5, .9), q.randf_range(.9, 1.6))), p))
	if q.randf() < .5:      # kliko's: grijs en groen, soms blauw voor papier
		for i in 1 + q.randi() % 3: _z(v, "kliko", Vector3(fx - kant * .55, 0, z + B - .5 - i * .66), -kant * PI / 2 + q.randf_range(-.12, .12), {"verf_i": _kl([Color(.13, .135, .14), Color(.045, .17, .07), Color(.035, .11, .28), Color(.62, .24, .03)][i])}, 70.0)
	if q.randf() < .45:
		var f = _z(v, "fiets:%d" % (q.randi() % 3), Vector3(fx - kant * .42, 0, z + B * .55 + q.randf_range(-.4, .4)), q.randf_range(-.08, .08) + (PI if q.randf() < .5 else 0.0), {"verf_i": _kl([Color(.03, .03, .035), Color(.04, .08, .16), Color(.20, .03, .03), Color(.16, .20, .19)][q.randi() % 4])}, 55.0)
		f.rotation.z = kant * -.10
func _achtertuin(v: Dictionary, q: RandomNumberGenerator, kant: int, bx: float, z: float, B: float) -> void:
	var ex = kant * 28.5; var L = absf(ex - bx); var n = int(L / 1.84); var g: String = ["gras", "terras", "aarde", "gras"][q.randi() % 4]; var k = "ach%s%.1f%.1f" % [g, B, L]
	if not gr.has(k):
		var b = Bw.Bouw.new()
		b.vlak(g, Vector3(0, .004, B), Vector3(L, .004, B), Vector3(L, .004, 0), Vector3(0, .004, 0), Vector3.UP)
		b.vlak("terras", Vector3(0, .010, B), Vector3(3.2, .010, B), Vector3(3.2, .010, 0), Vector3(0, .010, 0), Vector3.UP)
		gr[k] = b.klaar()
	_i(v.n, gr[k], Vector3(bx if kant > 0 else bx, 0, z + (0.0 if kant > 0 else B)), 0.0 if kant > 0 else PI, {}, 120.0)
	for i in n: _mm(v, "schutting", Transform3D(Basis(Vector3(kant * L / n / 1.84, 0, 0), Vector3.UP, Vector3(0, 0, kant)), Vector3(bx + kant * L * i / n, 0, z)))
	var links = q.randf() < .5; _z(v, "schuur:%d" % (q.randi() % 2), Vector3(ex - kant * 3.0, 0, z + (B - .1 if kant > 0 else 2.75)) if links else Vector3(ex - kant * 3.0, 0, z + (2.75 if kant > 0 else B - .1)), kant * -PI / 2 + PI if false else (-kant * PI / 2), {"steen": Vector4(.3, .2, .15, .4), "verf_i": _kl(DEUR[q.randi() % DEUR.size()])}, 130.0)
	var m = int(ceil(B / 1.84))
	for i in m:
		_mm(v, "schutting", Transform3D(Basis(Vector3(0, 0, B / m / 1.84), Vector3.UP, Vector3(-1, 0, 0)), Vector3(ex, 0, z + B * i / m)))
	if q.randf() < .22: _boompje(v, Vector3(bx + kant * q.randf_range(5, 8), 0, z + B * .5), q, .72)
func _straat(k: Vector2i, v: Dictionary) -> void:
	var q = _rng(k, 77); var i = 0
	var z = -43.5
	while z < 44:
		if await _adem(v): return
		if i % 4 == 2:
			_boompje(v, Vector3(3.5, -.02, z), q, .95)
			_boomspiegel(v, Vector3(3.5, 0, z))
		elif q.randf() < .74: _auto(v, Vector3(3.55 + q.randf_range(-.08, .08), -.07, z + q.randf_range(-.25, .25)), (0.0 if q.randf() < .5 else PI) + q.randf_range(-.015, .015), q)
		z += 5.7; i += 1
	for j in 4:
		if await _adem(v): return
		_lamp(v, Vector3(-4.2, 0, -39.0 + j * 26.0))
	_z(v, "kast", Vector3(-4.15, 0, 2.2), PI / 2, {}, 80.0); _dicht(v, Vector3(-4.4, 0, 1.6), Vector3(-3.9, 1.1, 2.8)); _paal(v, Vector3(-4.2, 0, -46.0), PI, 0); _paal(v, Vector3(4.9, 0, 46.0), 0, 0); var nm = posmod(k.x * 3 + k.y, 6)
	for e in [-1, 1]:
		_z(v, "paal", Vector3(e * 4.9, 0, e * 46.2), 0, {}, 80.0)
		_bordje(v, Borden.vak("straat", nm), Vector3(e * 4.9, 2.62, e * 46.2 + .04), 0, Vector2(.95, .13))
		_bordje(v, Borden.vak("straat", nm), Vector3(e * 4.9, 2.62, e * 46.2 - .04), PI, Vector2(.95, .13))
	if posmod(k.x + k.y, 2) == 0:      # vuilnisdag: kliko's aan de stoeprand
		for j in 7: _z(v, "kliko", Vector3(-2.95, 0, -20 + j * .72 + q.randf() * .1 + (6.0 if j > 3 else 0.0)), PI / 2 + q.randf_range(-.2, .2), {"verf_i": _kl(Color(.045, .17, .07))}, 70.0)
func _boomspiegel(v: Dictionary, p: Vector3) -> void:
	var _sp = Bw.Bouw.new()
	var b = _sp
	if not gr.has("spiegel"):
		b.vlak("aarde", Vector3(-.95, .0, 1.1), Vector3(.95, .0, 1.1), Vector3(.95, .0, -1.1), Vector3(-.95, .0, -1.1), Vector3.UP)
		for s in [-1, 1]:
			b.doos("betonlicht", Vector3(s * .95, -.05, 0), Vector3(.12, .14, 2.3))
			b.doos("betonlicht", Vector3(0, -.05, s * 1.1), Vector3(1.9, .14, .12))
	if not gr.has("spiegel"): gr["spiegel"] = _sp.klaar()
	_i(v.n, gr["spiegel"], p, 0, {}, 90.0)
func _kruisweg(k: Vector2i, v: Dictionary, s: String) -> void:
	var q = _rng(k, 5)
	for e in [-1, 1]:
		if await _adem(v): return
		if s == "hoofd" or s == "laan":
			if e > 0:
				_z(v, "boom:1", Vector3(0, .1, 60), 1.0, {}, 300.0)
				_dicht(v, Vector3(-.3, 0, 59.7), Vector3(.3, 3, 60.3))
			_paal(v, Vector3(-4.35, 0, e * 46.4), 0 if e < 0 else PI, 3, 4)
			_paal(v, Vector3(5.3, 0, e * 47.4), PI if e > 0 else 0.0, 2)
			if await _adem(v): return
			for x in [-20, 20]:
				_lamp(v, Vector3(x, 0, e * 55.6), true, 0.0 if e > 0 else PI)
			for s2 in [-1, 1]: _gras(v, q, minf(s2 * 18.2, s2 * 30.0), maxf(s2 * 18.2, s2 * 30.0), e * 53.7, e * 56.4, 7); _gras(v, q, minf(s2 * 19.0, s2 * 30.0), maxf(s2 * 19.0, s2 * 30.0), e * 48.7, e * 50.9, 7); continue
		if e > 0 or true:
			_gras(v, q, -30, -7.2 if s != "polder" else 30, e * 53.6, e * 56.4, 8)
			_gras(v, q, 4 if s != "polder" else 0, 30, e * 48.6, e * 51.0, 8)
		if e > 0: _gras(v, q, -30, -4, 48.6, 51.0, 8)
		if await _adem(v): return
		for x in [-22, 21]:
			if q.randf() < .8: _boompje(v, Vector3(x, 0, e * 49.8), q, 1.25)
			if await _adem(v): return
		_lamp(v, Vector3(-12.5 if e < 0 else 12.5, 0, e * 55.8), true, 0.0 if e > 0 else PI); _paal(v, Vector3(5.2, 0, e * 54.4), PI / 2, 2)
func _hoofd(k: Vector2i, v: Dictionary) -> void:
	## links: winkelstrip met parkeerplaats
	var q = _rng(k, 1); var x = -27.0; var st = _kl(Color(.42, .37, .29), .3); var z = 32.4; var lijst = [1, 0, 2, 3, 4, 5]; var kl = [Color(.10, .28, .16), Color(.55, .10, .08), Color(.62, .64, .62), Color(.14, .14, .15), Color(.45, .48, .30), Color(.12, .20, .34)]
	for i in 6 + 1:
		if await _adem(v): return
		var groot = i == 0
		if i == 6:
			break
		var W = 21.6 if groot else 7.2; _z(v, "winkel:%d" % (1 if groot else 0), Vector3(x, 0, z), PI / 2, {"steen": st, "verf_i": _kl(kl[i]), "ruit_i": Vector4(q.randf(), 0, 0, 0)}); _bordje(v, Borden.vak("winkel", lijst[i]), Vector3(x + .105, 3.68, z - W * .5), PI / 2, Vector2(W * .70 if not groot else 8.0, .58 if not groot else 1.0), true, 160.0); z -= W
	_dicht(v, Vector3(-30, 0, z), Vector3(x, 5, 32.4))
	for i in 24:
		if await _adem(v): return
		var zz = -34.0 + i * 2.9
		if k == Vector2i(1, 0) and zz > -6.0 and zz < 17.0:      # hier is de laatste vrije plek, en ruimte voor ruzie
			if zz < 3.4 or zz > 9.6: _auto(v, Vector3(-20.6, -.02, zz), PI / 2, q)
			continue
		if q.randf() < .55: _auto(v, Vector3(-20.6, -.02, zz), PI / 2 * (1 if q.randf() < .7 else -1), q)
		if q.randf() < .42: _auto(v, Vector3(-11.8, -.02, zz), PI / 2 * (1 if q.randf() < .7 else -1), q)
	for i in 7:
		if await _adem(v): return
		_z(v, "nietje", Vector3(-24.0, 0, -8.0 + i * .8), PI / 2, {}, 60.0)
		if q.randf() < .75:
			_z(v, "fiets:%d" % (q.randi() % 3), Vector3(-24.0, 0, -7.7 + i * .8), PI / 2 + (PI if q.randf() < .4 else 0.0), {"verf_i": _kl([Color(.03, .03, .035), Color(.04, .08, .16), Color(.20, .03, .03)][q.randi() % 3])}, 55.0)
	_dicht(v, Vector3(-24.9, 0, -8.4), Vector3(-23.1, 1, -2.4)); _paal(v, Vector3(-9.6, 0, 34.5), PI / 2, 1); _paal(v, Vector3(-9.6, 0, -34.5), PI / 2, 1)
	for zz in [-28, -4, 22]: _lamp(v, Vector3(-16.3, 0, zz), true, 0)
	if k == Vector2i(1, 0): _kabouterkraam(v)
func _kabouterkraam(v: Dictionary) -> void:
	## uitstalling voor de supermarkt en een bord bij de parkeerplek
	var b = Bw.Bouw.new(); Plekken._stof(); b.doos("hout", Vector3(-25.45, .21, 13.44), Vector3(.44, .42, 2.8)); b.doos("hout", Vector3(-25.03, .10, 13.44), Vector3(.42, .20, 2.8)); b.doos("hout", Vector3(-25.2, .62, 15.3), Vector3(.06, 1.24, .06)); b.doos("wit", Vector3(-25.16, 1.2, 15.3), Vector3(.05, .42, .74)); _i(v.n, b.klaar(), Vector3.ZERO, 0)
	Plekken._bord(v, "TUINKABOUTERS", Vector3(-25.13, 1.29, 15.3), PI / 2, 20, Color(.45, .02, .03)); Plekken._bord(v, "2 voor 5 euro", Vector3(-25.13, 1.16, 15.3), PI / 2, 24, Color(.05, .05, .05)); _dicht(v, Vector3(-25.68, 0, 12.0), Vector3(-24.82, .42, 14.85))
func _hoofd2(k: Vector2i, v: Dictionary) -> void:
	## rechts: portiekflats in het gras, bushalte
	var q = _rng(k, 2); var st = STEEN[2 if q.randf() < .5 else 4] as Color; var pl: Color = [Color(.20, .28, .32), Color(.52, .40, .20), Color(.60, .59, .55)][q.randi() % 3]
	for i in 2:
		for j in 2:
			if await _adem(v): return
			_z(v, "portiek:%d" % q.randi_range(0, 2), Vector3(16.5, 0, -36.5 + i * 40.0 + j * 15.6), -PI / 2, {"steen": Vector4(st.r, st.g, st.b, .6), "verf_i": _kl(pl), "ruit_i": Vector4(q.randf(), 0, 0, 0)})
		_dicht(v, Vector3(15.1, 0, -36.5 + i * 40.0), Vector3(26.2, 12, -36.5 + i * 40.0 + 31.2))
	_gras(v, q, 9.6, 14.8, -41, 41, 9); _gras(v, q, 3.6, 5.0, -41, 41, 9); _gras(v, q, -5.0, -3.6, -41, 41, 9)
	for zz in [-32, -12, 30]:
		if await _adem(v): return
		_boompje(v, Vector3(4.3, 0, zz), q, 1.2)
		_boompje(v, Vector3(-4.3, 0, zz + 7), q, 1.2)
	for zz in [-22, 6, 36]: _lamp(v, Vector3(4.0, 0, zz), true, -PI / 2)
	if await _adem(v): return
	_z(v, "abri", Vector3(8.6, 0, 14), -PI / 2); _dicht(v, Vector3(9.1, 0, 12), Vector3(9.35, 2.4, 16)); _z(v, "paal", Vector3(7.6, 0, 10.8), 0); _bordje(v, Borden.vak("halte"), Vector3(7.6, 2.30, 10.84), 0, Vector2(.42, .63)); _bordje(v, Borden.vak("halte"), Vector3(7.6, 2.30, 10.76), PI, Vector2(.42, .63)); _bordje(v, Borden.vak("rond", 7), Vector3(9.9, .9, -14), -PI / 2, Vector2(.5, .5)); _z(v, "kast", Vector3(9.9, 0, -8), -PI / 2, {}, 80.0)
	for i in 5: _z(v, "kliko", Vector3(14.6, 0, 26.0 + i * .7), -PI / 2, {"verf_i": _kl(Color(.13, .135, .14))}, 70.0)
func _bedrijf(k: Vector2i, v: Dictionary) -> void:
	var q = _rng(k, 1)
	for s in [-1, 1]:
		for i in 3:
			if k == Plekken.VAK and i == 1: continue      # hier staan De Uitbuiter en het erf van Ruby
			if await _adem(v): return
			var z = -44.0 + i * 30.0; var c: Color = [Color(.42, .44, .45), Color(.16, .24, .33), Color(.55, .54, .50), Color(.25, .30, .27)][q.randi() % 4]; var o = Vector3(s * 16.0, 0, z + (24.0 if s < 0 else 0.0)); _z(v, "loods", o, -s * PI / 2, {"steen": Vector4(.28, .20, .16, .2), "verf_i": _kl(c), "ruit_i": Vector4(q.randf(), 0, 0, 1)}); _dicht(v, Vector3(s * 16, 0, z), Vector3(s * 30, 7, z + 24)); _dicht(v, Vector3(s * 12.4, 0, z + (0.0 if s > 0 else 16.0)), Vector3(s * 16, 3.4, z + (8.0 if s > 0 else 24.0)))
			_bordje(v, Borden.vak("winkel", 6 + q.randi() % 2), Vector3(s * 15.86, 5.55, z + (15.5 if s > 0 else 8.5)), -s * PI / 2, Vector2(6.6, .82), true, 160.0)
			for j in 3:
				if await _adem(v): return
				if q.randf() < .6:
					_auto(v, Vector3(s * 10.2, -.01, z + 11.0 + j * 3.2 if s > 0 else z + 2.0 + j * 3.2), s * PI / 2, q, 2 if q.randf() < .6 else -1)
	for z in [-36, 0, 36]: _lamp(v, Vector3(4.4, 0, z), true, -PI / 2)
	_bordje(v, Borden.vak("straat", 6), Vector3(4.9, 2.62, 45.6), 0, Vector2(.95, .13)); _z(v, "paal", Vector3(4.9, 0, 45.56), 0); _gras(v, q, 5.2, 7.3, -46, 46, 7); _gras(v, q, -7.3, -5.2, -46, 46, 7); _paal(v, Vector3(-4.4, 0, 30), PI / 2, 5)
func _laan(k: Vector2i, v: Dictionary) -> void:
	## hoofdweg buiten de bebouwde kom: bomenrij, fietspaden en verder niets
	var q = _rng(k, 1)
	_gras(v, q, 3.6, 5.0, -41, 41, 9); _gras(v, q, -5.0, -3.6, -41, 41, 9); _gras(v, q, 7.6, 14, -41, 41, 5); _gras(v, q, -14, -7.6, -41, 41, 5)
	for i in 6:
		if await _adem(v): return
		_boompje(v, Vector3(9.2, 0, -36.0 + i * 13.0), q, 1.35)
		_boompje(v, Vector3(-9.2, 0, -31.0 + i * 13.0), q, 1.35)
	for zz in [-28, 12]: _lamp(v, Vector3(4.0, 0, zz), true, -PI / 2)
	var kom := posmod(k.y + 2, 7); if kom == 6: _kom(v, Vector3(-4.6, 0, 38.0), PI)
	elif kom == 5: _kom(v, Vector3(4.6, 0, -38.0), 0.0)
static var _komst: Array = []
func _kom(v: Dictionary, p: Vector3, yaw: float, naam := "Kampfen", gem := "gemeente Kampfen") -> void:
	## het plaatsnaambord. Welke kant je ook op rijdt, je komt in Kampfen uit
	if _komst.is_empty(): for k in [Color(.012, .075, .33), Color(.42, .43, .44), Color(.62, .02, .02), Color(.86, .86, .86)]: var m := StandardMaterial3D.new(); m.albedo_color = k; m.roughness = .38; _komst.append(m)
	var o := Node3D.new(); o.position = p; o.rotation.y = yaw; v.n.add_child(o); var deel := []
	for x in [-.82, .82]: deel.append([Vector3(x, 1.05, 0), Vector3(.06, 2.1, .06), 1])
	deel.append_array([[Vector3(0, 1.86, .045), Vector3(2.06, .60, .02), 3], [Vector3(0, 1.86, .052), Vector3(2.0, .54, .02), 0], [Vector3(0, 1.86, -.045), Vector3(2.0, .54, .02), 0]])
	for d in deel: var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = d[1]; n.mesh = b; n.position = d[0]; n.material_override = _komst[d[2]]; n.visibility_range_end = 150.0; o.add_child(n)
	var s := MeshInstance3D.new(); var sb := BoxMesh.new(); sb.size = Vector3(2.0, .045, .006); s.mesh = sb; s.position = Vector3(0, 1.86, -.060); s.rotation.z = .24; s.material_override = _komst[2]; s.visibility_range_end = 150.0; o.add_child(s)
	var w := {"n": o}; Plekken._bord(w, naam, Vector3(0, 1.91, .066), 0, 62, Color(.95, .95, .95)); Plekken._bord(w, gem, Vector3(0, 1.67, .066), 0, 18, Color(.95, .95, .95)); Plekken._bord(w, naam, Vector3(0, 1.88, -.058), PI, 62, Color(.95, .95, .95))
static func op_gras(p: Vector3) -> bool:
	if p.x > Kaartdata.GRENS_X: return Kaartdata.laad().onder(p.x - Kaartdata.OX, p.z) == 5
	## waar je voetstappen in het gras klinken: weiland en bermen
	var x := absf(p.x - roundf(p.x / CX) * CX); var z := absf(p.z - roundf(p.z / CZ) * CZ); var s := soort(roundi(p.x / CX), roundi(p.z / CZ))
	if s == "polder" and z < 48.0: return true
	return x > 6.0 and (z > 48.4 and z < 51.2 or z > 53.4 and z < 56.6) or s == "laan" and x > 7.4 and z < 46.0
func bp_vrij(s: String) -> bool: return s == "" or s == "mast"      # aan beide kanten van de sloot ruimte voor koeien
func _polder(k: Vector2i, v: Dictionary) -> void:
	var q = _rng(k, 1); var y = -.45; var bk: String = Verte.baken(k)
	if bk != "":
		var bp: Vector3 = Verte.plek(bk)
		var h_: Array = {"mast": [-3.0, -3.0, 3.0, 3.0], "molen": [-2.1, -2.1, 2.1, 2.1], "kerk": [-4.6, -3.2, 4.6, 26.0], "stolp": [-8.5, -8.5, 8.5, 8.5]}[bk]; _dicht(v, bp + Vector3(h_[0], 0, h_[1]), bp + Vector3(h_[2], 9, h_[3]))
	await Koe.kudde(self, k, v, bp_vrij(bk))
	if await _adem(v): return
	for e in [-1, 1]:
		for i in 90:
			if i % 15 == 0 and await _adem(v): return
			var x = q.randf_range(-29, 29)
			if absf(x) < 3:
				continue
			_mm(v, "riet:%d" % (i % 2), Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * q.randf_range(.6, 1.1)), Vector3(x, -.95, e * (44.2 + q.randf() * .6))))
	if await _adem(v): return
	for i in 130:
		if i % 15 == 0 and await _adem(v): return
		_mm(v, "riet:%d" % (i % 2), Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * q.randf_range(.6, 1.15)), Vector3((1.35 if q.randf() < .5 else -1.35) + q.randf_range(-.25, .25), -.95, q.randf_range(-42, 42))))
	if posmod(k.x, 2) == 0:
		for i in 9:
			if await _adem(v): return
			var n = _z(v, "boom:3", Vector3(-3.4, y, -38 + i * 9.4), q.randf() * TAU, {}, 260.0)
			n.scale = Vector3.ONE * q.randf_range(.9, 1.2)
	if await _adem(v): return
	for i in 16: _mm(v, "hekpaal", Transform3D(Basis.IDENTITY, Vector3(4.5, y, -41 + i * 5.4)))
	_gras(v, q, -14, -3, 20, 43, 5, y, 1.5)
	if await _adem(v): return
	_gras(v, q, 3, 14, -43, -20, 5, y, 1.5)
	if await _adem(v): return
	_gras(v, q, 3, 14, 20, 43, 5, y, 1.5)
	if await _adem(v): return
	_gras(v, q, -14, -3, -43, -20, 5, y, 1.5)
# ------------------------------------------------------------------ botsen en licht
func _dozen(p: Vector3) -> Array:
	if p.x > Kaartdata.GRENS_X: return _dozen_b(p)
	## alle obstakels van dit vak. Let op: dit kan de lijst zelf zijn, dus nooit wijzigen
	var c := Vector2i(roundi(p.x / CX), roundi(p.z / CZ)); var u: Array = vakken[c].d if vakken.has(c) else []
	var f := Vector2(p.x / CX - c.x, p.z / CZ - c.y)
	for o in [Vector2i(int(signf(f.x)), 0), Vector2i(0, int(signf(f.y)))]:
		if (absf(f.x) > .42 if o.x else absf(f.y) > .46) and vakken.has(c + o): u = u + vakken[c + o].d
	return u
func _dozen_b(p: Vector3) -> Array:
	## Bolle: alleen wat binnen een meter of tien staat, met de huizen als rijtjes blokken
	if not raster.has(Vector2i(-99999, 0)): raster_b.clear(); raster[Vector2i(-99999, 0)] = []      # raster is geleegd: er is iets veranderd, dan klopt dit ook niet meer
	var k := Vector2i(floori(p.x / 10.0), floori(p.z / 10.0)); var u = raster_b.get(k); if u != null: return u
	var a := Vector2(k.x * 10.0 - 5.0, k.y * 10.0 - 5.0); var b := a + Vector2(20, 20); var l: Array = []
	for x in range(roundi(a.x / CX), roundi(b.x / CX) + 1):
		for z in range(roundi(a.y / CZ), roundi(b.y / CZ) + 1):
			var v = vakken.get(Vector2i(x, z)); if v == null: continue
			for n in ["d", "c"]: for q in v.get(n, []): if q.position.x < b.x and q.position.z < b.y and q.position.x + q.size.x > a.x and q.position.z + q.size.z > a.y:
				if schuin.has(q):      # lange schuine rij: alleen als hij hier echt langskomt
					var o: Array = schuin[q]; var d: Vector2 = (a + b) * .5 - o[0]; if absf(d.dot(o[1])) > o[2] + 14.2 or absf(d.dot(Vector2(-o[1].y, o[1].x))) > o[3] + 14.2: continue
				l.append(q)
	if raster_b.size() > 900: raster_b.clear()
	raster_b[k] = l
	return l
const RC := 3.0      # het zoekraster: vierkantjes van drie meter met alleen de obstakels die daar in de buurt staan
const RM := 1.2      # zo ver buiten zijn vierkantje telt een obstakel nog mee
var raster := {}
func _vlakbij(p: Vector3) -> Array:
	var k := Vector2i(floori(p.x / RC), floori(p.z / RC)); var u = raster.get(k)
	if u != null: return u
	var a := Vector2(k.x * RC - RM, k.y * RC - RM); var b := a + Vector2.ONE * (RC + RM * 2.0); var l: Array = []
	for x in range(roundi(a.x / CX), roundi(b.x / CX) + 1):
		for z in range(roundi(a.y / CZ), roundi(b.y / CZ) + 1):
			var v = vakken.get(Vector2i(x, z)); if v == null: continue
			for q in v.d: if q.position.x < b.x and q.position.z < b.y and q.position.x + q.size.x > a.x and q.position.z + q.size.z > a.y: l.append(q)
	if raster.size() > 4000: raster.clear()
	raster[k] = l; return l
func duw_uit(p: Vector3, r_: float) -> Vector3:
	p = duw_stil(p, r_)
	if buurt: p = buurt.duw(p, r_)
	return verkeer.duw(p, r_) if verkeer else p
func duw_veilig(van: Vector3, p: Vector3, r_: float) -> Vector3:
	## als duw_uit, maar nooit dwars door iets heen. Een auto of voorbijganger kan je tegen een bankje of heg aan duwen; zonder deze controle kwam je er dan aan de andere kant uit
	var n := p
	for k in 3:
		var q := duw_uit(n, r_)
		if q == n: break
		n = q
	if n == p or Vector2(n.x - van.x, n.z - van.z).length() < .02: return n
	var a := Vector3(van.x, van.y + .3, van.z); var b := Vector3(n.x, n.y + .3, n.z)
	for d: AABB in _vlakbij(van):
		if schuin.has(d): continue
		if d.end.y < van.y + .25 or d.position.y > van.y + 1.2 or d.has_point(a): continue
		if d.intersects_segment(a, b) != null: return duw_stil(Vector3(van.x, p.y, van.z), r_)      # klem: je blijft staan waar je stond
	return n
func duw_stil(p: Vector3, r_: float) -> Vector3:
	if p.x > Kaartdata.GRENS_X: p = Kaartdata.laad().duw(p, r_)
	for k in 2:
		var was := p
		for a: AABB in (_vlakbij(p) if r_ <= 1.0 else _dozen(p)):
			if schuin.has(a):
				if autos.has(a) and p.y - r_ * .5 <= a.end.y: p = Kaartdata.duw_een(schuin[a], p, r_)
				continue
			if p.y - r_ * .5 > a.end.y or p.y + r_ < a.position.y: continue
			var q = p.clamp(a.position, a.end); var d = p - q; d.y = 0; var l = d.length()
			if l > .0001:
				if l < r_:
					p += d / l * (r_ - l)
			elif a.has_point(Vector3(p.x, clampf(p.y, a.position.y, a.end.y), p.z)):
				var o = [p.x - a.position.x, a.end.x - p.x, p.z - a.position.z, a.end.z - p.z]; var m = o.find(o.min())
				match m:
					0: p.x = a.position.x - r_
					1: p.x = a.end.x + r_
					2: p.z = a.position.z - r_
					3: p.z = a.end.z + r_
		if p == was: break      # niets geraakt: een tweede ronde verandert niets
	return p
func straal(a: Vector3, b: Vector3, minst := .10) -> float:
	var f = 1.0
	for q in _dozen(b) + _dozen(a):
		if schuin.has(q): continue
		var h = q.grow(.16).intersects_segment(a, b)
		if h != null:
			f = minf(f, a.distance_to(h) / a.distance_to(b))
	if a.x > Kaartdata.GRENS_X: f = minf(f, Kaartdata.laad().straal(a, b))
	if verkeer: f = minf(f, verkeer.straal(a, b))
	return clampf(f, minst, 1.0)
var lamp_t := 0.0
func lampschaduw(p: Vector3, dt: float, n: int) -> void:
	## alleen de paar lantaarns waar je bij staat maken schaduw. Tientallen schaduwbundels over elkaar kostten 's avonds meer dan de hele rest van het beeld
	lamp_t -= dt; if lamp_t > 0.0 or avond < .02: return
	lamp_t = .4; var l: Array = []
	for q in get_tree().get_nodes_in_group("nl_lamp"): var d: float = q.global_position.distance_squared_to(p); if d < 500.0: l.append([d, q])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for i in l.size(): var aan := i < n; if l[i][1].shadow_enabled != aan: l[i][1].shadow_enabled = aan
func zet_avond(a: float) -> void:
	avond = a; RenderingServer.global_shader_parameter_set("nl_avond", a); licht_m.emission_energy_multiplier = a * .75; (Bw.mat("lamp") as StandardMaterial3D).emission_energy_multiplier = a * 3.2
	for l in get_tree().get_nodes_in_group("nl_lamp"):
		l.visible = a > .02
		l.light_energy = l.get_meta("e") * a
