extends Node
## Slagerij Het Lieve Mensje: een parodie op de vleesindustrie, waarin dieren de klant zijn en de mens het product.
## Busje pakken, iemand meenemen, uitladen, slachten (of loslaten: dat kan altijd), verkopen, uitbreiden.
const Sl := preload("res://scripts/nl_slagerij.gd"); const Vies := preload("res://scripts/nl_vies.gd"); const Stem := preload("res://scripts/nl_stem.gd"); const O_ := preload("res://scripts/nl_menudelen.gd")
const PAD := "user://slagerij.cfg"
const DEEL := {"oog": ["Oog", 15, 2], "oor": ["Oor", 12, 2], "arm": ["Arm", 45, 2], "been": ["Been", 60, 2], "hoofd": ["Half hoofd", 75, 2], "hart": ["Hart", 40, 1], "lever": ["Lever", 25, 1], "ribben": ["Spareribs", 50, 2], "gehakt": ["Gehakt", 35, 0], "melk": ["Melk", 18, 0]}
const VAKKEN := ["oog", "oor", "hart", "lever", "gehakt", "ribben", "hoofd", "arm", "been"]
const UP := {"molen": ["Gehaktmolen", 300, "Van armen en benen maak je gehakt. Meer porties, zelfde mens."], "heilig": ["Heilig slachten", 350, "Voor de Kerk van het Heilige Pizzapiraatje. Gezegend vlees is anderhalf keer zo duur."], "markt": ["De Vleesmarkt", 400, "Een geheime website. Dieren met vreemde wensen en veel geld."], "bus": ["Grotere bedrijfsauto", 450, "Vier mensen per rit in plaats van een."], "machine": ["Automatische slachtmachine", 900, "Mens erin, stukjes eruit. Je hoeft er niet eens bij te zijn."]}
const DIER := {"koe": 1.0, "varken": 1.0, "schaap": 1.0, "eend": 1.0}
const ORDERS := [
	["Eend4ever", "Alleen linkeroren. Drie stuks. Ik controleer dat.", {"oor": 3}, "", 160], ["BioBert (varken)", "Scharrelmens, met uitzicht gehouden. Twee armen.", {"arm": 2}, "", 260], ["Klara-14", "Ik wil dat hij een feesthoedje op had. Vraag niet waarom.", {"hart": 1}, "hoed", 380],
	["Anonieme gans", "Geslacht in een disco. Met lampen. Een half hoofd.", {"hoofd": 1}, "disco", 420], ["Schaap in Wolfskleren", "Confetti in plaats van bloed. Mijn dochter is jarig.", {"ribben": 1}, "confetti", 400], ["Bertha 38", "Vier ogen. Het is voor een spel.", {"oog": 4}, "", 210],
	["Knorretje_NL", "Drie bakjes gehakt van iemand met een vast contract.", {"gehakt": 3}, "", 330], ["De Stal, afdeling inkoop", "Twee benen en een lever. Op factuur. Onder vermelding van 'kantinefeest'.", {"been": 2, "lever": 1}, "", 450]]
const VRIJ := ["%s is vrij en laat een recensie achter: 'Vriendelijk personeel, weinig beenruimte.'", "%s rent weg en eet voortaan alleen nog bonen.", "%s bedankt je, en vraagt of je ook naar het station rijdt.", "%s is weer thuis. Niemand gelooft het verhaal."]
var g; var spel; var wagen = null; var lading: Array = []; var geld := 0; var vrd := {}; var gezegend := 0; var up := {}; var hok: Array = []; var order := -1; var gedaan := 0; var teller := 0; var stijl := ""
var pand: Node3D; var pui: Node3D = null; var pui_t := 0.0; var node: Node3D; var stal: Array = []; var bak: Node3D; var vak_oud := ""; var klanten: Array = []; var kl_t := 4.0; var mach_t := 0.0; var bons := 9.0; var klok := 0.0; var machine: Node3D; var molen: Node3D; var altaar: Node3D; var krat; var bezig := 0.0; var staat := {}
static var _mat := {}
static func stuk(n: String) -> Mesh: return load("res://assets/slager/%s.res" % n)
static func huid(ruw := .32) -> StandardMaterial3D:
	if not _mat.has(ruw): var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = ruw; m.albedo_color = Color(.86, .82, .80); _mat[ruw] = m
	return _mat[ruw]
func start(m, s) -> void:
	g = m; spel = s; name = "slager"; node = Node3D.new(); g.add_child(node); bak = Node3D.new(); node.add_child(bak); for k in DEEL: vrd[k] = 0
	var cf := ConfigFile.new()
	if cf.load(PAD) == OK:
		geld = maxi(0, int(cf.get_value("zaak", "geld", 0))); gezegend = maxi(0, int(cf.get_value("zaak", "gezegend", 0))); var a = cf.get_value("zaak", "voorraad", {}); var u = cf.get_value("zaak", "upgrades", [])
		if a is Dictionary: for k in DEEL: vrd[k] = clampi(int(a.get(k, 0)), 0, 999)
		if u is Array: for k in u: if UP.has(k): up[k] = true
	_bouw_up(); _pand()
func bewaar() -> void:
	if spel.samen() and not g.net.is_host(): return      # bij samen spelen is het de zaak van de host
	var cf := ConfigFile.new(); cf.set_value("zaak", "geld", geld); cf.set_value("zaak", "voorraad", vrd); cf.set_value("zaak", "upgrades", up.keys()); cf.set_value("zaak", "gezegend", gezegend); cf.save(PAD)
func alles() -> Dictionary: return {"geld": geld, "vrd": vrd, "up": up.keys(), "hok": hok, "order": order, "gez": gezegend, "stijl": stijl}
func neem(d) -> void:
	if not d is Dictionary: return
	geld = maxi(0, int(d.get("geld", 0))); gezegend = maxi(0, int(d.get("gez", 0))); order = clampi(int(d.get("order", -1)), -1, ORDERS.size() - 1); stijl = str(d.get("stijl", "")); up = {}; hok = []; klanten.map(func(q): q.n.queue_free()); klanten = []
	var v = d.get("vrd", {}); if v is Dictionary: for k in DEEL: vrd[k] = clampi(int(v.get(k, 0)), 0, 999)
	for k in d.get("up", []): if UP.has(k): up[k] = true
	for q in d.get("hok", []): if _goed(q): hok.append(q)
	_bouw_up(); vak_oud = ""
