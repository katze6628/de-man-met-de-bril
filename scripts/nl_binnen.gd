extends Node
## Huizen van binnen. Achter elke voordeur in de drie plaatsen ligt een huis: aanbellen, het slot openpeuteren, rondkijken, spullen meenemen of er als slotenmaker werken.
## Het huis staat ver buiten de kaart en wordt pas gemaakt als je naar binnen gaat. Hetzelfde adres geeft altijd hetzelfde huis.
const Bw := preload("res://scripts/nl_bouw.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const Kaartdata := preload("res://scripts/nl_kaartdata.gd"); const Stem := preload("res://scripts/nl_stem.gd"); const Geb := preload("res://scripts/nl_gebaar.gd"); const Inb := preload("res://scripts/nl_inboedel.gd"); const Mens := preload("res://scripts/nl_mens.gd")
const TB := preload("res://scripts/nl_binnentekst.gd").T
var O := Vector3(15000, 0, 0); var TEGEL := Vector2i(250, 0)      # met zijn tweeën heeft ieder zijn eigen plek, anders sta je in elkaars huis
const W := 9.6; const D := 8.0; const H := 2.6; const BESTAND := "user://huizen.json"
var g; var spel; var st := ""; var klok := 0.0; var deur := {}; var id := 0; var n: Node3D; var dingen: Array = []; var bew = null; var bew_st := ""; var bew_t := 0.0; var binnengelaten := false; var baan := false; var bekend := {}; var politie_t := -1.0; var buiten := Vector3.ZERO; var doek: ColorRect; var bezig := false; var zaak := ""; var luiers := 0; var tvs := 0; var straks_t := 0.0; var straks := Callable()
func start(m, s) -> void:
	g = m; spel = s; process_priority = 900; var c := CanvasLayer.new(); c.layer = 60; add_child(c); doek = ColorRect.new(); doek.color = Color(0, 0, 0, 0); doek.set_anchors_preset(Control.PRESET_FULL_RECT); doek.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(doek); pin = Pin.new(); pin.visible = false; pin.set_anchors_preset(Control.PRESET_FULL_RECT); pin.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(pin)
	if DisplayServer.get_name() != "headless" and FileAccess.file_exists(BESTAND):
		var d = JSON.parse_string(FileAccess.get_file_as_string(BESTAND)); if d is Dictionary: luiers = clampi(int(d.get("luiers", 0)), 0, 99); tvs = clampi(int(d.get("tvs", 0)), 0, 99); var h = d.get("huizen", {}); if h is Dictionary: for k in h: if h[k] is Dictionary: bekend[int(k)] = h[k]
func _bewaar() -> void:
	if DisplayServer.get_name() == "headless": return
	var f := FileAccess.open(BESTAND, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"huizen": bekend, "luiers": luiers, "tvs": tvs}))
func huis() -> Dictionary:
	if not bekend.has(id): bekend[id] = {}
	return bekend[id]
func binnen() -> bool: return st == "in"
func _jp() -> Vector2: return Vector2(g.jebbe.position.x, g.jebbe.position.z)
func _k(a: Variant) -> int: return absi(hash([id, a]))
# ------------------------------------------------------------------ de voordeur
func _zoek_deur() -> Dictionary:
	var p: Vector3 = g.jebbe.position; var best := {}; var bd := 1.35
	if p.x < 3870.0 or p.x > 14000.0: return best
	for x in range(roundi((p.x - 2.0) / 60.0), roundi((p.x + 2.0) / 60.0) + 1):
		for z in range(roundi((p.z - 2.0) / 120.0), roundi((p.z + 2.0) / 120.0) + 1):
			for q in g.wereld.vakken.get(Vector2i(x, z), {}).get("deuren", []):
				var af: float = Vector2(q[0].x - p.x, q[0].z - p.z).length(); if af < bd and absf(q[0].y - p.y) < 1.3: bd = af; best = {"p": q[0], "n": q[1]}
	return best
static func nummer(p: Vector3) -> int: return absi(hash(Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0)))) % 1000000007
func wat() -> Array:
	if bezig or st == "peuter" or not spel.keuzes.is_empty() or not g.jebbe.kan_iets() or g.verkeer.rijdt: return []
	if st == "in":
		if spel.figuren.met != null: return []
		var i := _bij(); return ["bi_%d" % i, "E   " + str(dingen[i].naam)] if i >= 0 else []
	if spel.samen() and spel.film.bezig: return []
	deur = _zoek_deur() if fmod(klok, .2) < .05 or deur.is_empty() else deur
	if deur.is_empty() or Vector2(deur.p.x, deur.p.z).distance_to(_jp()) > 1.4: deur = {}; return []
	return ["bi_deur", "E   voordeur"]
func doe(k: String) -> void:
	if k == "bi_deur":
		if deur.is_empty(): return
		id = nummer(deur.p); var l := [["Aanbellen", _bel], ["Voelen of hij open is", _voel]]
		if not huis().get("mat", false): l.append(["Onder de mat kijken", _mat])
		l.append(["Het slot openpeuteren", _peuter]); l.append(["Laat maar", func(): pass]); spel._kies(l, "Een voordeur%s" % (" met een heel goed slot. Dat heb jij erop gezet." if huis().get("goed", false) else ""), 25.0); return
	var i := int(k.trim_prefix("bi_")); if i < 0 or i >= dingen.size(): return
	_ding(dingen[i])
func _thuis() -> String:
	## is er iemand, en zo ja: wakker of in bed. Hangt af van het uur, de dag en het adres
	if huis().get("weg", -1) == g.dag.dag: return "weg"
	var u: float = g.dag.uur; var r := float(absi(hash([id, g.dag.dag, int(u / 3.0)])) % 1000) / 1000.0
	if u < 7.0 or u > 23.3: return "slaapt" if r < .9 else "weg"
	return "wakker" if r < (.45 if u < 17.0 else .8) else "weg"
func _bewoner() -> String: return Mens.LOPERS[_k("wie") % Mens.LOPERS.size()]
func _roep(k: String) -> void:
	var w := _bewoner(); Stem.speel("bi_%s_%s" % [k, w], bew.n if bew != null and is_instance_valid(bew.n) else g.jebbe, 1.6, 3.0); g.rijder.zeg("%s: \"%s\"" % [w.capitalize(), TB[k]], 3.6)
