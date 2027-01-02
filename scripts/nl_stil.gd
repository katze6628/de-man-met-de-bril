extends Node
## Het logboek van wat jij deed, en drie dingen die er gewoon zijn: een witte tuinstoel, zes over vier, en de groeten van Ria. Niemand legt ze uit.
const Bw := preload("res://scripts/nl_bouw.gd"); const Geb := preload("res://scripts/nl_gebaar.gd"); const Stem := preload("res://scripts/nl_stem.gd"); const Wereld := preload("res://scripts/nl_wereld.gd")
const BESTAND := "user://logboek.json"
var g; var spel; var boek: Array = []; var klok := 0.0; var stuk := 0; var uur_ := -1.0; var opslaan := false
func start(m, s) -> void:
	g = m; spel = s; opslaan = DisplayServer.get_name() != "headless"
	if not opslaan or not FileAccess.file_exists(BESTAND): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(BESTAND)); if not d is Dictionary: return
	for q in d.get("boek", []): if q is Array and q.size() == 2 and RIA.has(str(q[1])): boek.append([int(q[0]), str(q[1])])
	stuk = clampi(int(d.get("stuk", 0)), 0, 12); ria_dag = int(d.get("ria", -1))
func _bewaar() -> void:
	if not opslaan: return
	var f := FileAccess.open(BESTAND, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"boek": boek, "stuk": stuk, "ria": ria_dag}))
# ------------------------------------------------------------------ het logboek
func schrijf(soort: String) -> void:
	## wat je deed, met de dag erbij. Hetzelfde op dezelfde dag telt een keer
	if not RIA.has(soort) or boek.any(func(q): return q[0] == g.dag.dag and q[1] == soort): return
	boek.append([g.dag.dag, soort])
	if boek.size() > 200: boek.pop_front()
	_bewaar()
func na(dt: float) -> void:
	klok += dt; _stoel(); _zes(dt); _ria(dt)
func _jp() -> Vector2: return Vector2(g.jebbe.position.x, g.jebbe.position.z)
func _rustig() -> bool: return not g.verkeer.rijdt and g.jebbe.kan_iets() and spel.keuzes.is_empty() and not spel.film.bezig and spel.figuren.met == null and spel.buur.w == null and g.buurt.geweld_t <= 0.0
func _los(x) -> void: x.deel.erase("stuurt"); x.deel.erase("let_op"); Geb.weg(x); x.stil = 0.0; x.deel["jij_na"] = spel.straat.klok + 60.0
# ------------------------------------------------------------------ de tuinstoel
const PLEK := [Vector2(3006, 5925), Vector2(3400, 6170), Vector2(1100, 470), Vector2(1566, -955), Vector2(930, 66), Vector2(366, 4180), Vector2(2604, 4972), Vector2(1325, -92), Vector2(880, 40), Vector2(1672, -655), Vector2(3075, 6145), Vector2(1240, 420)]
const KERK := [Vector2(2996, 5908), Vector2(1112, 488), Vector2(1684, -672)]
var stoelen: Array = []; var st_dag := -1
static func _maak_stoel() -> ArrayMesh:
	var b = Bw.Bouw.new(); var w := "wit"
	b.doos(w, Vector3(0, .42, 0), Vector3(.46, .025, .44)); b.doos(w, Vector3(0, .40, -.215), Vector3(.46, .05, .02))
	for s in [-1.0, 1.0]:
		b.doos(w, Vector3(s * .215, .21, -.20), Vector3(.045, .43, .045), Basis(Vector3.BACK, s * .06)); b.doos(w, Vector3(s * .215, .21, .22), Vector3(.045, .43, .045), Basis(Vector3.BACK, s * .06) * Basis(Vector3.RIGHT, -.10))
		b.doos(w, Vector3(s * .25, .53, -.17), Vector3(.035, .24, .035)); b.doos(w, Vector3(s * .255, .65, .02), Vector3(.055, .022, .44)); b.doos(w, Vector3(s * .215, .66, .245), Vector3(.05, .50, .03), Basis(Vector3.RIGHT, .16))
	for i in 5: b.doos(w, Vector3(-.13 + i * .065, .66, .245), Vector3(.04, .46, .014), Basis(Vector3.RIGHT, .16))
	b.doos(w, Vector3(0, .90, .285), Vector3(.47, .05, .03), Basis(Vector3.RIGHT, .16)); return b.klaar()
