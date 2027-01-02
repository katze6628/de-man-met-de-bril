extends Node
## Werkende verkeerslichten op de plek waar ze echt staan (palen uit de BGT). Elk kruispunt heeft twee richtingen die om de beurt groen krijgen.
## Auto's en de meeste fietsers houden zich eraan. Jij mag zelf weten wat je doet, maar soms staat er een flitspaal.
const Wereld := preload("res://scripts/nl_wereld.gd"); const Bw := preload("res://scripts/nl_bouw.gd"); const Inb := preload("res://scripts/nl_inboedel.gd")
const GROEN := 13.0; const GEEL := 3.2; const LEEG := 2.2; const HALF := GROEN + GEEL + LEEG; const CYCLUS := HALF * 2.0
var g; var spel; var K: Array = []; var tak := {}; var klok := 0.0; var t := 0.0; var beeld := {}; var flits_t := 0.0; var flitser: OmniLight3D; var vorig := {}; var S: Shader
func start(m, s) -> void:
	g = m; spel = s; var B = Wereld.Kaartdata.laad(); klok = fposmod(Time.get_unix_time_from_system(), CYCLUS * 100.0)
	for q in B.vri:
		var i := K.size(); K.append({"p": Vector2(q[0] + B.OX, q[1]), "L": q[3], "off": float(absi(hash([q[0], q[1]])) % 1000) / 1000.0 * CYCLUS, "A": [], "flits": i % 4 == 1})
		for a in q[2]:
			var P_: PackedVector2Array = Wereld.Kaartdata.laad().tak[int(a[1])].p; var L_ := 0.0; for z in P_.size() - 1: L_ += P_[z].distance_to(P_[z + 1])
			if L_ < 12.0: continue      # een stukje van een paar meter midden op het kruispunt: daar kun je niet meer stoppen
			tak[Vector2i(int(a[0]), int(a[1]))] = [i, int(a[2])]; K[i].A.append(a)
	g.verkeer.stoplicht = self; g.buurt.stoplicht = self
	S = Shader.new(); S.code = "shader_type spatial; render_mode unshaded, shadows_disabled; void fragment(){ vec2 d = UV - .5; float r = smoothstep(.5, .42, length(d)); if (r < .1) discard; float c = max(COLOR.r, max(COLOR.g, COLOR.b)); ALBEDO = COLOR.rgb * (.55 + .45 * smoothstep(.45, .0, length(d))) * (c > .3 ? 2.6 : 1.0); }"
## 0 = groen, 1 = geel, 2 = rood
func stand(i: int, gr: int) -> int:
	var x: float = fposmod(klok + K[i].off - gr * HALF, CYCLUS); return 0 if x < GROEN else (1 if x < GROEN + GEEL else 2)
func mag(kn: Dictionary, w, tot: float) -> bool:
	## mag deze auto het kruispunt op
	var B = Wereld.Kaartdata.B; var n: int = kn.van.x - B.KN; var ai: int = (int(kn.d) + 2) % 4; if ai >= B.arm_[n].size(): return true
	var q = tak.get(Vector2i(n, int(B.arm_[n][ai][0]))); if q == null: return true
	var s := stand(q[0], q[1]); return s == 0 or s == 1 and tot < w.v * w.v / 7.0
func rood(p: Vector2, ri: Vector2) -> bool:
	## staat het voor iemand die hier deze kant op gaat op rood (voor fietsers)
	for i in K.size():
		if K[i].p.distance_squared_to(p) > 1600.0: continue
		var b := 9e9; var gr := 0
		for l in K[i].L:
			var d: float = Vector2(l[0] + 6000.0, l[1]).distance_to(p); var h := Vector2(-sin(l[2]), -cos(l[2]))
			if d < b and absf(h.dot(ri)) > .72: b = d; gr = int(l[4]) if int(l[3]) == 1 else 1 - int(l[4])
		return b < 16.0 and stand(i, gr) == 2
	return false