func _na(dt_: float, f: Callable) -> void: straks_t = dt_; straks = f
func _bel() -> void:
	g.sfx.speel("bel_deur", deur.p, -2); var th := _thuis()
	if th != "wakker": _na(2.6, func(): g.rijder.zeg("Niemand doet open." if th == "weg" else "Boven gaat een lamp aan. En weer uit.", 3.5)); return
	_na(1.8, func():
		_roep("ja"); _na(2.4, func(): spel._kies([["Ik ben de slotenmaker", _slotenmaker], ["Mag ik even naar de wc?", _wc], ["Sorry, verkeerde deur", func(): _roep("fout")]], "%s staat in de deuropening" % _bewoner().capitalize(), 20.0)))
func _slotenmaker() -> void:
	if huis().get("goed", false) or _k(["slot", g.dag.dag]) % 100 < 35: _roep("nee"); return
	_roep("slot"); baan = true; _na(3.6, func(): _naar_binnen(true))
func _wc() -> void:
	if _k(["wc", g.dag.dag]) % 100 < 25: _roep("weg"); return
	_roep("wc"); _na(3.0, func(): _naar_binnen(true))
func _voel() -> void:
	g.sfx.speel("tik", deur.p, -4, .8)
	if _k(["open", g.dag.dag]) % 100 < 9 and not huis().get("goed", false): g.rijder.zeg("Hij is open. Dat zegt iets over deze buurt.", 3.5); _na(1.0, func(): _naar_binnen(false))
	else: g.rijder.zeg("Op slot.", 2.0)
func _mat() -> void:
	huis()["mat"] = true
	if _k("mat") % 100 < 14: g.rijder.zeg("Een sleutel. Er zit een kaartje aan: 'voor Jan'.", 4.0); _na(1.6, func(): _naar_binnen(false))
	else: g.rijder.zeg(["Zand.", "Een andere mat.", "Een briefje: 'hier niet'.", "Een pissebed. Hij kijkt niet op."][_k("mat2") % 4], 3.5)
# ------------------------------------------------------------------ het slot: drie pennen op het goede moment
class Pin extends Control:
	var x := 0.0; var doel := .5; var b := .16; var n := 0; var mis := 0; var fl := 0.0
	func _draw() -> void:
		var c := Vector2(size.x * .5, size.y * .62); var w := 360.0; draw_rect(Rect2(c - Vector2(w * .5 + 14, 46), Vector2(w + 28, 96)), Color(.04, .045, .05, .88)); draw_rect(Rect2(c + Vector2(-w * .5, -9), Vector2(w, 18)), Color(.16, .17, .19))
		draw_rect(Rect2(c + Vector2((doel - b * .5 - .5) * w, -9), Vector2(b * w, 18)), Color(.95, .66, .22)); draw_rect(Rect2(c + Vector2((x - .5) * w - 2, -17), Vector2(4, 34)), Color(1, 1, 1))
		for i in 3: draw_circle(c + Vector2(-26 + i * 26, 32), 6, Color(.35, .85, .45) if i < n else Color(.3, .31, .33))
		for i in 3: draw_circle(c + Vector2(-26 + i * 26, -31), 4, Color(.9, .25, .2) if i < mis else Color(.3, .31, .33))
var pin: Pin; var pin_na := Callable(); var pin_v := 1.0
func _peuter() -> void: _pin_start(func(goed: bool):
	if goed: g.sfx.speel("deur", deur.p, -6, 1.2); g.rijder.zeg("Klik.", 1.5); _gezien(); _na(.6, func(): _naar_binnen(false))
	else: g.rijder.zeg("Het slot zit nu vast. Dat was het eerst niet.", 3.5); _gezien())
func _pin_start(na_: Callable) -> void:
	st = "peuter" if st == "" else st; pin.n = 0; pin.mis = 0; pin.x = 0.0; pin_v = 1.0; pin.b = .11 if huis().get("goed", false) else .19; pin.doel = randf_range(.2, .8); pin.visible = true; pin_na = na_; g.rijder.zeg("Druk op E als het streepje in het vakje staat.", 4.0)
func pin_e() -> bool:
	if not pin.visible: return false
	if absf(pin.x - pin.doel) < pin.b * .5 + .012: pin.n += 1; g.sfx.speel("tik", g.jebbe.position, 0, 1.3 + pin.n * .15); pin.doel = randf_range(.12, .88); pin.b *= .84; pin_v *= 1.16
	else: pin.mis += 1; g.sfx.speel("metaal", g.jebbe.position, -8, 1.8)
	pin.queue_redraw()
	if pin.n >= 3 or pin.mis >= 3: _pin_uit(pin.n >= 3)
	return true
func _pin_uit(goed: bool) -> void:
	pin.visible = false
	if st == "peuter": st = ""
	var f := pin_na; pin_na = Callable(); if f.is_valid(): f.call(goed)
func _gezien() -> void:
	## ziet iemand op straat je bezig
	for x in g.buurt.lopers:
		if x.af < 22.0 and not x.deel.has("figuur") and x.dir.dot((_jp() - x.p).normalized()) > .1 and randf() < .3: politie_t = 22.0; Geb.zet(x, "bel"); g.rijder.zeg("Aan de overkant pakt iemand zijn telefoon.", 3.0); return
# ------------------------------------------------------------------ naar binnen en weer naar buiten
func _doek(naar: float, f: Callable) -> void:
	bezig = true; var tw := create_tween(); tw.tween_property(doek, "color:a", naar, .28); tw.tween_callback(func(): f.call(); var t2 := create_tween(); t2.tween_interval(.12); t2.tween_property(doek, "color:a", 0.0, .35); t2.tween_callback(func(): bezig = false))
func _naar_binnen(mag: bool) -> void:
	if deur.is_empty() or st == "in" or bezig: return
	binnengelaten = mag; var u: Vector2 = deur.n; buiten = Vector3(deur.p.x + u.x * .9, deur.p.y, deur.p.z + u.y * .9); _doek(1.0, _bouw)
