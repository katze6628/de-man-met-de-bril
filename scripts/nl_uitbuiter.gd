extends Node
## De Uitbuiter van Kampfen: gevel aan de kade en drie zalen erachter. Een donkere bar, een bruine eetkamer en een lichte zaal, met daarnaast de keuken.
## Het interieur staat vast op Pl.UO en blijft staan: de dienst van Juan, de filmpjes en de vaste gasten spelen zich daar af. Maten: meters vanaf Pl.UO, zoals in het oude pand.
const Bw := preload("res://scripts/nl_bouw.gd"); const Inb := preload("res://scripts/nl_inboedel.gd"); const Pl := preload("res://scripts/nl_plekken.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const Stem := preload("res://scripts/nl_stem.gd"); const T := preload("res://scripts/nl_figurentekst.gd")
const X := Vector3.RIGHT; const Y := Vector3.UP; const Z := Vector3.BACK
const TEGEL := Vector2i(260, 0); const H := 3.3; const HL := 4.7      # de lichte zaal is hoger
const DRANK := ["Je krijgt een glas. Er zit iets in dat op bier lijkt.", "Het is het achttiende bier van de kaart. De andere zeventien zijn ook dit bier.", "Er drijft een kurk in. Er hoort geen kurk in bier.", "Lekker. Dat had niemand verwacht, de barman ook niet."]
var g; var spel; var n: Node3D; var gevel: Node3D; var vak; var bezig := false; var teken_t := 0.0; var barman = null; var gasten: Array = []; var straks_t := 0.0; var straks := Callable(); var gedronken := 0
func start(m, s) -> void: g = m; spel = s; _bouw()
static func in_zaal(p: Vector3) -> bool: var q := p - Pl.UO; return q.x > 15.0 and q.x < 31.0 and q.z > -15.0 and q.z < 17.0
func binnen() -> bool: return in_zaal(g.jebbe.position)
func na(dt: float) -> void:
	if straks.is_valid(): straks_t -= dt; if straks_t <= 0.0: var f := straks; straks = Callable(); f.call()
	teken_t -= dt
	if teken_t > 0.0: return
	teken_t = .6; var d: float = Vector2(g.jebbe.position.x - Pl.UGEVEL.x, g.jebbe.position.z - Pl.UGEVEL.z).length()
	if gevel == null and d < 230.0 and g.wereld.vakken.has(Vector2i(roundi(Pl.UGEVEL.x / 60.0), roundi(Pl.UGEVEL.z / 120.0))): _gevel()
	elif gevel != null and d > 280.0: gevel.queue_free(); gevel = null
	n.visible = binnen() or spel.film.bezig or (g.cam.global_position - Pl.UO).length() < 60.0
func wat() -> Array:
	if bezig or not spel.keuzes.is_empty() or not g.jebbe.kan_iets() or g.verkeer.rijdt: return []
	var p: Vector3 = g.jebbe.position
	if Vector2(p.x - Pl.DEUR.x, p.z - Pl.DEUR.z).length() < 1.9: return ["ub_in", "E   De Uitbuiter van Kampfen"]
	if not binnen(): return []
	var q := p - Pl.UO
	if Vector2(q.x - 18.6, q.z - 15.6).length() < 1.4: return ["ub_uit", "E   naar buiten"]
	if q.x > 19.6 and q.x < 22.0 and q.z > 6.4 and q.z < 13.8: return ["ub_bar", "E   iets bestellen"]
	return []
func doe(k: String) -> void:
	match k:
		"ub_in": _stap(Pl.UIN, 0.0)
		"ub_uit": _stap(Vector3(Pl.DEUR.x, Wereld.hoogte(Pl.DEUR), Pl.DEUR.z), atan2(-Pl.UN.x, -Pl.UN.y))
		"ub_bar": _zeg("hoi", func(): spel._kies([["Een biertje (3 euro)", _bier], ["Wat eten we?", func(): _zeg("eten")], ["Waarom is het hier zo donker?", func(): _zeg("donker")], ["Laat maar", func(): _zeg("doei")]], "De barman", 20.0))
func _stap(naar: Vector3, yaw: float) -> void:
	var B = spel.binnen; if bezig or B.bezig: return
	bezig = true; g.sfx.speel("bel_deur", g.jebbe.position, -8)
	B._doek(1.0, func(): g.wereld.tik(naar, true); g.jebbe.plaats(naar, yaw); g.cy = yaw; g.vorig_p = Vector3.INF; g.sfx.speel("deur", naar, -5); bezig = false; teken_t = 0.0; n.visible = true)
func _zeg(k: String, daarna := Callable()) -> void:
	var s_ := "fg_bar_" + k; var L := 2.4
	if barman: var s = Stem.st(s_); L = s.get_length() if s else 2.4; Stem.speel(s_, barman, 1.6, 2.0)
	g.rijder.zeg("De barman: \"%s\"" % spel.verhaal._breek(T.R.bar[k]), L + 1.2); straks_t = L + .2; straks = daarna
func _bier() -> void:
	var F = spel.figuren
	if F.geld < 3.0: _zeg("geld"); return
	F.euro(-3.0, DRANK[gedronken % DRANK.size()]); gedronken += 1; spel.geluid_op("tik", g.jebbe.position + Vector3(0, 1, 0), -4.0, 1.5)
# ------------------------------------------------------------------ bouwen
func _dicht(a: Vector3, e: Vector3) -> void:
	var B = Wereld.Kaartdata.laad(); var m := (a + e) * .5 + Pl.UO; B._zet_in(vak, TEGEL, B._o(m.x - B.OX, m.z, 1.0, 0.0, (e.x - a.x) * .5, (e.z - a.z) * .5, -1.0, e.y, 0))
func _licht(p: Vector3, e: float, r: float, k := Color(1, .74, .46), sch := false) -> void: Inb._lamp({"n": n}, p, e, r, k, sch)
func _t(t: String, p: Vector3, yaw: float, maat: int, k: Color, licht := false) -> void: Inb._tekst({"n": n}, t, p, yaw, maat, k, licht)
func _bouw() -> void:
	Pl._stof(); n = Node3D.new(); n.name = "uitbuiter_kampfen"; g.add_child(n); n.position = Pl.UO; vak = Wereld.Kaartdata.Vak.new(); vak.een = 0
	var b = Bw.Bouw.new(); var m := {"wit": Inb._m("ub_wit", Color(.74, .72, .66), .85), "room": Inb._m("ub_room", Color(.60, .54, .42), .85), "eik": Inb._m("ub_eik", Color(.115, .052, .024), .42), "balk": Inb._m("ub_balk", Color(.052, .030, .018), .7), "plank": Inb._m("ub_plank", Color(.20, .085, .030), .55), "blad": Inb._m("ub_blad", Color(.27, .125, .045), .22), "leer": Inb._m("ub_leer", Color(.20, .018, .016), .38), "koper": Inb._m("ub_koper", Color(.55, .22, .08), .25, 0.0, .9), "goud": Inb._m("ub_goud", Color(.50, .33, .10), .3, 0.0, .85), "vlam": Inb._m("ub_vlam", Color(1, .66, .28), .5, 3.2), "zw": Inb._m("ub_zw", Color(.018, .018, .02), .45), "gord": Inb._m("ub_gord", Color(.016, .017, .022), .95), "mint": Inb._m("ub_mint", Color(.30, .42, .34), .35), "roze": Inb._m("ub_roze", Color(.42, .17, .13), .8), "buis": Inb._m("ub_buis", Color(.70, .69, .66), .5), "steen": Inb._m("ub_steen", Color(.085, .070, .060), .75), "voeg": Inb._m("ub_voeg", Color(.045, .038, .034), .9), "beton": Inb._m("ub_beton", Color(.34, .33, .30), .6), "tegel": Inb._m("ub_tegel", Color(.70, .70, .66), .2), "groen": Inb._m("ub_blad2", Color(.030, .11, .028), .6), "kleed": Inb._m("ub_kleed", Color(.24, .045, .04), .95), "glas": "helder"}
	_schil(b, m); _keuken(b, m); _bar(b, m); _eetkamer(b, m); _licht_zaal(b, m)
	var x := MeshInstance3D.new(); x.mesh = b.klaar(); n.add_child(x); x.name = "zaal"; Wereld.Kaartdata.laad().va[TEGEL] = vak
func _schil(b, m: Dictionary) -> void:
	var W: Callable = func(k: String, o: Vector3, u: Vector3, br: float, h: float, ga: Array, nn: Vector3): Pl._wand(b, k, o, u, br, h, ga, nn)
	# buitenmuren van de zaal, de lichte zaal is hoger
	W.call(m.wit, Vector3(16.2, 0, -14), Z, 9.5, HL, [], X); W.call(m.room, Vector3(16.2, 0, -4.5), Z, 10.1, H, [], X); W.call(m.room, Vector3(16.2, 0, 5.6), Z, 10.4, H, [], X)
	W.call(m.wit, Vector3(16.2, 0, -13.8), X, 8.3, HL, [], Z); W.call(m.room, Vector3(16.2, 0, 15.9), X, 8.3, H, [[1.75, 0.0, 1.3, 2.35]], -Z)
	var mg := [[.8, .0, 1.05, 2.15], [11.2, .0, 1.3, 2.15], [15.0, 1.02, 3.4, 1.15]]      # deur wc, keukendeur, luik
	W.call(m.wit, Vector3(24.5, 0, -14), Z, 9.5, HL, [mg[0]], -X); W.call(m.room, Vector3(24.5, 0, -4.5), Z, 20.4, H, [[1.7, 0.0, 1.3, 2.15], [5.5, 1.02, 3.4, 1.15]], -X); W.call("zk_wit", Vector3(24.7, 0, -14), Z, 20.0, H, mg, X)
	for q in mg:
		for s in [0.0, q[2]]: b.doos(m.eik, Vector3(24.6, q[1] + q[3] * .5, -14 + q[0] + s), Vector3(.26, q[3], .07))
		b.doos(m.eik, Vector3(24.6, q[1] + q[3], -14 + q[0] + q[2] * .5), Vector3(.26, .08, q[2] + .07))
	# vloeren en plafonds
	b.vlak(m.beton, Vector3(16.1, .01, -4.5), Vector3(24.6, .01, -4.5), Vector3(24.6, .01, -13.9), Vector3(16.1, .01, -13.9), Y); b.vlak(m.plank, Vector3(16.1, .01, 5.6), Vector3(24.6, .01, 5.6), Vector3(24.6, .01, -4.5), Vector3(16.1, .01, -4.5), Y); b.vlak(m.voeg, Vector3(16.1, .01, 16), Vector3(24.6, .01, 16), Vector3(24.6, .01, 5.6), Vector3(16.1, .01, 5.6), Y)
	for i in 17: b.doos(m.balk, Vector3(20.35, .012, -4.2 + i * .58), Vector3(8.4, .003, .012))
	for i in 34: for j in 52:      # klinkervloer in de bar
		if (i + j) % 2 == 0: b.doos(m.steen, Vector3(16.32 + i * .245, .013, 5.72 + j * .197), Vector3(.235, .008, .187))
	b.vlak(m.wit, Vector3(16.1, HL, -4.5), Vector3(24.6, HL, -4.5), Vector3(24.6, HL, -13.9), Vector3(16.1, HL, -13.9), -Y); b.vlak(m.wit, Vector3(16.1, H, 5.6), Vector3(24.6, H, 5.6), Vector3(24.6, H, -4.5), Vector3(16.1, H, -4.5), -Y); b.vlak(m.plank, Vector3(16.1, H, 16), Vector3(24.6, H, 16), Vector3(24.6, H, 5.6), Vector3(16.1, H, 5.6), -Y)
	b.doos(m.wit, Vector3(20.35, (H + HL) * .5, -4.45), Vector3(8.4, HL - H, .12))
	# doorgangen tussen de zalen: een brede opening met een balk erboven
	for z in [-4.5, 5.6]:
		for q in [[16.2, 17.9], [22.7, 24.5]]: b.doos(m.room, Vector3((q[0] + q[1]) * .5, H * .5, z), Vector3(q[1] - q[0], H, .22)); _dicht(Vector3(q[0], 0, z - .11), Vector3(q[1], H, z + .11))
		b.doos(m.balk, Vector3(20.3, H - .35, z), Vector3(5.0, .34, .30)); for x in [17.95, 22.65]: b.doos(m.balk, Vector3(x, 1.5, z), Vector3(.16, 3.0, .28))
	# stevig
	for q in [[15.9, 16.2, -14.2, 16.2], [29.75, 30.1, -14.2, 6.2], [15.9, 30.1, -14.2, -13.75], [15.9, 17.9, 15.85, 16.2], [19.35, 24.8, 15.85, 16.2], [17.8, 19.4, 16.1, 16.4], [24.45, 24.7, -14.2, -13.2], [24.45, 24.7, -12.15, -2.8], [24.45, 24.7, -1.5, 1.0], [24.45, 24.7, 4.4, 16.2], [24.5, 30.1, 5.75, 6.1], [24.5, 30.1, -11.1, -10.95]]: _dicht(Vector3(q[0], 0, q[2]), Vector3(q[1], HL, q[3]))
	# dichte schil eromheen: de binnenwanden zijn vlakken en laten de zon anders gewoon door
	b.doos(m.zw, Vector3(23.0, HL + .25, 1.0), Vector3(15.0, .3, 31.0)); b.doos(m.zw, Vector3(15.85, HL * .5, 1.0), Vector3(.3, HL + .4, 31.0)); b.doos(m.zw, Vector3(23.0, HL * .5, -14.25), Vector3(15.0, HL + .4, .3)); b.doos(m.zw, Vector3(23.0, HL * .5, 16.35), Vector3(15.0, HL + .4, .3)); b.doos(m.zw, Vector3(30.15, HL * .5, 1.0), Vector3(.3, HL + .4, 31.0)); b.doos(m.zw, Vector3(23.0, -.1, 1.0), Vector3(15.0, .12, 31.0))
	# de deur naar buiten: witte dubbele deur met glas en een boog
	for s in [-1.0, 1.0]: b.doos("wit", Vector3(18.6 + s * .33, 1.12, 15.93), Vector3(.62, 2.24, .05)); b.doos("glas", Vector3(18.6 + s * .33, 1.45, 15.895), Vector3(.44, 1.35, .02)); b.rond(m.goud, Vector3(18.6 + s * .07, 1.05, 15.90), Vector3(18.6 + s * .07, 1.05, 15.84), .02, .02, 8)
	b.doos("rubber", Vector3(18.6, .02, 15.1), Vector3(1.3, .03, .9)); _t("UIT\n(mag altijd)", Vector3(18.6, 2.55, 15.88), PI, 60, Color(.9, .85, .7))
func _keuken(b, m: Dictionary) -> void:
	for q in [[Vector3(24.7, 0, 5.8), X, -Z], [Vector3(24.7, 0, -13.8), X, Z], [Vector3(24.7, 0, -11.08), X, -Z], [Vector3(24.7, 0, -10.96), X, Z]]: Pl._wand(b, "zk_wit", q[0], q[1], 5.1, H, [], q[2])
	Pl._wand(b, "zk_wit", Vector3(29.8, 0, -14), Z, 20.0, H, [], -X); b.vlak("zk_keuken", Vector3(24.6, .015, 5.9), Vector3(29.9, .015, 5.9), Vector3(29.9, .015, -13.9), Vector3(24.6, .015, -13.9), Y); b.vlak("zk_plafond", Vector3(24.6, H, 5.9), Vector3(29.9, H, 5.9), Vector3(29.9, H, -13.9), Vector3(24.6, H, -13.9), -Y)
	b.doos("zk_rvs", Vector3(24.6, .99, 2.7), Vector3(.80, .06, 3.5)); b.doos("zk_rvs", Vector3(29.35, .45, -2.0), Vector3(.8, .9, 7.0)); b.doos("zwart", Vector3(29.35, .93, -3.4), Vector3(.7, .05, 1.8)); b.doos("zk_rvs", Vector3(29.4, 2.45, -3.4), Vector3(.9, .5, 2.2)); b.doos("zk_rvs", Vector3(29.3, 1.0, 3.9), Vector3(.9, 2.0, 1.4))
	for i in 3: b.rond("zk_rvs", Vector3(29.35, .955, -4.0 + i * .6), Vector3(29.35, 1.12, -4.0 + i * .6), .16, .17, 18)
	for i in 5: b.doos("hout", Vector3(29.6, 1.75, -.6 + i * .3), Vector3(.25, .22 + i % 2 * .1, .10))
	b.rond("wit", Vector3(28.6, 0, -12.5), Vector3(28.6, .40, -12.5), .15, .21, 18); b.ring("wit", Vector3(28.6, .42, -12.5), Y, .19, .035); b.doos("wit", Vector3(29.35, .75, -12.5), Vector3(.2, .4, .45)); b.rond("zk_bruin", Vector3(28.6, .30, -12.5), Vector3(28.6, .36, -12.5), .17, .17, 18)
	for q in [[24.2, 25.0, 1.0, 4.4, 1.02], [28.9, 29.8, -5.5, 1.5, .95], [28.8, 29.8, 3.2, 4.6, 2.0], [28.35, 29.6, -12.8, -12.2, .9]]: _dicht(Vector3(q[0], 0, q[2]), Vector3(q[1], q[4], q[3]))
	_licht(Vector3(27.2, 3.0, 2.0), 1.5, 7.5, Color(.93, .97, 1.0)); _licht(Vector3(27.2, 3.0, -4.6), 1.5, 7.5, Color(.93, .97, 1.0)); _licht(Vector3(27.5, 2.6, -12.6), 1.0, 4.0, Color(.92, .96, 1.0))
func _fles(b, p: Vector3, i: int, m: Dictionary) -> void:
	var k: String = [Inb._m("ub_f0", Color(.02, .055, .02), .15), Inb._m("ub_f1", Color(.10, .035, .008), .15), Inb._m("ub_f2", Color(.28, .18, .04), .15), Inb._m("ub_f3", Color(.012, .014, .02), .15), Inb._m("ub_f4", Color(.36, .36, .32), .1)][absi(hash(i * 7919)) % 5]; var h := .22 + .05 * float(absi(hash(i * 31)) % 3)
	b.rond(k, p, p + Y * h * .68, .036, .036, 8); b.rond(k, p + Y * h * .68, p + Y * h, .034, .012, 8); b.doos([m.wit, m.goud, m.leer][absi(hash(i * 13)) % 3], p + Vector3(0, h * .34, 0), Vector3(.045, h * .26, .076))
func _bar(b, m: Dictionary) -> void:
	# donkere balken
	for i in 6: b.doos(m.balk, Vector3(20.35, H - .13, 6.6 + i * 1.75), Vector3(8.4, .26, .24))
	b.doos(m.balk, Vector3(19.4, H - .30, 10.8), Vector3(.28, .28, 10.2))
	# de toog: lang, met een rond uiteinde, en een voetstang van koper
	for i in 12: b.doos(m.eik, Vector3(22.36, .52, 6.55 + i * .62), Vector3(.10, 1.0, .58)); b.doos(m.balk, Vector3(22.30, .52, 6.55 + i * .62), Vector3(.03, .72, .42))
	b.doos(m.blad, Vector3(22.55, 1.08, 9.9), Vector3(.86, .075, 7.6)); b.rond(m.blad, Vector3(22.55, 1.042, 13.7), Vector3(22.55, 1.117, 13.7), .43, .43, 30); b.rond(m.eik, Vector3(22.55, 0, 13.6), Vector3(22.55, 1.04, 13.6), .30, .30, 24); b.doos(m.blad, Vector3(22.11, 1.05, 9.9), Vector3(.05, .11, 7.6))
	b.rond(m.koper, Vector3(22.05, .20, 6.2), Vector3(22.05, .20, 13.6), .022, .022, 10)
	# krukken met rood leer
	for i in 9:
		var p := Vector3(21.42, 0, 6.6 + i * .84); b.rond(m.leer, p + Y * .74, p + Y * .81, .20, .19, 20); b.rond(m.eik, p + Y * .70, p + Y * .74, .19, .20, 20); b.ring(m.eik, p + Y * .30, Y, .17, .013, 18, 6)
		for k in 4: var a := k * TAU / 4 + .7; b.rond(m.eik, p + Vector3(cos(a) * .13, .72, sin(a) * .13), p + Vector3(cos(a) * .22, 0, sin(a) * .22), .016, .015, 6)
	# achterwand met flessen, spiegel en taps
	b.doos(m.eik, Vector3(24.25, .50, 9.9), Vector3(.45, 1.0, 7.8)); b.doos(m.blad, Vector3(24.22, 1.02, 9.9), Vector3(.52, .05, 7.9)); b.doos(m.balk, Vector3(24.44, 2.05, 9.9), Vector3(.06, 2.1, 7.8)); b.doos(m.eik, Vector3(24.30, 3.02, 9.9), Vector3(.42, .20, 8.0)); b.doos(m.eik, Vector3(24.22, 2.88, 9.9), Vector3(.30, .10, 8.1))
	for i in 5: b.doos(m.eik, Vector3(24.30, 1.95, 6.05 + i * 1.93), Vector3(.30, 1.9, .10))
	var nr := 0
	for v in 3:
		b.doos(m.eik, Vector3(24.30, 1.42 + v * .47, 9.9), Vector3(.28, .035, 7.7))
		for i in 58: if i % 15 > 0: nr += 1; if absi(hash(nr)) % 9 > 0: _fles(b, Vector3(24.27 + .04 * float(i % 2), 1.44 + v * .47, 6.13 + i * .129), nr, m)
	for i in 30: b.rond("helder", Vector3(24.12, 1.05, 6.4 + i * .11), Vector3(24.12, 1.17, 6.4 + i * .11), .026, .034, 8, false)
	b.doos(m.koper, Vector3(24.10, 1.33, 11.6), Vector3(.10, .52, 1.9)); for i in 9: b.rond(m.goud, Vector3(24.03, 1.42, 10.8 + i * .2), Vector3(23.93, 1.42, 10.8 + i * .2), .014, .014, 8); b.rond(m.eik, Vector3(23.95, 1.42, 10.8 + i * .2), Vector3(23.92, 1.58, 10.8 + i * .2), .013, .020, 8)
	b.rond(m.goud, Vector3(22.75, 1.11, 8.2), Vector3(22.75, 1.52, 8.2), .05, .045, 14); b.doos(m.goud, Vector3(22.75, 1.52, 8.2), Vector3(.09, .09, .74)); for i in 4: b.rond(m.goud, Vector3(22.75, 1.50, 7.95 + i * .17), Vector3(22.86, 1.38, 7.95 + i * .17), .012, .012, 7); b.rond(m.zw, Vector3(22.75, 1.56, 7.95 + i * .17), Vector3(22.75, 1.72, 7.95 + i * .17), .012, .02, 8)
	for i in 4: b.rond("helder", Vector3(22.5, 1.12, 7.2 + i * 1.7), Vector3(22.5, 1.23, 7.2 + i * 1.7), .04, .045, 12, false); b.rond(m.vlam, Vector3(22.5, 1.13, 7.2 + i * 1.7), Vector3(22.5, 1.17, 7.2 + i * 1.7), .014, .004, 8)
	# olielampen per twee aan een ijzeren stang
	for i in 4:
		var p := Vector3(22.2, 2.05, 7.2 + i * 1.85); b.rond(m.zw, Vector3(22.2, 2.35, p.z), Vector3(22.2, H, p.z), .016, .016, 8); b.rond(m.zw, p + Vector3(0, .30, -.22), p + Vector3(0, .30, .22), .013, .013, 8)
		for s in [-1.0, 1.0]: var o := p + Vector3(0, 0, s * .22); b.rond(m.zw, o + Y * .30, o + Y * .06, .008, .008, 6); b.rond(m.goud, o + Y * -.10, o + Y * .02, .065, .05, 16); b.rond("helder", o + Y * .02, o + Y * .15, .045, .055, 14, false); b.rond("helder", o + Y * .15, o + Y * .30, .055, .028, 14, false); b.rond(m.vlam, o + Y * .04, o + Y * .14, .022, .006, 9)
		_licht(p + Vector3(-.1, .1, 0), .95, 4.2, Color(1, .62, .30), i == 1)
	# televisie, tafeltjes langs de muur en een opgezette kop. Niemand weet van wat
	b.doos(m.zw, Vector3(24.18, 2.25, 13.2), Vector3(.06, .52, .86)); b.doos(Inb._m("ub_tv", Color(.03, .25, .55), .4, 1.6), Vector3(24.145, 2.25, 13.2), Vector3(.01, .46, .80)); _t("VANDAAG\nNIETS", Vector3(24.13, 2.25, 13.2), -PI / 2, 60, Color(1, 1, 1), true)
	for z in [8.0, 10.6, 13.2]:
		b.rond(m.blad, Vector3(17.0, .74, z), Vector3(17.0, .78, z), .36, .36, 24); b.rond(m.zw, Vector3(17.0, .02, z), Vector3(17.0, .74, z), .04, .03, 10); b.rond(m.zw, Vector3(17.0, 0, z), Vector3(17.0, .03, z), .24, .22, 18); _dicht(Vector3(16.75, 0, z - .28), Vector3(17.28, .78, z + .28))
		for s in [-1.0, 1.0]: _stoel(b, Vector3(17.05, 0, z + s * .66), PI if s < 0 else 0.0, m.eik, m.leer)
	var kop := Vector3(16.35, 2.45, 11.9); b.rond(m.eik, kop, kop + X * .05, .26, .26, 24); b.rond(m.wit, kop + X * .05, kop + Vector3(.42, .03, 0), .17, .10, 16); b.rond(m.wit, kop + Vector3(.42, .03, 0), kop + Vector3(.62, -.05, 0), .10, .055, 14); for s in [-1.0, 1.0]: b.rond(m.zw, kop + Vector3(.36, .10, s * .09), kop + Vector3(.38, .11, s * .10), .022, .015, 9); b.buig(m.room, [kop + Vector3(.22, .12, s * .10), kop + Vector3(.16, .30, s * .22), kop + Vector3(.30, .44, s * .24)], .022, 7)
	_t("Onze vorige gast.\nHij wilde ook alleen even kijken.", kop + Vector3(.02, -.42, 0), PI / 2, 38, Color(.85, .76, .55)); _t("NIET LEUNEN.\nDE BAR LEUNT AL.", Vector3(24.05, 2.93, 9.9), -PI / 2, 60, Color(.82, .62, .28)); _t("18 BIEREN VAN HET VAT\nhet vat is van iemand anders", Vector3(16.23, 1.95, 7.0), PI / 2, 60, Color(.10, .05, .03))
	_dicht(Vector3(22.1, 0, 6.1), Vector3(23.0, 1.1, 14.05)); _dicht(Vector3(24.0, 0, 5.9), Vector3(24.5, 1.1, 13.9)); _licht(Vector3(20.2, 2.5, 13.4), 1.5, 8.0, Color(1, .82, .62)); _licht(Vector3(20.0, 2.5, 8.2), 1.5, 8.0, Color(1, .82, .62)); _licht(Vector3(18.4, 2.7, 13.6), 1.1, 5.0); _licht(Vector3(17.6, 2.7, 8.6), 1.0, 4.6)
func _stoel(b, p: Vector3, yaw: float, hout: String, zit: String) -> void:
	## caféstoel met armleuningen en een ronde rug. De leuning zit aan de +z-kant
	var B_ := Basis(Y, yaw); b.rond(zit, p + Y * .44, p + Y * .48, .21, .20, 18); b.rond(hout, p + Y * .41, p + Y * .44, .21, .215, 18)
	for s in [-1.0, 1.0]: for q in [-1.0, 1.0]: b.rond(hout, p + B_ * Vector3(s * .16, .42, q * .15), p + B_ * Vector3(s * .20, 0, q * .20), .017, .015, 6)
	var l := []; for i in 9: var a := PI * i / 8.0; l.append(p + B_ * Vector3(cos(a) * .24, .70 + .06 * sin(a), sin(a) * .22 - .02))
	b.buig(hout, l, .020, 7); for i in 5: var a := PI * (i + 2) / 8.0; b.rond(hout, p + B_ * Vector3(cos(a) * .20, .46, sin(a) * .18), p + B_ * Vector3(cos(a) * .24, .72, sin(a) * .22 - .02), .010, .010, 5)
func _kuip(b, p: Vector3, yaw: float, m: Dictionary) -> void:
	## roze kuipstoel op zwarte poten
	var B_ := Basis(Y, yaw); b.rond(m.roze, p + Y * .40, p + Y * .47, .24, .25, 20)
	for i in 13: var a := PI * i / 12.0; var o := B_ * Vector3(cos(a) * .25, 0, sin(a) * .23); var h := .24 + .12 * sin(a); b.doos(m.roze, p + o + Y * (.45 + h * .5), Vector3(.085, h, .05), Basis(Y, yaw + PI / 2 - a))
	for s in [-1.0, 1.0]: for q in [-1.0, 1.0]: b.rond(m.zw, p + B_ * Vector3(s * .15, .40, q * .14), p + B_ * Vector3(s * .22, 0, q * .21), .013, .010, 6)
func _eetkamer(b, m: Dictionary) -> void:
	# lambrisering, lijst langs het plafond, tegelwand met schouw
	for q in [[16.24, 1.0], [24.46, -1.0]]:
		for i in 17:
			var z := -4.2 + i * .58
			if q[1] < 0.0 and (z > -3.2 and z < -1.1 or z > .6 and z < 4.8): continue
			b.doos(m.eik, Vector3(q[0], .60, z), Vector3(.05, 1.2, .56)); b.doos(m.balk, Vector3(q[0] + q[1] * .028, .62, z), Vector3(.012, .74, .36))
		if q[1] > 0.0: b.doos(m.eik, Vector3(q[0] + .03, 1.23, .55), Vector3(.12, .06, 9.9))
		b.doos(m.wit, Vector3(q[0], H - .10, .55), Vector3(.16, .20, 10.0))
	b.doos(m.eik, Vector3(16.42, 1.55, -1.6), Vector3(.40, .16, 2.3)); for s in [-1.0, 1.0]: b.rond(m.eik, Vector3(16.44, 0, -1.6 + s * 1.0), Vector3(16.44, 1.5, -1.6 + s * 1.0), .075, .06, 14)
	b.doos(m.zw, Vector3(16.27, .72, -1.6), Vector3(.05, 1.44, 1.8)); for i in 9: for j in 7: if absf(i - 4) > 2 or j > 4: b.doos(m.tegel, Vector3(16.31, .10 + j * .20, -2.4 + i * .20), Vector3(.02, .19, .19))
	for i in 3: b.rond(m.eik, Vector3(16.45, .12 + i * .07, -1.85), Vector3(16.45, .14 + i * .07, -1.35), .05, .05, 9)
	b.rond(m.vlam, Vector3(16.42, .18, -1.6), Vector3(16.42, .42, -1.6), .10, .01, 9); _licht(Vector3(16.9, .5, -1.6), .9, 3.0, Color(1, .45, .14)); _dicht(Vector3(16.2, 0, -2.75), Vector3(16.62, 1.7, -.45))
	for i in 3: b.rond([m.koper, m.goud, m.koper][i], Vector3(16.45, 1.63, -2.4 + i * .7), Vector3(16.45, 1.85, -2.4 + i * .7), .07, .04, 14)
	# de lange tafel met een ingelegd blad en stoelen eromheen
	var T0 := Vector3(18.55, 0, .6); b.doos(m.blad, T0 + Y * .76, Vector3(1.10, .07, 3.6)); b.doos(m.leer, T0 + Y * .797, Vector3(.80, .006, 3.2)); for s in [-1.0, 1.0]: for q in [-1.0, 1.0]: b.rond(m.eik, T0 + Vector3(s * .42, 0, q * 1.55), T0 + Vector3(s * .42, .73, q * 1.55), .055, .07, 12)
	b.doos(m.eik, T0 + Y * .16, Vector3(.08, .07, 3.0)); _dicht(T0 + Vector3(-.50, 0, -1.75), T0 + Vector3(.50, .78, 1.75))
	for i in 4: for s in [-1.0, 1.0]: _stoel(b, T0 + Vector3(s * .82, 0, -1.25 + i * .83), PI / 2 if s > 0 else -PI / 2, m.eik, m.leer)
	for i in 3: b.doos(m.eik, T0 + Vector3(-.1, .82, -1.1 + i * 1.05), Vector3(.16, .05, .10)); b.doos(m.room, T0 + Vector3(-.1, .92, -1.1 + i * 1.05), Vector3(.13, .20, .006), Basis(X, .12)); b.rond("helder", T0 + Vector3(.18, .80, -.8 + i * 1.0), T0 + Vector3(.18, .90, -.8 + i * 1.0), .035, .04, 10, false); b.rond(m.vlam, T0 + Vector3(.18, .81, -.8 + i * 1.0), T0 + Vector3(.18, .85, -.8 + i * 1.0), .012, .003, 7)
	b.rond(m.zw, Vector3(T0.x, 1.98, T0.z), Vector3(T0.x, H, T0.z), .02, .02, 8); b.rond(m.zw, Vector3(T0.x, 1.98, T0.z - .9), Vector3(T0.x, 1.98, T0.z + .9), .018, .018, 8)
	for s in [-1.0, 1.0]: var p := T0 + Vector3(0, 1.66, s * .9); b.rond(m.zw, p, p + Y * .10, .26, .16, 26, false); b.rond(m.zw, p + Y * .10, p + Y * .32, .16, .06, 20); b.rond(m.vlam, p + Y * .03, p + Y * .10, .05, .03, 12); _licht(p + Y * -.06, 1.35, 4.6, Color(1, .70, .40), s > 0)
	# de klant bij het raam en het tafeltje van het bezoek
	for i in [0, 2]:
		var t: Vector3 = Pl.TAFELS[i]; b.doos(m.blad, t + Y * .745, Vector3(.92, .045, .80)); b.rond(m.eik, t, t + Y * .73, .05, .04, 12); b.rond(m.eik, t, t + Y * .04, .26, .22, 18); for s in [-1.0, 1.0]: _stoel(b, t + Vector3(0, 0, s * .70), 0.0 if s > 0 else PI, m.eik, m.leer)
		b.rond("wit", t + Vector3(.2, .768, 0), t + Vector3(.2, .87, 0), .022, .018, 8); b.rond("rood", t + Vector3(.27, .768, .05), t + Vector3(.27, .90, .05), .025, .02, 8); _dicht(t + Vector3(-.42, 0, -.38), t + Vector3(.42, .78, .38)); _licht(t + Y * 2.1, .9, 3.6, Color(1, .70, .42))
	# schilderijen en wandlampen met een kromme arm
	var pl := [["Schaatser zonder ijs, 1614", .9, .55], ["De burgemeester als stoel", .5, .62], ["Koe (zij kijkt terug)", .62, .5], ["Zelfportret van iemand anders", .46, .6]]
	for i in 4:
		var z: float = [-3.7, .8, 2.3, 4.5][i]; b.doos(m.goud, Vector3(16.26, 1.95, z), Vector3(.05, pl[i][2] + .10, pl[i][1] + .10)); b.doos([Inb._m("ub_s0", Color(.16, .17, .15), .8), Inb._m("ub_s1", Color(.12, .07, .04), .8), Inb._m("ub_s2", Color(.10, .14, .06), .8), Inb._m("ub_s3", Color(.05, .05, .07), .8)][i], Vector3(16.29, 1.95, z), Vector3(.01, pl[i][2], pl[i][1])); _t(pl[i][0], Vector3(16.30, 1.95 - pl[i][2] * .5 - .13, z), PI / 2, 24, Color(.12, .07, .04))
		b.doos(m.room, Vector3(16.30, 1.93 + .04 * (i % 2), z + .05), Vector3(.004, .16, .10 + .05 * i)); b.rond(m.zw, Vector3(16.302, 2.02, z), Vector3(16.306, 2.02, z), .035, .035, 10)
		b.buig(m.zw, [Vector3(16.25, 2.42, z), Vector3(16.42, 2.62, z), Vector3(16.58, 2.55, z), Vector3(16.60, 2.44, z)], .010, 7); b.rond(m.zw, Vector3(16.60, 2.36, z), Vector3(16.60, 2.45, z), .075, .03, 14, false); b.rond(m.vlam, Vector3(16.60, 2.36, z), Vector3(16.60, 2.40, z), .025, .025, 9)
	_t("Klagen kost 5 euro.\nOver de prijs klagen kost 10.", Vector3(24.47, 2.62, 2.7), -PI / 2, 60, Color(.10, .05, .03)); _t("KEUKEN\nWat u ruikt is van gisteren", Vector3(24.47, 2.45, -2.15), -PI / 2, 44, Color(.10, .05, .03)); _t("Wie hier zit, zit hier.", Vector3(20.3, H - .35, 5.42), PI, 60, Color(.80, .62, .30))
func _licht_zaal(b, m: Dictionary) -> void:
	# witte balken, dikke buizen, lampen aan een rails
	for i in 7: b.doos(m.wit, Vector3(20.35, HL - .13, -13.2 + i * 1.32), Vector3(8.4, .24, .13))
	for x in [18.3, 21.0, 23.2]: b.doos(m.wit, Vector3(x, HL - .32, -9.2), Vector3(.17, .18, 9.3))
	for x in [17.3, 23.6]:
		b.rond(m.buis, Vector3(x, HL - .72, -13.6), Vector3(x, HL - .72, -4.7), .24, .24, 22); for i in 6: b.ring(m.buis, Vector3(x, HL - .72, -13.0 + i * 1.55), Z, .245, .018, 22, 6)
	b.rond(m.koper, Vector3(19.0, HL - .95, -10.4), Vector3(22.0, HL - .95, -10.4), .02, .02, 8); for i in 4: var p := Vector3(19.2 + i * .85, HL - .95, -10.4); b.rond(m.goud, p, p + Vector3(.05, -.18, .06), .035, .05, 12); b.rond(m.vlam, p + Vector3(.05, -.18, .06), p + Vector3(.052, -.19, .062), .042, .04, 12)
	# zwarte gordijnen tegen de achterwand, met het raam ertussen
	for s in [[16.3, 18.6], [21.6, 24.4]]: for i in int((s[1] - s[0]) / .085): b.rond(m.gord, Vector3(s[0] + i * .085, .05, -13.62 + .045 * float(i % 2)), Vector3(s[0] + i * .085, HL - .45, -13.62 + .045 * float(i % 2)), .052, .048, 7, false)
	b.doos(Inb._m("ub_dag", Color(.62, .74, .85), .5, 1.1), Vector3(20.1, 2.2, -13.76), Vector3(2.8, 3.4, .02))
	for i in 4: b.doos("wit", Vector3(18.75 + i * .9, 2.2, -13.73), Vector3(.06, 3.4, .05))
	for i in 5: b.doos("wit", Vector3(20.1, .55 + i * .83, -13.73), Vector3(2.8, .05, .05))
	_licht(Vector3(20.1, 2.4, -12.6), 1.1, 6.0, Color(.80, .90, 1.0))
	# boogkast vol flessen en potjes
	var K := Vector3(16.23, 0, -9.2); var R_ := 1.35; b.doos(m.wit, K + Vector3(.16, .42, 0), Vector3(.34, .84, 2.7)); b.doos(m.room, K + Vector3(.02, 1.75, 0), Vector3(.02, 1.85, 2.66))
	for i in 18: var a0 := PI * i / 18.0; var a1 := PI * (i + 1) / 18.0; b.rond(m.wit, K + Vector3(.10, 2.66 + sin(a0) * R_, cos(a0) * R_), K + Vector3(.10, 2.66 + sin(a1) * R_, cos(a1) * R_), .055, .055, 8)
	for i in 20: var y := 2.66 + (i + .5) / 20.0 * R_; b.doos(m.room, K + Vector3(.02, y, 0), Vector3(.02, R_ / 20.0 + .002, 2.0 * sqrt(R_ * R_ - pow(y - 2.66, 2))))
	for s in [-1.0, 1.0]: b.doos(m.wit, K + Vector3(.16, 1.75, s * 1.33), Vector3(.32, 1.85, .05))
	b.doos(m.wit, K + Vector3(.16, 2.2, 0), Vector3(.30, 2.7, .04))
	for i in 4: for s in [-1.0, 1.0]: b.doos(m.room, K + Vector3(.335, .28 + .33 * (i / 2), s * (.34 + .66 * (i % 2))), Vector3(.012, .28, .60)); b.rond(m.goud, K + Vector3(.34, .28 + .33 * (i / 2), s * (.34 + .66 * (i % 2))), K + Vector3(.37, .28 + .33 * (i / 2), s * (.34 + .66 * (i % 2))), .015, .018, 8)
	for v in 7:
		var y := .86 + v * .42; var hb := 1.28 if y < 2.66 else sqrt(maxf(0.0, R_ * R_ - pow(y + .30 - 2.66, 2))) - .05
		b.doos(m.wit, K + Vector3(.16, y, 0), Vector3(.30, .03, hb * 2.0))
		for i in int(hb * 2.0 / .105):
			var z := -hb + .07 + i * .105
			if absf(z) < .06 or absi(hash(v * 97 + i)) % 7 == 0: continue
			if v < 4: _fles(b, K + Vector3(.17, y + .015, z), v * 40 + i, m)
			else: b.rond("helder", K + Vector3(.17, y + .015, z), K + Vector3(.17, y + .15, z), .038, .038, 9); b.rond([m.goud, m.zw, m.koper][i % 3], K + Vector3(.17, y + .15, z), K + Vector3(.17, y + .17, z), .036, .036, 9); b.rond([m.groen, m.kleed, m.room][(i + v) % 3], K + Vector3(.17, y + .02, z), K + Vector3(.17, y + .11, z), .032, .032, 8)
	_dicht(Vector3(16.2, 0, -10.6), Vector3(16.6, 3.0, -7.8))
	# ronde tafels met roze kuipstoelen op de plek van de oude tafels, en een rij mintgroene
	for i in [1, 3, 4]:
		var t: Vector3 = Pl.TAFELS[i]; b.rond(m.wit if i != 3 else m.zw, t + Y * .73, t + Y * .765, .46, .46, 34); b.rond(m.zw, t, t + Y * .73, .055, .045, 12); b.doos(m.zw, t + Y * .02, Vector3(.52, .04, .52)); _dicht(t + Vector3(-.36, 0, -.36), t + Vector3(.36, .77, .36))
		for s in [-1.0, 1.0]: _kuip(b, t + Vector3(0, 0, s * .76), 0.0 if s > 0 else PI, m)
		for k in 2: var o := t + Vector3(.12 - .3 * k, .766, .08); b.rond("helder", o, o + Y * .08, .004, .004, 6); b.rond("helder", o + Y * .08, o + Y * .17, .02, .036, 12, false); b.rond("helder", o, o + Y * .005, .032, .03, 12)
		b.rond("wit", t + Vector3(-.05, .766, -.2), t + Vector3(-.05, .775, -.2), .09, .12, 20)
	for i in 3: var t := Vector3(22.9, 0, -6.0 - i * 1.0 if i < 2 else -11.7); b.doos(m.mint, t + Y * .745, Vector3(.80, .045, .92)); for s in [-1.0, 1.0]: b.rond(m.zw, t + Vector3(s * .28, 0, 0), t + Vector3(s * .28, .73, 0), .028, .028, 8)
	b.doos(m.leer, Vector3(24.15, .44, -6.5), Vector3(.52, .14, 2.9)); b.doos(m.leer, Vector3(24.38, .80, -6.5), Vector3(.12, .60, 2.9)); b.doos(m.eik, Vector3(24.18, .20, -6.5), Vector3(.46, .36, 2.9)); _dicht(Vector3(22.5, 0, -7.6), Vector3(24.5, .8, -5.5)); _dicht(Vector3(22.5, 0, -12.2), Vector3(23.3, .8, -11.2))
	# kleed, lage kast met planten, stoffen lamp
	b.doos(m.kleed, Vector3(18.6, .022, -9.0), Vector3(2.6, .012, 4.4)); b.doos(m.room, Vector3(18.6, .024, -9.0), Vector3(2.2, .012, .10)); b.doos(m.wit, Vector3(20.7, .45, -9.0), Vector3(.45, .90, 1.7)); for i in 6: b.rond(m.zw, Vector3(20.46, .25 + .3 * (i / 3), -9.5 + .5 * (i % 3)), Vector3(20.44, .25 + .3 * (i / 3), -9.5 + .5 * (i % 3)), .02, .02, 8)
	_dicht(Vector3(20.45, 0, -9.9), Vector3(20.95, .95, -8.1))
	for q in [Vector3(20.7, .90, -9.4), Vector3(20.7, .90, -8.5), Vector3(16.8, 0, -12.9)]:
		b.rond(m.koper if q.y > 0.0 else m.zw, q, q + Y * .22, .10, .13, 14); for i in 9: var a := i * 2.4; var l := .34 + .10 * float(i % 3); var e: Vector3 = q + Vector3(cos(a) * l * .8, .22 + l, sin(a) * l * .8); b.rond(m.groen, q + Y * .2, e, .007, .005, 5); b.doos(m.groen, e, Vector3(.15, .008, .28), Basis(Y, -a + PI / 2) * Basis(X, .5))
	var L := Vector3(18.6, 2.0, -8.6); b.rond(m.room, L, L + Y * .30, .42, .34, 30, false); b.ring(m.koper, L, Y, .42, .01, 30, 5); b.rond(m.koper, L + Y * .30, Vector3(L.x, HL - .4, L.z), .008, .008, 6); b.rond(m.vlam, L + Y * .08, L + Y * .18, .05, .04, 12); _licht(L + Y * -.05, 1.5, 5.5, Color(1, .82, .62), true); _licht(Vector3(22.2, 3.0, -7.2), 1.2, 6.0, Color(1, .90, .76))
	_t("LICHTE ZAAL\nvoor lichte maaltijden", Vector3(20.3, H - .35, -4.67), PI, 60, Color(.80, .62, .30)); _t("WC\n(alleen kijken)", Vector3(24.47, 2.45, -12.7), -PI / 2, 44, Color(.12, .12, .12)); _t("Deze zaal is nieuw.\nHet eten niet.", Vector3(24.47, 2.2, -9.4), -PI / 2, 80, Color(.12, .12, .12))
# ------------------------------------------------------------------ de gevel aan de kade
func _gevel() -> void:
	var nn := Pl.UN; gevel = Node3D.new(); gevel.name = "uitbuiter_gevel"; g.add_child(gevel); var y0: float = Wereld.hoogte(Pl.UGEVEL + Vector3(nn.x, 0, nn.y) * .6); gevel.position = Vector3(Pl.UGEVEL.x, y0, Pl.UGEVEL.z) + Vector3(nn.x, 0, nn.y) * .03; gevel.rotation.y = atan2(nn.x, nn.y)
	# van hier af: x langs de gevel, z naar de straat
	var b = Bw.Bouw.new(); var rd := Inb._m("ub_luik", Color(.20, .022, .028), .5); var dk := Inb._m("ub_doek", Color(.30, .018, .028), .85); var neon := Inb._m("ub_neon", Color(1, .07, .04), .4, 5.0); var eik := Inb._m("ub_eik", Color(.115, .052, .024), .42); var zw := Inb._m("ub_zw", Color(.018, .018, .02), .45); var bord := Inb._m("ub_bord", Color(.70, .68, .60), .7); var lat := Inb._m("ub_lat", Color(.34, .125, .035), .5); var vl := Inb._m("ub_vlam", Color(1, .66, .28), .5, 3.2)
	# dubbele deur met boog
	b.doos("wit", Vector3(0, 1.30, .02), Vector3(2.0, 2.6, .10)); for s in [-1.0, 1.0]: b.doos("glas", Vector3(s * .45, 1.55, .08), Vector3(.62, 1.55, .02)); b.doos("wit", Vector3(s * .45, 1.55, .10), Vector3(.03, 1.55, .02)); b.doos("wit", Vector3(s * .45, .42, .085), Vector3(.62, .50, .03)); b.rond("goud" if false else "staal", Vector3(s * .08, 1.10, .08), Vector3(s * .08, 1.10, .16), .02, .02, 8)
	b.doos(zw, Vector3(0, 1.3, .075), Vector3(.02, 2.5, .03))
	for i in 14: var a := PI * (i + .5) / 14.0; var yb := 2.62 + sin(a) * .5; b.doos("glas", Vector3(cos(a) * .5, 2.62 + sin(a) * .46, .05), Vector3(.20, .92 * sin(a) + .02, .02)); b.doos("wit", Vector3(cos(a) * 1.0, 2.62 + sin(a) * 1.0, .06), Vector3(.12, .24, .12), Basis(Z, a)); if i % 3 == 1: b.doos("wit", Vector3(cos(a) * .5, yb, .075), Vector3(1.0, .03, .02), Basis(Z, a))
	# zware luiken ernaast, met krijtbordjes
	for s in [-1.0, 1.0]:
		b.doos(rd, Vector3(s * 1.72, 1.50, .10), Vector3(1.05, 3.0, .09))
		for i in 5: b.doos(rd, Vector3(s * 1.72 - .42 + i * .21, 1.5, .155), Vector3(.015, 2.9, .02))
		for y in [.5, 1.6, 2.6]: b.doos(zw, Vector3(s * 1.72, y, .16), Vector3(.9, .05, .015))
		b.doos(zw, Vector3(s * 1.72, 1.85, .175), Vector3(.42, .60, .02))
		# hoge tafel met een plant die het opgegeven heeft
		var p := Vector3(s * 1.55, 0, .95); b.doos(eik, p + Y * 1.06, Vector3(.60, .05, .60)); b.doos(zw, p + Y * .53, Vector3(.09, 1.04, .09)); b.doos(zw, p + Y * .03, Vector3(.46, .05, .46)); b.rond("wit", p + Y * 1.08, p + Y * 1.18, .05, .06, 10)
	# zonnescherm
	for i in 24: b.doos(dk, Vector3(-2.88 + i * .25, 3.62, .72), Vector3(.247, .025, 1.55), Basis(X, .52)); b.doos(dk, Vector3(-2.88 + i * .25, 3.12, 1.39), Vector3(.235, .24 + .03 * float(i % 2), .02))
	b.doos(rd, Vector3(0, 4.06, .06), Vector3(6.05, .16, .16)); for s in [-1.0, 1.0]: b.rond(zw, Vector3(s * 2.9, 2.8, .05), Vector3(s * 2.9, 3.25, 1.36), .014, .014, 7)
	# twee verdiepingen: wit raam met roeden, en luiken
	for v in 2:
		var y: float = [6.35, 9.75][v]; var hr: float = [2.3, 2.0][v]; b.doos("wit", Vector3(0, y, .03), Vector3(1.75, hr, .10)); b.doos("glas", Vector3(0, y, .085), Vector3(1.60, hr - .16, .02))
		for i in 3: b.doos("wit", Vector3(-.40 + i * .40, y, .10), Vector3(.035, hr - .1, .03))
		for i in 4: b.doos("wit", Vector3(0, y - hr * .5 + (i + 1) * hr / 5.0, .10), Vector3(1.6, .035, .03))
		b.doos("betonlicht", Vector3(0, y - hr * .5 - .06, .10), Vector3(1.95, .10, .22))
		for s in [-1.0, 1.0]: b.doos(rd, Vector3(s * 1.36, y, .10), Vector3(.88, hr + .1, .07)); for q in [-1.0, 1.0]: b.doos(rd, Vector3(s * 1.36, y + q * hr * .25, .145), Vector3(.62, hr * .40, .02))
	# neonrand om de letters, lampen die erop schijnen, een oude lantaarn
	b.doos(zw, Vector3(0, 4.52, .10), Vector3(5.7, .02, .04)); for s in [-1.0, 1.0]: b.rond(zw, Vector3(s * 2.75, 5.35, .05), Vector3(s * 2.75, 5.30, .55), .015, .015, 7); b.rond(zw, Vector3(s * 2.75, 5.30, .50), Vector3(s * 2.66, 5.12, .42), .05, .08, 12); b.rond(neon, Vector3(s * 2.66, 5.12, .42), Vector3(s * 2.655, 5.11, .418), .07, .07, 12)
	b.rond(zw, Vector3(-2.95, 3.05, .05), Vector3(-2.95, 3.05, .55), .018, .018, 7); b.rond(vl, Vector3(-2.95, 3.14, .55), Vector3(-2.95, 3.44, .55), .07, .12, 6); b.rond(zw, Vector3(-2.95, 3.44, .55), Vector3(-2.95, 3.66, .55), .15, .02, 6)
	# stoepbord en een schildersezel met de kaart
	var S := Vector3(1.05, 0, 2.15)
	for s in [-1.0, 1.0]: var B_ := Basis(X, -s * .22); b.doos(bord if s > 0 else zw, S + Vector3(0, .66, s * .17), Vector3(.62, 1.02, .02), B_); for q in [-1.0, 1.0]: b.doos(lat, S + Vector3(q * .34, .62, s * .16), Vector3(.06, 1.28, .04), B_)
	for y in [.14, 1.20]: b.doos(lat, S + Vector3(0, y, .17 + (.66 - y) * .22), Vector3(.68, .07, .045), Basis(X, -.22))
	var x := MeshInstance3D.new(); x.mesh = b.klaar(); gevel.add_child(x); var v_ := {"n": gevel}
	_let("De Uitbuiter van Kampfen", Vector3(0, 4.78, .22), 0.0, 128, Color(1, .16, .08), true); _let("- PROBEERLOKAAL -", Vector3(0, 11.25, .10), 0.0, 90, Color(.86, .84, .78), false)
	Inb._tekst(v_, "KEUKEN\nopen\n(het raam)", Vector3(-1.72, 1.86, .19), 0.0, 40, Color(.86, .85, .8)); Inb._tekst(v_, "VANDAAG\nook weer", Vector3(1.72, 1.86, .19), 0.0, 46, Color(.86, .85, .8))
	for q in [["PROBEER- & EETLOKAAL", 1.10, 38, Color(.36, .03, .05)], ["DE UITBUITER VAN KAMPFEN", 1.045, 28, Color(.36, .03, .05)], ["GEHAKTBAL VAN GISTEREN\nSOEP MET EEN VERLEDEN\nFRIET (NIET VRAGEN)", .90, 34, Color(.08, .08, .08)], ["Grootste biertje van de tafel", .755, 28, Color(.36, .03, .05)], ["18 BIEREN, WAARVAN 2 OPEN\n80 LEGE FLESSEN\nELKE WEEK HETZELFDE", .62, 34, Color(.08, .08, .08)], ["Van bier hebben wij geen verstand.\nMaar het staat hier.", .44, 28, Color(.36, .03, .05)], ["Officieel niets", .30, 30, Color(.08, .08, .08)]]:
		var l := _let(q[0], S + Vector3(0, q[1], .17 + (.66 - q[1]) * .22 + .016), 0.0, q[2], q[3], false); l.rotation.x = -.22; l.pixel_size = .0014
	Inb._lamp(v_, Vector3(0, 4.6, 1.3), 1.6, 6.5, Color(1, .16, .10)); Inb._lamp(v_, Vector3(0, 2.4, 1.0), .8, 4.5, Color(1, .72, .42)); Inb._lamp(v_, Vector3(-2.95, 3.2, .8), .6, 4.0, Color(1, .70, .40))
func _let(t: String, p: Vector3, yaw: float, maat: int, k: Color, licht: bool) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = preload("res://scripts/nl_menudelen.gd").letter(true); l.font_size = maat; l.pixel_size = .0033; l.modulate = k * (2.2 if licht else 1.0); l.outline_size = 0 if not licht else 6; l.outline_modulate = Color(.25, .01, .01); l.shaded = not licht; l.position = p; l.rotation.y = yaw; l.double_sided = false; gevel.add_child(l); return l
