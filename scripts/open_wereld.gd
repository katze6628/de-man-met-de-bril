extends Node3D
## De wereld van De Man met de Bril: een open Nederlandse wijk met verkeer, buurtbewoners en missies.
const Fighter := preload("res://scripts/fighter.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const Bw := preload("res://scripts/nl_bouw.gd"); const Verkeer := preload("res://scripts/nl_verkeer.gd"); const Buurt := preload("res://scripts/nl_buurt.gd"); const Rijder := preload("res://scripts/nl_rijder.gd")
const Spel := preload("res://scripts/nl_spel.gd"); var spel: Node; const Inst := preload("res://scripts/instellingen.gd"); var menu: CanvasLayer; var verkeer: Node3D; var buurt: Node3D; var rijder: Node; var lig_t := 0.0; var wereld: Node3D; var jebbe: Fighter; var cam: Camera3D; var houder: Node3D; var env: Environment; var zon: DirectionalLight3D; var lucht: ShaderMaterial; var sfx: Node; var mes = null; var gepauzeerd := false; var net: Node; var roof: Node
var cy := 0.0; var cp := -.12; var cpos := Vector3.ZERO; var cafst := 1.0; var h := 0.0; var klok := 0.0; var tw := Vector3(1, 0, 0);
var dag := preload("res://scripts/nl_dag.gd").new()
var tijd: int:      # dagdeel zoals het menu het noemt. Zetten = daarheen springen
	get: return 0 if dag.delen().x > .5 else (1 if dag.delen().y > .5 else 2)
	set(v): dag.naar(dag.VAST[clampi(v, 0, 2)])
var nat: float:      # hoe hard het regent. Zetten = zelf bepalen in plaats van het weer
	get: return dag.nat
	set(v): dag.weer = 3 if v > .5 else 2; dag.nat = v; dag.wolk = 1.0; dag.vocht = v
var kwal := 2; var regen: GPUParticles3D; var tekst: Label; var tekst_t := 9.0; var tour := ""; var info := false
const RENNEN := {"jebbe": 4.3, "juan": 3.75}      # keer .72: 11 en bijna 10 km/u. Langzamer dan de langzaamste fietser
static var gemeld := false
func _enter_tree() -> void:
	if gemeld: return
	gemeld = true      # een keer per spelstart; aan Godot vragen wat er al is mag alleen in de editor
	for q in [["nl_nat", 1.0], ["nl_avond", 0.0]]:
		RenderingServer.global_shader_parameter_add(q[0], RenderingServer.GLOBAL_VAR_TYPE_FLOAT, q[1])
	RenderingServer.global_shader_parameter_add("nl_slaap", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)      # welk deel van de ramen al donker is
	RenderingServer.global_shader_parameter_add("nl_zon", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, 0, 0))      # rgb = zonlicht op straat, a = hoe hard het regent
	RenderingServer.global_shader_parameter_add("nl_zonr", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 1, 0, 0))      # xyz = naar de zon, w = hoeveel zon er valt