func eruit(gegooid := false) -> void:
	if st != "in" or bezig: return
	_doek(1.0, func():
		_leeg(); st = ""; var p: Vector3 = g.wereld.duw_stil(buiten, .35); g.wereld.tik(p, true); p.y = Wereld.hoogte(Vector3(p.x, buiten.y + .5, p.z)); g.jebbe.plaats(p, atan2(-deur.n.x, -deur.n.y) if deur.size() else 0.0); g.vorig_p = Vector3.INF; g.cy = atan2(-deur.n.x, -deur.n.y) if deur.size() else g.cy
		if gegooid: g.rijder.zeg("Je staat weer buiten.", 2.5)
		if politie_t >= 0.0: politie_t = minf(politie_t, 4.0)
		baan = false)
var er_al := {}      # wat er al was voor je naar binnen ging
func _leeg() -> void:
	# wat hier blijft liggen, blijft hier: vlekken, spullen en mensen. Wie je draagt gaat mee
	for x in g.buurt.slacht.duplicate():
		if x == spel.lading.draagt or not is_instance_valid(x) or x.position.x < 14000.0 and x.p.x < 14000.0: continue
		g.buurt.slacht.erase(x); x.queue_free(); huis()["ko"] = g.dag.dag; politie_t = 12.0
	for o in [spel.vies, g.buurt, g.wereld]:
		for c in o.get_children(): if c != n and not er_al.has(c.get_instance_id()) and (c is MeshInstance3D or c is Decal) and c.position.x > 14000.0 and c.position.x < 16000.0: c.queue_free()
	if bew != null and bew in g.buurt.lopers: g.buurt._weg(bew)
	bew = null; bew_st = ""; dingen.clear(); if is_instance_valid(n): n.queue_free()
	n = null; zaak = ""; var B = Kaartdata.laad(); B.va.erase(TEGEL)
# ------------------------------------------------------------------ het huis zelf
var vak
func _blok(p: Vector2, h: Vector2, y1 := H, yaw := 0.0) -> void: Kaartdata.laad()._zet_in(vak, TEGEL, Kaartdata._o(O.x - 6000.0 + p.x - W * .5, O.z + p.y - D * .5, cos(yaw), -sin(yaw), h.x, h.y, -1.0, y1, 0))
func _wand(b, a: Vector2, c: Vector2, gaten: Array, m: String) -> void:
	## muur met deuropeningen: [plek langs de muur, breedte]
	var d := c - a; var L := d.length(); d /= L; var bs := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)); var x := 0.0; var l := gaten.duplicate(); l.append([L, 0.0])
	for q in l:
		var e: float = q[0] - q[1] * .5 if q[1] > 0.0 else L
		if e - x > .02: var m_ := a + d * (x + e) * .5; b.doos(m, Vector3(m_.x, H * .5, m_.y), Vector3(e - x, H, .12), bs); b.doos("wit", Vector3(m_.x, .05, m_.y), Vector3(e - x, .10, .15), bs); _blok(m_, Vector2((e - x) * .5, .06) if absf(d.x) > .5 else Vector2(.06, (e - x) * .5))
		if q[1] > 0.0:
			var m2: Vector2 = a + d * q[0]; b.doos(m, Vector3(m2.x, (H + 2.08) * .5, m2.y), Vector3(q[1], H - 2.08, .12), bs)
			for s in [-1.0, 1.0]: var k: Vector2 = m2 + d * s * (q[1] * .5 + .02); b.doos("wit", Vector3(k.x, 1.05, k.y), Vector3(.06, 2.1, .16), bs)
			b.doos("wit", Vector3(m2.x, 2.10, m2.y), Vector3(q[1] + .1, .06, .16), bs)
		x = q[0] + q[1] * .5
func _maak(naam: String, k: String, p: Vector3, yaw: float, half: Vector2, hoog: float, f: Callable, bereik := 1.1) -> Dictionary:
	var b = Bw.Bouw.new(); f.call(b); var x := MeshInstance3D.new(); x.mesh = b.klaar(); n.add_child(x); x.position = p; x.rotation.y = yaw; var h := half if absf(sin(yaw)) < .5 else Vector2(half.y, half.x)
	if hoog > 0.0: _blok(Vector2(p.x, p.z), h, p.y + hoog)
	var q := {"naam": naam, "k": k, "n": x, "p": Vector2(p.x, p.z) + Vector2(O.x - W * .5, O.z - D * .5), "r": maxf(h.x, h.y) * .8 + bereik, "stuk": false}; dingen.append(q); return q