static func _goed(q) -> bool: return q is Dictionary and Stem.Z.has(str(q.get("wie", ""))) and q.get("kl") is Array and q.kl.size() == 3 and q.kl[0] is Color and q.kl[2] is Color
# ------------------------------------------------------------------ wat er kan met E
func _bij(p: Vector3, d: float) -> bool: return spel._dichtbij(p, d)
func _wagen_ok() -> bool: return wagen != null and wagen in g.verkeer.wagens and is_instance_valid(wagen.n)
func ruimte() -> int: return 4 if up.has("bus") else 1
func wagen_bij(d: float) -> bool: return _wagen_ok() and Vector2(wagen.pos.x - g.jebbe.position.x, wagen.pos.y - g.jebbe.position.z).length() < d
func wat() -> Array:
	if spel.film.bezig or g.verkeer.rijdt or bezig > 0.0: return []
	if lading.size() and _wagen_ok() and Vector2(wagen.pos.x - Sl.SDEUR.x, wagen.pos.y - Sl.SDEUR.z).length() < 26.0 and (_bij(Sl.SDEUR, 3.0) or wagen_bij(3.6)): return ["sl_uit", "E   %s uitladen      G   loslaten" % _namen(lading)] if hok.size() + lading.size() <= 8 else ["", "De scharrelruimte is vol"]
	if _bij(Sl.SDEUR, 1.7): return ["sl_in", "E   Slagerij Het Lieve Mensje"]
	if _bij(Sl.O + Vector3(22, 0, 1), 26.0):
		if _bij(Sl.UIT, 1.1): return ["sl_weg", "E   naar buiten"]
		if _bij(Sl.SLEUTEL, 1.5): return ["sl_bus", "E   bedrijfsbusje pakken"] if not _wagen_ok() or Vector2(wagen.pos.x - Sl.BUS.x, wagen.pos.y - Sl.BUS.z).length() > 25.0 else ["", "Het busje staat klaar voor de deur"]
		if _bij(Sl.STROOM, 1.7): return ["sl_slacht", "E   volgende: %s" % hok[0].wie.capitalize()] if hok.size() else ["", "De scharrelruimte is leeg. Haal eerst iemand op."]
		if hok.size() and _bij(Sl.HOK + Vector3(-1.6, 0, -1.4), 2.2): return ["sl_hok", "E   hek openzetten en iedereen loslaten"]
		if _bij(Sl.KANTOOR, 1.4): return ["sl_pc", "E   computer: uitbreiden en bestellingen"]
		if up.has("molen") and _bij(Sl.MOLEN, 1.7): return ["sl_molen", "E   arm of been door de molen"] if vrd.arm + vrd.been > 0 else ["", "Geen armen of benen meer om te malen"]
		if klanten.size() and _bij(Sl.BALIE, 1.7):
			var k = klanten[0]
			if k.klaar: return ["sl_koop", "E   verkopen: %s voor € %d" % [DEEL[k.wil][0].to_lower(), prijs(k.wil)]] if vrd[k.wil] > 0 else ["sl_nee", "E   'Dat is op'"]
	elif _wagen_ok() and wagen_bij(18.0):
		var w = _prooi()
		if w != null: return ["sl_pak", "E   %s in het busje trekken" % w.mens.naam.capitalize()] if lading.size() < ruimte() else ["", "Het busje is vol. Terug naar de slagerij."]
	return []
func _prooi():
	var b = null; var d := 1.9; var p := Vector2(g.jebbe.position.x, g.jebbe.position.z); var eigen: Array = g.net.spelers.values().map(func(s): return s.lijf)
	for w in g.buurt.lopers: if w.n.visible and not w in eigen and Stem.Z.has(w.mens.naam) and w.p.distance_to(p) < d: d = w.p.distance_to(p); b = w
	return b
func _namen(l: Array) -> String: return ", ".join(l.map(func(q): return q.wie.capitalize()))
func doe(w: String) -> void:
	match w:
		"sl_bus": _bus()
		"sl_in": spel.uitb._stap(Sl.BINNEN, -PI / 2)
		"sl_weg": spel.uitb._stap(Vector3(Sl.SDEUR.x, g.Wereld.hoogte(Sl.SDEUR), Sl.SDEUR.z), atan2(-Sl.SN.x, -Sl.SN.y))
		"sl_pak": _pak(_prooi())
		"sl_uit": spel.meld("slager", {"a": "uitladen", "l": lading.duplicate(true)}); lading = []; g.sfx.speel("deur", g.jebbe.position, 2)
		"sl_hok": spel.meld("slager", {"a": "vrij"})
		"sl_slacht": _slachtkeus()
		"sl_pc": _pc()
		"sl_molen": spel.meld("slager", {"a": "malen", "k": "arm" if vrd.arm > 0 else "been"})
		"sl_koop": spel.meld("slager", {"a": "koop", "id": klanten[0].id, "fooi": true}); Stem.speel("film_%s_klant" % g.karakter, g.jebbe, 1.6) if randf() < .35 else null
		"sl_nee": spel.meld("slager", {"a": "nee", "id": klanten[0].id})
func menu(l: Array) -> void:
	## regels voor het G-menu
	if lading.size() and wagen_bij(5.0): l.append(["%s loslaten" % _namen(lading), _los])
	if hok.size() and _bij(Sl.HOK, 5.0): l.append(["Iedereen in de scharrelruimte loslaten", func(): spel.meld("slager", {"a": "vrij"})])
func _los() -> void:
	for q in lading: _terug(q, g.jebbe.position)
	g.rijder.zeg(VRIJ.pick_random() % _namen(lading), 6.0); lading = []; g.sfx.speel("deur", g.jebbe.position, 0)
func _terug(q: Dictionary, p: Vector3) -> void:
	## weer gewoon als voorbijganger de straat op, zo hard mogelijk
	var k := Vector2i(roundi(p.x / 60.0), roundi(p.z / 120.0)); var l: Array = []
	for sx in [-1, 1]: for sz in [-1, 1]: if g.buurt.hoekpunt(k, sx, sz) != Vector2.INF: l.append_array(g.buurt._buren(k, sx, sz).filter(func(x): return not x[4]).map(func(x): return [x, sx, sz]))
	if l.is_empty(): return
	var x: Array = l.pick_random(); var u = g.buurt._maak_loper(q.wie, randi(), ""); u.k = x[0][0]; u.sx = x[0][1]; u.sz = x[0][2]; u.punten = x[0][3]; u.i = 1; u.plan = {"van": [k, x[1], x[2]]}; var pl: Vector3 = g.wereld.duw_stil(p + Vector3(randf_range(-1, 1), 0, randf_range(.6, 1.4)), .3); u.p = Vector2(pl.x, pl.z); u.v0 = 2.6; u.v = 1.0; u.h = g.wereld.hoogte(pl); u.dir = (u.punten[1] - u.p).normalized(); u.deel["schrik"] = 1.0; g.buurt.lopers.append(u)
