extends Node3D
## De stoptrein. Rijdt over het echte spoor heen en weer, stopt op de stations en voor alles en iedereen op de rails. Bij koperdiefstal rijdt hij niet, en dat hoor je.
const Bw := preload("res://scripts/nl_bouw.gd"); const Wereld := preload("res://scripts/nl_wereld.gd"); const WAGEN := 18.0; const N := 3; const VMAX := 24.0
class Trein:
	var p := PackedVector3Array(); var L := 0.0; var s := 60.0; var v := 0.0; var ri := 1; var wacht := 8.0; var halte: Array = []; var n: Array = []; var deur := 0.0; var toet := 0.0; var geluid: AudioStreamPlayer3D; var rit := 0
	func plek(x: float) -> Vector3: var u := clampf(x / 4.0, 0.0, p.size() - 1.001); var i := int(u); return p[i].lerp(p[i + 1], u - i)
var g; var spel; var treinen: Array = []; var klok := 0.0; var raster := {}; var net_t := 0.0
func start(m, s) -> void: g = m; spel = s
func _begin() -> void:
	var S = Wereld.Kaartdata.laad()
	for q in S.spoor:
		var t := Trein.new(); for x in q: t.p.append(Vector3(x[0] + 6000.0, x[1] + .20, x[2]))
		t.L = (t.p.size() - 1) * 4.0; t.halte = [N * WAGEN + 4.0, t.L - 60.0]; var b := INF; var bi := 0
		for i in t.p.size(): var d: float = Vector2(t.p[i].x, t.p[i].z).distance_to(Vector2(6369, 4165)); if d < b: b = d; bi = i
		if b < 120.0: t.halte.insert(1, bi * 4.0 + N * WAGEN * .5)      # station Stadshagen
		t.s = t.halte[0]; treinen.append(t)
		for i in t.p.size(): var k := Vector2i(floori(t.p[i].x / 16.0), floori(t.p[i].z / 16.0)); (raster[k] if raster.has(k) else S._leeg(raster, k)).append([treinen.size() - 1, i])
static var mesh: Array = []
static func _mesh(i: int) -> ArrayMesh:
	## 0 = kop, 1 = tussenbak. Lengte langs z, neus naar -z
	if mesh.size(): return mesh[i]
	for soort in 2:
		var b = Bw.Bouw.new(); var L := WAGEN - .5
		b.doos("creme", Vector3(0, 2.05, 0), Vector3(2.82, 2.3, L - (1.6 if soort == 0 else 0.0))); b.doos("antraciet", Vector3(0, .72, 0), Vector3(2.76, .62, L - .6)); b.doos("beton", Vector3(0, 3.32, 0), Vector3(2.5, .36, L - 1.4)); b.doos("staal", Vector3(0, 3.62, 3.0), Vector3(1.7, .24, 4.0))
		for s in [-1.0, 1.0]:
			b.doos("loofdonker", Vector3(s * 1.415, 1.28, 0), Vector3(.02, .34, L - 1.6))
			for j in 7:
				var z := -6.6 + j * 2.2
				if j in [2, 5]: b.doos("loofdonker", Vector3(s * 1.42, 1.98, z), Vector3(.03, 2.06, 1.36)); for e in [-.33, .33]: _ruit(b, Vector3(s * 1.44, 2.35, z + e), s, .48, .95)
				else: b.doos("zwart", Vector3(s * 1.418, 2.42, z), Vector3(.02, 1.0, 1.94)); _ruit(b, Vector3(s * 1.432, 2.42, z), s, 1.84, .92)
		for z in [-6.2, 6.2]:
			b.doos("zwart", Vector3(0, .42, z), Vector3(2.0, .34, 2.9)); for s in [-1.0, 1.0]: for e in [-.95, .95]: b.rond("staal", Vector3(s * .70, .44, z + e), Vector3(s * .82, .44, z + e), .44, .44, 18)
		if soort == 0:      # schuine neus met twee lampen en een ruit
			var z0 := -L * .5 + .8; var z1 := -L * .5 - .55; b.vlak("antraciet", Vector3(1.41, 1.9, z1 + .5), Vector3(-1.41, 1.9, z1 + .5), Vector3(-1.41, 3.2, z0 + .2), Vector3(1.41, 3.2, z0 + .2), Vector3(0, .5, -1).normalized()); b.vlak("creme", Vector3(1.41, .55, z1 + .3), Vector3(-1.41, .55, z1 + .3), Vector3(-1.41, 1.9, z1 + .5), Vector3(1.41, 1.9, z1 + .5), Vector3(0, 0, -1)); b.vlak("creme", Vector3(1.41, 3.2, z0 + .2), Vector3(-1.41, 3.2, z0 + .2), Vector3(-1.25, 3.5, z0 + .9), Vector3(1.25, 3.5, z0 + .9), Vector3(0, 1, -.5).normalized())
			for s in [-1.0, 1.0]: b.vlak("creme", Vector3(s * 1.41, .55, z1 + .3), Vector3(s * 1.41, .55, z0 + .3), Vector3(s * 1.41, 3.2, z0 + .3), Vector3(s * 1.41, 1.9, z1 + .5), Vector3(s, 0, 0)); b.rond("lamp", Vector3(s * 1.0, 1.35, z1 + .34), Vector3(s * 1.0, 1.35, z1 + .30), .13, .13, 14)
		mesh.append(b.klaar())
	return mesh[i]