func _bouw() -> void:
	var rij: int = 4 if g.net.aan() and not g.net.is_host() else 0; TEGEL = Vector2i(250, rij); O = Vector3(15000, 0, rij * 120.0)
	er_al = {}; for o in [spel.vies, g.buurt, g.wereld]: for c in o.get_children(): er_al[c.get_instance_id()] = 1
	st = "in"; n = Node3D.new(); g.wereld.add_child(n); n.position = O - Vector3(W * .5, 0, D * .5); vak = Kaartdata.Vak.new(); vak.een = 0; var r := RandomNumberGenerator.new(); r.seed = id; dingen.clear()
	if zaak != "": _bouw_zaak(); return
	var kl: Color = [Color(.62, .58, .50), Color(.50, .56, .50), Color(.60, .50, .42), Color(.55, .57, .62), Color(.66, .62, .40), Color(.58, .44, .44)][r.randi() % 6]; var m := Inb._m("bi_muur" + kl.to_html(), kl, .92); var tap: Color = [Color(.24, .07, .06), Color(.09, .13, .22), Color(.20, .19, .15), Color(.10, .19, .12)][r.randi() % 4]; var stof := Inb._m("bi_stof" + tap.to_html(), tap, .95); var th := _k("thema") % 9
	var hout := Inb._m("bi_hout", Color(.30, .19, .11), .55); var donker := Inb._m("bi_donker", Color(.03, .03, .035), .3); var plafond := Inb._m("bi_plafond", Color(.72, .71, .68), .95); var linnen := Inb._m("bi_linnen", Color(.74, .73, .70), .95); var vk: int = r.randi() % 4; var vloer := Inb._m("bi_vloer%d" % vk, [Color(.34, .23, .14), Color(.24, .15, .09), Color(.42, .33, .22), Color(.30, .29, .27)][vk], .5)
	var b = Bw.Bouw.new(); b.doos(vloer, Vector3(W * .5, -.05, D * .5), Vector3(W + .3, .1, D + .3)); b.doos(plafond, Vector3(W * .5, H + .06, D * .5), Vector3(W + .4, .12, D + .4))
	for i in 11: b.doos(Inb._m("bi_naad", Color(.10, .07, .045), .8), Vector3(W * .5, .001, .35 + i * .72), Vector3(W, .003, .006))
	_wand(b, Vector2(0, 0), Vector2(W, 0), [[5.2, .95]], m); _wand(b, Vector2(0, D), Vector2(W, D), [], m); _wand(b, Vector2(0, 0), Vector2(0, D), [], m); _wand(b, Vector2(W, 0), Vector2(W, D), [], m)
	_wand(b, Vector2(4.4, 0), Vector2(4.4, D), [[2.6, .95], [6.4, .95]], m); _wand(b, Vector2(6.0, 0), Vector2(6.0, D), [[2.9, .95], [6.0, .95]], m); _wand(b, Vector2(0, 5.0), Vector2(4.4, 5.0), [[3.2, 1.5]], m); _wand(b, Vector2(6.0, 4.5), Vector2(W, 4.5), [], m)
	_blok(Vector2(5.2, -.12), Vector2(.6, .06)); var dag_: float = clampf(1.0 - absf(g.dag.uur - 13.0) / 8.0, 0.02, 1.0); var licht_ := Inb._m("bi_raam", Color(.55, .65, .75), .4, .9); Bw._m["bi_raam"].emission_energy_multiplier = .05 + 1.5 * dag_
	for q in [[Vector3(2.1, 1.45, .075), Vector3(2.6, 1.35, .02)], [Vector3(7.8, 1.45, .075), Vector3(1.6, 1.2, .02)], [Vector3(1.4, 1.55, D - .075), Vector3(1.3, .95, .02)]]:
		b.doos(licht_, q[0], q[1]); for s in [-1.0, 0.0, 1.0]: b.doos("wit", q[0] + Vector3(s * q[1].x * .5, 0, .01 if q[0].z < 1 else -.01), Vector3(.07, q[1].y + .07, .05))
		for s in [-1.0, 1.0]: b.doos("wit", q[0] + Vector3(0, s * q[1].y * .5, 0), Vector3(q[1].x + .07, .07, .06)); b.doos(stof, q[0] + Vector3(s * (q[1].x * .5 + .18), -.05, .07 if q[0].z < 1 else -.07), Vector3(.34, q[1].y + .5, .07))
	b.doos(Inb._m("bi_kleed%d" % (r.seed % 5), Color(tap.g * 1.6 + .05, tap.r * 1.2 + .04, tap.b * 1.3 + .05), .98), Vector3(2.2, .006, 2.5), Vector3(2.4, .012, 1.8)); b.doos(hout, Vector3(4.55, 1.5, 1.2), Vector3(.06, .10, .9)); for i in 4: b.doos([stof, donker, linnen, hout][i], Vector3(4.62, 1.18, .88 + i * .21), Vector3(.10, .62, .17))
	var mi := MeshInstance3D.new(); mi.mesh = b.klaar(); n.add_child(mi); var v := {"n": n}
	for p in [Vector3(2.2, 2.35, 2.5), Vector3(2.0, 2.35, 6.5), Vector3(5.2, 2.35, 4.0), Vector3(7.8, 2.35, 2.2), Vector3(7.8, 2.35, 6.2)]: Inb._lamp(v, p, 1.15, 6.5, Color(1.0, .80, .58)); var kb = Bw.Bouw.new(); kb.rond("lamp", Vector3.ZERO, Vector3(0, .12, 0), .09, .05, 14); var km := MeshInstance3D.new(); km.mesh = kb.klaar(); km.position = p + Vector3(0, .10, 0); n.add_child(km)
	_meubels(r, th, stof, hout, donker, linnen); Kaartdata.laad().va[TEGEL] = vak
	var z := Vector3(5.2, 0, .75); g.jebbe.plaats(n.position + z, PI); g.cy = PI; g.vorig_p = Vector3.INF; g.wereld.tik(g.jebbe.position, true); g.sfx.speel("deur", g.jebbe.position, -5)
	_zet_bewoner()
func _bouw_zaak() -> void:
	spel.zaken.bouw(zaak); Kaartdata.laad().va[TEGEL] = vak; g.jebbe.plaats(n.position + Vector3(5.2, 0, .8), PI); g.cy = PI; g.vorig_p = Vector3.INF; g.wereld.tik(g.jebbe.position, true); g.sfx.speel("deur", g.jebbe.position, -5); bew_t = 0.0; bew_st = ""; spel.zaken.bemand()