func na(dt: float) -> void:
	klok += dt; t -= dt; flits_t -= dt
	if flitser and flitser.light_energy > 0.0: flitser.light_energy = maxf(0.0, flitser.light_energy - dt * 60.0)
	if g.verkeer.rijdt: _door_rood(g.verkeer.rijdt)
	if t > 0.0: return
	t = .12
	if g.net.aan(): var u := fposmod(Time.get_unix_time_from_system(), CYCLUS * 100.0); if absf(u - klok) > .6: klok = u      # samen: bij allebei hetzelfde licht
	var p: Vector2 = Vector2(g.jebbe.position.x, g.jebbe.position.z)
	for i in K.size():
		var d: float = K[i].p.distance_to(p)
		if d < 330.0 and not beeld.has(i): _bouw(i)
		elif d > 390.0 and beeld.has(i): beeld[i].n.queue_free(); beeld.erase(i)
		if beeld.has(i):
			var s := stand(i, 0) * 3 + stand(i, 1)
			if s != beeld[i].s: beeld[i].s = s; _kleur(i)
const UITK := [Color(.02, .10, .05), Color(.12, .075, .01), Color(.12, .012, .01)]; const AANK := [Color(.10, 1.0, .45), Color(1.0, .60, .05), Color(1.0, .08, .04)]
func _kleur(i: int) -> void:
	var m: MultiMesh = beeld[i].m; var n := 0
	for l in K[i].L:
		var s := stand(i, int(l[4])); if int(l[3]) == 2 and s == 1: s = 2
		for k in 2 if int(l[3]) == 1 else 1:
			for c in 3: m.set_instance_color(n, AANK[2 - c] if 2 - c == s else UITK[2 - c]); n += 1
func _bouw(i: int) -> void:
	var n := Node3D.new(); n.name = "vri%d" % i; g.add_child(n); var o := Vector3(K[i].p.x, 0, K[i].p.y); n.position = o; var b = Bw.Bouw.new(); var kast := Inb._m("sl_kast", Color(.016, .018, .020), .5); var paal := Inb._m("sl_paal", Color(.34, .35, .36), .45); var geel := Inb._m("sl_geel", Color(.62, .42, .02), .5); var rand := Inb._m("sl_rand", Color(.72, .72, .70), .5); var L: Array = []
	for l in K[i].L:
		var plek: Vector2 = Wereld.Kaartdata.brug_signaal_plek(l[0], l[1])
		var p := Vector3(plek.x + 6000.0, 0, plek.y); p.y = Wereld.hoogte(p); var q := p - o; var B_ := Basis(Vector3.UP, float(l[2])); var auto: bool = int(l[3]) == 1; var h := 3.75 if auto else 2.45
		# l[2]: de lampen kijken naar +z van deze basis, naar wie eraan komt
		b.rond(paal, q, q + Vector3(0, h + .1, 0), .062, .055, 12); b.rond(kast, q, q + Vector3(0, .22, 0), .11, .10, 12)
		for k in 2 if auto else 1:
			var y: float = [h - .55, 2.15][k] if auto else h - .28; var m := (.10 if k == 0 else .062) if auto else .052; var c := q + Vector3(0, y, 0) + B_ * Vector3(0, 0, .17)
			b.doos(kast, c, Vector3(m * 2.9, m * 8.4, .16), B_); if auto and k == 0: b.doos(rand, c - B_ * Vector3(0, 0, .085), Vector3(m * 4.6, m * 10.4, .012), B_); b.doos(kast, c - B_ * Vector3(0, 0, .080), Vector3(m * 4.0, m * 9.8, .012), B_)
			for z in 3: var e := c + Vector3(0, (1 - z) * m * 2.6, 0) + B_ * Vector3(0, 0, .083); L.append(Transform3D(B_.scaled(Vector3.ONE * m * 2.1), e)); b.doos(kast, e + Vector3(0, m * 1.12, 0) + B_ * Vector3(0, 0, m * .8), Vector3(m * 2.2, .012, m * 1.8), B_ * Basis(Vector3.RIGHT, .18))
		if not auto: b.doos(geel, q + Vector3(0, 1.12, 0) + B_ * Vector3(0, 0, .09), Vector3(.10, .19, .08), B_); b.rond("rood", q + Vector3(0, 1.12, 0) + B_ * Vector3(0, 0, .13), q + Vector3(0, 1.12, 0) + B_ * Vector3(0, 0, .145), .026, .024, 10)
	if K[i].flits:      # een grijze paal die niets zegt
		var l: Array = K[i].L[0]; var B_ := Basis(Vector3.UP, float(l[2])); var p := Vector3(l[0] + 6000.0, 0, l[1]) + B_ * Vector3(-1.3, 0, 1.5); var plek: Vector2 = Wereld.Kaartdata.brug_signaal_plek(p.x - 6000.0, p.z); p.x = plek.x + 6000.0; p.z = plek.y; p.y = Wereld.hoogte(p); var q := p - o; b.rond(paal, q, q + Vector3(0, 2.6, 0), .10, .10, 14); b.doos(paal, q + Vector3(0, 2.95, 0), Vector3(.42, .72, .42), B_); b.doos("glas", q + Vector3(0, 3.02, 0) + B_ * Vector3(0, 0, .215), Vector3(.30, .26, .01), B_)
	var x := MeshInstance3D.new(); x.mesh = b.klaar(); x.visibility_range_end = 340.0; n.add_child(x)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var qm := QuadMesh.new(); qm.size = Vector2.ONE; var sm := ShaderMaterial.new(); sm.shader = S; qm.material = sm; mm.mesh = qm; mm.instance_count = L.size(); for k in L.size(): mm.set_instance_transform(k, L[k]); mm.set_instance_color(k, Color.BLACK)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi); beeld[i] = {"n": n, "m": mm, "s": -1}
