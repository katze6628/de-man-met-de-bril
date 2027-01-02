extends Control
## Het bordenvel van Kampfen en Iesselmuden: straatnamen, winkels en de wegwijzers. Alles verzonnen.
const S := 2048.0
const WINKEL := [["Bakkerij Kruimel", Color(.36, .20, .09), Color(.96, .90, .78)], ["De Halve Haring", Color(.05, .16, .30), Color(.94, .94, .90)], ["Opticien Troebel", Color(.90, .90, .87), Color(.10, .10, .12)], ["Juwelier Nep & Echt", Color(.07, .07, .08), Color(.80, .66, .36)], ["Boekhandel Bladluis", Color(.10, .24, .16), Color(.94, .92, .84)], ["Cafe De Natte Hond", Color(.20, .05, .04), Color(.93, .82, .52)], ["Kaas van Kees", Color(.86, .62, .05), Color(.14, .09, .03)], ["Schoenen Linksaf", Color(.88, .87, .83), Color(.45, .06, .08)],
	["Slijterij Nog Eentje", Color(.15, .04, .10), Color(.92, .86, .74)], ["Tweedehands Alles", Color(.24, .27, .30), Color(.94, .94, .92)], ["Pianostemmer Vals", Color(.05, .05, .06), Color(.90, .89, .86)], ["Drogist Het Pukkeltje", Color(.93, .93, .91), Color(.05, .33, .30)], ["Lunchroom Lauw", Color(.80, .72, .62), Color(.22, .13, .08)], ["Hoeden & Petten", Color(.16, .19, .30), Color(.93, .88, .76)], ["Fietsen Krom", Color(.70, .24, .03), Color(.97, .95, .90)], ["Notaris Kleine Letters", Color(.92, .91, .87), Color(.13, .15, .20)],
	["Uitvaart Tot Ziens", Color(.08, .09, .10), Color(.80, .80, .78)], ["Speelgoed Stuk", Color(.10, .30, .55), Color(.98, .85, .20)], ["Tegelhuis Koud", Color(.30, .40, .43), Color(.95, .95, .93)], ["Wolwinkel De Steek", Color(.42, .20, .30), Color(.95, .90, .88)], ["Broodjes Van Gisteren", Color(.55, .10, .06), Color(.98, .94, .84)], ["Lampen Uit", Color(.13, .12, .11), Color(.96, .84, .50)], ["Tapijt & Kruipruimte", Color(.32, .23, .16), Color(.93, .88, .80)], ["Reisbureau Blijf Thuis", Color(.03, .32, .42), Color(.96, .96, .93)]]
static var namen: Array = []; static var mat: StandardMaterial3D = null; static var licht: StandardMaterial3D = null
static func vak(i: int) -> Rect2: return Rect2((i % 4) * 512, (i / 4) * 64, 512, 64)
static var nr := {}; static var vellen := {}; const PER := 256      # straatnamen: 256 per vel, een vel wordt pas gemaakt als er zo'n straat in de buurt is
static func straat(n: String) -> Rect2: var i: int = nr.get(n, 0) % PER; return Rect2((i % 4) * 512, (i / 4) * 32, 512, 32)
static func naam_mat(i: int) -> StandardMaterial3D:
	var v := i / PER; if vellen.has(v) and is_instance_valid(vellen[v][1]) and vellen[v][1].is_inside_tree(): return vellen[v][0]
	var s := SubViewport.new(); s.size = Vector2i(2048, 2048); s.disable_3d = true; s.render_target_update_mode = SubViewport.UPDATE_ONCE; vp.get_parent().add_child(s); var c = load("res://scripts/nl_borden_b.gd").new(); c.vel = v; c.size = Vector2(S, S); s.add_child(c); var m: StandardMaterial3D = mat.duplicate(); m.albedo_texture = s.get_texture(); vellen[v] = [m, s]; return m
var vel := -1
static func winkel(i: int) -> Rect2: return vak(64 + i % WINKEL.size())
const PLAATS := ["Kampfen", "Kampfen", "Iesselmuden"]
static func wijzer(i: int, spiegel: bool) -> Rect2: return vak(96 + i + (3 if spiegel else 0))
static func start(ouder: Node, l: Array) -> void:
	if mat != null and is_instance_valid(vp) and vp.is_inside_tree(): return
	namen = l; nr = {}; vellen = {}; for i in l.size(): nr[l[i]] = i
	vp = SubViewport.new(); vp.size = Vector2i(2048, 2048); vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; ouder.add_child(vp); var c: Control = load("res://scripts/nl_borden_b.gd").new(); c.size = Vector2(S, S); vp.add_child(c)
	mat = StandardMaterial3D.new(); mat.albedo_texture = vp.get_texture(); mat.roughness = .42; mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
static var vp: SubViewport = null
func _t(r: Rect2, t: String, g: int, k: Color, vet := 1) -> void:
	var f := ThemeDB.fallback_font; while f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x > r.size.x - 24: g -= 1
	for d in vet + 1: draw_string(f, r.position + Vector2(d, r.size.y * .5 + g * .36), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, g, k)
func _draw() -> void:
	draw_rect(Rect2(0, 0, S, S), Color(.5, .5, .5))
	if vel >= 0:
		for i in range(vel * PER, mini(namen.size(), vel * PER + PER)): var v := straat(namen[i]); draw_rect(v, Color(.93, .93, .91)); draw_rect(v.grow(-2), Color(.02, .13, .40)); _t(v, namen[i], 23, Color(.93, .93, .91))
		return
	for i in WINKEL.size(): var v := vak(64 + i); draw_rect(v, WINKEL[i][1]); _t(v, WINKEL[i][0], 44, WINKEL[i][2])
	for i in 6:      # wegwijzers, met de pijl links of rechts
		var v := vak(96 + i); draw_rect(v, Color(.01, .13, .42)); draw_rect(v.grow(-4), Color(.93, .93, .91), false, 3); var li := i > 2; var x := v.position.x + 34 if li else v.end.x - 34; var s := -1.0 if li else 1.0; var y := v.get_center().y
		draw_colored_polygon(PackedVector2Array([Vector2(x + s * 20, y), Vector2(x - s * 6, y - 20), Vector2(x - s * 6, y + 20)]), Color(.93, .93, .91)); draw_rect(Rect2(minf(x - s * 26, x - s * 6), y - 6, 20, 12), Color(.93, .93, .91)); _t(Rect2(v.position + Vector2(60 if li else 0, 0), Vector2(452, 64)), PLAATS[i % 3], 44, Color(.93, .93, .91))