func _meubels(r: RandomNumberGenerator, th: int, stof: String, hout: String, donker: String, linnen: String) -> void:
	_maak("naar buiten", "deur", Vector3(5.2, 0, .02), 0.0, Vector2(.4, .02), 0.0, func(b): b.doos("deur", Vector3(0, 1.03, 0), Vector3(.92, 2.06, .06)); b.rond("staal", Vector3(.36, 1.02, .03), Vector3(.36, 1.02, .10), .02, .02, 8); b.doos("staal", Vector3(.33, 1.02, .10), Vector3(.12, .02, .02)); b.rond("knol", Vector3(.36, .90, .03), Vector3(.36, .90, .045), .022, .022, 12), .9)
	_maak("de bank", "bank", Vector3(.62, 0, 2.5), -PI * .5, Vector2(1.02, .46), .8, func(b):
		b.doos(stof, Vector3(0, .24, .02), Vector3(2.0, .30, .82)); b.doos(stof, Vector3(0, .62, .36), Vector3(2.0, .52, .18), Basis(Vector3.RIGHT, .12))
		for s in [-1.0, 1.0]: b.doos(stof, Vector3(s * .93, .42, .02), Vector3(.18, .38, .84)); b.doos(stof, Vector3(s * .42, .43, -.03), Vector3(.80, .13, .66)); b.doos(hout, Vector3(s * .85, .05, -.3), Vector3(.06, .1, .06))
		b.doos(linnen, Vector3(-.62, .62, .12), Vector3(.40, .38, .12), Basis(Vector3.RIGHT, .3)))
	_maak("de televisie", "tv", Vector3(4.05, 0, 2.5), PI * .5, Vector2(.75, .20), .5, func(b): b.doos(hout, Vector3(0, .22, 0), Vector3(1.5, .42, .40)); b.doos(donker, Vector3(0, .82, .04), Vector3(1.12, .66, .05)); b.doos(donker, Vector3(0, .47, .04), Vector3(.30, .06, .16)); b.doos(Inb._m("bi_scherm", Color(.20, .32, .42), .2, 1.1), Vector3(0, .82, .012), Vector3(1.05, .59, .012)))
	_maak("de salontafel", "tafel", Vector3(2.0, 0, 2.5), PI * .5, Vector2(.50, .28), .4, func(b):
		b.doos(hout, Vector3(0, .38, 0), Vector3(1.0, .05, .55)); for x in [-.44, .44]: for z in [-.22, .22]: b.doos(hout, Vector3(x, .18, z), Vector3(.05, .36, .05))
		b.rond("wit", Vector3(.2, .405, .05), Vector3(.2, .50, .05), .035, .04, 12); b.doos(linnen, Vector3(-.2, .41, -.05), Vector3(.22, .012, .30), Basis(Vector3.UP, .4)))
	_maak("het dressoir", "kast", Vector3(2.0, 0, 4.72), PI, Vector2(.75, .21), .85, func(b):
		b.doos(hout, Vector3(0, .42, 0), Vector3(1.5, .80, .42)); for i in 3: b.doos(donker, Vector3(-.5 + i * .5, .42, .213), Vector3(.012, .7, .005)); b.rond("knol", Vector3(-.3 + i * .5, .45, .21), Vector3(-.3 + i * .5, .45, .235), .015, .015, 8)
		b.rond("blauw", Vector3(.45, .82, 0), Vector3(.45, 1.05, 0), .07, .05, 14); b.doos(hout, Vector3(-.4, .94, .05), Vector3(.18, .24, .02), Basis(Vector3.RIGHT, -.2)))
	_maak("de koelkast", "koelkast", Vector3(3.95, 0, 7.6), PI, Vector2(.30, .31), 1.8, func(b): b.doos("wit", Vector3(0, .90, 0), Vector3(.60, 1.78, .60)); b.doos("staal", Vector3(-.24, 1.15, .32), Vector3(.02, .4, .03)); b.doos(donker, Vector3(0, .62, .302), Vector3(.6, .01, .004)); b.doos("rood", Vector3(.1, 1.4, .303), Vector3(.05, .05, .01)))
	_maak("het aanrecht", "aanrecht", Vector3(1.6, 0, 7.66), PI, Vector2(1.5, .30), .9, func(b):
		b.doos("wit", Vector3(0, .44, 0), Vector3(3.0, .84, .58)); b.doos(donker, Vector3(0, .89, .01), Vector3(3.02, .04, .62)); b.doos("staal", Vector3(.6, .905, 0), Vector3(.5, .012, .4)); b.rond("staal", Vector3(.6, .9, -.2), Vector3(.6, 1.18, -.2), .013, .013, 8); b.doos("staal", Vector3(.6, 1.18, -.1), Vector3(.02, .02, .2))
		for i in 5: b.doos(donker, Vector3(-1.2 + i * .6, .46, .292), Vector3(.008, .76, .004)); b.doos("staal", Vector3(-1.0 + i * .6, .75, .30), Vector3(.14, .012, .02))
		for i in 4: b.doos("wit", Vector3(-1.1 + i * .62, 1.75, -.10), Vector3(.60, .62, .34)))
	_maak("de keukentafel", "tafel", Vector3(1.3, 0, 5.95), 0.0, Vector2(.60, .38), .75, func(b):
		b.doos(hout, Vector3(0, .73, 0), Vector3(1.2, .04, .76)); for x in [-.54, .54]: for z in [-.32, .32]: b.doos(hout, Vector3(x, .36, z), Vector3(.05, .72, .05))
		b.rond("wit", Vector3(0, .75, 0), Vector3(0, .77, 0), .13, .13, 18); b.rond("rood", Vector3(0, .77, 0), Vector3(0, .84, 0), .035, .03, 10))
	_maak("het bed", "bed", Vector3(8.55, 0, 2.2), PI * .5, Vector2(.82, 1.0), .5, func(b):
		b.doos(hout, Vector3(0, .20, 0), Vector3(1.64, .24, 2.04)); b.doos(linnen, Vector3(0, .42, 0), Vector3(1.56, .22, 1.96)); b.doos(stof, Vector3(0, .56, -.25), Vector3(1.62, .10, 1.42)); b.doos(hout, Vector3(0, .60, 1.0), Vector3(1.68, .85, .06))
		for s in [-1.0, 1.0]: b.doos("wit", Vector3(s * .40, .60, .72), Vector3(.62, .14, .40), Basis(Vector3.RIGHT, -.15))
		if _thuis() == "slaapt": b.rond(stof, Vector3(.38, .62, .35), Vector3(.38, .60, -.85), .20, .13, 12); b.rond(Inb._m("bi_haar", Color(.16, .10, .06), .9), Vector3(.38, .70, .62), Vector3(.38, .72, .82), .10, .08, 12))
	_maak("de kledingkast", "kast", Vector3(7.0, 0, 4.18), PI, Vector2(.80, .28), 2.1, func(b): b.doos("wit", Vector3(0, 1.05, 0), Vector3(1.6, 2.08, .56)); for i in 2: b.doos(donker, Vector3(-.0 + i * .001, 1.05, .283), Vector3(.01, 1.95, .004)); b.doos("staal", Vector3(-.06 + i * .12, 1.05, .30), Vector3(.015, .22, .02)))
	_maak("de wc", "wc", Vector3(9.15, 0, 6.8), PI * .5, Vector2(.21, .32), .45, func(b): b.rond("wit", Vector3(0, 0, -.06), Vector3(0, .40, -.06), .13, .20, 18); b.doos("wit", Vector3(0, .62, .22), Vector3(.40, .36, .18)); b.rond("wit", Vector3(0, .40, -.06), Vector3(0, .43, -.06), .21, .21, 20); b.doos("staal", Vector3(0, .81, .22), Vector3(.08, .02, .05)))
	_maak("de wasmachine", "was", Vector3(6.4, 0, 7.6), PI, Vector2(.30, .30), .85, func(b): b.doos("wit", Vector3(0, .43, 0), Vector3(.60, .85, .58)); b.rond(donker, Vector3(0, .42, .29), Vector3(0, .42, .305), .17, .17, 24); b.ring("staal", Vector3(0, .42, .30), Vector3.BACK, .185, .018, 24, 8); b.rond("staal", Vector3(.2, .76, .29), Vector3(.2, .76, .32), .03, .03, 12))
	_maak("de wastafel", "aanrecht", Vector3(7.6, 0, 7.72), PI, Vector2(.28, .22), .85, func(b): b.doos("wit", Vector3(0, .80, 0), Vector3(.56, .14, .42)); b.doos("wit", Vector3(0, .36, -.08), Vector3(.16, .72, .16)); b.rond("staal", Vector3(0, .87, -.14), Vector3(0, 1.0, -.14), .012, .012, 8); b.doos(Inb._m("bi_spiegel", Color(.62, .68, .72), .05), Vector3(0, 1.5, -.19), Vector3(.5, .7, .01)))
	match th:      # het ene ding dat er niet hoort. Niemand zegt er iets over
		1: for i in 11: var u := r.randf_range(.6, 3.9); _maak("de klok", "klok", Vector3(.09, 1.05 + (i % 3) * .48, .7 + i * .36), PI * .5, Vector2(.1, .02), 0.0, func(b): b.rond("wit", Vector3.ZERO, Vector3(0, 0, .03), .15, .15, 20); b.doos("zwart", Vector3(sin(u) * .05, cos(u) * .05, .035), Vector3(.016, .10, .008), Basis(Vector3.BACK, -u)); b.doos("zwart", Vector3(sin(u * 5.0) * .06, cos(u * 5.0) * .06, .037), Vector3(.01, .13, .008), Basis(Vector3.BACK, -u * 5.0)), 1.35)
		2: for i in 7: _maak("een schilderij van een lege stoel", "schilderij", Vector3(.55 + i * .55, 1.55, 4.92), PI, Vector2(.2, .02), 0.0, func(b): b.doos(hout, Vector3.ZERO, Vector3(.44, .56, .03)); b.doos("creme", Vector3(0, 0, .017), Vector3(.36, .48, .01)); b.doos("wit", Vector3(0, -.08, .025), Vector3(.12, .02, .01)); b.doos("wit", Vector3(.05, .0, .025), Vector3(.02, .18, .01)); for s in [-.05, .05]: b.doos("wit", Vector3(s, -.13, .025), Vector3(.015, .10, .01)), 1.0)
		3: for i in 22: _maak("een tuinkabouter", "kabouter", Vector3(r.randf_range(.4, 4.0), 0, r.randf_range(.5, 1.1) if i < 14 else r.randf_range(3.5, 4.3)), r.randf() * TAU, Vector2(.06, .06), 0.0, func(b): b.rond("blauw", Vector3.ZERO, Vector3(0, .16, 0), .07, .05, 10); b.rond("creme", Vector3(0, .16, 0), Vector3(0, .24, 0), .045, .04, 10); b.rond("rood", Vector3(0, .23, 0), Vector3(0, .40, 0), .055, .005, 10), .35)
		4: _maak("een witte tuinstoel", "stoel", Vector3(3.1, 0, .9), PI * .8, Vector2(.25, .25), .6, func(b): b.d = {}; pass, .5); dingen[-1].n.mesh = spel.stil._maak_stoel()
		5: for i in 5: _maak("nog een koelkast", "koelkast", Vector3(4.72 if i < 3 else .45, 0, [3.6, 4.4, 7.4, .5, 4.4][i]), PI * .5, Vector2(.28, .28), 1.6, func(b): b.doos("wit", Vector3(0, .8, 0), Vector3(.55, 1.6, .55)); b.doos("staal", Vector3(-.2, 1.0, .29), Vector3(.02, .4, .03)))
		6: _maak("een tweede voordeur", "deur2", Vector3(3.6, 0, .09), 0.0, Vector2(.4, .03), 0.0, func(b): b.doos("deur", Vector3(0, 1.03, 0), Vector3(.92, 2.06, .06)); b.rond("knol", Vector3(.36, .95, .03), Vector3(.36, .95, .06), .03, .03, 12), .9)