# ------------------------------------------------------------------ busje en ophalen
func _bus() -> void:
	if _wagen_ok():
		if lading.size(): g.rijder.zeg("Je busje staat ergens met %s erin. Ga dat eerst halen." % _namen(lading), 4.0); return
		if not wagen.op_afstand: g.verkeer._weg(wagen)
	if g.jebbe.position.x > 14000.0: g.verkeer.buiten = Vector2(Sl.SDEUR.x, Sl.SDEUR.z)
	wagen = g.verkeer.uit_parkeervak({"p": Sl.BUS, "yaw": atan2(-.672, -.741), "t": 2, "c": Color(.80, .78, .74), "k": 5, "nodes": [], "v": {"d": []}, "box": AABB()}); _beplak(); g.sfx.speel("tik", Sl.SLEUTEL, 2, .8); g.rijder.zeg("Het busje staat voor de deur, in de Oudestraat. Haal iemand van straat: zet het busje in de buurt, stap uit en ga naast iemand staan.", 8.0)
func _beplak() -> void:
	## naam op de zijkanten, en de grote versie heeft een koelbak op het dak
	if not _wagen_ok(): return
	var o = wagen.n.get_node_or_null("reclame"); if o: o.name = "weg"; o.queue_free()
	var r := Node3D.new(); r.name = "reclame"; wagen.n.add_child(r)
	for s in [-1, 1]:
		for q in [["Het Lieve Mensje", 1.42, 44, Color(.45, .02, .03)], ["Vers van de straat", 1.22, 24, Color(.12, .10, .09)]]:
			var l := Label3D.new(); l.text = q[0]; l.font = O_.letter(true); l.font_size = q[2]; l.pixel_size = .005; l.modulate = q[3]; l.outline_size = 0; l.shaded = true; l.double_sided = false; l.position = Vector3(s * (wagen.M.W + .015), q[1], .95); l.rotation.y = s * PI / 2; r.add_child(l)
	if up.has("bus"):
		var m := Vies.stof(Color(.72, .71, .67), .35); Vies.ding(r, Vies.blok(Vector3(1.72, .62, 3.0)), Vector3(0, wagen.M.h + .28, .75), m); Vies.ding(r, Vies.blok(Vector3(1.76, .10, 3.04)), Vector3(0, wagen.M.h + .10, .75), Vies.stof(Color(.42, .025, .03), .4)); Vies.ding(r, Vies.blok(Vector3(1.1, .34, .5)), Vector3(0, wagen.M.h + .26, -.95), Vies.stof(Color(.2, .2, .21), .5))
func _pak(w) -> void:
	## van achteren, met een doek. Zolang je de muisknop vasthoudt; laat je los, dan ontsnapt hij
	if w == null or not w in g.buurt.lopers or not spel.geweld._vrij(): return
	bezig = 9.0; spel.geweld.doek_op(w, _verdoofd)
func _verdoofd(s, q: Dictionary) -> void: g.rijder.zeg("Je sleept %s naar de laadklep." % q.wie.capitalize(), 2.5); spel.scheet.straks.append([1.9, _weg.bind(s, q)])
func _weg(s, q: Dictionary) -> void:
	bezig = 0.0
	if not is_instance_valid(s) or not s in g.buurt.slacht or not _wagen_ok(): return
	g.buurt.slacht.erase(s); s.queue_free(); lading.append(q); g.sfx.speel("deur", Vector3(wagen.pos.x, 1, wagen.pos.y), 3, .8); g.sfx.speel("blok", Vector3(wagen.pos.x, 1, wagen.pos.y), 0, .7); bons = 5.0
	g.rijder.zeg("%s ligt in het busje (%d van %d).\nTerug naar de slagerij, of G om los te laten." % [q.wie.capitalize(), lading.size(), ruimte()], 6.0)
# ------------------------------------------------------------------ slachten, computer
func _slachtkeus() -> void:
	if hok.is_empty(): return
	var n: String = hok[0].wie.capitalize(); var l := [["Stroomstoot en slachten", _slacht.bind("stroom")]]
	l.append(["Onverdoofd slachten, en het bloed als melk verkopen", _slacht.bind("onverdoofd")])
	if up.has("heilig"): l.append(["Heilig slachten voor het Pizzapiraatje", _slacht.bind("heilig")])
	if up.has("machine"): l.append(["In de slachtmachine", func(): spel.meld("slager", {"a": "machine"})])
	l.append(["%s loslaten" % n, func(): spel.meld("slager", {"a": "vrij1"})]); l.append(["Toch even niet", func(): pass]); spel._kies(l, "%s kijkt je aan." % n)
func _slacht(wijze: String) -> void:
	if hok.is_empty() or spel.film.bezig: return
	var q: Dictionary = hok[0]; var k: Array = [g.karakter]; var m = spel.maat()
	if m and m.kar != g.karakter and m.p.distance_to(Vector2(Sl.STROOM.x, Sl.STROOM.z)) < 14.0: k.append(m.kar)
	spel.meld("film", {"n": "slacht", "kar": k, "wie": q.wie, "kl": q.kl, "wijze": wijze, "stijl": stijl})
func _pc() -> void:
	var l := []
	if order >= 0:
		var o: Array = ORDERS[order]; l.append([("Bestelling versturen aan %s: € %d" % [o[0], o[4]]) if _compleet() else "Bestelling van %s afzeggen" % o[0], func(): spel.meld("slager", {"a": "stuur" if _compleet() else "afzeggen"})])
	elif up.has("markt"): l.append(["Inloggen op De Vleesmarkt", _markt])
	for k in UP: if not up.has(k): l.append(["%s   € %d%s" % [UP[k][0], UP[k][1], "" if geld >= UP[k][1] else "   (te duur)"], _koop.bind(k)])
	l.append(["Uitloggen", func(): pass]); spel._kies(l, "Het Lieve Mensje BV      Kas: € %d%s" % [geld, "\n" + _ordertekst() if order >= 0 else ""], 60.0)