func _stoel() -> void:
	if int(klok * 60.0) % 30 != 0: return
	if g.jebbe.position.x < 3870.0: _ruim(); return
	if st_dag != g.dag.dag and stoelen.any(func(q): return g.cam.is_position_in_frustum(q.position) and q.position.distance_to(g.jebbe.position) < 90.0): return      # nooit terwijl je kijkt
	if st_dag != g.dag.dag: _ruim(); st_dag = g.dag.dag
	if stoelen.size(): if stoelen[0].position.distance_to(g.jebbe.position) > 160.0: _ruim()
	if stoelen.size(): return
	var p: Vector2 = plek_nu(); if (p + Vector2(6000, 0)).distance_to(_jp()) > 110.0 or not g.wereld.vakken.has(Vector2i(roundi((p.x + 6000.0) / 60.0), roundi(p.y / 120.0))): return
	if kapot_dag == g.dag.dag: return
	for i in 1 + stuk:
		var q := _vrije_plek(p + Vector2.from_angle(i * 2.4) * (0.0 if i == 0 else .9 + i * .25)); if q == Vector3.INF: continue
		var n := MeshInstance3D.new(); n.mesh = _maak_stoel(); g.wereld.add_child(n); n.position = q; var k: Vector2 = KERK[0]
		for c in KERK: if c.distance_to(p) < k.distance_to(p): k = c
		var naar := Vector2(q.x - 6000.0, q.z) - k; n.rotation.y = atan2(-naar.x, -naar.y); stoelen.append(n)      # met de rug naar de kerk
func plek_nu() -> Vector2: return PLEK[absi(hash([g.dag.dag, "stoel"])) % PLEK.size()]
func _vrije_plek(p: Vector2) -> Vector3:
	var S = Wereld.Kaartdata.laad()
	for r in 14:
		for i in (1 if r == 0 else 8):
			var c := p + Vector2.from_angle(TAU * i / 8.0) * r * .8; if not S.ruw(c.x, c.y) in [0, 4, 5]: continue
			var v := Vector3(c.x + 6000.0, 0, c.y); v.y = Wereld.hoogte(v); var u: Vector3 = g.wereld.duw_stil(v, .45); if Vector2(u.x - v.x, u.z - v.z).length() < .02: return v
	return Vector3.INF
func _ruim() -> void:
	for q in stoelen: if is_instance_valid(q): q.queue_free()
	stoelen.clear()
var kapot_dag := -1
func _bij_stoel() -> int:
	for i in stoelen.size(): if stoelen[i].position.distance_to(g.jebbe.position) < 1.5: return i
	return -1
func gebeurt(d: Dictionary) -> void:
	match str(d.get("a", "")):
		"stuk", "weg":
			if d.a == "stuk": stuk = mini(stuk + 1, 6)
			kapot_dag = int(d.get("dag", g.dag.dag)); _ruim(); _bewaar()
# ------------------------------------------------------------------ zes over vier
var kijkers: Array = []; var kijk_t := 0.0
func _zes(dt: float) -> void:
	if kijkers.size():
		kijk_t += dt
		if kijk_t > 4.2:
			for x in kijkers: if x in g.buurt.lopers: _los(x)
			kijkers.clear()
	var u: float = g.dag.uur; var was := uur_; uur_ = u
	if was < 0.0 or was >= 16.1 or u < 16.1 or u > 16.6 or kijkers.size(): return
	var l: Array = g.buurt.lopers.filter(func(x): return x.af < 80.0 and not x.vast and spel.straat.vrij(x)); l.sort_custom(func(a, b): return a.af < b.af); kijk_t = 0.0
	for x in l.slice(0, 1 + posmod(g.dag.dag, 12)): x.deel["stuurt"] = _horloge; x.deel["hor_t"] = randf() * .35; kijkers.append(x)
func _horloge(x, dt: float) -> void:
	spel.straat.sta(x, dt, x.dir); Geb.zet(x, "horloge" if kijk_t > x.deel.get("hor_t", 0.0) and kijk_t < 2.6 else "knik" if kijk_t < 3.6 else "")