func _ready() -> void:
	randomize(); dag.zaad = float(randi() % 1000)
	if tour != "" or OS.has_environment("KWAL") or DisplayServer.get_name() == "headless": dag.weer = 2; dag.uur = 13.5; dag.meteen()      # bij testen altijd hetzelfde weer
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tour="):
			tour = a.get_slice("=", 1)
	env = Environment.new(); lucht = ShaderMaterial.new(); lucht.shader = load("res://shaders/nl_lucht.gdshader"); lucht.set_shader_parameter("foto", Bw.tex("lucht")); var s := Sky.new(); s.sky_material = lucht; s.radiance_size = Sky.RADIANCE_SIZE_256; s.process_mode = Sky.PROCESS_MODE_REALTIME; env.sky = s; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.0; env.glow_enabled = true; env.glow_intensity = .35; env.glow_bloom = .0; env.glow_hdr_threshold = 1.3; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = .0014; env.fog_sky_affect = .0; env.fog_aerial_perspective = .55; env.adjustment_enabled = true; env.adjustment_saturation = .96; env.adjustment_contrast = 1.14
	env.sdfgi_use_occlusion = true; env.sdfgi_cascades = 5; env.sdfgi_min_cell_size = .2; env.sdfgi_bounce_feedback = .4; env.sdfgi_read_sky_light = true; env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT; env.volumetric_fog_length = 70; env.volumetric_fog_anisotropy = .5
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); zon = DirectionalLight3D.new(); zon.rotation = Vector3(-.80, .85, 0); zon.shadow_enabled = true; zon.light_angular_distance = 3.0; zon.light_specular = 0.0; zon.shadow_blur = 2.5; zon.directional_shadow_max_distance = 90; zon.directional_shadow_blend_splits = true; add_child(zon)
	sfx = load("res://scripts/sfx.gd").new(); add_child(sfx); wereld = Wereld.new(); add_child(wereld); add_child(klank); klank.start(self); haper = Haper.new(); add_child(haper); haper.start(self); houder = Node3D.new(); add_child(houder); cam = Camera3D.new(); cam.fov = 62; cam.near = .06; cam.far = 1500; houder.add_child(cam)
	Inst.lees(); karakter = Inst.D.karakter
	for a in OS.get_cmdline_user_args(): if a.begins_with("--karakter="): karakter = Kar.goed(a.get_slice("=", 1))
	jebbe = _speler(karakter); jebbe.plaats(Vector3(6720.8, 0, -244.4), 0);      # je begint in Kampfen, aan de kade voor De Uitbuiter
	cpos = jebbe.position + Vector3(0, 1.45, 0)
	regen = GPUParticles3D.new(); regen.emitting = false; regen.amount = 3600; regen.lifetime = .9; regen.preprocess = 1.0; regen.visibility_aabb = AABB(Vector3(-14, -12, -14), Vector3(28, 24, 28)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(10, .5, 10); pm.direction = Vector3(.20, -1, .10); pm.spread = 4; pm.initial_velocity_min = 5.5; pm.initial_velocity_max = 7.5; pm.gravity = Vector3.ZERO; regen.process_material = pm; var qm := QuadMesh.new(); qm.size = Vector2(.0035, .085); regen.draw_pass_1 = qm
	var rm := StandardMaterial3D.new(); rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.albedo_color = Color(.85, .88, .92, .22); rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; rm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; rm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; rm.distance_fade_min_distance = .6; rm.distance_fade_max_distance = 2.0; regen.material_override = rm; regen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(regen)
	var cl := CanvasLayer.new(); add_child(cl); tekst = Label.new(); tekst.position = Vector2(28, 24); tekst.add_theme_font_size_override("font_size", 19); tekst.add_theme_constant_override("outline_size", 6); tekst.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7)); cl.add_child(tekst); _uitleg()
	var kc := OS.get_environment("KWAL"); kwal = int(kc) if kc != "" else (2 if DisplayServer.get_name() != "headless" else 0); _kwaliteit(); _licht(1.0); Bw.warm(); wereld.tik(jebbe.position, true)
	verkeer = Verkeer.new(); if_verkeer(); add_child(verkeer); cam.global_position = jebbe.position + Vector3(0, 1.6, 2.4); cam.doppler_tracking = Camera3D.DOPPLER_TRACKING_IDLE_STEP; verkeer.geraakt = _aangereden; verkeer.start(wereld, jebbe, cam); buurt = Buurt.new(); add_child(buurt); if_verkeer(); buurt.sfx = sfx; buurt.start(wereld, jebbe, cam, verkeer); rijder = Rijder.new(); add_child(rijder); rijder.start(self); roof = load("res://scripts/nl_roof.gd").new(); add_child(roof); roof.start(self); net = load("res://scripts/nl_net.gd").new(); add_child(net); net.start(self); menu = load("res://scripts/nl_menu.gd").new(); add_child(menu); menu.start(self); spel = Spel.new(); add_child(spel); spel.start(self)
	if tour == "" and not OS.has_environment("KWAL"): Inst.scherm(); Inst.beeld(self)
	if tour == "" and not "-s" in OS.get_cmdline_args() and DisplayServer.get_name() != "headless" and not " ".join(OS.get_cmdline_user_args()).contains("--meting"): preload("res://scripts/nl_intro.gd").start(self, false, jebbe.position)
	if tour == "": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else: load("res://tests/nl_tour.gd").new().start(self, tour)