func _koop(k: String) -> void:
	if up.has(k) or not UP.has(k): return
	if geld < UP[k][1]: g.rijder.zeg("Daar heb je nog € %d voor nodig." % (UP[k][1] - geld), 3.0); return
	spel.meld("slager", {"a": "up", "k": k})
func _markt() -> void:
	var l := []; var r := range(ORDERS.size()); r.shuffle(); r = r.filter(func(i): return not ORDERS[i][2].has("gehakt") or up.has("molen")).slice(0, 3)
	for i in r: l.append(["%s: \"%s\"   € %d" % [ORDERS[i][0], ORDERS[i][1], ORDERS[i][4]], func(): spel.meld("slager", {"a": "order", "i": i})])
	l.append(["Snel wegklikken", func(): pass]); spel._kies(l, "De Vleesmarkt      (verbinding loopt via 14 weilanden)", 60.0)
func _compleet() -> bool: return order >= 0 and ORDERS[order][2].keys().all(func(k): return vrd[k] >= ORDERS[order][2][k]) and stijl == ""
func _ordertekst() -> String:
	if order < 0: return ""
	var o: Array = ORDERS[order]; return "Bestelling: " + ", ".join(o[2].keys().map(func(k): return "%d x %s (%d)" % [o[2][k], DEEL[k][0].to_lower(), vrd[k]])) + ("" if stijl == "" else ".  Eerst nog slachten " + {"hoed": "met feesthoedje", "disco": "in discolicht", "confetti": "met confetti"}[stijl])
func prijs(k: String) -> int: return roundi(DEEL[k][1] * (1.5 if gezegend > 0 else 1.0))
# ------------------------------------------------------------------ gebeurtenissen, bij iedereen hetzelfde
func gebeurt(d: Dictionary, wie: int) -> void:
	var ik_: bool = wie == spel.ik()
	match str(d.get("a", "")):
		"uitladen":
			var l = d.get("l")
			if l is Array:
				for q in l: if _goed(q) and hok.size() < 8: hok.append({"wie": str(q.wie), "kl": q.kl})
				_zeg("%s %s nu in de scharrelruimte. Loop naar het stroomhok." % [_namen(l.filter(_goed)), "staan" if l.size() > 1 else "staat"])
		"vrij":
			for q in hok: _laat(q, ik_)
			hok = []
		"vrij1":
			if hok.size(): _laat(hok.pop_front(), ik_)
		"machine": _in_machine()
		"malen":
			var k := str(d.get("k", ""))
			if up.has("molen") and k in ["arm", "been"] and vrd[k] > 0: vrd[k] -= 1; vrd.gehakt += 2 if k == "arm" else 3; g.sfx.speel("happen", Sl.MOLEN + Vector3(0, 1, 0), 2, .6); Stem.speel("zaag", molen, 1.0, -4.0, .6) if molen else null; spel.overal.spat(Sl.MOLEN + Vector3(0, 1.0, .35), spel.film.BLOED, 30, 1.4, .006); staat["molen"] = 2.0
		"klant": _klant(d)
		"koop", "nee":
			if klanten.is_empty() or klanten[0].id != int(d.get("id", -1)): return
			var k: Dictionary = klanten[0]
			if str(d.a) == "koop" and vrd[k.wil] > 0:
				var p := prijs(k.wil); p = roundi(p * 1.25) if bool(d.get("fooi", false)) else p; vrd[k.wil] -= 1; geld += p; gezegend = maxi(0, gezegend - 1); g.sfx.speel("kassa", Sl.BALIE + Vector3(0, 1, 0), 0); k.vast = _hand_deel(k); _zeg("%s: + € %d%s" % [DEEL[k.wil][0], p, " met fooi" if bool(d.get("fooi", false)) else ""], 2.0)
			else: _zeg("\"Niks? Dan ga ik wel naar de supermarkt.\"", 3.0)
			k.weg = true; k.t = 0.0; klanten.erase(k); staat.get_or_add("weg", []).append(k); bewaar()
		"up":
			var k := str(d.get("k", ""))
			if UP.has(k) and not up.has(k) and geld >= UP[k][1]: geld -= UP[k][1]; up[k] = true; _bouw_up(); _beplak(); g.sfx.speel("kassa", Sl.KANTOOR + Vector3(0, 1, 0), 2, .8); _zeg("Gekocht: %s.\n%s" % [UP[k][0], UP[k][2]], 6.0); bewaar()
		"order": order = clampi(int(d.get("i", 0)), 0, ORDERS.size() - 1); stijl = ORDERS[order][3]; _zeg(_ordertekst() + "\nBreng alles bij elkaar en verstuur het via de computer.", 6.0)
		"klaar": _opbrengst(); bewaar()
		"stand":      # de host is de baas over kas en voorraad: zo lopen twee spelers nooit uit elkaar
			if wie == 1 and not ik_ and d.get("vrd") is Dictionary: geld = maxi(0, int(d.get("geld", 0))); gezegend = maxi(0, int(d.get("gez", 0))); for k in DEEL: vrd[k] = clampi(int(d.vrd.get(k, 0)), 0, 999)
		"afzeggen": order = -1; stijl = ""
		"stuur":
			if _compleet():
				var o: Array = ORDERS[order]
				for k in o[2]: vrd[k] -= o[2][k]
				geld += ORDERS[order][4]; gedaan += 1; _zeg("Verstuurd aan %s. + € %d\nRecensie: \"Discreet verpakt. Zat een haar in.\"" % [ORDERS[order][0], ORDERS[order][4]], 6.0); order = -1; g.sfx.speel("kassa", Sl.KANTOOR + Vector3(0, 1, 0), 2); bewaar()
func _zeg(t: String, d := 5.0) -> void: if _bij(Sl.O + Vector3(22, 0, 1), 26.0): g.rijder.zeg(t, d)
func _laat(q: Dictionary, ik_: bool) -> void:
	_zeg(VRIJ.pick_random() % q.wie.capitalize(), 6.0)
	if ik_ or g.net.spelers.is_empty(): _terug(q, Sl.SDEUR)
func geslacht(d: Dictionary) -> void:
	## van het hok naar de toonbank; de scene is alleen beeld
	for i in hok.size(): if hok[i].wie == str(d.get("wie", "")): hok.remove_at(i); break
	_opbrengst()
	if str(d.get("wijze", "")) == "heilig": gezegend += 14
	if str(d.get("wijze", "")) == "onverdoofd": vrd.melk += 4; _zeg("Vier flessen vol. Je plakt er een etiket op: melk.", 5.0)
	if str(d.get("stijl", "")) == stijl: stijl = ""
	bewaar()