static func _ruit(b, c: Vector3, s: float, w: float, h: float) -> void: var u := Vector3(0, 0, -s); b.vlak("glas", c - u * w * .5 - Vector3(0, h * .5, 0), c + u * w * .5 - Vector3(0, h * .5, 0), c + u * w * .5 + Vector3(0, h * .5, 0), c - u * w * .5 + Vector3(0, h * .5, 0), Vector3(s, 0, 0), [Vector2(-w * .5, -h * .5), Vector2(w * .5, -h * .5), Vector2(w * .5, h * .5), Vector2(-w * .5, h * .5)], u, Vector2(w * .5, h * .5), Color(.3 + c.z * .01, 1.0, 0))
func _maak(t: Trein) -> void:
	for i in N: var x := MeshInstance3D.new(); x.mesh = _mesh(1 if i == 1 else 0); add_child(x); t.n.append(x)
	t.geluid = AudioStreamPlayer3D.new(); var st = load("res://assets/geluid/%s.res" % ("motor" if ResourceLoader.exists("res://assets/geluid/motor.res") else "scooter")); t.geluid.stream = st; t.geluid.unit_size = 14.0; t.geluid.max_distance = 260.0; t.geluid.bus = "Voertuigen"; t.geluid.volume_db = -60; add_child(t.geluid); t.geluid.play()
func na(dt: float) -> void:
	if g.jebbe.position.x < 3870.0: visible = false; return
	if treinen.is_empty(): _begin()
	visible = true; klok += dt; var jp: Vector3 = g.jebbe.position
	for t in treinen: _rij(t, dt, jp)
	if spel.samen() and g.net.is_host(): net_t -= dt; if net_t <= 0.0: net_t = 3.0; for i in treinen.size(): spel.meld("trein", {"i": i, "s": treinen[i].s, "v": treinen[i].v, "r": treinen[i].ri, "w": treinen[i].wacht})
func _voor(t: Trein) -> float:
	## meters tot de kop bij iets op het spoor
	var b := INF; var kop: float = t.s if t.ri > 0 else t.s - N * WAGEN; var a := t.plek(kop); if a.distance_to(g.jebbe.position) > 420.0: return INF
	var l: Array = [g.jebbe.position] if not g.verkeer.rijdt else []; for w in g.verkeer.wagens: if w.af < 260.0: var m: Vector2 = w.midden(); l.append(Vector3(m.x, a.y, m.y))
	for w in g.buurt.lopers: if w.af < 90.0: l.append(Vector3(w.p.x, a.y, w.p.y))
	for q in l:
		if a.distance_to(q) > 190.0: continue
		var k := Vector2i(floori(q.x / 16.0), floori(q.z / 16.0))
		var buurt_: Array = []; for x in range(-1, 2): for z in range(-1, 2): buurt_.append_array(raster.get(k + Vector2i(x, z), []))
		for c in buurt_:
			if treinen[c[0]] != t: continue
			var d: Vector3 = t.p[c[1]] - q; d.y = 0; if d.length() > 2.9: continue
			var af: float = (c[1] * 4.0 - kop) * t.ri; if af > -2.0: b = minf(b, af)
	return b