func _door_rood(w) -> void:
	## reed je net over de stopstreep terwijl het rood was
	if w.vel.length() < 4.0: vorig = {}; return
	var p: Vector2 = w.midden()
	for i in K.size():
		if K[i].p.distance_squared_to(p) > 2500.0: continue
		for a in K[i].A:
			var m: Vector2 = Wereld.Kaartdata.B.plek_[int(a[0])]; var T: Dictionary = Wereld.Kaartdata.B.tak[int(a[1])]; var v: PackedVector2Array = T.p; var van: Vector2 = v[v.size() - 1 - mini(6, v.size() - 1)] if T.b == int(a[0]) else v[mini(6, v.size() - 1)]; var ri := (m - van).normalized(); var l := (p - m).dot(ri) + 7.0; var k := Vector2i(int(a[0]), int(a[1]))
			var was: float = vorig.get(k, 1.0); vorig[k] = l
			if was < 0.0 and l >= 0.0 and l < 3.0 and absf((p - m).cross(ri)) < 6.0 and w.vel.normalized().dot(ri) > .75 and stand(i, int(a[2])) == 2 and flits_t <= 0.0:
				flits_t = 12.0; spel.praatjes.set_meta("rood", spel.praatjes.get_meta("rood", 0) + 1)
				if K[i].flits: _flits(m)
				else: g.rijder.zeg("Dat was rood. Niemand zegt er iets van. Dat is erger.", 3.5)
				return
func _flits(m: Vector2) -> void:
	if flitser == null: flitser = OmniLight3D.new(); flitser.omni_range = 40.0; g.add_child(flitser)
	flitser.position = Vector3(m.x, Wereld.hoogte(Vector3(m.x, 0, m.y)) + 4.0, m.y); flitser.light_energy = 14.0; g.sfx.speel("tik", g.jebbe.position, 2, .6)
	if spel.figuren.geld >= 1.0: spel.figuren.euro(-minf(spel.figuren.geld, 25.0), "Geflitst. U kijkt op de foto heel anders dan u dacht.")
	else: g.rijder.zeg("Geflitst. De rekening komt op een adres dat ook niet klopt.", 4.0)