func _opbrengst() -> void: for k in DEEL: vrd[k] += DEEL[k][2]
func _in_machine() -> void:
	if not up.has("machine") or hok.is_empty() or mach_t > 0.0: return
	var q: Dictionary = hok.pop_front(); mach_t = 9.0; staat["mach"] = q; staat["uit"] = 0
	if aan(): Stem.speel("film_%s_vang" % q.wie, machine, 1.2, 2.0)
# ------------------------------------------------------------------ elk beeld
func aan() -> bool: return _bij(Sl.O + Vector3(22, 0, 1), 60.0)
class Los:      # doet voor het losse pand wat de wereld voor een vak doet
	var W; var vak
	func _init(w) -> void: W = w; vak = w.Kaartdata.Vak.new(); vak.een = 0
	func _i(o: Node3D, m: Mesh, p: Vector3, yaw: float, inst := {}, _v := 0.0, _w := 0.0) -> MeshInstance3D:
		var n := MeshInstance3D.new(); n.mesh = m; n.position = p; n.rotation.y = yaw; o.add_child(n)
		for q in inst: n.set_instance_shader_parameter(q, inst[q])
		return n
	func _dicht(_v: Dictionary, a: Vector3, e: Vector3) -> void: var B = W.Kaartdata.laad(); var m := (a + e) * .5 + Sl.O; B._zet_in(vak, Sl.TEGEL, B._o(m.x - B.OX, m.z, 1.0, 0.0, absf(e.x - a.x) * .5, absf(e.z - a.z) * .5, minf(a.y, e.y) if minf(a.y, e.y) > 1.0 else -1.0, maxf(a.y, e.y), 0))
func _pand() -> void:
	pand = Node3D.new(); pand.name = "slagerij_kampfen"; g.add_child(pand); pand.position = Sl.O; var w := Los.new(g.Wereld); var v := {"n": pand}
	Sl.bouw(w, v); preload("res://scripts/nl_batterij.gd").bouw(w, v); g.Wereld.Kaartdata.laad().va[Sl.TEGEL] = w.vak
func _pui() -> void:
	## de gevel aan de Oudestraat, bijgezet als je in de buurt bent
	pui_t = .7; var d: float = Vector2(g.jebbe.position.x - Sl.SGEVEL.x, g.jebbe.position.z - Sl.SGEVEL.z).length(); pand.visible = aan() or spel.film.bezig or (g.cam.global_position - Sl.O).length() < 80.0
	if pui == null and d < 230.0 and g.wereld.vakken.has(Vector2i(roundi(Sl.SGEVEL.x / 60.0), roundi(Sl.SGEVEL.z / 120.0))): pui = Sl.pui(); g.add_child(pui); pui.position.y = g.Wereld.hoogte(Sl.SGEVEL + Vector3(Sl.SN.x, 0, Sl.SN.y) * .6)
	elif pui != null and d > 280.0: pui.queue_free(); pui = null
func baas() -> bool: return not spel.samen() or g.net.is_host()
func na(dt: float) -> void:
	pui_t -= dt; if pui_t <= 0.0: _pui()
	klok += dt; bezig = maxf(0.0, bezig - dt); node.visible = aan() or spel.film.bezig and spel.film.naam == "slacht"; _bus_tik(dt); _machine_tik(dt)
	if baas() and (aan() or up.has("machine")): _klanten_komen(dt)
	_klanten_lopen(dt)
	if spel.samen() and g.net.is_host() and klok - float(staat.get("sync", 0.0)) > 4.0: staat["sync"] = klok; spel.gebeurt.rpc("slager", {"a": "stand", "geld": geld, "gez": gezegend, "vrd": vrd})
	if not node.visible: return
	_stal(dt); _toon()
	if molen: staat["molen"] = maxf(0.0, staat.get("molen", 0.0) - dt); molen.get_node("slinger").rotation.x += dt * (9.0 if staat.molen > 0 else 0.0)
	if baas() and up.has("machine") and mach_t <= 0.0 and hok.size() and klok - float(staat.get("gemak", 0.0)) > 12.0 and not spel.film.bezig and spel.keuzes.is_empty() and not _bij(Sl.STROOM, 3.0) and not _bij(Sl.HOK, 4.5): staat["gemak"] = klok; spel.meld("slager", {"a": "machine"})      # automatisch, behalve als jij erbij staat: dan kies je zelf
func _bus_tik(dt: float) -> void:
	if lading.is_empty(): return
	if not _wagen_ok(): lading = []; g.rijder.zeg("Het busje is weg. De lading ook.", 4.0); return
	bons -= dt
	if bons <= 0.0:
		bons = randf_range(5.0, 11.0); g.sfx.speel("blok", Vector3(wagen.pos.x, 1, wagen.pos.y), 0, randf_range(.6, .8)); if g.verkeer.rijdt == wagen: g.rijder.schud = maxf(g.rijder.schud, .10)
		if randf() < .5: Stem.speel("film_%s_vang" % lading.pick_random().wie, wagen.n, 1.0, -7.0, .95)
func _stal(dt: float) -> void:
	## wie er in de scharrelruimte staat
	while stal.size() > hok.size() or stal.any(func(f): return not f.get_meta("q") in hok): 
		for f in stal: if not f.get_meta("q") in hok or stal.size() > hok.size(): stal.erase(f); f.queue_free(); break
	while stal.size() < mini(hok.size(), 4): var q: Dictionary = hok.filter(func(x): return not stal.any(func(f): return is_same(f.get_meta("q"), x)))[0]; var f := Vies.Figurant.new(); node.add_child(f); f.start(q.wie, q.kl[0], float(q.kl[1]), q.kl[2]); f.tafel = false; f.set_meta("q", q); stal.append(f)
	for i in stal.size(): var f = stal[i]; f.position = Sl.O + Sl.HOKKEN[i]; f.rotation.y = .2 * sin(i * 2.0) + .3; f.kijk = 35.0 * sin(klok * .8 + i * 2.0); f.schrik = 1.0 if fmod(klok + i * 3.1, 13.0) < 2.0 else 0.0; f.tik(dt, g.cam.global_position)