const Kar := preload("res://scripts/karakters.gd"); var karakter := "jebbe"
func _speler(k: String) -> Fighter:
	var f := Fighter.new(); houder.add_child(f); f.setup(Kar.model(k), self, Kar.L[k].stijl); f.speler = true; f.naam = Kar.L[k].naam; f.basis_houding = Fighter.M.RELAX; f.in_gevecht = false; f.snelheid = 2.5; return f
func kies_karakter(k: String) -> bool:
	## wisselen tijdens het spel: zelfde plek, ander lijf. (De speler heet in de code overal nog jebbe.)
	k = Kar.goed(k)
	if k == karakter: return true
	if jebbe.ligt() or roof.bezig: return false      # midden in iets: nu even niet
	var o := jebbe; var n := _speler(k); karakter = k; n.plaats(o.position, o.yaw); n.visible = o.visible; jebbe = n; verkeer.jebbe = n; buurt.jebbe = n; roof.calc.leen(n.J, n.maat); vorig_p = Vector3.INF; o.queue_free(); n.tick(.016); net.karakter_ook(); return true
func _uitleg() -> void: tekst.text = "DE MAN MET DE BRIL\nW A S D + muis  lopen     Shift  rennen     T  twee uur later     R  ander weer\nE  in- of uitstappen, deur opentrekken, 112 bellen     M  kaart     G  vragen en doen     X  scheet (inhouden: persen)     P  plassen     Q  poep gooien     K  mes\nIn de auto:  W A S D  rijden     spatie  handrem     H  toeter     C  camera     B  automaat of schakelen     O  radio     Z  vertraagd\nEsc  menu: beeld, geluid, besturing     F2  samen spelen     F3  snelheid tonen     F11  volledig scherm"; tekst_t = 11.0
func _kwaliteit() -> void:
	var v := get_viewport(); env.ssao_enabled = kwal > 0; env.ssao_radius = 1.1; env.ssao_intensity = 2.0; env.ssr_enabled = kwal > 0; env.ssr_max_steps = [0, 40, 80, 140][kwal]; env.ssil_enabled = kwal > 1; env.ssil_intensity = .7; env.sdfgi_enabled = kwal > 2; env.volumetric_fog_enabled = kwal > 1; v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][kwal]; v.scaling_3d_scale = [.67, 1.0, 1.0, 1.0][kwal]; v.positional_shadow_atlas_size = [2048, 4096, 4096, 8192][kwal]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][kwal], true); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][kwal]); RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if kwal > 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW); RenderingServer.gi_set_use_half_resolution(true); if_verkeer(); wereld.ver = [0, 0, 1, 2][kwal]
func if_verkeer() -> void:
	if verkeer: verkeer.aantal = [12, 18, 22, 26][kwal]
	if buurt:
		buurt.aantal_f = [5, 7, 10, 11][kwal]
		buurt.aantal_l = [5, 8, 12, 13][kwal]