# ------------------------------------------------------------------ de groeten van Ria
const RIA := {
	"hulp": "Ze vond het netjes van je, dat je gebeld hebt.",
	"sorry": "Sorry zeggen kan niet iedereen, zegt ze.",
	"orgel": "Ze zegt dat je een euro over had. Dat onthoudt ze.",
	"oma": "Ze vond het netjes van je, met die oude mevrouw.",
	"koos": "Ze zegt dat zijn sokken weer gewassen zijn. Hij wast ze zelf.",
	"gras": "Ze vraagt of dat gras goed terecht is gekomen.",
	"stoel": "Ze vraagt of je lekker gestaan hebt.",
	"plas": "Ze heeft de plant water gegeven. Het hoefde al niet meer.",
	"fiets": "Die fiets was van een neef. Hij loopt nu ook graag, zegt ze.",
	"auto": "Ze vraagt of de stoel goed staat, in die auto.",
	"slaan": "Ze hoopt dat je hand niet zeer doet.",
	"steek": "Ze zegt dat messen in de la horen. De linkerla.",
	"aanrijden": "Ze heeft een kaart gestuurd naar het ziekenhuis. Jouw naam staat er ook op.",
	"dood": "Ze heeft bloemen gebracht. Ook namens jou.",
	"niks0": "Ze zegt dat je beter even kunt wachten met dat huis.",
	"niks1": "Donderdag blijft het droog, zegt ze.",
	"niks2": "Ze heeft je naam goed geschreven. Met één b te weinig, maar goed.",
}
var ria_dag := -1; var ria = null; var ria_t := 0.0; var ria_na := 240.0; var kaart_t := -1.0; var ria_st := ""
func _ria(dt: float) -> void:
	if kaart_t > 0.0:
		kaart_t -= dt; if kaart_t <= 0.0: g.rijder.zeg("Er zit een kaart in je jaszak.\n\"Dankjewel. Ria.\"", 6.0)
	if ria != null:
		ria_t -= dt
		if not is_instance_valid(ria.n) or not ria in g.buurt.lopers or ria.deel.get("stuurt") != Callable(self, "_ria_staat"): ria = null; spel._kies([]); return
		if ria.p.distance_to(_jp()) > 5.0: spel._kies([]); _ria_klaar(); return
		if ria_t <= 0.0:
			if ria_st == "groet": ria_st = "vraag"; ria_t = 24.0; Geb.zet(ria, "luister"); spel._kies([["Doe haar de groeten terug", _terug], ["Wie is Ria?", _wie], ["Knikken", _ria_klaar]], "", 20.0, _ria_klaar)
			else: _ria_klaar()
		return
	ria_na -= dt
	if ria_na > 0.0 or ria_dag == g.dag.dag or not _rustig(): return
	ria_na = 1.0
	for x in g.buurt.lopers:
		if x.af > 3.2 or x.vast or x.soort != "" or not spel.straat.vrij(x) or Stem.st("ri_groet_" + x.mens.naam) == null: continue
		ria = x; ria_dag = g.dag.dag; ria_na = 300.0; g.net.mensen.neem(x); x.deel["stuurt"] = _ria_staat; Geb.zet(x, "praat"); ria_st = "groet"; ria_t = 5.5; Stem.speel("ri_groet_" + x.mens.naam, x.n, 1.7, 2.0)
		var r: String = boek[-1 - randi() % mini(3, boek.size())][1] if boek.size() else "niks%d" % (randi() % 3); g.rijder.zeg("%s: \"Je moet de groeten hebben van Ria.\n%s\"" % [x.mens.naam.capitalize(), RIA[r]], 7.0); _bewaar(); return
func _ria_staat(x, dt: float) -> void: x.deel["let_op"] = g.jebbe.position + Vector3(0, 1.6, 0); spel.straat.sta(x, dt, _jp() - x.p)
func _ria_zegt(k: String, tekst: String) -> void:
	if ria == null: return
	ria_st = "uit"; ria_t = 2.6; Geb.zet(ria, "praat"); Stem.speel("%s_%s" % [k, ria.mens.naam], ria.n, 1.7, 2.0); g.rijder.zeg("%s: \"%s\"" % [ria.mens.naam.capitalize(), tekst], 3.0)
func _terug() -> void: _ria_zegt("ri_ja", "Dat zal ze fijn vinden."); kaart_t = 100.0
func _wie() -> void: _ria_zegt("ri_wie", "Nou, Ria.")
func _ria_klaar() -> void:
	if ria != null: _los(ria)
	ria = null
# ------------------------------------------------------------------ E
func wat() -> Array:
	if stoelen.is_empty() or not _rustig() or _bij_stoel() < 0: return []
	return ["ts_stoel", "E   een witte tuinstoel"]
func doe(_k: String) -> void:
	spel._kies([["Ernaast gaan staan en dezelfde kant op kijken", _kijk], ["Meenemen", _mee], ["Kapot trappen", _kapot], ["Laten staan", func(): pass]], "Een tuinstoel. Wit. Hij staat goed.")
func _kijk() -> void:
	var i := _bij_stoel(); if i < 0: return
	var n: Node3D = stoelen[i]; var z: Vector3 = -n.global_basis.z; g.jebbe.draai(z, 1.0); g.cy = atan2(-z.x, -z.z); schrijf("stoel"); g.rijder.zeg("Je kijkt. Na een tijdje zie je het ook.", 5.0)
	for x in g.buurt.lopers:
		if x.af < 12.0 and not x.vast and spel.straat.vrij(x) and Stem.st("ri_stoel_" + x.mens.naam) != null: Stem.speel("ri_stoel_" + x.mens.naam, x.n, 1.7, 2.0); get_tree().create_timer(5.0).timeout.connect(g.rijder.zeg.bind("%s: \"Die stond er gisteren nog niet.\"" % x.mens.naam.capitalize(), 3.0)); break
func _mee() -> void: g.sfx.speel("tik", g.jebbe.position, -2, .7); spel.meld("stil", {"a": "weg", "dag": g.dag.dag}); g.rijder.zeg("Je zet hem bij je spullen. Morgen kijk je wel verder.", 4.0)
func _kapot() -> void: g.sfx.speel("krak" if g.sfx.has_method("speel") else "tik", g.jebbe.position, 0, 1.2); g.jebbe.draai(stoelen[maxi(0, _bij_stoel())].position - g.jebbe.position, 1.0); spel.meld("stil", {"a": "stuk", "dag": g.dag.dag}); g.rijder.zeg("Hij breekt. Het klinkt als een yoghurtbakje.", 4.0)