func _toon() -> void:
	## wat er in de toonbank ligt
	var s := str(vrd)
	if s == vak_oud: return
	vak_oud = s; for n in bak.get_children(): n.queue_free()
	for j in mini(vrd.melk, 9): _fles(bak, Sl.TOON + Vector3(.30, .55, -2.4 + j * .12))
	if vrd.melk > 0: Vies.ding(bak, Vies.blok(Vector3(.16, .012, 1.3)), Sl.TOON + Vector3(.30, .54, -1.92), Vies.stof(Color(.45, .46, .47), .3))
	for i in VAKKEN.size():
		var k: String = VAKKEN[i]; var o := Sl.TOON + Vector3(0, .0, -2.66 + i * .665)
		for j in mini(vrd[k], {"oog": 8, "oor": 8, "gehakt": 4, "hart": 4, "lever": 4}.get(k, 3)):
			var p := o; var r := Vector3.ZERO
			match k:
				"oog", "oor": p += Vector3(-.24 + (j % 4) * .15, .01, -.14 + (j / 4) * .26); r = Vector3(.2, PI * .5 + j * 1.3, 0)
				"hart", "gehakt", "lever": p += Vector3(-.20 + (j % 2) * .38, .01, -.15 + (j / 2) * .30); r = Vector3(0, PI * .5 + j * .7, 0)
				"hoofd": p += Vector3(-.14 + j * .19, .105, .16 - j * .10); r = Vector3(0, -PI * .5 + (PI if j % 2 else 0.0), 0) + Vector3(0, .25, 0)
				"ribben": p += Vector3(-.03, .02 + j * .055, 0); r = Vector3(0, PI / 2 + j * .2, 0)
				"arm": p += Vector3(-.30, .06 + j * .05, -.16 + j * .15); r = Vector3(0, PI / 2 + .1 * j, 0)
				"been": p += Vector3(-.36, .10 + j * .05, -.18 + j * .18); r = Vector3(0, PI / 2 + .06 * j, 1.4)
			Vies.ding(bak, stuk(k), p, huid(), r, Vector3.ONE * (.86 if k == "been" else 1.0))
		if vrd[k] > 0:
			var l := Label3D.new(); l.text = "%s\n€ %d%s" % [DEEL[k][0], prijs(k), " zalig" if gezegend > 0 else ""]; l.font = O_.letter(true); l.font_size = 24; l.pixel_size = .0016; l.modulate = Color(.10, .05, .04); l.outline_size = 0; l.position = o + Vector3(-.362, .068, 0); l.rotation = Vector3(-.35, -PI / 2, 0); bak.add_child(l); Vies.ding(bak, Vies.blok(Vector3(.006, .095, .23)), o + Vector3(-.350, .064, 0), Vies.stof(Color(.85, .82, .70), .7), Vector3(0, 0, -.35))
# ------------------------------------------------------------------ klanten
func _klanten_komen(dt: float) -> void:
	kl_t -= dt
	if kl_t > 0.0 or klanten.size() >= 4: return
	kl_t = randf_range(7.0, 14.0); var l := []
	for k in DEEL: if vrd[k] > klanten.filter(func(q): return q.wil == k).size(): l.append(k)
	if l.is_empty(): kl_t = 5.0; return
	teller += 1; spel.meld("slager", {"a": "klant", "id": teller, "dier": DIER.keys().pick_random(), "wil": l.pick_random(), "z": ["a", "b", "c"].pick_random()})
func _klant(d: Dictionary) -> void:
	var s := str(d.get("dier", "")); var k := str(d.get("wil", ""))
	if not DIER.has(s) or not DEEL.has(k) or klanten.size() > 5: return
	var n := Node3D.new(); node.add_child(n); n.position = Sl.DEUR + Vector3(-1.5, 0, 0); var m := Vies.ding(n, stuk(s), Vector3.ZERO, huid(.75)); m.name = "lijf"
	if s == "varken" or s == "koe": Vies.ding(n, Vies.blok(Vector3(.26, .20, .10)), Vector3(.30 if s == "koe" else .26, .62 if s == "koe" else .56, -.32), Vies.stof(Color(.10, .03, .03) if s == "koe" else Color(.05, .10, .20), .3))      # handtas
	klanten.append({"id": int(d.get("id", 0)), "dier": s, "wil": k, "z": str(d.get("z", "a")), "n": n, "t": 0.0, "weg": false, "klaar": false, "zei": false, "vast": null, "loop": randf() * 6.0})
func _fles(o: Node, p: Vector3) -> Node3D:
	## melk, zegt het etiket
	var n := Node3D.new(); o.add_child(n); n.position = p; Vies.ding(n, Vies.buis(.036, .038, .17, 14), Vector3(0, .085, 0), Vies.stof(Color(.30, .012, .012), .12)); Vies.ding(n, Vies.buis(.016, .034, .06, 14), Vector3(0, .20, 0), Vies.stof(Color(.42, .10, .09), .12)); Vies.ding(n, Vies.buis(.019, .019, .02, 12), Vector3(0, .238, 0), Vies.stof(Color(.85, .85, .83), .4)); Vies.ding(n, Vies.buis(.0392, .0392, .07, 14), Vector3(0, .09, 0), Vies.stof(Color(.88, .87, .82), .7)); _label(n, "MELK", Vector3(-.0405, .09, 0), -PI / 2, 7, Color(.05, .12, .40)); return n
func _hand_deel(k: Dictionary) -> Node3D:
	if k.wil == "melk": return _fles(k.n, Vector3(0, .84 if k.dier != "eend" else .5, -.42 if k.dier != "eend" else -.30))
	var h: float = {"koe": .90, "varken": .80, "schaap": .84, "eend": .60}[k.dier]; return Vies.ding(k.n, stuk(k.wil), Vector3(0, h, -.42 if k.dier != "eend" else -.30), huid(), Vector3(0, PI / 2, 0), Vector3.ONE * (.8 if k.dier != "eend" else .5))
func _klanten_lopen(dt: float) -> void:
	var eend: bool = klanten.size() > 0 and klanten[0].dier == "eend" and klanten[0].klaar      # een eend komt niet boven de toonbank uit
	if not is_instance_valid(krat): krat = Vies.ding(node, Vies.blok(Vector3(.46, .32, .46)), Sl.RIJ + Vector3(0, .16, 0), Vies.stof(Color(.30, .18, .08), .8))
	krat.visible = eend
	var l := klanten.duplicate()
	for i in l.size(): _loop(l[i], [Sl.O + Vector3(16.9, 0, -4.4), Sl.O + Vector3(17.6, 0, -6.4), Sl.RIJ + Vector3(.0, 0, i * 1.0)], dt, i)
	for k in staat.get("weg", []).duplicate(): _loop(k, [Sl.O + Vector3(16.7, 0, -7.0), Sl.O + Vector3(16.9, 0, -4.4), Sl.DEUR], dt, -1); if k.klaar: k.n.queue_free(); staat.weg.erase(k)