func _licht(dt: float) -> void:
	## tw = gewicht van dag, schemer, nacht. vrij = hoeveel zon er echt op straat valt
	tw = dag.delen(); var a := tw.x; var b := tw.y; var c := tw.z; var vrij: float = dag.vrij(); var r: Vector3 = dag.richting(); var k: Color = dag.kleur(); var grijs: float = 1.0 - vrij
	if r.y < -.06: r = Vector3(-r.x, .75, -r.z * .6 - .2).normalized()      # snachts de maan, hoog aan de andere kant
	else: r.y = maxf(r.y, .012); r = r.normalized()
	zon.basis = Basis.looking_at(-r, Vector3.UP); var diffuus := (.62 * a + .16 * b) * grijs + .035 * c * (1.0 - dag.wolk * .7)
	var e := 2.7 * vrij + diffuus; zon.light_energy = e; zon.light_color = (k * (2.7 * vrij / maxf(e, .001)) + (Color(1.0, .97, .93) * a + Color(.85, .82, .95) * b + Color(.55, .65, 1.0) * c) * (diffuus / maxf(e, .001))); zon.light_specular = .55 * vrij
	zon.light_angular_distance = lerpf(5.0, .6, vrij) if kwal > 1 else 0.0; zon.shadow_blur = lerpf(2.6, 1.0, vrij); zon.light_volumetric_fog_energy = 1.0 + 1.2 * vrij
	env.ambient_light_color = Color(.95, .74, .56); env.ambient_light_sky_contribution = 1.0 - .55 * c; env.adjustment_contrast = 1.14 - .12 * c; env.ambient_light_energy = 1.0 * a + 1.05 * b + .16 * c; env.tonemap_exposure = belicht(1.0, 1.55, 2.3)
	env.volumetric_fog_density = (.004 * a + .010 * b + .014 * c) * (.5 + nat); env.volumetric_fog_albedo = Color(.8, .83, .86); env.volumetric_fog_ambient_inject = .10 * a + .12 * b
	lucht.set_shader_parameter("schemer", clampf(b * 1.2, 0, 1) * (1.0 - c)); lucht.set_shader_parameter("zon_r", dag.richting()); lucht.set_shader_parameter("wolk", dag.wolk); lucht.set_shader_parameter("vrij", vrij); lucht.set_shader_parameter("nacht", c); lucht.set_shader_parameter("schuif", (dag.dag * 24.0 + dag.uur) * 1.4)
	RenderingServer.global_shader_parameter_set("nl_slaap", maxf(smoothstep(21.8, 24.6, dag.uur if dag.uur > 12.0 else dag.uur + 24.0) * .93 * float(dag.uur > 12.0 or dag.uur < 5.4), 0.0) if dag.uur > 12.0 or dag.uur < 5.4 else .93 * (1.0 - smoothstep(5.4, 7.4, dag.uur)))
	var av := .72 * b + c; RenderingServer.global_shader_parameter_set("nl_nat", dag.vocht); RenderingServer.global_shader_parameter_set("nl_zonr", Vector4(r.x, r.y, r.z, vrij)); RenderingServer.global_shader_parameter_set("nl_zon", Vector4(k.r, k.g, k.b, 0) * vrij * (2.3 * clampf(dag.hoogte() * 1.6 + .12, 0, 1)) + Vector4(0, 0, 0, nat))
	if absf(av - wereld.avond) > .004 or dt >= 1: wereld.zet_avond(av)
func belicht(dag_: float, schemer_: float, nacht_: float) -> float:
	## het oog went: in de volle zon knijpt het toe
	return lerpf(dag_, dag_ * lerpf(1.42, 1.04, smoothstep(.04, .45, dag.hoogte())), dag.vrij()) * tw.x + schemer_ * tw.y + nacht_ * tw.z
var haper
const Haper := preload("res://scripts/nl_haper.gd")
func _process(d: float) -> void:
	var dt := minf(d, .05)
	klok += dt
	if gepauzeerd:
		return
	Haper.merk("begin"); dag.tik(dt); Haper.merk("dag")
	if net.paneel.visible or spel.film.bezig: jebbe.wil.move = Vector3.ZERO
	elif tour == "" and not verkeer.rijdt: _besturing()
	Wereld.Kaartdata.speler = jebbe.position
	roof.voor(dt); rijder.voor(dt); jebbe.look_point = jebbe.position + Vector3(0, 1.5, 0) - Basis(Vector3.UP, cy).z * 5; if not verkeer.rijdt: jebbe.tick(dt)
	Haper.merk("speler"); _geen_sprong(dt); wereld.tik(jebbe.position); wereld.lampschaduw(jebbe.position, dt, [0, 1, 2, 4][kwal]); Haper.merk("wereld"); verkeer.nat = dag.vocht; verkeer.tik(dt); Haper.merk("verkeer"); buurt.nat = nat; buurt.tik(dt); Haper.merk("buurt"); _overeind(dt); var hd: float = til(jebbe.position); h = lerpf(h, hd, 1 - exp(-dt * 14)) if absf(h - hd) < 1.5 else hd; houder.position.y = h
	if not rijder.camera(dt): _camera(dt)
	Haper.merk("camera"); rijder.na(dt); roof.na(dt); net.tik(dt); Haper.merk("net"); spel.na(dt); Haper.merk("spel"); regen.position = cam.global_position + Vector3(0, 3.0, 0) - cam.global_basis.z * 3; regen.emitting = nat > .3 and not Spel.Pl.binnen(cam.global_position); _licht(dt); Haper.merk("licht")
	sfx.zet("regen", .20 * nat, dt); sfx.zet("stad", .25 * lerpf(.35, 1.0, clampf(verkeer.druk, 0, 1)) * (.35 if klank.soort() == "polder" else 1.0), dt); klank.tik(dt); Haper.merk("klank"); tekst_t -= dt; tekst.modulate.a = clampf(tekst_t, 0, 1) if not info else 1.0
	if info: tekst.text = "%d beelden/s   %.1f ms   auto's %d   fietsers %d   mensen %d   vakken %d   objecten %d   driehoeken %.1f mln   plek %d,%d  %s   kwaliteit %d" % [Engine.get_frames_per_second(), 1000.0 / maxf(1, Engine.get_frames_per_second()), verkeer.wagens.size(), buurt.fietsers.size(), buurt.lopers.size(), wereld.vakken.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, jebbe.position.x, jebbe.position.z, Wereld.soort(roundi(jebbe.position.x / 60.0), roundi(jebbe.position.z / 120.0)), kwal]