func _rij(t: Trein, dt: float, jp: Vector3) -> void:
	var kop: float = t.s if t.ri > 0 else t.s - N * WAGEN; var doel := 0.0; var staat_: bool = t.wacht > 0.0 or spel.figuren.storing > 0.0 and t.v < .1; t.toet -= dt
	if staat_: t.wacht -= dt; t.v = 0.0; t.deur = move_toward(t.deur, 1.0 if t.wacht > 3.0 else 0.0, dt)
	else:
		var rest := INF      # tot de volgende halte in deze richting
		for h in t.halte: var d: float = (h - t.s) * t.ri; if d > .02: rest = minf(rest, d)
		if rest == INF: t.ri = -t.ri; t.wacht = 25.0; return
		var vrij := _voor(t) - 9.0; var weg := minf(rest, vrij); doel = minf(VMAX, sqrt(maxf(0.0, 2.0 * .85 * (weg - .2)))); if spel.figuren.storing > 0.0: doel = 0.0
		if vrij < 60.0 and t.toet <= 0.0: t.toet = 5.0; spel.geluid_op("toeter", t.plek(kop) + Vector3(0, 2, 0), 9.0, .55); if vrij < 25.0 and jp.distance_to(t.plek(kop)) < 60.0 and t.v < 1.0: g.rijder.zeg("Machinist: \"Dames en heren, we staan stil.\nEr staat iemand op het spoor. Hij kijkt terug.\"", 5.0)
		t.v = move_toward(t.v, doel, dt * (.75 if doel > t.v else 1.1 if vrij > 12.0 else 3.2)); t.s += t.v * dt * t.ri
		if rest < .35 and t.v < .7: t.s += rest * t.ri; t.v = 0.0; t.wacht = 28.0; t.rit += 1
	var mid := t.plek(t.s - N * WAGEN * .5); var af := mid.distance_to(jp)
	if af > 900.0:
		for x in t.n: x.visible = false
	else:
		if t.n.is_empty(): _maak(t)
		for i in N:
			var c: float = t.s - (i + .5) * WAGEN; var a := t.plek(c + 6.2); var b := t.plek(c - 6.2); var r := (a - b).normalized(); var x: MeshInstance3D = t.n[i]; x.visible = true; if i == N - 1: r = -r      # de achterste kop kijkt achteruit
			var z := -r; var y := (Vector3.UP - z * z.y).normalized(); x.global_transform = Transform3D(Basis(y.cross(z).normalized(), y, z), (a + b) * .5)
			if af < 120.0 and t.v > .5: _duw(x, r * (1.0 if i < N - 1 else -1.0) * t.ri, t.v)
		t.geluid.position = mid; t.geluid.volume_db = lerpf(t.geluid.volume_db, -60.0 if t.v < .3 else -8.0 + t.v * .3, 1.0 - exp(-dt * 3.0)); t.geluid.pitch_scale = clampf(.35 + t.v * .025, .3, 1.1)
func _duw(x: MeshInstance3D, ri: Vector3, v: float) -> void:
	## je kunt niet door de trein heen. Hij remt altijd; wie toch tegen de zijkant loopt wordt opzij gezet
	var j = g.jebbe; var l: Vector3 = x.global_transform.affine_inverse() * (j.position + Vector3(0, .9, 0)); if absf(l.x) > 1.75 or absf(l.z) > WAGEN * .5 or l.y < 0.0 or l.y > 3.4 or g.verkeer.rijdt: return
	var z: Vector3 = x.global_basis.x * signf(l.x if l.x != 0.0 else 1.0); z.y = 0; j.position += z * (1.78 - absf(l.x)); g.vorig_p = Vector3.INF; if v > 2.0 and not j.ligt(): j.vel += z * 2.0 + ri * 1.0; j.stoot(z, clampf(v * .06, .25, .8), true)
# ------------------------------------------------------------------ overwegen: auto's wachten
func snij(p: Dictionary) -> float:
	## waar deze rijlijn het spoor kruist (meters vanaf het begin), of -1
	if treinen.is_empty(): return -1.0
	for i in range(0, p.p.size(), 2):
		var q: Vector2 = p.p[i]
		for c in raster.get(Vector2i(floori(q.x / 16.0), floori(q.y / 16.0)), []): var a: Vector3 = treinen[c[0]].p[c[1]]; if Vector2(a.x, a.z).distance_to(q) < 2.3 and absf(a.y - Wereld.hoogte(Vector3(q.x, a.y + .5, q.y))) < 1.2: p["rail_t"] = c; return i * p.st
	return -1.0
func dicht(p: Dictionary) -> bool:
	var c: Array = p.get("rail_t", []); if c.is_empty(): return false
	var t: Trein = treinen[c[0]]; var x: float = c[1] * 4.0; var voor: float = (x - (t.s if t.ri > 0 else t.s - N * WAGEN)) * t.ri; return voor < maxf(70.0, t.v * 11.0) and voor > -(N * WAGEN + 6.0) and (t.v > .2 or voor < 0.0 or t.wacht < 5.0 and t.wacht > 0.0)
func gebeurt(d: Dictionary) -> void:
	var i := int(d.get("i", -1)); if i < 0 or i >= treinen.size(): return
	var t: Trein = treinen[i]; if absf(t.s - float(d.s)) > 6.0 or t.ri != int(d.r): t.s = float(d.s); t.ri = 1 if int(d.r) > 0 else -1
	t.v = clampf(float(d.v), 0, 40); t.wacht = float(d.w)