# ------------------------------------------------------------------ wie er woont
func _zet_bewoner() -> void:
	bew_t = 0.0; bew_st = ""; var th := _thuis(); if th == "weg" or huis().get("ko", false) and huis().ko == g.dag.dag: return
	bew_st = "slaapt" if th == "slaapt" else "ziet"
	if th == "wakker": _bew_op(Vector2(3.0, 6.4) if not binnengelaten else Vector2(5.2, 2.2), "loop")
func _bew_op(p: Vector2, wat_: String) -> void:
	var U = g.buurt; var nm := _bewoner(); var w = U._maak_loper(nm, id & 0xffff, ""); w.vast = true; w.p = p + Vector2(O.x - W * .5, O.z - D * .5); w.h = 0.0; w.dir = (_jp() - w.p).normalized(); w.deel["stuurt"] = _bew_loopt; w.deel["geen"] = true; w.deel["vak"] = TEGEL; w.deel["bi"] = wat_
	U.lopers.append(w); U._houding(w, .016); w.n.position = Vector3(w.p.x, 0, w.p.y); w.n.rotation.y = atan2(-w.dir.x, -w.dir.y); bew = w
func _bew_loopt(x, dt: float) -> void:
	var d: Vector2 = _jp() - x.p; x.deel["let_op"] = g.jebbe.position + Vector3(0, 1.6, 0)
	if d.length() > (2.2 if bew_st != "eruit" else .9) or not x.deel.get("bi_z", true) and d.length() > .6: spel.figuren._loop_doel(x, _jp(), 1.5 if bew_st != "eruit" else 2.6, dt)
	else: spel.straat.sta(x, dt, d)