var vorig_p := Vector3.INF; var vorig_rijdt := false
func _geen_sprong(dt: float) -> void:
	## Jebbe kan zich per beeld nooit meters verplaatsen, behalve bij uitstappen. Zit hij toch ineens ergens anders, dan is hij door een blok heen geduwd: terug naar de laatste goede plek
	var rijdt: bool = verkeer.rijdt != null
	if vorig_p != Vector3.INF and not rijdt and not vorig_rijdt and tour == "" and Vector2(jebbe.position.x - vorig_p.x, jebbe.position.z - vorig_p.z).length() > .9 + 14.0 * dt:      # van een perron of kade stappen is geen sprong
		push_warning("sprong voorkomen: %s naar %s, toestand %s %s" % [vorig_p, jebbe.position, jebbe.state, jebbe.clip_name]); jebbe.position = vorig_p; jebbe.walk = Vector3.ZERO; jebbe.vel = Vector3.ZERO
	vorig_p = jebbe.position; vorig_rijdt = rijdt
func _besturing() -> void:
	var x := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var z := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	if spel and spel.navi and spel.navi.invoer.has_focus(): x = 0.0; z = 0.0      # je typt een adres
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() > .22:
		x += j.x
		z += j.y
	var k := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if k.length() > .18:
		cy -= k.x * .045
		cp = clampf(cp - k.y * .03, -1.0, .6)
	jebbe.wil.move = (Basis(Vector3.UP, cy) * Vector3(x, 0, z)).limit_length(1.0); var rent: bool = spel.conditie.mag((Input.is_physical_key_pressed(KEY_SHIFT) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > .4) and jebbe.wil.move.length() > .3 and not jebbe.ligt(), get_process_delta_time()); jebbe.snelheid = lerpf(jebbe.snelheid, RENNEN[karakter] if rent else (2.1 if spel.conditie.op else 2.5), .08); jebbe.adem = 100.0
