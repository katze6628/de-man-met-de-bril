extends Node
## De vaste figuren van Bolle, Kampfen en Iesselmuden: Opa Koos bij de kerk, Remco van de Jamaicaanse Toppen, de Zaad Ridder, het kamp, de man in het bos,
## het Superdom, en de mannen met een pet. Niemand moet iets: elk gesprek kun je laten lopen, en weglopen mag altijd.
const Stem := preload("res://scripts/nl_stem.gd"); const T := preload("res://scripts/nl_figurentekst.gd"); const Geb := preload("res://scripts/nl_gebaar.gd"); const Bw := preload("res://scripts/nl_bouw.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const Plek := preload("res://scripts/nl_figurenplek.gd")
# wie: [lijf, naam in beeld, jas, soort stof, broek, wat hij op zijn hoofd of in zijn hand heeft]
const WIE := {
	"koos": ["henk", "Opa Koos", Color(.17, .15, .11), 0.0, Color(.20, .19, .17), "pet"], "remco": ["bram", "Remco", Color(.035, .04, .06), 0.0, Color(.035, .04, .06), "joint"], "ridder": ["mehmet", "De Zaad Ridder", Color(.42, .43, .45), 0.0, Color(.30, .31, .33), "helm"],
	"hennie": ["kees", "Hennie", Color(.24, .05, .05), 0.0, Color(.10, .12, .18), ""], "bonita": ["els", "Bonita", Color(.42, .20, .30), 0.0, Color(.12, .12, .14), ""], "sjonnie": ["daan", "Sjonnie", Color(.06, .07, .08), 1.0, Color(.16, .17, .20), "pet"],
	"bosman": ["henk", "De man in het bos", Color(.14, .15, .08), 1.0, Color(.15, .13, .10), ""], "docent": ["lotte", "Docent", Color(.50, .34, .06), 0.0, Color(.10, .10, .13), ""], "jordy": ["daan", "Jordy van de uitlaat", Color(.55, .55, .58), 0.0, Color(.08, .09, .12), "pet"]}
var g; var spel; var klok := 0.0; var hier := {}; var geld := 20.0; var met = null; var wie := ""; var t := 0.0; var straks := Callable(); var gehad := {}; var schuw := {}; var ding := {}; var mats := {}
var koos := {"hp": 5, "st": "", "t": 0.0, "fluit": 6.0, "verslagen": false, "gerda": 0, "neer": 0}; var rol: Node3D = null; var rol_v := Vector3.ZERO; var rol_st := 0; var sokken: Array = []; var sok_t := 0.0
var klus := {}; var gras := 0; var koper := 0; var politie_kent := false; var agent = null; var ag := {}; var lessen := 0; var sokken_geroken := 0; var pet_t := 35.0; var pet = null; var pet_st := {}
func start(m, s) -> void: g = m; spel = s
func _jp() -> Vector2: return Vector2(g.jebbe.position.x, g.jebbe.position.z)
func stad() -> bool: return g.jebbe.position.x > 3870.0
func euro(d: float, waarom := "") -> void: geld = maxf(0.0, geld + d); g.rijder.zeg("%s%s\nJe hebt nu %s." % [waarom + "\n" if waarom != "" else "", ("+ " if d >= 0 else "- ") + _bedrag(absf(d)), _bedrag(geld)], 4.5)
static func _bedrag(b: float) -> String: return "%d euro" % roundi(b)
# ------------------------------------------------------------------ neerzetten en opruimen
func plek(k: String) -> Vector2: return Plek.P[k][0]
func _maak(k: String) -> void:
	var q: Array = WIE[k]; var w = g.buurt._maak_loper(q[0], hash(k) & 0xffff, ""); g.buurt._weg_kleding(w, q[2], q[3], q[4]); w.vast = true; var vr_: Vector3 = g.wereld.duw_stil(Vector3(plek(k).x, 0, plek(k).y), .42); w.p = Vector2(vr_.x, vr_.z); w.dir = Vector2.from_angle(Plek.P[k][1]); w.h = Wereld.hoogte(Vector3(w.p.x, 0, w.p.y)); w.deel["vak"] = Vector2i(roundi(w.p.x / 60.0), roundi(w.p.y / 120.0)); w.deel["figuur"] = k; w.deel["stuurt"] = _staat; w.deel["geen"] = true
	g.buurt.lopers.append(w); g.buurt._houding(w, .016); w.n.position = Vector3(w.p.x, w.h, w.p.y); w.n.rotation.y = atan2(-w.dir.x, -w.dir.y); hier[k] = w; if q[5] != "": _op(w, q[5])
	if not ding.has(k): _spullen(k)
	if Plek.BORD.has(k) and not ding.has("gevel_" + k): _gevel(k)
func _op(w, s: String) -> void:
	## pet, helm of joint: hangt aan het hoofd
	var b = Bw.Bouw.new()
	match s:
		"pet": b.rond("tas", Vector3(0, .115, .01), Vector3(0, .20, .02), .112, .075, 16); b.doos("tas", Vector3(0, .118, -.135), Vector3(.17, .016, .13))
		"politie": b.rond("tas", Vector3(0, .12, .01), Vector3(0, .17, .01), .108, .13, 16); b.doos("zwart", Vector3(0, .122, -.12), Vector3(.18, .015, .09)); b.doos("knol", Vector3(0, .15, -.125), Vector3(.04, .04, .01))
		"helm":
			b.rond("staal", Vector3(0, -.13, 0), Vector3(0, .15, 0), .135, .13, 18); b.rond("staal", Vector3(0, .15, 0), Vector3(0, .24, 0), .13, .03, 18); b.doos("zwart", Vector3(0, .055, -.128), Vector3(.17, .022, .03)); b.doos("staal", Vector3(0, -.01, -.137), Vector3(.02, .16, .02)); for i in 5: b.doos("zwart", Vector3(-.05 + i * .025, -.05, -.134), Vector3(.008, .05, .012))
		"joint": b.rond("wit", Vector3(.018, -.055, -.10), Vector3(.03, -.05, -.20), .004, .009, 8); b.rond("rood", Vector3(.03, -.05, -.20), Vector3(.031, -.0495, -.206), .009, .008, 8)
	var x := MeshInstance3D.new(); x.mesh = b.klaar(); w.n.add_child(x); w.deel["hoed"] = x
	if s == "joint":
		var r := GPUParticles3D.new(); r.amount = 14; r.lifetime = 2.6; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 14; m.initial_velocity_min = .10; m.initial_velocity_max = .22; m.gravity = Vector3(.03, .10, 0); m.scale_min = .5; m.scale_max = 1.4; r.process_material = m; var qm := QuadMesh.new(); qm.size = Vector2(.05, .05); var sm := StandardMaterial3D.new(); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_color = Color(.8, .8, .8, .10); sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; qm.material = sm; r.draw_pass_1 = qm; r.position = Vector3(.03, -.05, -.21); x.add_child(r)
func _hoed(w) -> void:
	var x = w.deel.get("hoed"); if x == null or not is_instance_valid(x): return
	var m = w.mens; x.transform = Transform3D(m.B[4].orthonormalized() * Basis.from_scale(Vector3.ONE * m.maat), m.loc[4] * m.maat)
func _spullen(k: String) -> void:
	## wat er bij hem staat: bord, klok, caravans, melkmachine
	var n := Node3D.new(); g.wereld.add_child(n); ding[k] = n; var p := plek(k); var y := Wereld.hoogte(Vector3(p.x, 0, p.y)); n.position = Vector3(p.x, y, p.y); n.rotation.y = -Plek.P[k][1] - PI * .5; var b = Bw.Bouw.new()
	match k:
		"koos":      # de klok staat onder een zeil achter hem. Iedereen ziet dat het een klok is
			b.rond("knol", Vector3(1.9, .15, 1.6), Vector3(1.9, .55, 1.6), .62, .50, 24, false); b.rond("knol", Vector3(1.9, .55, 1.6), Vector3(1.9, 1.15, 1.6), .50, .34, 24, false); b.rond("knol", Vector3(1.9, 1.15, 1.6), Vector3(1.9, 1.32, 1.6), .34, .12, 24); b.ring("staal", Vector3(1.9, 1.40, 1.6), Vector3.RIGHT, .08, .025, 16, 6)
			for e in [-.5, .5]: b.doos("hout", Vector3(1.9 + e, .07, 1.6), Vector3(.12, .14, 1.4))
		"ridder":
			b.doos("staal", Vector3(1.2, .45, .1), Vector3(1.3, .9, .6)); b.doos("wit", Vector3(1.2, .92, .1), Vector3(1.36, .05, .66)); b.rond("staal", Vector3(1.0, .95, .1), Vector3(1.0, 1.35, .1), .13, .13, 16); for i in 4: b.buig("rubber", [Vector3(1.0 + cos(i * 1.57) * .1, 1.3, .1 + sin(i * 1.57) * .1), Vector3(1.0 + cos(i * 1.57) * .34, 1.2, .1 + sin(i * 1.57) * .2), Vector3(1.0 + cos(i * 1.57) * .3, .96, .1 + sin(i * 1.57) * .2)], .014)
			b.doos("creme", Vector3(1.55, 1.10, .1), Vector3(.18, .30, .12))
		"hennie":
			for i in 3: var z := Basis(Vector3.UP, [.2, -.5, 1.2][i]); var c := Vector3([-6.0, 1.5, 8.5][i], 0, [6.0, 9.0, 5.0][i]); b.doos("wit", c + Vector3(0, 1.45, 0), Vector3(5.6, 1.9, 2.2), z); b.doos(["rood", "blauw", "loofdonker"][i], c + Vector3(0, 1.05, 0), Vector3(5.64, .28, 2.24), z); b.doos("dakleer", c + Vector3(0, 2.45, 0), Vector3(5.4, .12, 2.1), z); b.doos("zwart", c + z * Vector3(.8, 1.75, 1.11), Vector3(1.3, .62, .03), z); b.doos("creme", c + z * Vector3(-1.4, 1.35, 1.11), Vector3(.72, 1.65, .03), z); for s in [-.9, .9]: b.rond("rubber", c + z * Vector3(0, .33, s), c + z * Vector3(0, .33, s * 1.18), .33, .33, 16)
		"docent": b.doos("staal", Vector3(1.6, 1.1, .2), Vector3(.08, 2.2, .08))
	if b.d.size(): var x := MeshInstance3D.new(); x.mesh = b.klaar(); n.add_child(x)
	var tk: String = {"ridder": "ZAADOLIE\n100% zonnebloem", "docent": "HET SUPERDOM\nGeel 2.14: gebouw Rood\nRood 1.03: gebouw Geel\nGroen: niet vandaag", "hennie": "WIJ KOPEN ALLES\nvraag niets"}.get(k, "")
	if tk != "": _bordje(n, tk, {"ridder": Vector3(1.55, 1.12, .035), "docent": Vector3(1.6, 1.75, .13), "hennie": Vector3(-1.6, 1.3, 1.0)}[k], {"ridder": .0016, "docent": .006, "hennie": .006}[k])
const GEVEL := {"remco": ["JAMAICAANSE TOPPEN VAN REMCO", Color(.93, .78, .10), Color(.02, .16, .06)], "ridder": ["DE ZAAD RIDDER    döner   kebab   zwaard", Color(.92, .88, .80), Color(.34, .03, .03)], "klacht": ["DE KLACHTENFABRIEK", Color(.10, .09, .05), Color(.80, .74, .30)], "woede": ["LUCHT OP    woedekamer", Color(.95, .90, .85), Color(.22, .02, .02)], "opslag": ["VERGETEN & ZONEN    opslag", Color(.92, .92, .90), Color(.10, .16, .28)], "kip": ["DE HARDE KAM    kippenboksschool", Color(.98, .94, .80), Color(.62, .14, .02)], "dummy": ["DUMMY BV    botsproefcentrum", Color(.05, .05, .05), Color(.88, .70, .08)]}
func _gevel(k: String) -> void:
	var q: Array = Plek.BORD[k]; var n := Node3D.new(); g.wereld.add_child(n); ding["gevel_" + k] = n; var y := Wereld.hoogte(q[0]); n.position = Vector3(q[0].x, y + 3.05, q[0].z); n.rotation.y = q[1]; var b := minf(q[2] - .3, 5.6)
	var x := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(b, .62, .10); x.mesh = m; var s := StandardMaterial3D.new(); s.albedo_color = GEVEL[k][2]; s.roughness = .5; x.material_override = s; x.position.z = .10; n.add_child(x)
	var l := Label3D.new(); l.text = GEVEL[k][0]; l.font_size = 96; l.outline_size = 0; l.modulate = GEVEL[k][1]; l.pixel_size = minf(.0045, (b - .3) / (l.text.length() * 58.0)); l.position.z = .165; l.double_sided = false; n.add_child(l)
func _bordje(n: Node3D, tk: String, p: Vector3, px: float) -> void:
	var l := Label3D.new(); l.text = tk; l.font_size = 48; l.pixel_size = px; l.modulate = Color(.05, .05, .06); l.outline_size = 0; l.position = p + Vector3(0, 0, -.12 if px > .002 else -.06); l.rotation.y = PI; l.double_sided = false; n.add_child(l); var h := tk.split("\n").size()
	if px > .002: var x := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(2.6 if h > 3 else 1.9, .42 * h * px / .006 + .15, .03); x.mesh = m; var s := StandardMaterial3D.new(); s.albedo_color = Color(.86, .80, .55); s.roughness = .5; x.material_override = s; x.position = p + Vector3(0, 0, -.10); n.add_child(x)
func _staat(x, dt: float) -> void:
	var naar: Vector2 = x.dir; if x.af < 7.0 or x == met: naar = _jp() - x.p; x.deel["let_op"] = g.jebbe.position + Vector3(0, 1.6, 0)
	else: x.deel.erase("let_op"); naar = Vector2.from_angle(Plek.P[x.deel.figuur][1]) if x.deel.has("figuur") else x.dir
	spel.straat.sta(x, dt, naar); _hoed(x)
func na(dt: float) -> void:
	klok += dt
	for k in hier.keys(): if not is_instance_valid(hier[k].n) or not hier[k] in g.buurt.lopers: hier.erase(k)
	if stad() and Plek.P.size():
		for k in WIE:
			if hier.has(k) or schuw.get(k, 0.0) > klok or not Plek.P.has(k): continue
			var d: float = plek(k).distance_to(_jp()); if d < 85.0 and g.wereld.vakken.has(Vector2i(roundi(plek(k).x / 60.0), roundi(plek(k).y / 120.0))): _maak(k); break
		_petten(dt)
	_koos(dt); _agent_na(dt); _klus(dt); _zagen(dt)
	if met != null:
		if not is_instance_valid(met.n) or not met in g.buurt.lopers: met = null; _dicht()
		elif met.p.distance_to(_jp()) > 5.0: _weg()
	if met != null or straks.is_valid():
		t -= dt
		if t <= 0.0 and straks.is_valid(): var c := straks; straks = Callable(); c.call()
func _dicht() -> void: if gehad.has("open"): spel._kies([]); gehad.erase("open")
func _weg() -> void: _dicht(); if met and is_instance_valid(met.n): Geb.weg(met); met = null; straks = Callable()
func zeg(w, v: String, k: String, daarna := Callable()) -> float:
	var n := "fg_%s_%s" % [v, k]; var s = Stem.st(n); var L: float = s.get_length() if s else 2.2; if is_instance_valid(w.n): Stem.speel(n, w.n, 1.7, 2.0); Geb.zet(w, "praat")
	if w.p.distance_to(_jp()) < 14.0: g.rijder.zeg("%s: \"%s\"" % [_naam(w), spel.verhaal._breek(T.R[v][k])], L + 1.0)
	t = L + .3; straks = daarna; return L
func _naam(w) -> String: return WIE[w.deel.figuur][1] if w.deel.has("figuur") else str(w.deel.get("heet", w.mens.naam.capitalize()))
func kies(l: Array) -> void:
	## keuzes, en altijd de mogelijkheid om gewoon te gaan
	if met == null: return
	Geb.zet(met, "luister"); var u := []; for q in l: u.append([q[0], func(): gehad.erase("open"); q[1].call()])
	u.append(["Weglopen", func(): gehad.erase("open"); _weg()]); gehad["open"] = true; spel._kies(u, "", 30.0, func(): gehad.erase("open"); _weg())
# ------------------------------------------------------------------ E
func wat() -> Array:
	if not stad() or met != null or spel.keuzes.size() or not g.jebbe.kan_iets() or g.verkeer.rijdt or spel.film.bezig: return []
	if koos.st == "vecht": return ["", "Linkermuis   sok gooien        Rechtermuis   opzij duiken        Weglopen mag ook"]
	if pet != null and pet_st.get("st", "") == "praat": return []
	for k in hier: if hier[k].p.distance_to(_jp()) < 2.3 and hier[k].deel.get("stuurt") == Callable(self, "_staat"): return ["fg_" + k, "E   praten met %s" % WIE[k][1]]
	if ding.has("koos") and koos.verslagen and _bij("koos", Vector3(1.9, 0, 1.6), 1.7): return ["fg_luid", "E   de klok luiden"]
	if Plek.P.has("rail") and plek("rail").distance_to(_jp()) < 2.4 and zaag <= 0.0 and koper < 3: return ["fg_zaag", "E   koper van het spoor zagen (duurt even, en iedereen hoort het)"]
	return []
func _bij(k: String, o: Vector3, r: float) -> bool: var p: Vector3 = ding[k].to_global(o); return Vector2(p.x, p.z).distance_to(_jp()) < r
func doe(a: String) -> void:
	var k := a.trim_prefix("fg_")
	if k == "luid": spel.geluid_op("kerkklok", g.jebbe.position + Vector3(0, 1, 0), 10.0, .8); g.rijder.zeg("De klok galmt over heel Kampfen.\nIn Kampfen kijkt iemand op van zijn krant.", 5.0); return
	if k == "zaag": zaag = 7.0; g.rijder.zeg("Je zaagt. Het is spoorkoper. Het zingt.", 4.0); return
	if not hier.has(k): return
	met = hier[k]; wie = k; gehad = {}; g.net.mensen.neem(met); call("_g_" + k)
# ------------------------------------------------------------------ Opa Koos
func _g_koos() -> void:
	if koos.verslagen: zeg(met, "koos", "net", _k_koos); return
	zeg(met, "koos", "hoi", _k_koos)
func _k_koos() -> void:
	var l := []
	if not gehad.has("wat"): l.append(["Wat bent u aan het doen?", func(): gehad["wat"] = 1; zeg(met, "koos", "wat", _k_koos)])
	if not gehad.has("klok"): l.append(["Heeft u echt een kerkklok?", func(): gehad["klok"] = 1; zeg(met, "koos", "klok", _k_koos)])
	if gehad.has("wat") and not koos.verslagen: l.append(["Laat die vrouwen met rust", func(): zeg(met, "koos", "laat", _k_koos2)])
	if koos.verslagen and koos.gerda == 0: l.append(["(op je telefoon) Hallo, ik ben Gerda, 81 jaar", func(): koos.gerda = 1; zeg(met, "koos", "gerda", func(): g.rijder.zeg("Je maakt een schermafdruk en stuurt die naar de bank en de politie.\nDrie weduwen krijgen hun geld terug. Gerda krijgt een kaartje.", 6.0); euro(25.0, "De bank geeft een beloning."); _weg())])
	l.append(["De politie bellen", func(): zeg(met, "koos", "politie", func(): _weg(); roep_agent(plek("koos"), "meld"))]); kies(l)
func _k_koos2() -> void: kies([["Nog één keer en ik roep iemand", func(): zeg(met, "koos", "boos", _k_koos3)], ["Laat maar", func(): _weg()]])
func _k_koos3() -> void: kies([["Ik zei: hou op met fluiten, ouwe sokkenrek", func(): zeg(met, "koos", "vecht", _koos_vecht)], ["Niks. Fijne dag", func(): _weg()]])
func _koos_vecht() -> void:
	var w = met; met = null; if w == null: return
	Geb.weg(w); koos.st = "vecht"; koos.hp = 5; koos.t = 2.0; koos.neer = 0; rol_st = 0; if rol == null: rol = _rollator(); g.wereld.add_child(rol)
	g.rijder.zeg("Je hebt alleen je sokken bij je. Ze zijn een week oud en staan rechtop.\nLinkermuis: gooien. Rechtermuis: opzij. Of loop gewoon weg.", 7.0)
func _rollator() -> Node3D:
	var b = Bw.Bouw.new(); for s in [-.27, .27]:
		b.buig("staal", [Vector3(s, .06, -.28), Vector3(s, .55, -.20), Vector3(s, .92, .22), Vector3(s, .92, .36)], .015); b.buig("staal", [Vector3(s, .06, .26), Vector3(s, .55, .10), Vector3(s, .60, -.18)], .015); b.rond("rubber", Vector3(s, .92, .24), Vector3(s, .92, .38), .02, .02, 10)
		for z in [-.28, .26]: b.rond("rubber", Vector3(s - .02, .09, z), Vector3(s + .02, .09, z), .09, .09, 16)
	b.doos("staal", Vector3(0, .58, -.05), Vector3(.52, .02, .02)); b.doos("tas", Vector3(0, .60, -.06), Vector3(.44, .03, .22)); b.doos("tas", Vector3(0, .42, -.24), Vector3(.40, .22, .20)); var x := MeshInstance3D.new(); x.mesh = b.klaar(); return x
func _koos(dt: float) -> void:
	var w = hier.get("koos"); sok_t -= dt; _sokken(dt)
	if w == null:
		if koos.st == "vecht": koos.st = ""
		if rol: rol.visible = false
		return
	if koos.st != "vecht":
		if rol == null: rol = _rollator(); g.wereld.add_child(rol)
		rol.visible = true; rol.position = Vector3(w.p.x, w.h, w.p.y) + Vector3(w.dir.y, 0, -w.dir.x) * .75; rol.rotation = Vector3(0, atan2(-w.dir.x, -w.dir.y), 0); koos.fluit -= dt
		if koos.fluit <= 0.0 and w != met and not koos.verslagen:
			koos.fluit = 2.0
			for x in g.buurt.lopers:
				if x == w or not x.mens.naam in ["anja", "sanne", "naomi", "mei", "els", "lotte", "aisha", "truus"] or x.p.distance_to(w.p) > 13.0 or x.deel.has("koos_na") or not spel.straat.vrij(x): continue
				koos.fluit = randf_range(14.0, 30.0); x.deel["koos_na"] = 1; w.dir = (x.p - w.p).normalized(); var hoe: String = ["nee", "door", "tas", "vies", "door"][randi() % 5]; zeg_los(w, "koos", ["fluit", "fluit2", "fluit3"][randi() % 3]); Geb.zet(w, "zwaai"); x.deel["let_op"] = Vector3(w.p.x, w.h + 1.5, w.p.y)
				get_tree().create_timer(2.6).timeout.connect(_dame.bind(x, w, hoe)); break
		return
	# gevecht
	koos.t -= dt; var af: float = w.p.distance_to(_jp()); w.dir = Vector2.from_angle(lerp_angle(w.dir.angle(), (_jp() - w.p).angle(), 1.0 - exp(-dt * 5.0)))
	if af > 32.0: koos.st = ""; g.rijder.zeg("Je loopt weg. Opa Koos roept iets over de jeugd en over brons.\nNiemand heeft gewonnen.", 5.0); return
	match rol_st:
		0:
			rol.position = Vector3(w.p.x, w.h, w.p.y) + Vector3(w.dir.x, 0, w.dir.y) * .55; rol.rotation = Vector3(0, atan2(-w.dir.x, -w.dir.y), 0)
			if koos.t <= 0.0:
				var a := rol.position + Vector3(0, 1.1, 0); var jv := Vector2(g.jebbe.last_v.x, g.jebbe.last_v.z); var tt := clampf(af / 11.0, .55, 1.3); var doel := _jp() + jv.limit_length(4.0) * tt * .7; rol_v = Vector3((doel.x - a.x) / tt, 4.9 * tt - .3 / tt, (doel.y - a.z) / tt); rol.position = a; rol_st = 1; zeg_los(w, "koos", "gooi" if randf() < .5 else "gooi2"); g.sfx.speel("metaal", a, -2, 1.1); w.deel["duw"] = 1.0
		1:
			rol_v.y -= 9.8 * dt; rol.position += rol_v * dt; rol.rotation += Vector3(7.0, 2.0, 0) * dt; var gr := Wereld.hoogte(rol.position); var jp3: Vector3 = g.jebbe.position + Vector3(0, .9, 0)
			if rol.position.distance_to(jp3) < .85 and not g.jebbe.ligt(): var d := Vector3(rol_v.x, 0, rol_v.z).normalized(); g.jebbe.vel += d * 3.5; g.jebbe.stoot(d, .75, true); g.sfx.speel("metaal", rol.position, 4, .8); g.rijder.schud = maxf(g.rijder.schud, .4); koos.neer += 1; rol_v = Vector3(-d.x * 1.5, 1.5, -d.z * 1.5); rol_st = 2; koos.t = 1.2
			elif rol.position.y < gr + .25: rol.position.y = gr + .1; g.sfx.speel("metaal", rol.position, 2, .9); rol_st = 2; koos.t = 1.0
			if koos.neer >= 4: koos.st = ""; koos.neer = 0; zeg_los(w, "koos", "wint")
		2:      # er zit een postelastiek aan
			rol.rotation = Vector3(rol.rotation.x * exp(-dt * 6.0), rol.rotation.y, rol.rotation.z * exp(-dt * 6.0))
			if koos.t <= 0.0:
				var h := Vector3(w.p.x, w.h, w.p.y) + Vector3(w.dir.x, 0, w.dir.y) * .55; rol.position = rol.position.move_toward(h, dt * 13.0); if rol.position.distance_to(h) < .2: rol_st = 0; koos.t = randf_range(1.6, 3.0)
func zeg_los(w, v: String, k: String) -> void: var n := "fg_%s_%s" % [v, k]; Stem.speel(n, w.n, 1.8, 3.0); if w.p.distance_to(_jp()) < 16.0 and spel.keuzes.is_empty() and met == null: g.rijder.zeg("%s: \"%s\"" % [_naam(w), spel.verhaal._breek(T.R[v][k])], 3.4)
func _dame(x, w, hoe: String) -> void:
	if not is_instance_valid(x.n) or not x in g.buurt.lopers or not is_instance_valid(w.n): return
	x.deel["heet"] = "Mevrouw"; zeg_los(x, "dame", hoe); x.deel.erase("heet"); x.deel.erase("let_op")
	if hoe == "tas" and x.p.distance_to(w.p) < 14.0: x.deel["stuurt"] = _tasklap.bind(w, {"t": 0.0})
	else: Geb.zet(x, "nee"); get_tree().create_timer(2.0).timeout.connect(func(): if x in g.buurt.lopers: Geb.weg(x))
	Geb.weg(w)
func _tasklap(x, dt: float, w, q: Dictionary) -> void:
	## ze loopt erheen, geeft hem een klap met haar tas en vervolgt haar weg
	q.t += dt; if not is_instance_valid(w.n) or q.t > 9.0: x.deel.erase("stuurt"); return
	var d: Vector2 = w.p - x.p
	if d.length() > .95 and not q.has("raak"): _loop_naar(x, d.normalized(), 1.9, dt); return
	if not q.has("raak"): q["raak"] = q.t; g.sfx.speel("klap0", w.n.position + Vector3(0, 1.4, 0), 2, 1.0); w.deel["schrik"] = 1.0; w.p = g.buurt.stap(w.p, w.p + d.normalized() * .25); w.n.position = Vector3(w.p.x, w.h, w.p.y); Geb.zet(x, "nee")
	spel.straat.sta(x, dt, d); if q.t - q.raak > 1.1: Geb.weg(x); x.deel.erase("stuurt"); x.stil = 0.0
func klik(knop: int) -> bool:
	if koos.st != "vecht" or not g.jebbe.kan_iets() or spel.keuzes.size(): return false
	if knop == MOUSE_BUTTON_RIGHT: g.jebbe._ontwijk(); return true
	if knop != MOUSE_BUTTON_LEFT: return false
	if sok_t <= 0.0: sok_t = .75; g.jebbe.yaw = g.cy; g.jebbe.rotation.y = g.cy; g.jebbe._start("werp"); get_tree().create_timer(.24).timeout.connect(_sok)
	return true
func _sok() -> void:
	var b = Bw.Bouw.new(); b.rond("wit", Vector3(0, -.02, 0), Vector3(0, .20, 0), .042, .046, 10); b.rond("wit", Vector3(0, 0, 0), Vector3(0, -.01, -.16), .044, .036, 10); b.rond("grijsplastic", Vector3(0, .15, 0), Vector3(0, .17, 0), .048, .048, 10, false); var x := MeshInstance3D.new(); x.mesh = b.klaar(); g.wereld.add_child(x); var ri: Vector3 = -g.cam.global_basis.z; var p: Vector3 = g.jebbe.position + Vector3(0, 1.55, 0) + ri * .5; x.position = p; var w = hier.get("koos"); var v := ri * 15.0 + Vector3(0, 1.4, 0)
	if w != null: var c := Vector3(w.p.x, w.h + 1.2, w.p.y) - p; if ri.angle_to(c.normalized()) < .22: var tt := c.length() / 15.0; v = c / tt + Vector3(0, 4.9 * tt, 0)
	sokken.append([x, v, 0.0]); g.sfx.speel("dreun0", p, -16, 2.2)
func _sokken(dt: float) -> void:
	for q in sokken.duplicate():
		var x: MeshInstance3D = q[0]; q[2] += dt; if q[2] > 25.0: x.queue_free(); sokken.erase(q); continue
		if q[1] == Vector3.ZERO: continue
		q[1].y -= 9.8 * dt; x.position += q[1] * dt; x.rotate_x(9.0 * dt); var gr := Wereld.hoogte(x.position); var w = hier.get("koos")
		if w != null and koos.st == "vecht" and x.position.distance_to(Vector3(w.p.x, w.h + 1.1, w.p.y)) < .60:
			q[1] = Vector3(-q[1].x * .12, 1.0, -q[1].z * .12); koos.hp -= 1; w.deel["schrik"] = 1.0; g.sfx.speel("dreun0", x.position, 0, 1.5)
			if koos.hp <= 0: koos.st = ""; spel.stil.schrijf("koos"); koos.verslagen = true; g.rijder.schud = .2; zeg_los(w, "koos", "op"); spel.geluid_op("kerkklok", ding.koos.to_global(Vector3(1.9, 1, 1.6)), 10.0, .8)
			else: zeg_los(w, "koos", "auw" if koos.hp % 2 else "auw2")
		elif x.position.y < gr + .05: x.position.y = gr + .05; q[1] = Vector3.ZERO; x.rotation = Vector3(0, randf() * TAU, 0)      # hij blijft staan
# ------------------------------------------------------------------ Remco, en wat er in de kofferbak ligt
func _g_remco() -> void:
	if klus.get("st", "") == "terug": klus = {}; gras = 0; zeg(met, "remco", "goed", func(): euro(30.0, "Factuur: 'tuinadvies, 1x'"); _k_remco()); return
	if klus.get("st", "") == "kwijt": klus = {}; zeg(met, "remco", "stuk", _k_remco); return
	zeg(met, "remco", "hoi", func(): zeg(met, "remco", "kuch", _k_remco) if met else null)
func _k_remco() -> void:
	var l := []; for q in [["wie", "Waar kom je vandaan?"], ["jaren", "Hoe lang rook je al?"], ["pak", "Waarom draag je een pak?"]]: if not gehad.has(q[0]): l.append([q[1], func(): gehad[q[0]] = 1; zeg(met, "remco", q[0], _k_remco)])
	if klus.is_empty(): l.append(["Heb je werk voor me?", func(): zeg(met, "remco", "klus", func(): zeg(met, "remco", "klus2", _k_klus) if met else null)])
	l.append(["Doei", func(): zeg(met, "remco", "doei", _weg)]); kies(l)
func _k_klus() -> void: kies([["Eén zak gras (20 gram)", func(): _neem(20)], ["De hele kofferbak (4 kilo)", func(): _neem(4000)], ["Nee, dank je", func(): zeg(met, "remco", "doei", _weg)]])
func _neem(n: int) -> void:
	gras = n; var S = Wereld.Kaartdata.laad(); var p := _jp(); var best := Vector2.ZERO
	for i in 60: var a: Array = S.stoep(p + Vector2.from_angle(randf() * TAU) * randf_range(160.0, 330.0), spel.g.buurt.r); if a.size(): best = S._pd(a[0], a[1]); if best.distance_to(p) > 130.0: break
	klus = {"st": "heen", "doel": best, "agent": false, "t": 0.0}; if n > 28: zeg(met, "remco", "veel", _weg)
	else: _weg()
	g.rijder.zeg("Breng het gras naar het gele rondje op je kaart. Lopen of rijden, maakt niet uit.", 6.0)
func doel():
	if klus.get("st", "") == "heen": return Vector3(klus.doel.x, 0, klus.doel.y)
	if klus.get("st", "") == "terug" and Plek.P.has("remco"): return Vector3(plek("remco").x, 0, plek("remco").y)
	return null
func _klus(dt: float) -> void:
	if klus.get("st", "") != "heen": return
	klus.t += dt; var d: float = klus.doel.distance_to(_jp())
	if d < 3.0: spel.stil.schrijf("gras"); klus.st = "terug"; gras = 0; g.rijder.zeg("Een deur gaat op een kier. Een hand neemt het gras aan.\n\"Zeg maar tegen Remco dat zijn moeder belt.\" Ga terug naar de winkel.", 6.0); return
	if not klus.agent and klus.t > 14.0 and d < 220.0 and not g.verkeer.rijdt and g.jebbe.kan_iets() and spel.keuzes.is_empty() and randf() < dt * .06: klus.agent = true; roep_agent(_jp(), "stop")
# ------------------------------------------------------------------ politie, te voet
func _ziet(c: Vector2, p: Vector2) -> bool:
	var S = Wereld.Kaartdata.laad(); return S.zicht(Vector3(c.x, S.land(c.x - 6000.0, c.y) + 1.0, c.y), Vector3(p.x, g.jebbe.position.y + 1.0, p.y))
func _agentplek(p: Vector2) -> Vector2:
	## het liefst uit beeld en met niets ertussen. Achter een huizenrij beginnen heeft geen zin, daar loopt hij een kwartier omheen
	var S = Wereld.Kaartdata.laad()
	for i in 160:
		var c: Vector2 = p + Vector2.from_angle(randf() * TAU) * randf_range(16.0 if i < 90 else 9.0, 30.0); var v: Vector3 = g.wereld.duw_stil(Vector3(c.x, 0, c.y), .4); c = Vector2(v.x, v.z)
		if not S.ruw(c.x - 6000.0, c.y) in [0, 4] or i < 60 and g.cam.is_position_in_frustum(Vector3(c.x, g.jebbe.position.y + 1, c.y)): continue
		if i > 145 or _ziet(c, p): return c
	return Vector2.INF
func roep_agent(p: Vector2, waarvoor: String) -> void:
	if agent != null: return
	var plk := _agentplek(p)
	if plk == Vector2.INF: return
	var w = g.buurt._maak_loper("winston", randi() & 0xffff, ""); g.buurt._weg_kleding(w, Color(.02, .03, .09), 0.0, Color(.02, .025, .06)); w.p = plk; w.dir = (_jp() - plk).normalized(); w.h = Wereld.hoogte(Vector3(plk.x, g.jebbe.position.y + 1.0, plk.y)); w.deel["heet"] = "Agent"; w.deel["stuurt"] = _agent_loopt; w.vast = true; w.deel["vak"] = Vector2i(roundi(plk.x / 60.0), roundi(plk.y / 120.0)); w.deel["geen"] = true; g.buurt.lopers.append(w); g.buurt._houding(w, .016); _op(w, "politie"); agent = w; ag = {"st": "komt", "t": 0.0, "om": waarvoor, "naar": p}
func _agent_loopt(x, dt: float) -> void:
	_hoed(x); var naar: Vector2 = _jp() if ag.om != "meld" else ag.naar; var d: Vector2 = naar - x.p
	if ag.st == "komt" and d.length() > 1.7: _loop_doel(x, naar, 2.3 if d.length() > 6.0 else 1.5, dt)
	else: spel.straat.sta(x, dt, d)
func _loop_doel(x, doel: Vector2, snel: float, dt: float) -> void:
	## naar een plek lopen; komt hij niet vooruit, dan zoekt hij een weg eromheen
	var w: Array = x.deel.get("weg", []); while w.size() and x.p.distance_to(w[0]) < .4: w.pop_front()
	if w.size() and w[-1].distance_to(doel) > 5.0 and not x.deel.has("zoekt"): g.buurt.zoek.vraag(x, doel)
	var d: Vector2 = (w[0] if w.size() else doel) - x.p; var m: Array = x.deel.get("vast_m", [x.p, 0.0]); m[1] += dt
	if m[1] > 1.2: if m[0].distance_to(x.p) < .8 and not x.deel.has("zoekt"): x.deel.erase("weg"); g.buurt.zoek.vraag(x, doel)
	if m[1] > 1.2: m = [x.p, 0.0]
	x.deel["vast_m"] = m; _loop_naar(x, d.normalized(), snel, dt)
func _loop_naar(x, dr: Vector2, snel: float, dt: float) -> void:
	x.klok += dt; x.dir = x.dir.slerp(dr, 1.0 - exp(-dt * 5.0)).normalized() if x.dir.dot(dr) > -.95 else dr; x.v = move_toward(x.v, snel, dt * 3.0); var nu: Vector2 = g.buurt.stap(x.p, x.p + x.dir * x.v * dt)
	if nu.distance_to(x.p) < x.v * dt * .4: nu = g.buurt.stap(x.p, x.p + x.dir.orthogonal() * x.v * dt)      # langs de muur
	x.p = nu; x.h = Wereld.hoogte(Vector3(x.p.x, x.h + 1.0, x.p.y)); x.n.position = Vector3(x.p.x, x.h, x.p.y); x.n.rotation.y = atan2(-x.dir.x, -x.dir.y); g.buurt._houding(x, dt)
func _agent_na(dt: float) -> void:
	if agent == null: return
	if not is_instance_valid(agent.n) or not agent in g.buurt.lopers:
		if ag.st in ["praat", "komt"] and g.buurt.geweld_t > 0.0 and agent.p.distance_to(_jp()) < 6.0: politie_kent = true; g.rijder.zeg("Je hebt een agent neergeslagen.\nDe politie onthoudt gezichten. Die van jou staat nu op een lijst.", 6.0)
		agent = null; if met != null and ag.has("met"): _weg()
		return
	ag.t += dt; var naar: Vector2 = _jp() if ag.om != "meld" else ag.naar
	if ag.st == "komt" and agent.p.distance_to(naar) < 2.2:
		ag.st = "praat"
		if ag.om == "meld":
			zeg_los(agent, "agent", "meld"); ag.st = "klaar"; ag.t = 0.0; schuw["koos"] = klok + 240.0
			if hier.has("koos") and is_instance_valid(hier.koos.n): get_tree().create_timer(6.0).timeout.connect(_koos_mee)
		elif not g.jebbe.kan_iets() or g.verkeer.rijdt: ag.st = "komt"
		else: met = agent; ag["met"] = 1; gehad = {}; zeg(met, "agent", "ken" if politie_kent else "stop", _aanhouden if politie_kent else _k_agent)
	elif ag.st == "komt" and ag.om != "meld" and ag.t > float(ag.get("kijk", 14.0)) and not _ziet(agent.p, naar):      # hij komt er niet uit: opnieuw, van een kant waar het wel kan
		ag["kijk"] = ag.t + 8.0; var z := _agentplek(naar)
		if z != Vector2.INF: agent.p = z; agent.dir = (naar - z).normalized(); agent.v = 0.0; for k in ["weg", "vast_m"]: agent.deel.erase(k)
	elif ag.st == "komt" and (ag.t > 45.0 or agent.p.distance_to(naar) > 60.0): ag.st = "klaar"; ag.t = 0.0
	elif ag.st == "praat" and met != agent:
		ag.st = "klaar"; ag.t = 0.0
		if gras > 0: _gevlucht()
	elif ag.st == "klaar" and ag.t > 9.0 and not g.cam.is_position_in_frustum(Vector3(agent.p.x, agent.h + 1, agent.p.y)) or ag.st == "klaar" and ag.t > 40.0: g.buurt._weg(agent); agent = null
func _koos_mee() -> void:
	if hier.has("koos"): g.rijder.zeg("Opa Koos mag even mee. De klok blijft staan. Hij is te zwaar.", 5.0); g.buurt._weg(hier.koos); hier.erase("koos"); koos.st = ""
func _gevlucht() -> void:
	politie_kent = politie_kent or gras > 28; g.rijder.zeg("Je loopt weg. De agent schrijft iets op.\n%s" % ("Dat is verzet. Ze kennen je gezicht nu." if gras > 28 else "Het is maar twintig gram gazon. Hij laat het gaan."), 5.0)
func _k_agent() -> void: zeg(met, "agent", "wat", func(): kies([["Gras. Van een gazon", _eerlijk], ["Niks", _eerlijk], ["Neerslaan", _klap_agent]]))
func _eerlijk() -> void:
	if gras <= 28: zeg(met, "agent", "door", func(): _weg()); return
	zeg(met, "agent", "gras", func(): zeg(met, "agent", "boete", func(): kies([["Betalen (35 euro)", _boete], ["Verzetten", _aanhouden]])) if met else null)
func _boete() -> void: gras = 0; klus = {"st": "kwijt"}; euro(-minf(geld, 35.0), "Je betaalt. Het gras gaat mee als bewijs."); _weg()
func _klap_agent() -> void:
	var x = met; met = null; if x == null: return
	politie_kent = true; Geb.weg(x); var d: Dictionary = spel.geweld._deel(x); d["moed"] = 1.0; d.st = "vecht"; d.t = .4; x.deel["stuurt"] = spel.geweld._stuur; spel.geweld.strijd = 6.0; x.vast = false; ag.st = "vecht"; ag.t = 0.0; g.rijder.zeg("Hij doet zijn pet recht. Dit wordt vervelend.", 4.0)
func _aanhouden() -> void:
	if met == null: return
	zeg(met, "agent", "mee", func():
		_weg(); gras = 0; klus = {"st": "kwijt"} if klus.size() else {}; politie_kent = false; var p := plek("bureau") if Plek.P.has("bureau") else _jp(); if agent and is_instance_valid(agent.n): g.buurt._weg(agent); agent = null
		if spel.reis(Vector3(p.x, 0, p.y)): g.dag.uur = fposmod(g.dag.uur + 5.0, 24.0); euro(-minf(geld, 50.0), "Vijf uur later. Je hebt drie kopjes koffie gehad en een folder.\nZe hebben je laten gaan."))
# ------------------------------------------------------------------ De Zaad Ridder
func _g_ridder() -> void: zeg(met, "ridder", "hoi", _k_ridder)
func _k_ridder() -> void:
	var l := [["Een broodje, met alles (6 euro)", func(): _broodje()]]
	if not gehad.has("saus"): l.append(["Hoe maakt u de knoflooksaus?", func(): gehad["saus"] = 1; zeg(met, "ridder", "saus", _k_ridder)])
	else: l.append(["Ik hoorde iets over die saus", func(): zeg(met, "ridder", "vraag", func(): zeg(met, "ridder", "machine", _k_ridder) if met else null)])
	if not gehad.has("har"): l.append(["Waarom draagt u een harnas?", func(): gehad["har"] = 1; zeg(met, "ridder", "harnas", _k_ridder)])
	kies(l)
func _broodje() -> void:
	if geld < 6.0: g.rijder.zeg("Je hebt niet genoeg geld. De ridder klapt zijn vizier dicht.", 4.0); _weg(); return
	geld -= 6.0; zeg(met, "ridder", "op", func(): g.rijder.zeg("Het smaakt naar knoflook en een beetje naar staal.\nJe hebt nu %s." % _bedrag(geld), 5.0); _weg())
# ------------------------------------------------------------------ het kamp
func _auto_bij():
	var b = null; var a := 14.0
	for w in g.verkeer.wagens: if w.los and w != g.verkeer.rijdt and w.midden().distance_to(plek("hennie")) < a: a = w.midden().distance_to(plek("hennie")); b = w
	return b
func _g_hennie() -> void: zeg(met, "hennie", "hoi", _k_hennie)
func _k_hennie() -> void:
	var l := []; if not gehad.has("a"): l.append(["Ik heb een auto te koop", func(): gehad["a"] = 1; _verkoop()])
	if spel.binnen.tvs > 0: l.append(["Een televisie, 45 euro (je hebt er %d)" % spel.binnen.tvs, func(): spel.binnen.tvs -= 1; spel.binnen._bewaar(); euro(45.0, "Hennie zet hem naast de andere elf."); _k_hennie()])
	kies(l)
func _verkoop() -> void:
	var a = _auto_bij(); if a == null: zeg(met, "hennie", "geen", _k_hennie); return
	var sch: float = clampf(float(a.get("schade") if a.get("schade") != null else 0.0), 0.0, 1.0); var p := roundf(lerpf(260.0, 25.0, sch))
	zeg(met, "hennie", "auto", func():
		if hier.has("bonita"): zeg_los(hier.bonita, "bonita", "ja")
		zeg(met, "hennie", "prijs" if sch < .6 else "stuk", func(): kies([["Verkopen voor %s" % _bedrag(p), func(): _weg_auto(a); euro(p, "Hennie telt het geld twee keer. Voor de zekerheid."); _weg()], ["Toch niet", func(): _weg()]])) if met else null)
func _weg_auto(a) -> void: if a in g.verkeer.wagens: g.verkeer.wagens.erase(a); if is_instance_valid(a.n): a.n.queue_free()
func _g_bonita() -> void: zeg(met, "bonita", "koffie", _weg)
func _g_sjonnie() -> void:
	zeg(met, "sjonnie", "hoi", func():
		if koper <= 0: zeg(met, "sjonnie", "geen", _weg)
		else: zeg(met, "sjonnie", "koper", func(): kies([["Verkopen (%d stukken, %s)" % [koper, _bedrag(koper * 40.0)], func(): var b := koper * 40.0; koper = 0; euro(b, "Contant. Het ruikt naar metaal."); _weg()]])))
var zaag := 0.0; var storing := 0.0
func _zagen(dt: float) -> void:
	storing = maxf(0.0, storing - dt)
	if zaag <= 0.0: return
	zaag -= dt; if plek("rail").distance_to(_jp()) > 3.2 or not g.jebbe.kan_iets(): zaag = 0.0; g.rijder.zeg("Je stopt met zagen.", 2.0); return
	if fmod(zaag, .45) < dt: g.sfx.speel("metaal", g.jebbe.position, -6, 2.0 + randf() * .4)
	if zaag <= 0.0:
		koper += 1; storing = 180.0; spel.meld("figuur", {"a": "storing"}); storing_om(); if randf() < .4: roep_agent(_jp(), "stop")
func storing_om() -> void: g.rijder.zeg("Omroep: \"Dames en heren, er rijden geen treinen door koperdiefstal.\nEr rijden ook geen bussen. Dat had er niks mee te maken.\"", 7.0)
# ------------------------------------------------------------------ het bos
func _g_bosman() -> void: zeg(met, "bosman", "hoi", func(): zeg(met, "bosman", "bod", _k_bos) if met else null)
func _k_bos() -> void: kies([["Vooruit. Eén keer", func(): sokken_geroken += 1; zeg(met, "bosman", "ja", func(): euro(10.0, "Hij schrijft iets in een schriftje."); schuw["bosman"] = klok + 200.0; _weg())], ["Nee", func(): zeg(met, "bosman", "nee", _weg)], ["Een klap geven", func(): zeg(met, "bosman", "klap", func(): var x = met; _weg(); if x and x in g.buurt.lopers: x.vast = false; x.deel.erase("stuurt"); spel.scheet._vlucht(x, _jp(), 1); schuw["bosman"] = klok + 400.0)], ["De politie bellen", func(): zeg(met, "bosman", "politie", _weg)]])
# ------------------------------------------------------------------ het Superdom
func _g_jordy() -> void: spel.race.gesprek()
func _g_docent() -> void: zeg(met, "docent", "hoi", _k_school)
func _k_school() -> void:
	var l := [["Waar is lokaal Geel 2.14?", func(): zeg(met, "docent", "waar", _k_school)]]; if lessen < 3: l.append(["Een les volgen (%d van 3)" % (lessen + 1), _les])
	else: l.append(["Mijn diploma ophalen", func(): zeg(met, "docent", "diploma", func(): g.rijder.zeg("Je hebt nu een diploma. Er staat 'Naam: zie achterkant' op.\nDe achterkant is leeg.", 6.0); lessen = 0; _weg())])
	kies(l)
func _les() -> void: lessen += 1; g.dag.uur = fposmod(g.dag.uur + 1.0, 24.0); zeg(met, "docent", "les%d" % lessen, func(): zeg(met, "docent", "vraag", _k_school) if met else null)
# ------------------------------------------------------------------ mannen met een pet
func _petten(dt: float) -> void:
	if pet != null:
		if not is_instance_valid(pet.n) or not pet in g.buurt.lopers: pet = null; pet_t = 60.0; if gehad.has("pet"): _weg()
		return
	pet_t -= dt; if pet_t > 0.0 or met != null or spel.keuzes.size() or g.verkeer.rijdt or not g.jebbe.kan_iets() or koos.st == "vecht" or g.buurt.geweld_t > 0.0 or agent != null: return
	pet_t = 4.0
	for x in g.buurt.lopers:
		if x.vast or x.af > 11.0 or not x.mens.naam in ["henk", "mehmet", "daan", "kees", "winston", "bram"] or x.deel.has("leven") or x.soort != "" or not spel.straat.vrij(x): continue
		pet = x; pet_t = randf_range(70.0, 150.0); pet_st = {"st": "komt", "t": 0.0, "k": ["bak", "stoep", "lucht"][randi() % 3]}; x.deel["heet"] = "Man met pet"; g.net.mensen.neem(x); _op(x, "pet"); x.deel["stuurt"] = _pet_loopt; return
func _pet_loopt(x, dt: float) -> void:
	_hoed(x); pet_st.t += dt; var d: Vector2 = _jp() - x.p; x.deel["let_op"] = g.jebbe.position + Vector3(0, 1.6, 0)
	if pet_st.st == "komt":
		if d.length() < 1.8:
			pet_st.st = "praat"; pet_st.t = 0.0
			if met == null and spel.keuzes.is_empty() and g.jebbe.kan_iets(): met = x; gehad = {"pet": 1}; zeg(x, "pet", pet_st.k, _k_pet if pet_st.k != "bak" else func(): zeg(met, "pet", "bak2", _k_pet) if met else null)
		elif pet_st.t > 14.0: _pet_klaar(x)
		else: _loop_doel(x, x.p + d, 1.7, dt)
		return
	spel.straat.sta(x, dt, d)
	if pet_st.st == "praat" and met != x: zeg_los(x, "pet", "weg"); _pet_klaar(x)
func _pet_klaar(x) -> void: x.deel.erase("stuurt"); x.deel.erase("let_op"); Geb.weg(x); x.stil = 0.0; x.deel["jij_na"] = spel.straat.klok + 60.0; x.deel["hoedt"] = true; pet = null; wees.append(x)
var wees: Array = []
func _k_pet() -> void: kies([["Sorry", func(): zeg(met, "pet", "sorry", _pet_uit)], ["Mooie bakken", func(): zeg(met, "pet", "mooi", func(): g.rijder.zeg("Je krijgt een stekje van een geranium. Je hebt geen bak.", 4.0); _pet_uit())], ["Welke bakken?", func(): zeg(met, "pet", "welk", _k_pet)], ["Hem een duw geven", func(): zeg(met, "pet", "duw", func(): var x = met; met = null; if x: _pet_klaar(x); x.deel["gw_"] = 1; var d: Dictionary = spel.geweld._deel(x); d["moed"] = 1.0; d.st = "vecht"; d.t = .5; x.deel["stuurt"] = spel.geweld._stuur; spel.geweld.strijd = 6.0)]])
func _pet_uit() -> void: var x = met; met = null; gehad = {}; if x: _pet_klaar(x)
func laat(_dt: float) -> void:
	## pet blijft op als hij weer gewoon loopt
	for x in wees.duplicate():
		if not is_instance_valid(x.n) or not x in g.buurt.lopers: wees.erase(x)
		else: _hoed(x)
	if agent and is_instance_valid(agent.n) and agent in g.buurt.lopers: _hoed(agent)
func gebeurt(d: Dictionary, wie_: int) -> void: if str(d.get("a", "")) == "storing" and wie_ != spel.ik(): storing = 180.0; if stad(): storing_om()
