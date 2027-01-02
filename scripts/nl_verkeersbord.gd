extends Node
## De verkeersborden: waar ze staan komt uit echt/bordplek.py (echte bordpalen, eenrichting, voorrang, zones). Hier worden ze per straatblok neergezet als je in de buurt bent.
const Wereld := preload("res://scripts/nl_wereld.gd"); const PAD := "res://assets/kaart/borden.res.dat"
const NAAM := ["C2", "C3", "B1", "B6", "D1", "E1", "E4", "G5", "G6", "A30", "A30e", "L8", "uitgf"]; const M := .68      # breedte van een vel, het bord zelf is iets kleiner
const VER := 150.0
var g; var vak := {}; var staat := {}; var t := 0.0; var mat: ShaderMaterial; var paal: Mesh; var vel: QuadMesh; var aantal := 0
func start(m) -> void:
	g = m; name = "verkeersborden"; var b := FileAccess.get_file_as_bytes(PAD); if b.size() < 4: return
	aantal = b.decode_u32(0)
	for i in aantal:
		var o := 4 + i * 16; var c := []; for k in 4: if b[o + 12 + k] > 0: c.append(b[o + 12 + k] - 1)
		var p := Vector2(b.decode_float(o) + 6000.0, b.decode_float(o + 4)); var v := Vector2i(roundi(p.x / 60.0), roundi(p.y / 120.0)); if not vak.has(v): vak[v] = []
		vak[v].append([p, b.decode_float(o + 8), c])
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/nl_verkeersbord.gdshader"); mat.set_shader_parameter("vel", load("res://assets/kaart/borden.png")); vel = QuadMesh.new(); vel.size = Vector2(M, M); vel.material = mat
	var cy := CylinderMesh.new(); cy.top_radius = .027; cy.bottom_radius = .027; cy.height = 1.0; cy.radial_segments = 8; cy.rings = 0; var st := StandardMaterial3D.new(); st.albedo_color = Color(.42, .43, .44); st.metallic = .5; st.roughness = .45; cy.material = st; paal = cy
static func hoog(c: Array) -> float:
	## lengte van de paal: het onderste bord hangt boven je hoofd
	var h := 2.15; for k in c: h += .38 if k == 12 else M - .02
	return h
func na(dt: float) -> void:
	t -= dt; if t > 0.0: return
	t = .4; var jp: Vector3 = g.jebbe.position
	for v in staat.keys():
		if Vector2(v.x * 60.0 - jp.x, v.y * 120.0 - jp.z).length() > VER + 130.0 or not g.wereld.vakken.has(v): staat[v].n.queue_free(); staat.erase(v)
	if jp.x < 3870.0 or jp.x > 14000.0: return
	for x in range(roundi((jp.x - VER) / 60.0), roundi((jp.x + VER) / 60.0) + 1):
		for z in range(roundi((jp.z - VER) / 120.0), roundi((jp.z + VER) / 120.0) + 1):
			var v := Vector2i(x, z); if not vak.has(v) or not g.wereld.vakken.has(v): continue
			var va = Wereld.Kaartdata.laad().va.get(v); if va == null: continue
			if not staat.has(v): _zet(v)
			if staat[v].bots != va.get_instance_id(): _bots(v, va)
func _bots(v: Vector2i, va) -> void:
	## je loopt er niet doorheen
	staat[v].bots = va.get_instance_id(); var B = Wereld.Kaartdata.laad()
	for q in vak[v]: B._zet_in(va, v, B._o(q[0].x - B.OX, q[0].y, 1.0, 0.0, .04, .04, -5.0, Wereld.hoogte(Vector3(q[0].x, 0, q[0].y)) + 3.0, 0))
	g.wereld.raster.clear()
func _zet(v: Vector2i) -> void:
	var l: Array = vak[v]; var n := Node3D.new(); add_child(n); n.position = Vector3(v.x * 60.0, 0, v.y * 120.0); staat[v] = {"n": n, "bots": 0}
	var a := MultiMesh.new(); a.transform_format = MultiMesh.TRANSFORM_3D; a.mesh = paal; a.instance_count = l.size(); var e := MultiMesh.new(); e.transform_format = MultiMesh.TRANSFORM_3D; e.use_custom_data = true; e.mesh = vel; var tel := 0; for q in l: tel += q[2].size()
	e.instance_count = tel; var j := 0
	for i in l.size():
		var q: Array = l[i]; var p := Vector3(q[0].x, 0, q[0].y); p.y = Wereld.hoogte(p); p -= n.position; var h := hoog(q[2]); a.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, h, 1)), p + Vector3(0, h * .5, 0))); var bs := Basis(Vector3.UP, q[1]); var y := h
		for k in q[2]: var hk := .38 if k == 12 else M - .02; e.set_instance_transform(j, Transform3D(bs, p + bs.z * .036 + Vector3(0, y - hk * .5 + .02, 0))); e.set_instance_custom_data(j, Color(k, 0, 0, 0)); y -= hk; j += 1
	for x in [a, e]: var mi := MultiMeshInstance3D.new(); mi.multimesh = x; mi.visibility_range_end = VER + 60.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if x == a else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