var s_af := 1.0      # hoe ver de camera over de rechterschouder mag: naast een muur schuift hij naar het midden
func _camera(dt: float) -> void:
	var cd := jebbe.position + Vector3(0, 1.45, 0); cpos = cpos.lerp(cd, 1 - exp(-dt * 12)) if cpos.distance_to(cd) < 5.0 else cd; var b := Basis(Vector3.UP, cy) * Basis(Vector3.RIGHT, cp); var s := cpos + Basis(Vector3.UP, cy) * Vector3(.42, .16, 0); s_af = minf(lerpf(s_af, 1.0, 1 - exp(-dt * 6)), wereld.straal(cpos, s)); s = cpos.lerp(s, s_af); var e := s + b.z * 2.45; e.y = maxf(e.y, .25); var f: float = wereld.straal(s, e, .03); cafst = lerpf(cafst, f, 1 - exp(-dt * (30.0 if f < cafst else 5.0))); cam.position = s.lerp(e, minf(cafst, f + .02)); cam.position.y = maxf(cam.position.y, wereld.hoogte(cam.position) - h + .22); cam.basis = b * Basis.from_euler(Vector3(sin(klok * .9) * .003, sin(klok * .63) * .004, 0))
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F2: net.open(); return
	if net and net.paneel.visible:
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: net.open()
		return
	if spel and e is InputEventKey and e.pressed and not e.echo and spel.toets(e.physical_keycode): return
	if spel and spel.film.bezig: return
	if spel and spel.kaart.groot and (e is InputEventMouseButton or e is InputEventMouseMotion): return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if verkeer.rijdt: rijder.muis(e.relative); return
		cy -= e.relative.x * .0026 * Inst.D.get("muis", 1.0)
		cp = clampf(cp - e.relative.y * .0021 * Inst.D.get("muis", 1.0), -1.0, .6)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and tour == "": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not verkeer.rijdt and (spel and spel.klik(e.button_index) or roof.klik(e.button_index)): return
	elif (e is InputEventKey or e is InputEventJoypadButton) and rijder and rijder.actie(e): return
	elif e is InputEventJoypadButton and e.pressed and rijder.knop(e.button_index): return
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y:
		if not net.aan() or net.is_host(): dag.spoel = 2.0
	elif e is InputEventKey and e.pressed and not e.echo:
		if rijder.toets(e.physical_keycode): return
		match e.physical_keycode:
			KEY_T, KEY_R when net.aan() and not net.is_host(): rijder.zeg("Dagdeel en regen regelt de host.", 2.0)
			KEY_T: dag.spoel = 2.0; rijder.zeg("Twee uur later.", 2.0)
			KEY_R: dag.weer = wrapi(dag.weer + 1, -1, 4); rijder.zeg("Weer: %s." % ["gaat vanzelf", "helder", "half bewolkt", "grijs", "regen"][dag.weer + 1], 2.0)
			KEY_F1: menu.open(1)
			KEY_F3:
				info = not info
				if not info:
					_uitleg()
			KEY_F11: get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_ESCAPE:
				menu.open()
func _aangereden(_w, v: Vector3, x: float) -> void:
	## geschept: het lijf neemt de snelheid van de auto over, de bestuurder staat op de rem
	var zij := Vector3(-v.z, 0, v.x).normalized() * signf(x) * .8; var k := v.length(); jebbe.stijf_kans = 0.0; jebbe.val((v * .75).limit_length(5.0) + zij + Vector3(0, clampf(k * .12, 0, .9), 0), v.normalized() * -clampf(k * .25, .3, 1.8)); lig_t = 2.6 + k * .25; sfx.speel("dreun%d" % (randi() % 3), jebbe.position + Vector3(0, .8, 0), clampf(-10 + k * 1.2, -8, 2)); sfx.speel("blok", jebbe.position + Vector3(0, .8, 0), -8, .7)
func _overeind(dt: float) -> void:
	if not jebbe.ligt(): return
	lig_t -= dt
	if lig_t <= 0 and jebbe.wakker <= 0: jebbe.sta_op()
# wat een Fighter van het spel verwacht
func plank_valt(_f) -> void: pass
func lijf_valt(_f, p: Vector3, k: float) -> void: sfx.speel("val", p, clampf(-16 + k * 3, -16, 0))
var klank = preload("res://scripts/nl_klank.gd").new()
func stap(_v, p: Vector3, sp: float) -> void:
	if wereld.op_gras(p): sfx.speel("gras%d" % (randi() % 3), p, -13 + sp * 1.5); return
	sfx.speel("stap%d" % (randi() % 3), p, -15 + sp * 1.5)
func contact_speciaal(f, n) -> void:
	if f == jebbe and n == "werp" and spel:
		if not spel.los.geworpen(): spel.ruzie.geworpen()
		return
	if f == jebbe and roof and n in ["grond", "schop", "stamp"]: roof.raak(n)
func drup(_a = null, _b = null, _c = null) -> void: pass
## hoeveel de houder nog omhoog moet. In de echte stad staat de speler zelf al op grondhoogte; daar mag het er niet nog een keer bij
func til(p: Vector3) -> float: return wereld.hoogte(p) - wereld.grond(p)