func _loop(k: Dictionary, pad: Array, dt: float, plek: int) -> void:
	if k.weg and not k.has("i2"): k.i2 = 0; k.klaar = false; k.i = 0
	var i: int = k.get("i", 0); var n: Node3D = k.n; var doel: Vector3 = pad[mini(i, pad.size() - 1)]; var d: Vector3 = doel - Vector3(n.position.x, 0, n.position.z); var af := d.length(); var v: float = {"koe": 1.0, "varken": 1.15, "schaap": 1.2, "eend": .8}[k.dier]; var krat: float = .32 if k.dier == "eend" and plek == 0 and i >= pad.size() - 1 and af < .5 else 0.0
	if af > .06: n.position += d.normalized() * minf(af, v * dt); n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 1 - exp(-dt * 6)); k.loop += dt * v * 7.0
	elif i < pad.size() - 1: k.i = i + 1
	else: n.rotation.y = lerp_angle(n.rotation.y, -PI / 2, 1 - exp(-dt * 5))
	var stil: bool = af <= .06 and i >= pad.size() - 1; var m: Node3D = n.get_node("lijf"); var a := 0.0 if stil else 1.0; m.position.y = absf(sin(k.loop)) * .035 * a; m.rotation = Vector3(0, 0, sin(k.loop) * .09 * a + sin(klok * 1.3 + k.id) * .012); n.position.y = lerpf(n.position.y, krat, 1 - exp(-dt * 8)); k.klaar = stil and (k.weg or plek == 0)
	if not k.weg and k.klaar:
		k.t += dt
		if not k.zei: k.zei = true; Stem.speel("film_%s_%s" % [k.dier, k.z], n, 1.4, 1.0); spel.scheet._tekst(n, "film_%s_%s" % [k.dier, k.z])
		if baas() and k.t > (16.0 if _bij(Sl.BALIE, 4.0) else 9.0): k.t = -99.0; spel.meld("slager", {"a": "koop", "id": k.id, "fooi": false})      # niemand achter de kassa: ze rekenen zelf af, zonder fooi
# ------------------------------------------------------------------ uitbreidingen neerzetten
func _bouw_up() -> void:
	for n in [machine, molen, altaar]: if is_instance_valid(n): n.queue_free()
	machine = null; molen = null; altaar = null; var rvs := Vies.stof(Color(.40, .41, .42), .25); var zw := Vies.stof(Color(.03, .03, .03), .5); var ro := Vies.stof(Color(.42, .03, .03), .4)
	if up.has("machine"):
		machine = Node3D.new(); machine.position = Sl.MACHINE; node.add_child(machine); Vies.ding(machine, Vies.blok(Vector3(1.5, 1.5, 1.7)), Vector3(0, 1.05, 0), rvs); Vies.ding(machine, Vies.blok(Vector3(.75, .10, 2.3)), Vector3(0, .62, 1.9), zw); Vies.ding(machine, Vies.blok(Vector3(.75, .08, 1.4)), Vector3(0, .55, -1.45), zw); Vies.ding(machine, Vies.blok(Vector3(1.0, .75, .04)), Vector3(0, 1.0, .86), Vies.stof(Color(.015, .01, .01), .9)); Vies.ding(machine, Vies.blok(Vector3(1.52, .16, 1.72)), Vector3(0, 1.72, 0), ro)
		for s in [-1, 1]: Vies.ding(machine, Vies.blok(Vector3(.06, .55, 2.2)), Vector3(s * .40, .33, 1.9), rvs)
		var bl := Node3D.new(); bl.name = "bladen"; bl.position = Vector3(0, 1.38, .93); machine.add_child(bl)
		for i in 3: var c := Vies.ding(bl, Vies.buis(.24, .24, .012, 28), Vector3(-.30 + i * .30, 0, 0), Vies.stof(Color(.55, .55, .56), .15), Vector3(0, 0, PI / 2)); for t in 10: Vies.ding(c, Vies.blok(Vector3(.04, .010, .05)), Vector3(cos(t * TAU / 10) * .24, 0, sin(t * TAU / 10) * .24), Vies.stof(Color(.45, .45, .46), .2), Vector3(0, -t * TAU / 10, 0))
		_label(machine, "MENSOMAAT 3000", Vector3(-.76, 1.35, 0), -PI / 2, 40, Color(.9, .88, .8)); _label(machine, "Tegen het bandje leunen verboden", Vector3(-.76, 1.12, 0), -PI / 2, 18, Color(.9, .88, .8))
	if up.has("molen"):
		molen = Node3D.new(); molen.position = Sl.MOLEN; node.add_child(molen); Vies.ding(molen, Vies.blok(Vector3(.7, .85, .7)), Vector3(0, .43, 0), rvs); Vies.ding(molen, Vies.buis(.13, .13, .42), Vector3(0, 1.08, .08), rvs, Vector3(PI / 2, 0, 0)); Vies.ding(molen, Vies.buis(.24, .09, .24), Vector3(0, 1.30, -.04), rvs); Vies.ding(molen, Vies.buis(.10, .10, .02), Vector3(0, 1.08, .30), zw, Vector3(PI / 2, 0, 0)); Vies.ding(molen, stuk("gehakt"), Vector3(0, .86, .30), huid(), Vector3.ZERO, Vector3.ONE * 1.2)
		var s := Node3D.new(); s.name = "slinger"; s.position = Vector3(.16, 1.08, 0); molen.add_child(s); Vies.ding(s, Vies.blok(Vector3(.03, .30, .03)), Vector3(.05, .13, 0), rvs); Vies.ding(s, Vies.buis(.022, .022, .13), Vector3(.12, .27, 0), ro, Vector3(0, 0, PI / 2))
	if up.has("heilig"): altaar = pizza(); altaar.position = Sl.ALTAAR; altaar.rotation.y = PI / 2; node.add_child(altaar)
	if machine: machine.set_meta("p", machine.position)
