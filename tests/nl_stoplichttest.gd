extends SceneTree
## Stoplichten: niemand rijdt door rood, het verkeer loopt door, flitsen werkt, en de wereld heeft ze op echte plekken
var oud_ := {}; var g; var L; var f := 0; var t := 0.0; var i := 0; var goed := 0; var fout := 0; var KR := []; var rood := 0; var door := 0; var was := {}; var stil := 0.0; var teller := [0, 0, 0]; var G0 := 0.0
func eis(ok: bool, wat: String) -> void:
	if ok: goed += 1; print("goed  ", wat)
	else: fout += 1; print("FOUT  ", wat)
func _initialize() -> void: seed(4); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func _process(d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1; t += d
	if f == 4: L = g.spel.licht; g.dag.uur = 13.0; g.dag.loopt = false; g.spel.oma.wacht = 1e9; g.spel.vera.geweest = true; g.buurt.aantal_l = 0; g.buurt.aantal_f = 4; g.verkeer.aantal = 16
	if f < 40: t = 0.0; return false
	if f == 40:
		eis(L.K.size() > 40, "%d kruispunten met lichten" % L.K.size()); var n := {}
		for q in L.K: n[q.A.size()] = 1; if q.A.size() >= 4 and q.L.size() >= 9 and KR.size() < 3 and (KR.is_empty() or KR[-1].p.distance_to(q.p) > 700.0): KR.append(q)
		for q in L.K: for a in q.A: eis(L.Wereld.Kaartdata.B.tak[int(a[1])].b == int(a[0]) or L.Wereld.Kaartdata.B.tak[int(a[1])].a == int(a[0]), "tak hoort bij knoop") if not (L.Wereld.Kaartdata.B.tak[int(a[1])].b == int(a[0]) or L.Wereld.Kaartdata.B.tak[int(a[1])].a == int(a[0])) else null
	if i >= KR.size(): _flits(); print("KLAAR  %d goed, %d fout" % [goed, fout]); quit(1 if fout else 0); return true
	var q: Dictionary = KR[i]
	if t < .1:
		var p := Vector3(q.p.x + 14.0, 0, q.p.y + 14.0); for z in 300: var c: Vector2 = q.p + Vector2.from_angle(z * 2.4) * (12.0 + z * .1); if L.Wereld.Kaartdata.B.ruw(c.x - 6000.0, c.y) == 4: p = Vector3(c.x, 0, c.y); break
		g.wereld.tik(p, true); g.jebbe.plaats(g.wereld.duw_stil(p, .3), 0); g.vorig_p = Vector3.INF; g.verkeer.vul(); rood = 0; door = 0; was = {}; stil = 0.0
	var nr: int = L.K.find(q)
	for w in g.verkeer.wagens:
		var kn: Dictionary = w.pad if w.pad.knoop else w.plan[0]; var in_: bool = w.pad.knoop
		if in_ and not was.get(w.id, false) and kn.van.x >= g.verkeer.KN:
			var B = L.Wereld.Kaartdata.B; var n: int = kn.van.x - B.KN; var ai: int = (int(kn.d) + 2) % 4; var z = L.tak.get(Vector2i(n, int(B.arm_[n][ai][0]))) if ai < B.arm_[n].size() else null
			if z != null and z[0] == nr: door += 1; if L.stand(z[0], z[1]) == 2 and fposmod(L.klok + q.off - z[1] * L.HALF, L.CYCLUS) > L.GROEN + L.GEEL + 1.2 and not w.spoed: rood += 1; print("STIL rood ", w.id, " toegang ", w.toegang, " v ", snappedf(w.v, .1), " s ", snappedf(w.s, .1), " fase ", snappedf(fposmod(L.klok + q.off - z[1] * L.HALF, L.CYCLUS), .1), " los ", w.los, " stil ", w.stil, " stop ", kn.stop, " neus ", w.neus, " oud ", oud_.get(w.id))
		was[w.id] = in_; if not in_: oud_[w.id] = [snappedf(w.pad.L, .1), snappedf(w.pad.L - w.s, .1), snappedf(w.v, .1), w.toegang, snappedf(w.a_doel, .1), (oud_.get(w.id, [0,0,0,0,0,[]])[5] + [snappedf(w.v, .1)]).slice(-40)]
		if w.midden().distance_to(q.p) < 90.0: stil = maxf(stil, w.stil); if w.stil > 50.0 and not was.has(-w.id): was[-w.id] = 1; print("STIL ", w.id, " door ", w.door, " toegang ", w.toegang, " knoop ", w.pad.knoop, " s ", snappedf(w.pad.L - w.s, .1), " van ", kn.van, " d ", kn.d, " e ", kn.e, " tak ", L.tak.get(Vector2i(kn.van.x - g.verkeer.KN, int(L.Wereld.Kaartdata.B.arm_[kn.van.x - g.verkeer.KN][(int(kn.d) + 2) % 4][0]))), " halt ", g.verkeer.tot_halt(w), " a ", w.a_doel, " voorj ", w.voor_jebbe, " tot ", snappedf(w.pad.L - w.s + kn.stop - w.neus, .1), " licht ", L.mag(kn, w, 1.0), " mag ", g.verkeer._mag(w, kn, .3))
	if t > 100.0: eis(door >= 4, "kruispunt %d: %d auto's door in 100 s" % [i, door]); eis(rood == 0, "%d door rood" % rood); eis(stil > 4.0 and stil < 62.0, "langste wachttijd %.0f s" % stil); eis(L.beeld.has(nr), "lampen staan er"); i += 1; t = 0.0
	return false
func _flits() -> void:
	var w = g.verkeer.uit_parkeervak({"p": Vector3(g.jebbe.position.x + 2.0, 0, g.jebbe.position.z), "yaw": 0.0, "t": 0, "c": Color(.3, .03, .03), "k": 2, "nodes": [], "v": {"d": []}, "box": AABB()}); g.spel.figuren.geld = 60.0; var n := 0
	for k in L.K.size():
		if not L.K[k].flits: continue
		var a: Array = L.K[k].A[0]; var T: Dictionary = L.Wereld.Kaartdata.B.tak[int(a[1])]; var m: Vector2 = L.Wereld.Kaartdata.B.plek_[int(a[0])]; var v: PackedVector2Array = T.p; var van: Vector2 = v[v.size() - 1 - mini(6, v.size() - 1)] if T.b == int(a[0]) else v[mini(6, v.size() - 1)]; var ri := (m - van).normalized()
		for z in 400: L.klok += .1; if L.stand(k, int(a[2])) == 2: break
		w.fwd = ri; w.vel = ri * 10.0; L.vorig = {}; L.flits_t = 0.0; for s in 24: w.pos = m - ri * (11.0 - s * .5) + (w.pos - w.midden()); L._door_rood(w)
		n = 1; break
	eis(n == 1 and g.spel.figuren.geld < 60.0, "geflitst: nog %d euro" % g.spel.figuren.geld)