func lawaai(erg: float) -> void:
	## iets kapot of een kast open: wie slaapt kan wakker worden
	if bew_st == "slaapt" and randf() < erg: _bew_op(Vector2(7.2, 1.4), "loop"); bew_st = "ziet"; bew_t = 0.0; binnengelaten = false; g.rijder.zeg("In de slaapkamer valt iemand uit bed.", 2.5)
	elif bew_st in ["", "ok"] and bew != null and erg > .5 and binnengelaten: binnengelaten = false; bew_st = "ziet"; bew_t = 2.0
func _bew_tik(dt: float) -> void:
	bew_t += dt
	if bew == null: return
	if not is_instance_valid(bew.n) or not bew in g.buurt.lopers: huis()["ko"] = g.dag.dag; bew = null; bew_st = ""; _bewaar(); return
	var zicht: bool = Kaartdata.laad().zicht(Vector3(bew.p.x, 1.2, bew.p.y), g.jebbe.position + Vector3(0, 1.2, 0)); var af: float = bew.p.distance_to(_jp()); bew.deel["bi_z"] = zicht
	match bew_st:
		"ziet":
			if binnengelaten: bew_st = "ok"; return
			if zicht and af < 5.0 and bew_t > 1.0 and spel.keuzes.is_empty(): bew_st = "vraag"; bew_t = 0.0; Geb.zet(bew, "praat"); _roep("wie"); _na(2.8, _wie_ben_jij)
		"bang": if bew_t > 3.0: _roep("bel"); politie_t = 20.0; bew_st = "eruit"; bew_t = 0.0; Geb.zet(bew, "bel")
		"eruit": if af < 1.3 and bew_t > 2.5 and not bezig and g.jebbe.kan_iets(): Geb.weg(bew); _roep("weg"); eruit(true)
func _wie_ben_jij() -> void:
	if bew == null or st != "in": return
	Geb.zet(bew, "luister"); spel._kies([["De slotenmaker", _lieg], ["Sorry. Verkeerd huis", func(): _roep("fout"); bew_st = "eruit"; bew_t = 0.0], ["Niks zeggen", func(): bew_st = "bang"; bew_t = 0.0]], "", 12.0, func(): bew_st = "bang"; bew_t = 0.0)
func _lieg() -> void:
	if _k(["lieg", g.dag.dag]) % 100 < 45: _roep("slot"); baan = true; binnengelaten = true; bew_st = "ok"
	else: _roep("nee"); bew_st = "bang"; bew_t = 0.0
# ------------------------------------------------------------------ de spullen
func _bij() -> int:
	var b := -1; var bd := 9.0; var kijk_ := Vector2(-sin(g.jebbe.rotation.y), -cos(g.jebbe.rotation.y)) if "rotation" in g.jebbe else Vector2.ZERO
	for i in dingen.size():
		var q: Dictionary = dingen[i]; if q.stuk: continue
		var d: Vector2 = q.p - _jp(); var af := d.length(); if af > q.r: continue
		af -= d.normalized().dot(kijk_) * .5; if af < bd: bd = af; b = i
	return b
func _sluip(q: Dictionary) -> String: return "%s_%d" % [q.k, dingen.find(q)]
func _al(q: Dictionary) -> bool:
	var h := huis(); var l: Array = h.get("leeg", []); if _sluip(q) in l: return true
	l.append(_sluip(q)); h["leeg"] = l; _bewaar(); return false
func _ding(q: Dictionary) -> void:
	var l := []; var P: Vector3 = g.jebbe.position
	if str(q.k).begins_with("zk_"): spel.zaken.ding(q); return
	match q.k:
		"deur":
			if baan and not huis().get("goed", false): l = [["Het slot maken", _maak_slot]]
			l.append(["Naar buiten", eruit])
		"deur2": g.rijder.zeg("Deze deur gaat naar buiten.\nBuiten is er niet.", 4.0); return
		"bank": l = [["Tussen de kussens voelen", _zoek.bind(q, 12)], ["Erop poepen", _poep.bind(q)], ["Kapot maken", _sloop.bind(q)]]
		"bed": l = [["Onder het matras voelen", _zoek.bind(q, 45)], ["Erop poepen", _poep.bind(q)], ["Kapot maken", _sloop.bind(q)]]
		"tv": l = [["Kijken", func(): g.rijder.zeg(["Een programma over iemand die tv kijkt. Hij heeft jouw trui aan.", "Het weer van gisteren.", "Een man leest rustig de nummers van bussen voor.", "Testbeeld. Het beweegt een beetje."][_k(["tv", g.dag.dag]) % 4], 5.0)], ["Meenemen", _tv.bind(q)], ["Kapot maken", _sloop.bind(q)]]
		"kast": l = [["Doorzoeken", _zoek.bind(q, 35)], ["Kapot maken", _sloop.bind(q)]]
		"was": l = [["Openmaken", _zoek.bind(q, 0)], ["Kapot maken", _sloop.bind(q)]]
		"koelkast": l = [["Openmaken", func(): g.sfx.speel("tik", P, -4, .6); g.rijder.zeg(["Eén augurk. Er staat een naam op.", "Kaas. Heel veel kaas.", "Een schoen. Hij is koud.", "Alles staat op alfabet. Ook de boter.", "Nog een kleinere koelkast.", "Leeg. Het lampje zoemt een bekend liedje."][_k(["koel", dingen.find(q)]) % 6], 4.0)], ["Kapot maken", _sloop.bind(q)]]
		"wc": l = [["Gebruiken", func(): g.sfx.speel("glij", P, -8, .7); g.rijder.zeg("Je trekt door. Ergens in huis trekt ook iemand door.", 4.0)], ["Doortrekken", func(): g.sfx.speel("glij", P, -6, .8)]]
		"aanrecht": l = [["De kraan openzetten", func(): g.sfx.speel("glij", P, -10, 1.4); g.rijder.zeg("Er komt water uit. Precies genoeg.", 3.0)], ["Kapot maken", _sloop.bind(q)]]
		"klok": g.rijder.zeg("%d over %d. Dat klopt niet, maar wel bijna." % [_k(dingen.find(q)) % 59 + 1, _k([dingen.find(q), 2]) % 12 + 1], 3.0); return
		"schilderij": g.rijder.zeg("Een lege stoel. Op het volgende schilderij staat hij iets dichterbij.", 4.0); return
		"kabouter": l = [["Omdraaien", func(): q.n.rotation.y += PI; g.sfx.speel("tik", P, -8, 1.6)], ["Meenemen", func(): q.stuk = true; q.n.visible = false; g.rijder.zeg("Je hebt een tuinkabouter. De anderen kijken.", 3.5)]]
		"stoel": g.rijder.zeg("Hij staat met de rug naar de kerk.", 3.5); return
		_: l = [["Kapot maken", _sloop.bind(q)]]
	l.append(["Laat maar", func(): pass]); spel._kies(l, q.naam.capitalize() if q.k != "deur" else "De voordeur", 25.0)