func _label(o: Node3D, t: String, p: Vector3, yaw: float, m: int, k: Color) -> void: var l := Label3D.new(); l.text = t; l.font = O_.letter(true); l.font_size = m; l.pixel_size = .004; l.modulate = k; l.outline_size = 0; l.shaded = true; l.position = p; l.rotation.y = yaw; l.double_sided = false; o.add_child(l)
static func pizza() -> Node3D:
	## het Heilige Pizzapiraatje: een pizza met een ooglapje, een hoedje en twee kaarsen
	var n := Node3D.new(); var ka := Vies.stof(Color(.82, .52, .10), .45); var ko := Vies.stof(Color(.46, .22, .06), .8); var zw := Vies.stof(Color(.012, .012, .014), .5); var ro := Vies.stof(Color(.42, .035, .02), .35)
	Vies.ding(n, Vies.buis(.34, .34, .035, 40), Vector3.ZERO, ko, Vector3(PI / 2, 0, 0)); Vies.ding(n, Vies.buis(.30, .30, .02, 40), Vector3(0, 0, .018), ka, Vector3(PI / 2, 0, 0))
	for i in 9: var a := i * 2.4; Vies.ding(n, Vies.buis(.045, .045, .008, 18), Vector3(cos(a) * (.13 + .011 * i), sin(a) * (.13 + .011 * i) - .03, .030), ro, Vector3(PI / 2, 0, 0))
	Vies.ding(n, Vies.bol(.034), Vector3(.10, .07, .03), Vies.stof(Color(.85, .84, .80), .2)); Vies.ding(n, Vies.bol(.016), Vector3(.10, .07, .056), zw); Vies.ding(n, Vies.bol(.058), Vector3(-.10, .07, .02), zw, Vector3.ZERO, Vector3(1, .85, .35)); Vies.ding(n, Vies.blok(Vector3(.62, .018, .012)), Vector3(0, .115, .033), zw, Vector3(0, 0, -.22)); Vies.ding(n, Vies.blok(Vector3(.16, .022, .012)), Vector3(0, -.10, .034), zw, Vector3(0, 0, .12))
	Vies.ding(n, Vies.bol(.20), Vector3(0, .31, .02), zw, Vector3.ZERO, Vector3(1.5, .55, .35)); Vies.ding(n, Vies.bol(.035), Vector3(0, .34, .085), Vies.stof(Color(.8, .78, .7), .5))
	for s in [-1, 1]: Vies.ding(n, Vies.blok(Vector3(.13, .03, .13)), Vector3(s * .5, -.36, .08), Vies.stof(Color(.30, .17, .08), .7)); Vies.ding(n, Vies.buis(.025, .028, .22), Vector3(s * .5, -.24, .08), Vies.stof(Color(.80, .75, .62), .6)); Vies.ding(n, Vies.bol(.018), Vector3(s * .5, -.105, .08), Vies.stof(Color(1, .62, .18), .5, 3.0), Vector3.ZERO, Vector3(.8, 1.9, .8))
	return n
func _machine_tik(dt: float) -> void:
	if mach_t <= 0.0: return
	var oud := mach_t; mach_t = maxf(0.0, mach_t - dt); var x := 9.0 - mach_t; var q: Dictionary = staat.get("mach", {})
	if machine and aan():
		var bl: Node3D = machine.get_node("bladen"); bl.rotation.x -= dt * 22.0; machine.position = Sl.MACHINE + (Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * .012 if x > 2.8 and x < 7.5 else Vector3.ZERO)
		if not staat.has("fig") and q.size(): var f := Vies.Figurant.new(); node.add_child(f); f.start(q.wie, q.kl[0], float(q.kl[1]), q.kl[2]); f.tafel = false; f.schrik = 1.0; staat["fig"] = f
		var f = staat.get("fig")
		if f != null and is_instance_valid(f):
			f.global_transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2), Sl.MACHINE + Vector3(0, .82, 3.0 - x * .95)); f.tik(dt, g.cam.global_position); if x > 3.3: f.queue_free(); staat["fig"] = null
		if x > 2.4 and oud > 9.0 - 2.4 - .0001: Stem.speel("zaag", machine, 1.2, 4.0, .8)
		if x > 5.0 and x - dt <= 5.0: Stem.speel("zaag", machine, 1.2, 4.0, .7)
		if x > 2.4 and x < 7.0 and randf() < dt * 14.0: spel.overal.spat(Sl.MACHINE + Vector3(randf_range(-.4, .4), 1.2, 1.0), spel.film.BLOED, 22, 2.4, .006)
		if x > 2.6 and staat.get("plasn", 0) < 5 and randf() < dt * 2.0: staat["plasn"] = staat.get("plasn", 0) + 1; var pl: MeshInstance3D = spel.overal.plas(Sl.MACHINE + Vector3(randf_range(-1, 1), .02, randf_range(1.2, 2.6)), spel.film.BLOED); Vies.groei(pl, .5, randf_range(.2, .5)); spel.scheet.straks.append([90.0, Vies._op.bind(pl.get_instance_id())])
		var uit: int = int((x - 4.0) / .45); var rij := ["been", "arm", "hoofd", "ribben", "hart", "been", "arm", "oor", "lever"]
		if x > 4.0 and uit < rij.size() and uit >= staat.get("uit", 0): staat["uit"] = uit + 1; var s := Vies.ding(node, stuk(rij[uit]), Sl.MACHINE + Vector3(randf_range(-.15, .15), .66, -.9), huid(), Vector3(0, randf() * TAU, 0)); g.sfx.speel("splat", s.position, 0, randf_range(.8, 1.1)); var tw := s.create_tween(); tw.tween_property(s, "position:z", s.position.z - 1.15, 2.2); tw.tween_callback(s.queue_free)
	if mach_t <= 0.0:
		if baas(): spel.meld("slager", {"a": "klaar"})
		staat.erase("mach"); staat.erase("fig"); staat["plasn"] = 0; _zeg("De Mensomaat is klaar. Alles ligt in de toonbank.", 3.0)
		if machine: machine.position = Sl.MACHINE
# ------------------------------------------------------------------ blok rechtsboven
func paneel() -> Array:
	var hier: bool = _bij(Sl.O + Vector3(20, 0, 0), 30.0)
	if not hier and not (_wagen_ok() and (g.verkeer.rijdt == wagen or wagen_bij(30.0))): return []
	var t := "Kas: € %d      Scharrelruimte: %d" % [geld, hok.size()]
	if lading.size(): t += "\nIn het busje: " + _namen(lading)
	elif not hier: t += "\nZoek iemand op straat."
	if order >= 0: t += "\n" + _ordertekst()
	if hier and hok.is_empty() and lading.is_empty() and not _wagen_ok(): t += "\nSleutels van het busje: in het kastje op de binnenplaats."
	return ["Slagerij Het Lieve Mensje", t]
