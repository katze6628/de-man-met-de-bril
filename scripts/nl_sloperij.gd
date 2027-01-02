extends Node3D
## Autosloperij De Laatste Rit. Zet een auto in de pers, haal de hendel over, en er blijft een blokje over.
## Soms zit er nog iemand in. Stoppen kan tot het te laat is.
const Bw := preload("res://scripts/nl_bouw.gd"); const Pl := preload("res://scripts/nl_plekken.gd"); const Vies := preload("res://scripts/nl_vies.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const Mens := preload("res://scripts/nl_mens.gd"); const Stem := preload("res://scripts/nl_stem.gd"); const T := preload("res://scripts/nl_stemtekst.gd");
const OUD := Vector2i(4, 1); const O := Vector3(4517.3, .94, -311.5);      # het erf achter Dieselstraat 22 in Haatland; de grond ligt daar vlak, zie echt/vlak.py
const PERS := O + Vector3(22.2, 0, 0); const HENDEL := O + Vector3(18.1, 0, 3.5); const BOX := O + Vector3(18.75, 0, 3.9)
const TELAAT := .37; const DUUR := 17.0
var terrein: Node3D = null; var vast: Array = []; var gezet := {}; var erf_t := 0.0; var g; var spel; var kast: Node3D; var boven: Node3D; var zij: Array = []; var eind: Node3D; var hendel: Node3D
var w = null; var p := 0.0; var aan := false; var wie := ""; var m: Mens = null; var dood := false; var klok := 0.0; var t := 0.0; var bonk := 3.0; var zeg_t := 0.0; var h0 := 1.5; var kraak := 0.0; var blokken: Array = []; var straal := []; var plas_ = null; var cam: Camera3D; var begin: Transform3D; var arm_: Node3D; var mijn := false; var hallo := false; var gezien := {}; var rekening := ""; var kz := 1.0; var stom := false; var passa = null; var passa_t := 0.0; var acht_t := 0.0
static var _vl: StandardMaterial3D
static func _vlees() -> StandardMaterial3D:
	if _vl == null: _vl = StandardMaterial3D.new(); _vl.vertex_color_use_as_albedo = true; _vl.vertex_color_is_srgb = true; _vl.albedo_color = Color(.92, .84, .82); _vl.roughness = .30
	return _vl
func start(x, s) -> void: g = x; spel = s
func _jp() -> Vector2: return Vector2(g.jebbe.position.x, g.jebbe.position.z)
static func bouw(wr, v: Dictionary) -> void:
	## het terrein: hek, betonplaat, frame van de pers, de keet van Rinus en een stapel oude blokjes
	Pl._stof(); var b = Bw.Bouw.new(); var X := Vector3.RIGHT; var Z := Vector3.BACK
	b.vlak("beton", Vector3(5.6, .02, 13.6), Vector3(31, .02, 13.6), Vector3(31, .02, -13.6), Vector3(5.6, .02, -13.6), Vector3.UP)
	for q in [[Vector3(31, 0, -13.6), Z, 27.2], [Vector3(12, 0, -13.6), X, 19.0], [Vector3(12, 0, 13.6), X, 19.0], [Vector3(12, 0, -13.6), Z, 8.6], [Vector3(12, 0, 5.0), Z, 8.6]]:      # hek met een open poort aan de weg
		var n := int(q[2] / 2.4); for i in n + 1: b.rond("staal", q[0] + q[1] * (q[2] * i / n), q[0] + q[1] * (q[2] * i / n) + Vector3(0, 2.1, 0), .03, .03, 8)
		for y in [.12, 1.05, 2.05]: b.doos("staal", q[0] + q[1] * q[2] * .5 + Vector3(0, y, 0), (q[1] as Vector3).abs() * q[2] + Vector3(.035, .035, .035))
		var k := int(q[2] / .16); for i in k: b.doos("staal", q[0] + q[1] * (i * .16 + .08) + Vector3(0, 1.07, 0), Vector3(.008, 1.95, .008))
		var a: Vector3 = q[0]; var e: Vector3 = q[0] + q[1] * q[2]; wr._dicht(v, a - Vector3(.05, 0, .05), e + Vector3(.05, 2.1, .05))
	for sx in [-3.45, 3.45]:      # frame
		for sz in [-2.15, 2.15]: b.doos("staal", Vector3(22.2 + sx, 2.4, sz), Vector3(.34, 4.8, .34)); b.doos("geel", Vector3(22.2 + sx, .55, sz), Vector3(.36, .22, .36)); b.doos("geel", Vector3(22.2 + sx, 1.25, sz), Vector3(.36, .22, .36)); wr._dicht(v, Vector3(22.2 + sx - .17, 0, sz - .17), Vector3(22.2 + sx + .17, 4.8, sz + .17))
		b.doos("staal", Vector3(22.2 + sx, 4.75, 0), Vector3(.4, .42, 4.7))
	for sz in [-2.15, 2.15]: b.doos("staal", Vector3(22.2, 4.75, sz), Vector3(7.3, .42, .36))
	b.doos("staal", Vector3(22.2, 4.98, 0), Vector3(2.6, .5, 2.4)); b.doos("zwart", Vector3(22.2, .03, 0), Vector3(6.6, .02, 3.1))
	b.doos("golf", Vector3(27.6, 1.35, -9.6), Vector3(5.6, 2.5, 2.4)); b.doos("zwart", Vector3(26.4, 1.65, -8.38), Vector3(1.3, .30, .03)); b.doos("deur", Vector3(28.9, 1.12, -8.38), Vector3(.9, 2.0, .04)); wr._dicht(v, Vector3(24.8, 0, -10.8), Vector3(30.4, 2.6, -8.4))
	b.rond("staal", BOX - O, BOX - O + Vector3(0, 1.55, 0), .045, .045, 10); b.doos("zwart", BOX - O + Vector3(0, 1.62, 0), Vector3(.22, .30, .14)); b.doos("geel", HENDEL - O + Vector3(0, .5, 0), Vector3(.34, 1.0, .30)); wr._dicht(v, HENDEL - O - Vector3(.17, 0, .15), HENDEL - O + Vector3(.17, 1.0, .15))
	b.doos("zwart", Vector3(11.96, 2.30, 7.4), Vector3(.05, 1.45, 5.4)); b.doos("geel", Vector3(11.96, 3.04, 7.4), Vector3(.07, .06, 5.5))
	wr._i(v.n, b.klaar(), Vector3.ZERO, 0, {"steen": Vector4(.40, .38, .34, .3), "verf_i": Vector4(.16, .22, .17, 1)}).name = "sloperij"
	var q := RandomNumberGenerator.new(); q.seed = 5
	for i in 19:      # stapel
		var x := MeshInstance3D.new(); x.mesh = blokje([Color(.32, .035, .03), Color(.07, .09, .20), Color(.42, .42, .42), Color(.05, .05, .05), Color(.30, .27, .20), Color(.05, .16, .09)][q.randi() % 6], q.randi() % 6); x.visibility_range_end = 140.0; v.n.add_child(x); var r := i / 7; x.position = Vector3(29.0 - (i % 7) * 0.0 - r * .06, .42 + r * .82, 1.6 + (i % 7) * 1.32 + r * .35); x.rotation.y = q.randf_range(-.12, .12) + (PI / 2 if q.randf() < .4 else 0.0)
	wr._dicht(v, Vector3(28.2, 0, .9), Vector3(29.9, 2.4, 10.4))
	Pl._bord(v, "AUTOSLOPERIJ", Vector3(11.89, 2.75, 7.4), -PI / 2, 92, Color(.80, .62, .05)); Pl._bord(v, "DE LAATSTE RIT", Vector3(11.89, 2.38, 7.4), -PI / 2, 60, Color(.85, .84, .80)); Pl._bord(v, "Wij vragen niets. Vraag ons ook niets.", Vector3(11.89, 1.72, 7.4), -PI / 2, 24, Color(.75, .74, .70)); Pl._bord(v, "RINUS\nniet kloppen", Vector3(28.9, 1.6, -8.35), 0, 26, Color(.85, .82, .70)); Pl._bord(v, "Passagiers eerst uit de kofferbak halen.\n(Moeten wij ophangen van de gemeente.)", Vector3(18.1, 1.32, 3.34), PI, 18, Color(.9, .88, .8))
	Pl._licht(v, Vector3(22.2, 4.4, 2.6), 2.4, 11.0, Color(1, .86, .62)); Pl._licht(v, Vector3(18.4, 3.0, 3.6), 1.4, 6.0, Color(1, .9, .75))
static var _bl := {}
static func blokje(k: Color, z: int) -> ArrayMesh:
	## een auto van 1,3 bij 0,8 bij 1,05 meter: verfrommeld blik in platte scherven
	var key := "%s%d" % [k, z]; if _bl.has(key): return _bl[key]
	var q := RandomNumberGenerator.new(); q.seed = 100 + z; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var H := Vector3(.65, .40, .52); var N := 15; var pt := {}
	var P := func(a: Vector3i) -> Vector3:
		if not pt.has(a): var u := Vector3(a) / float(N) * 2.0 - Vector3.ONE; var d := Vector3(q.randf_range(-1, 1), q.randf_range(-1, 1), q.randf_range(-1, 1)) * .034 + Vector3(sin(a.y * 1.7 + z), sin(a.z * 1.3 + a.x * .6 + z), sin(a.x * 1.9 + a.y * .5)) * .030; pt[a] = u * H + d - u * H * (.10 * q.randf())
		return pt[a]
	for as_ in 3:
		for s in [0, N]:
			for i in N:
				for j in N:
					var c := []; for e in [[0, 0], [1, 0], [1, 1], [0, 1]]: var a := [0, 0, 0]; a[as_] = s; a[(as_ + 1) % 3] = i + e[0]; a[(as_ + 2) % 3] = j + e[1]; c.append(P.call(Vector3i(a[0], a[1], a[2])))
					var kl: Color = [k, k * 1.25, k * .55, Color(.05, .05, .055), Color(.34, .35, .36), Color(.17, .085, .04), k][absi(hash([i / 3 + (j + z) % 2, j / 2, as_, s, z])) % 7]; kl.a = 1.0
					for f in ([[0, 1, 2], [0, 2, 3]] if s == N else [[0, 2, 1], [0, 3, 2]]): for i3 in [f[0], f[2], f[1]]: st.set_color(kl * (1.0 if f[1] != 2 else .82)); st.add_vertex(c[i3])
	st.generate_normals(); var a2 := st.commit(); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.metallic = .45; mt.roughness = .42; a2.surface_set_material(0, mt); _bl[key] = a2; return a2
func _delen(v: Dictionary) -> void:
	## wat beweegt: de plaat van boven, de twee zijkanten, de achterkant en de hendel
	kast = Node3D.new(); v.n.add_child(kast); kast.global_position = PERS; var st := StandardMaterial3D.new(); st.albedo_color = Color(.22, .215, .20); st.metallic = .75; st.roughness = .45; var ge := StandardMaterial3D.new(); ge.albedo_color = Color(.72, .50, .02); ge.roughness = .5; var zw := StandardMaterial3D.new(); zw.albedo_color = Color(.02, .02, .02); zw.roughness = .6; var ch := StandardMaterial3D.new(); ch.albedo_color = Color(.7, .7, .72); ch.metallic = 1.0; ch.roughness = .12; var ro := StandardMaterial3D.new(); ro.albedo_color = Color(.55, .02, .02); ro.roughness = .3
	var ds := func(o: Node3D, a: Vector3, b: Vector3, mt: Material) -> MeshInstance3D: var x := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = b; x.mesh = bx; x.position = a; x.material_override = mt; o.add_child(x); return x
	boven = Node3D.new(); kast.add_child(boven); ds.call(boven, Vector3(0, .20, 0), Vector3(6.2, .40, 2.86), st)
	for i in 13: ds.call(boven, Vector3(-3.0 + i * .5, .20, 1.436), Vector3(.25, .40, .012), ge if i % 2 else zw); ds.call(boven, Vector3(-3.0 + i * .5, .20, -1.436), Vector3(.25, .40, .012), ge if i % 2 else zw)
	for x in [-1.6, 1.6]: ds.call(boven, Vector3(x, 2.6, 0), Vector3(.30, 4.4, .30), ch)
	zij = []
	for s in [-1.0, 1.0]:
		var n := Node3D.new(); kast.add_child(n); zij.append(n)      # een rooster: je blijft zien wat erachter gebeurt
		for y in 5: ds.call(n, Vector3(0, .10 + y * .36, s * .06), Vector3(6.1, .12, .12), st)
		for x in 5: ds.call(n, Vector3(-2.9 + x * 1.45, .82, s * .15), Vector3(.12, 1.6, .10), st)
		for x in [.7, 2.5]: ds.call(n, Vector3(x, .8, s * .75), Vector3(.24, .24, 1.2), ch)
	eind = Node3D.new(); kast.add_child(eind); ds.call(eind, Vector3(.10, .60, 0), Vector3(.2, 1.15, 1.05), st); ds.call(eind, Vector3(.9, .6, 0), Vector3(1.5, .22, .22), ch)
	hendel = Node3D.new(); v.n.add_child(hendel); hendel.global_position = HENDEL + Vector3(0, 1.0, 0); ds.call(hendel, Vector3(0, .28, 0), Vector3(.035, .56, .035), ch); ds.call(hendel, Vector3(0, .58, 0), Vector3(.075, .10, .075), ro); _platen()
func _i(o: Node3D, ms: Mesh, plek: Vector3, yaw: float, inst := {}, _v := 0.0, _w := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = ms; n.position = plek; n.rotation.y = yaw; o.add_child(n)
	for q in inst: n.set_instance_shader_parameter(q, inst[q])
	return n
func _dicht(_v: Dictionary, a: Vector3, e: Vector3) -> void: vast.append([(a + e) * .5 + O, (e - a).abs() * .5, maxf(a.y, e.y) + O.y])
func _erf() -> void:
	## het terrein staat er zolang je in de buurt bent; de hekken en palen horen in de botsvakken van de stad
	erf_t = .5; var d := _jp().distance_to(Vector2(PERS.x, PERS.z)); var B = Wereld.Kaartdata.laad()
	if terrein == null and d < 260.0 and g.wereld.vakken.has(Vector2i(roundi(PERS.x / 60.0), roundi(PERS.z / 120.0))): vast = []; gezet = {}; terrein = Node3D.new(); terrein.name = "sloperij_haatland"; g.add_child(terrein); terrein.position = O; bouw(self, {"n": terrein})
	elif terrein != null and d > 320.0 and w == null: terrein.queue_free(); terrein = null; kast = null; gezet = {}; return
	if terrein == null: return
	for x in range(roundi((O.x + 5.0) / 60.0), roundi((O.x + 32.0) / 60.0) + 1):
		for z in range(roundi((O.z - 14.0) / 120.0), roundi((O.z + 14.0) / 120.0) + 1):
			var k := Vector2i(x, z); var va = B.va.get(k)
			if va == null or gezet.get(k) == va.get_instance_id(): continue
			gezet[k] = va.get_instance_id(); for q in vast: B._zet_in(va, k, B._o(q[0].x - B.OX, q[0].z, 1.0, 0.0, q[1].x, q[1].z, -5.0, q[2], 0))
			g.wereld.raster.clear()
func _maten() -> Vector3:
	## de ruimte die over is: (lengte, hoogte, breedte)
	var y: float = lerpf(3.35, h0 + .02, smoothstep(0.0, .18, p)) if p < .18 else lerpf(h0 + .02, .80, clampf((p - .18) / .37, 0, 1)); var b := lerpf(1.45, .53, smoothstep(.55, .80, p)); var l := lerpf(3.05, .66, smoothstep(.80, 1.0, p)); return Vector3(l, y, b)
func _platen() -> void:
	var a := _maten(); boven.position.y = a.y; for i in 2: zij[i].position = Vector3(0, lerpf(-1.72, 0.0, smoothstep(.47, .55, p)), (a.z + .01) * (-1.0 if i == 0 else 1.0)); zij[i].visible = p > .46      # de zijkanten zitten in de vloer tot ze nodig zijn
	eind.position.x = a.x if p > .80 else 3.05
# ------------------------------------------------------------------ elk beeld
func _aanw() -> bool: return is_instance_valid(terrein) and kast != null and is_instance_valid(kast) and _jp().distance_to(Vector2(PERS.x, PERS.z)) < 70.0
func _in_pers():
	for a in g.verkeer.wagens:
		if not a.los or a.speler or a.vel.length() > .4: continue
		if absf(a.pos.x - PERS.x) < 1.0 and absf(a.pos.y - PERS.z) < .60 and absf(a.fwd.x) > .97: return a
	return null
func na(dt: float) -> void:
	klok += dt; t -= dt; zeg_t -= dt; acht_t -= dt; erf_t -= dt
	if erf_t <= 0.0: _erf()
	if acht_t <= 0.0:
		acht_t = .5; g.buurt.achterin.clear(); if wie != "": g.buurt.achterin[wie] = true
		for a in g.verkeer.wagens: var k: String = a.get_meta("klem", ""); if k != "": g.buurt.achterin[k] = true
	if passa != null:
		if not passa.speler or not passa in g.verkeer.wagens: passa = null
		else:
			passa_t -= dt
			if passa_t <= 0.0: var n: String = passa.get_meta("klem", ""); if n != "": Stem.speel("kb_rij_" + n, passa.lijf, 1.0, -3.0); g.rijder.zeg("Uit de kofferbak: \"%s\"" % T.KLEM.rij, 5.0)
			if passa_t <= 0.0: passa = null
	if not is_instance_valid(kast):
		kast = null; if w: _kwijt()
		if t > 0.0: return
		t = .6; if is_instance_valid(terrein): _delen({"n": terrein})
		return
	if not _aanw(): return
	hendel.rotation.z = lerpf(hendel.rotation.z, .75 if aan else -.55, 1 - exp(-dt * 9.0))
	if w == null: _terrein(dt); return
	_pers(dt)
func _terrein(dt: float) -> void:
	## rijdt er een auto het terrein op, dan kan er iemand in zitten
	if t > 0.0: return
	t = .4; var j := _jp(); if j.distance_to(Vector2(PERS.x - 6, PERS.z)) < 11.0 and not hallo and not spel.film.bezig: hallo = true; _rinus("hoi")
	elif j.distance_to(Vector2(PERS.x, PERS.z)) > 45.0: hallo = false
	for a in g.verkeer.wagens:
		if not a.los or a.has_meta("klem") or a.op_afstand or a.pos.distance_to(Vector2(PERS.x, PERS.z)) > 15.0: continue
		var n := _kies(); a.set_meta("klem", n if randf() < .42 else "")
	for a in g.verkeer.wagens:
		if a.get_meta("klem", "") == "" or a.pos.distance_to(Vector2(PERS.x, PERS.z)) > 15.0 or a.vel.length() > .6: continue
		bonk -= .4
		if bonk <= 0.0: bonk = randf_range(2.6, 4.6); g.sfx.speel("dreun1", a.lijf.global_position + Vector3(0, .8, 0), 3, .8); if randf() < .55: Stem.speel("kb_hallo_" + a.get_meta("klem"), a.lijf, .8, -7.0); if randf() < .3: get_tree().create_timer(2.2).timeout.connect(_rinus.bind("bonk"))
func _kies() -> String:
	var l: Array = Mens.LOPERS.filter(func(n): return spel.schuld.leeft(n) and not g.buurt.achterin.has(n) and not g.buurt.lopers.any(func(q): return q.mens.naam == n) and not g.buurt.slacht.any(func(q): return q.naam == n)); var v: Array = l.filter(func(n): return n in Mens.VREEMD); l = v if v.size() else l
	return l[randi() % l.size()] if l.size() else ""
func _rinus(k: String) -> void:
	if zeg_t > 0.0 or not _aanw() or _jp().distance_to(Vector2(PERS.x, PERS.z)) > 24.0: return
	zeg_t = 4.0; var n: Node3D = terrein; var s := Node3D.new(); n.add_child(s); s.global_position = BOX + Vector3(0, .1, 0); Stem.speel("ri_" + k, s, 1.5, 3.0); get_tree().create_timer(9.0).timeout.connect(s.queue_free); g.rijder.zeg("Rinus, uit het kastje: \"%s\"" % T.RINUS[k], 4.5)
# ------------------------------------------------------------------ persen
func haal(kast_w = null, naam := "", ik_ := true) -> void:
	if w != null:
		aan = not aan; g.sfx.speel("blok", HENDEL + Vector3(0, 1, 0), 0, .8); if ik_: _meld({"a": "aan" if aan else "uit"})
		if not aan and wie != "" and not dood: _red()
		return
	var a = kast_w if kast_w else _in_pers(); if a == null: g.sfx.speel("blok", HENDEL + Vector3(0, 1, 0), 0, .8); _rinus("leeg"); return
	if a.op_afstand: g.rijder.zeg("Er zit nog een medespeler in. Zo ver ga je niet.", 3.0); return
	w = a; mijn = ik_; wie = naam if not ik_ else str(a.get_meta("klem", "")); p = 0.0; aan = true; dood = false; kraak = 0.0; stom = false
	var ld = spel.lading.lading(a) if ik_ else null; if ld != null: wie = ld.naam; stom = ld.dood or ld.bewust < .5; a.set_meta("al_dood", ld.dood); g.buurt.slacht.erase(ld); ld.queue_free(); a.remove_meta("lading")
	h0 = a.M.h; g.sfx.speel("blok", HENDEL + Vector3(0, 1, 0), 2, .7)
	if ik_: _meld({"a": "begin", "nid": a.net_id, "wie": wie, "p": a.pos})
	g.verkeer.botsen.vergeet(a); g.verkeer.wagens.erase(a); g.verkeer.dichtbij.erase(a); var tf: Transform3D = a.n.global_transform; if a.n.get_parent(): a.n.get_parent().remove_child(a.n)
	add_child(a.n); a.n.global_transform = tf; begin = tf; kz = signf(tf.basis.x.z) if absf(tf.basis.x.z) > .01 else 1.0; spel.radio.zet(a, -1); a.band_g.stop(); a.motor_g.stop(); a.lamp.visible = false
	if wie != "": _tassen(a); m = Mens.new(); a.lijf.add_child(m); var kl := [[Color(.10, .17, .22), 0.0], [Color(.34, .28, .19), 1.0], [Color(.24, .10, .16), 2.0]][absi(hash(wie)) % 3] as Array; m.maak(wie, kl[0], kl[1], Color(.4, .4, .45)); m.eigen_huid(); var la := OmniLight3D.new(); la.light_color = Color(1, .86, .66); la.light_energy = .55; la.omni_range = 1.3; la.position = Vector3(-kz * .35, a.M.h - .28, bak(a.M) + .12); m.add_child(la)      # het lampje in de kofferbak
static func bak(M: Dictionary) -> float: return M.L - (.62 if not M.bus else .95)
func instap(a) -> void:
	## in Bolle reis je achterin en gaan de boodschappen op de bank. Dus als je een auto meeneemt, ligt er soms al iemand
	if a.op_afstand: return
	if not a.has_meta("klem"): a.set_meta("klem", _kies() if randf() < .30 else "")
	if a.get_meta("klem") != "": passa = a; passa_t = randf_range(7.0, 14.0); _tassen(a)
func _tassen(a) -> void:
	if a.lijf.get_node_or_null("tassen"): return
	var n := Node3D.new(); n.name = "tassen"; a.lijf.add_child(n); var i := 0
	for q in [[Vector3(-.42, .74, .86), Vector3(.30, .34, .17), Color(.05, .20, .42)], [Vector3(-.08, .72, .90), Vector3(.30, .30, .18), Color(.50, .36, .20)], [Vector3(.36, .70, .88), Vector3(.40, .24, .28), Color(.06, .22, .07)]]: var b := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = q[1]; b.mesh = bx; b.position = q[0] + Vector3(0, 0, a.M.stoel.z); b.rotation = Vector3(.06, .2 * i - .2, .05 * i); b.material_override = Vies.stof(q[2], .7); n.add_child(b); i += 1
func _meld(d: Dictionary) -> void: if spel.samen(): spel.meld("sloop", d)
func gebeurt(d: Dictionary, van: int) -> void:
	if van == spel.ik(): return
	match str(d.get("a", "")):
		"begin": if w == null and kast: for a in g.verkeer.wagens: if a.net_id != 0 and a.net_id == int(d.get("nid", 0)): a.op_afstand = false; haal(a, str(d.get("wie", "")) if str(d.get("wie", "")) in Mens.LOPERS else "", false); return
		"aan": if w: aan = true
		"uit": if w: aan = false; if wie != "" and not dood: _red()
func _reken() -> void:
	## pas als het geluid ophoudt, dringt het door
	if rekening != "": spel.meld("schuld", {"a": "dood", "n": rekening, "p": Vector2(PERS.x - 3.0, PERS.z + 4.5)}); rekening = ""
func _kwijt() -> void:
	_reken()
	if w and is_instance_valid(w.n): w.n.queue_free()
	w = null; m = null; aan = false; _cam(false)
func _pers(dt: float) -> void:
	if not is_instance_valid(w.n): _kwijt(); return
	if aan: p = minf(1.0, p + dt / DUUR * (1.0 if not (wie != "" and p > .26 and p < .5) else .62))
	elif wie == "" or dood: pass
	_platen(); var a := _maten(); var M: Dictionary = w.M; var sy := clampf(a.y / h0, .1, 1.0); var sb := clampf(a.z / (M.W + .02), .1, 1.0); var sl := clampf(a.x / (M.L + .02), .1, 1.0)
	var c := begin; var mid := Vector3(PERS.x - (3.05 - a.x) * (1.0 if p > .8 else 0.0), begin.origin.y, PERS.z); c.origin = begin.origin.lerp(Vector3(PERS.x, begin.origin.y, PERS.z), smoothstep(.1, .8, p)); if p > .8: c.origin.x = lerpf(c.origin.x, PERS.x + (a.x - 3.05) * .0, 1.0)
	var tr := sin(klok * 61.0) * .006 * float(aan and p > .18); c.basis = Basis(begin.basis.x * sb, begin.basis.y * sy, begin.basis.z * sl); c.origin.y += tr; w.n.global_transform = c
	if aan:
		g.rijder.schud = maxf(g.rijder.schud, .05 if p > .18 else .015); kraak -= dt
		if kraak <= 0.0 and p > .17: _kraakt(M)
	if wie != "": _slachtoffer(dt, M)
	for q in straal.duplicate(): Vies.stroom(q, dt)
	if p >= 1.0: _blok()
func _kraakt(M: Dictionary) -> void:
	kraak = randf_range(.10, .34); var o: Vector3 = w.lijf.global_position + Vector3(randf_range(-1.6, 1.6), randf_range(.4, 1.0), randf_range(-.7, .7)); g.sfx.speel(["krak", "metaal", "crash", "breek", "ruit"][randi() % 5], o, randf_range(-8, 1), randf_range(.45, .9))
	var P := Vector3(randf_range(-M.W, M.W), randf_range(.5, M.h), randf_range(-M.L, M.L)); g.verkeer.botsen.deuk(w, P, Vector3(randf_range(-.10, .10), -randf_range(.05, .22), randf_range(-.10, .10)), randf_range(.4, .8)); if randf() < .4: g.verkeer.botsen.ster(w, Vector3(M.W * (1 if randf() < .5 else -1), M.gord + .2, randf_range(-.6, .9)), .5)
	g.verkeer.botsen.beeld(w); if randf() < .3: spel.overal.spat(o, Color(.55, .62, .66), 14, 1.8, .006)      # glas
# ------------------------------------------------------------------ wie er nog in zit
func _slachtoffer(dt: float, M: Dictionary) -> void:
	_cam(p > .13 and _jp().distance_to(Vector2(PERS.x, PERS.z)) < 16.0)
	if m and is_instance_valid(m):
		## hij ligt op zijn zij in de kofferbak, hoofd aan de kant van de hendel, en klopt tegen de ruit
		var bg := smoothstep(.16, TELAAT, p); var pa: float = .3 + .7 * bg; var a := sin(klok * 11.0) * pa; var z := bak(M); var vl: float = M.gord - .24 - .06 * bg; var hp := Vector3(-kz * .16, vl + .14, z); var y := Vector3(kz, .10 + .05 * a, 0).normalized(); var ge := Vector3(0, .42 - .3 * bg, 1).normalized(); var zz := -(ge - y * ge.dot(y)).normalized(); var B := Basis(y.cross(zz), y, zz); var e := func(b: Basis) -> Vector3: return b.get_euler() * (180.0 / PI)
		m.romp(hp, e.call(B), Vector3(-10 - 8 * bg, 6.0 * a, 0), Vector3(-8 - 8 * bg, 0, -kz * 16.0 + 4.0 * a), e.call(B * Basis.from_euler(Vector3(.10 - .35 * bg, .5 * sin(klok * 2.3) * (1.0 - bg), -kz * .55 + .10 * a)))); m.schrikt = 0.0 if stom else 1.0; m.mond = maxf(m.mond, Stem.mond(m)); m.ogen(dt)
		for i in 2:
			var sd := -1.0 if i == 0 else 1.0; m.been(i, Vector3(-kz * (.52 + .06 * i), vl + .10 + .10 * i, z + .10 - .1 * i), Vector3(-kz * .2, .5 + .4 * i, 1.0), Basis(Vector3.UP, kz * 1.2) * Basis(Vector3.RIGHT, .5))
			var sl2: float = maxf(0.0, sin(klok * 9.0 + i * PI)); var ruit := Vector3(kz * (.20 + .26 * i), M.gord + .10 + .05 * i, z + .20 + .14 * sl2); var dak := Vector3(kz * (.12 + .34 * i), M.h - .20 - .14 * bg, z + .12); m.arm(i, ruit.lerp(dak, smoothstep(.20, .27, p)), Vector3(kz * sd * .3, -1, .2), Mens.handstand(i, Vector3(0, 1, .1), Vector3(0, 0, 1)) if p < .22 else Mens.handstand(i, Vector3(0, .1, 1), Vector3(0, 1, 0)))
		m.klaar()
		if aan and not stom and int(klok * 2.6) != int((klok - dt) * 2.6) and p < TELAAT: g.sfx.speel("dreun0", w.lijf.global_position + Vector3(0, .9, 0), -4, 1.2)
	if stom:
		if aan and not dood and p >= TELAAT: _sterft(M)
	elif aan and not dood:
		for q in [[.02, "hallo"], [.11, "wat"], [.19, "nee"], [.29, "klem"]]: if p > q[0] and not gezien.has(q[1]): gezien[q[1]] = 1; Stem.speel("kb_%s_%s" % [q[1], wie], w.lijf, 1.0, 5.0); g.rijder.zeg("%s: \"%s\"%s" % [wie.capitalize(), T.KLEM[q[1]], "\nE  pers stoppen" if mijn else ""], 3.6)
		if p > .27 and not gezien.has("k1"): gezien["k1"] = 1; g.sfx.speel("knap0", w.lijf.global_position, 5, .8); g.sfx.speel("breek", w.lijf.global_position, 2, .8); Stem.speel("roep_" + wie, w.lijf, 1.0, 7.0)
		if p > .33 and not gezien.has("k2"): gezien["k2"] = 1; g.sfx.speel("krak", w.lijf.global_position, 5, .6); Stem.speel("roep_" + wie, w.lijf, 1.0, 8.0, .92); m.huidletsel([Vector4(.030, 1.690, -.092, .040), Vector4(-.028, 1.628, -.098, .040), Vector4(.0, 1.72, -.02, .06)], [Vector4(1, .8, .6, .3), Vector4(1, .6, .3, .2), Vector4(1, 1, .8, .5)]); g.verkeer.botsen.ruitbloed(w, Vector3(kz * .75, M.gord + .22, bak(M) - .1), .30); g.verkeer.botsen.beeld(w)
		if p >= TELAAT: _sterft(M)
	if dood and straal.size():
		for i in straal.size(): var o: Vector3 = w.n.global_transform * Vector3(kz * (M.W + .01), .30 + .06 * (i % 3), bak(M) - .2 - .55 + i * .24 + .05 * sin(i * 9.0)); var s2: float = maxf(0.0, 1.0 - absf(p - .55) * 1.6); var nr := o + Vector3(0, 0, signf(o.z - PERS.z)) * (.03 + .22 * s2 * (.6 + .4 * sin(klok * 7.0 + i))); nr.y = Wereld.hoogte(nr) + .03; Vies.stuur(straal[i], o, nr, .10)
		if plas_ and aan: Vies.groei(plas_, dt * .14, 2.1)
func _sterft(M: Dictionary) -> void:
	## hier is het te laat
	dood = true; var kant := kz; var kop: Vector3 = w.n.global_transform * Vector3(kz * .45, h0 - .30, bak(M)); var B: Color = spel.geweld.BLOED
	for a in w.lijf.find_children("*", "AudioStreamPlayer3D", true, false): if a != w.band_g and a != w.motor_g: a.stop()      # de gil breekt af
	g.sfx.speel("krak", kop, 7, .55); g.sfx.speel("splat", kop, 7, .7); g.sfx.speel("poep", kop, 2, .7); g.rijder.schud = 1.0; g.rijder.schok = 1.0
	for q in [[0, 90, 3.4, .007], [1, 60, 2.2, .010], [2, 50, 1.6, .013]]: get_tree().create_timer(q[0] * .12).timeout.connect(func(): spel.overal.spat(kop + Vector3(0, -.1, .1 * q[0]), B, q[1], q[2], q[3]))
	for i in 4: g.verkeer.botsen.ruitbloed(w, Vector3([kant, kant, -kant, 0.0][i] * M.W * .9, M.gord + .18, [bak(M), bak(M) - .3, bak(M), bak(M) - .9][i]), [.62, .5, .42, .55][i])
	g.verkeer.botsen.beeld(w); if m: m.queue_free(); m = null
	arm_ = Node3D.new(); w.n.add_child(arm_); var ar := MeshInstance3D.new(); ar.mesh = load("res://assets/slager/arm.res"); ar.material_override = _vlees(); arm_.add_child(ar); arm_.position = Vector3(kz * (M.W - .30), M.gord + .10, bak(M) - .1); arm_.basis = Basis(Vector3.UP, kz * 1.35) * Basis(Vector3.RIGHT, .42)
	for i in 5: Vies.smeer(w.n, Vector3(kant * M.W, [.62, .80, .45, .85, .40][i], bak(M) - .1 + [-.1, .35, .25, -.5, -.35][i]), Vector3(-kant, 0, 0), [.55, .6, .5, .4, .45][i], 2, i + 3).modulate = Color(1, 1, 1, .95)
	for i in 6: straal.append(spel.overal.buisstraal(B, B, .0035, .8, .3, .25, 30.0, .10))
	var gp := Vector3(kop.x + .3, 0, PERS.z + signf((w.n.global_transform * Vector3(kant, 0, 0) - w.n.global_position).z) * 1.1); gp.y = Wereld.hoogte(gp) + .035; plas_ = spel.overal.plas(gp, B); Vies.groei(plas_, .25, 1.6)
	var oog := MeshInstance3D.new(); oog.mesh = load("res://assets/slager/oog.res"); oog.material_override = _vlees(); add_child(oog); oog.global_position = kop; var tw := oog.create_tween(); var naar := gp + Vector3(-1.4, .012, signf(gp.z - PERS.z) * .7); tw.tween_property(oog, "global_position", Vector3(gp.x - .4, gp.y + .012, gp.z + signf(gp.z - PERS.z) * .2), .45).set_ease(Tween.EASE_IN); tw.tween_property(oog, "global_position", naar, 1.4).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(oog, "rotation", Vector3(9, 3, 7), 1.4); get_tree().create_timer(120.0).timeout.connect(oog.queue_free)
	if not stom: g.rijder.zeg("Het houdt op met roepen.", 5.0)
	if mijn and not w.get_meta("al_dood", false): spel.praatjes.zag("dood", Vector2(PERS.x, PERS.z), wie); rekening = wie
func _red() -> void:
	## de pers gaat omhoog en hij kan eruit. Hoe ver was je?
	var ver := p; var n := wie; wie = ""; w.set_meta("klem", ""); _rinus("stop"); _cam(false); if m: m.queue_free(); m = null
	gezien = {}; p = minf(p, .16); g.sfx.speel("glij", PERS + Vector3(0, 2, 0), 2, .6); if not mijn: return
	var L = g.buurt._maak_loper(n, 91, ""); var v: Vector3 = g.wereld.duw_stil(Vector3(PERS.x - 3.9, 0, PERS.z + .9), .3); L.p = Vector2(v.x, v.z); L.h = Wereld.hoogte(v); L.dir = Vector2(-1, 0); L.punten = PackedVector2Array([L.p, L.p + Vector2(-8, 0)]); L.i = 1; g.buurt.lopers.append(L); g.buurt._houding(L, .016); L.n.position = Vector3(L.p.x, L.h, L.p.y)
	if ver > .27: var s = g.buurt.omver(L, null, Vector3(-.6, .1, .1)); s.set_meta("straat", true); s._zet("been0", 3, "Onderbeen links", "verbrijzeld tussen stoel en dashboard", "autopers", 4.0); s._zet("been1", 3, "Onderbeen rechts", "verbrijzeld tussen stoel en dashboard", "autopers", 4.0); s.mens.breek_been(0, .9); s.mens.breek_been(1, 1.1); s._iss(); g.rijder.zeg("Je trekt %s eruit. De benen komen als laatste, en niet helemaal goed.      E  112" % n.capitalize(), 7.0)
	else: L.deel["schrik"] = 1.0; spel.buur.mening[n] = .9; g.buurt.aan_de_loop(L, true); get_tree().create_timer(1.2).timeout.connect(func(): if L in g.buurt.lopers: Stem.speel("kb_dank_" + n, L.n, 1.6, 4.0); g.rijder.zeg("%s: \"%s\"" % [n.capitalize(), T.KLEM.dank], 5.0))
func _cam(ja: bool) -> void:
	if not ja:
		if cam and is_instance_valid(cam) and cam.current: g.cam.current = true
		return
	if cam == null or not is_instance_valid(cam): cam = Camera3D.new(); add_child(cam); cam.fov = 48
	cam.current = true; spel.schuld.grijs = 0.0; var M: Dictionary = w.M; var kant: float = signf((w.n.global_transform * Vector3(kz, 0, 0) - w.n.global_position).z); var st: Vector3 = w.n.global_transform * Vector3(kz * .45, 0, bak(M)); var y := _maten().y; var tr := Vector3(sin(klok * 31.0), cos(klok * 37.0), 0) * .008 * float(aan)
	var ar_: float = w.n.global_position.x - M.L * signf(-begin.basis.z.x); var ach := -signf(-begin.basis.z.x)
	if p < .20: cam.fov = 52; cam.look_at_from_position(Vector3(ar_ + ach * 2.3, PERS.y + 1.55, PERS.z + kant * 2.3) + tr, Vector3(PERS.x + ach * .6, PERS.y + .95, PERS.z))
	elif p < TELAAT + .03: var z := smoothstep(.20, TELAAT, p); cam.fov = lerpf(46, 36, z); cam.look_at_from_position(Vector3(PERS.x + ach * maxf(3.45, absf(ar_ - PERS.x) + lerpf(1.25, .95, z)), PERS.y + minf(1.50, y * .84), PERS.z + kant * .75) + tr, Vector3(st.x - ach * .05, PERS.y + minf(.92, y * .66), PERS.z + kant * .16))
	elif p < .62: cam.fov = 50; cam.look_at_from_position(Vector3(st.x - .9, PERS.y + 1.15, PERS.z + kant * 3.6) + tr, Vector3(st.x + .15, PERS.y + .52, PERS.z + kant * .8))
	else: cam.fov = 46; cam.look_at_from_position(Vector3(PERS.x - 2.1, PERS.y + 1.75, PERS.z + kant * 3.9) + tr, Vector3(PERS.x + .1, PERS.y + .55, PERS.z))
func _blok() -> void:
	## klaar: er rolt een blokje uit
	var k: Color = w.kleur; var bloedig := dood; var ambu: bool = g.verkeer.Ambu.is_ambu(w.t, w.kleur); var geld := 120 + randi() % 14 * 10 + (10 if bloedig else 0); w.n.queue_free(); w = null; aan = false; arm_ = null
	for s in straal: s.queue_free()
	straal = []; var n := Node3D.new(); terrein.add_child(n); n.global_position = PERS + Vector3(0, .42, 0); var x := MeshInstance3D.new(); x.mesh = blokje(k, randi() % 6); n.add_child(x)
	if bloedig:
		for q in [["arm", Vector3(.25, .12, .36), Vector3(.75, .35, .2)], ["darmen", Vector3(-.20, -.12, .54), Vector3(1.2, 0, 0)]]: var y := MeshInstance3D.new(); y.mesh = load("res://assets/slager/%s.res" % q[0]); y.material_override = _vlees(); y.position = q[1]; y.rotation = q[2]; y.scale = Vector3.ONE * (.8 if q[0] == "darmen" else 1.0); n.add_child(y)
		for i in 5: Vies.smeer(n, Vector3([.2, -.4, .5, 0, -.2][i], [.0, .1, -.1, .4, -.1][i], [.52, .52, .1, 0, -.52][i]), Vector3([0, 0, -1, 0, 0][i], [0, 0, 0, -1, 0][i], [-1, -1, 0, 0, 1][i]), .7, 2, i).modulate = Color(1, 1, 1, .95)
	blokken.append(n); if blokken.size() > 7: var o = blokken.pop_front(); if is_instance_valid(o): o.queue_free()
	var plek := O + Vector3(24.6 + (blokken.size() % 2) * 1.6, .42, 5.6 + (blokken.size() / 2) * 1.3); var hoog := PERS + Vector3(2.2, 2.4, 2.8); var was := p; var tw := n.create_tween(); tw.tween_interval(1.6); tw.tween_property(self, "p", 0.0, 1.8); tw.parallel().tween_method(func(_x): if kast: _platen(), 0.0, 1.0, 1.8); tw.tween_property(n, "global_position", hoog, 1.5).set_trans(Tween.TRANS_SINE); tw.tween_property(n, "global_position", plek, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): g.sfx.speel("dreun2", plek, 5, .7); g.sfx.speel("metaal", plek, 0, .5); if bloedig: var gp := plek; gp.y = Wereld.hoogte(plek) + .035; var pl = spel.overal.plas(gp, spel.geweld.BLOED); Vies.groei(pl, .7, .8))
	if bloedig and cam: get_tree().create_timer(1.5).timeout.connect(_cam.bind(false))
	else: _cam(false)
	dood = false; wie = ""; gezien = {}; plas_ = null; if rekening != "": get_tree().create_timer(7.0).timeout.connect(_reken)
	if mijn: spel.oma.geld += geld; get_tree().create_timer(3.4).timeout.connect(func(): zeg_t = 0.0; _rinus("ambu" if ambu else ("vlees" if bloedig else "geld"))); get_tree().create_timer(8.2).timeout.connect(func(): g.rijder.zeg("€ %d,- voor een blokje.      In totaal heb je € %.2f." % [geld, spel.oma.geld], 4.5))
# ------------------------------------------------------------------ E
func _met_klem():
	for a in g.verkeer.wagens: if a.los and not a.speler and str(a.get_meta("klem", "")) != "" and a.vel.length() < .5 and a.pos.distance_to(_jp()) < 5.0: var l: Vector2 = g.verkeer._lokaal(a, _jp()); if absf(l.x) < a.M.W + .9 and l.y > a.M.L - 1.2 and l.y < a.M.L + 1.1: return a
	return null
func wat() -> Array:
	if not g.jebbe.kan_iets() or g.verkeer.rijdt: return []
	if _aanw() and _jp().distance_to(Vector2(HENDEL.x, HENDEL.z)) < 1.35: return ["sp_hendel", "E   pers stoppen" if aan else ("E   verder persen" if w else "E   hendel overhalen")]
	if _met_klem(): return ["sp_uit", "E   kofferbak openen"]
	return []
func doe(k: String) -> void:
	if k == "sp_hendel":
		if w == null and p > .02: _rinus("eerst"); return
		haal(); return
	var a = _met_klem(); if a == null: return
	var n: String = a.get_meta("klem"); a.set_meta("klem", ""); g.sfx.speel("deur", a.lijf.global_position + Vector3(0, 1, 0), 2); var q: Vector2 = a.midden() - a.fwd * (a.M.L + .5); var v: Vector3 = g.wereld.duw_uit(Vector3(q.x, 0, q.y), .3); var L = g.buurt._maak_loper(n, 91, ""); L.p = Vector2(v.x, v.z); L.h = Wereld.hoogte(v); L.dir = -a.fwd; L.punten = PackedVector2Array([L.p, L.p - a.fwd * 6.0]); L.i = 1; g.buurt.lopers.append(L); g.buurt._houding(L, .016); L.n.position = Vector3(L.p.x, L.h, L.p.y); g.buurt.aan_de_loop(L, true); spel.buur.mening[n] = .9
	Stem.speel("kb_dank_" + n, L.n, 1.6, 4.0); g.rijder.zeg("%s: \"%s\"" % [n.capitalize(), T.KLEM.dank], 5.0)