func _zoek(q: Dictionary, euro: int) -> void:
	g.sfx.speel("blok", g.jebbe.position, -10, 1.3); lawaai(.12)
	if _al(q): g.rijder.zeg("Hier heb je al gezocht.", 2.5); return
	var r := _k(["zoek", _sluip(q)]) % 100
	if q.k == "was" or r < 16: luiers += 3; _bewaar(); g.rijder.zeg("Een pak luiers. Drie stuks. Schoon.\nJe hebt er nu %d." % luiers, 4.0)
	elif r < 62 and euro > 0: spel.figuren.euro(float(1 + r * euro / 62), "Gevonden.")
	else: g.rijder.zeg(["Een foto van jou. Je weet niet waar die genomen is.", "Bonnetjes. Allemaal van dezelfde kaas.", "Een sleutel van een ander huis.", "Garantiebewijs van een zeearend.", "Een envelop met jouw naam. Hij is leeg.", "Batterijen. Op volgorde van leeftijd."][r % 6], 4.5)
func _tv(q: Dictionary) -> void: q.stuk = true; q.n.visible = false; tvs += 1; huis()["tv"] = true; _bewaar(); lawaai(.25); g.sfx.speel("blok", g.jebbe.position, -4, .8); g.rijder.zeg("Je hebt een televisie onder je arm. Hij staat nog aan.\nHennie koopt alles.", 4.5); if bew != null and binnengelaten: binnengelaten = false; bew_st = "bang"; bew_t = 1.0
func _sloop(q: Dictionary) -> void:
	q.stuk = true; g.jebbe.draai(Vector3(q.p.x - _jp().x, 0, q.p.y - _jp().y), 1.0); g.sfx.speel("krak", g.jebbe.position, 0, randf_range(.8, 1.1)); g.sfx.speel("dreun%d" % (randi() % 3), g.jebbe.position, -4); lawaai(.8); var t := create_tween(); t.set_parallel(); t.tween_property(q.n, "scale:y", .38, .22); t.tween_property(q.n, "rotation:z", randf_range(-.14, .14), .22)
	if bew != null and bew_st in ["ok", "ziet"]: _roep("bank"); binnengelaten = false; bew_st = "bang"; bew_t = 0.0
func _poep(q: Dictionary) -> void:
	g.sfx.speel("poep", g.jebbe.position, 0); var b = Bw.Bouw.new(); var m := Inb._m("bi_poep", Color(.13, .07, .03), .55); b.rond(m, Vector3.ZERO, Vector3(0, .05, 0), .075, .055, 14); b.rond(m, Vector3(0, .05, 0), Vector3(.01, .095, 0), .052, .034, 14); b.rond(m, Vector3(.01, .095, 0), Vector3(.0, .145, .01), .030, .003, 12); var x := MeshInstance3D.new(); x.mesh = b.klaar(); n.add_child(x); x.position = Vector3(q.p.x, .50 if q.k == "bank" else .62, q.p.y) - n.position; spel.stil.schrijf("plas"); g.rijder.zeg("Je voelt je opgelucht. De %s niet." % str(q.k), 3.5); lawaai(.1)
	if bew != null: _roep("bank"); binnengelaten = false; bew_st = "bang"; bew_t = 0.0
func _maak_slot() -> void: _pin_start(func(goed: bool):
	if goed: huis()["goed"] = true; baan = false; _bewaar(); _roep("klaar"); spel.figuren.euro(20.0, "Een slot gemaakt."); bew_st = "ok"
	else: g.rijder.zeg("Er zit nu een pen te veel in. Je legt hem op de mat.", 3.5))
var lucht := {}
func _lucht(in_: bool) -> void:
	## binnen hangt geen mist en komt het licht van de lampen. Buiten gaat alles terug zoals het was
	var e: Environment = g.env
	if in_:
		if lucht.is_empty(): for k in ["fog_density", "fog_height_density", "volumetric_fog_density", "volumetric_fog_ambient_inject", "ambient_light_energy", "ambient_light_sky_contribution"]: lucht[k] = e.get(k)
		e.fog_density = 0.0; e.fog_height_density = 0.0; e.volumetric_fog_density = 0.0; e.volumetric_fog_ambient_inject = 0.0; e.ambient_light_energy = .42; e.ambient_light_sky_contribution = .2; g.regen.emitting = false
	elif lucht.size():
		for k in lucht: e.set(k, lucht[k])
		lucht = {}
func _process(_dt: float) -> void: if g: _lucht(st == "in" or spel.uitb != null and spel.uitb.binnen())      # na het weer, dat elk beeld zijn eigen mist zet
func na(dt: float) -> void:
	klok += dt
	if straks.is_valid(): straks_t -= dt; if straks_t <= 0.0: var f := straks; straks = Callable(); f.call()
	if pin != null and pin.visible:
		pin.x = pingpong(klok * .9 * pin_v, 1.0); pin.queue_redraw()
		if st == "peuter" and (deur.is_empty() or Vector2(deur.p.x, deur.p.z).distance_to(_jp()) > 2.0) or not g.jebbe.kan_iets(): pin.visible = false; st = "" if st == "peuter" else st
	if politie_t >= 0.0:
		politie_t -= dt
		if politie_t < 0.0:
			if st == "in":
				politie_t = 6.0; g.sfx.speel("bel_deur", g.jebbe.position, -6)
			else: spel.figuren.politie_kent = true; spel.figuren.roep_agent(_jp(), "stop"); politie_t = -1.0
	if st == "in":
		if not bezig and g.jebbe.position.x < 14000.0: _leeg(); st = ""; return      # taxi, ziekenhuis: het huis is weg
		_bew_tik(dt)
