extends SceneTree
## Staat de speler echt op de grond, met zijn lijf en met de camera? Lopend, rijdend, en met iemand op de schouder
var g; var f := 0; var i := 0; var t := 0.0; var st := 0; var goed := 0; var fout := 0; var w; var P := []; var erg := 0.0; var laag := 9.0; var hoog := -9.0; var s
func eis(ok: bool, wat: String) -> void:
	if ok: goed += 1; print("goed  ", wat)
	else: fout += 1; print("FOUT  ", wat)
func gr(p: Vector3) -> float: return g.Wereld.hoogte(Vector3(p.x, p.y + .5, p.z))
func lijf() -> float: var q: Vector3 = g.jebbe.get_child(0).global_position; return q.y - gr(q)
func meet() -> void: var c: float = g.cam.global_position.y - gr(g.jebbe.position); erg = maxf(erg, absf(lijf())); laag = minf(laag, c); hoog = maxf(hoog, c)
func _initialize() -> void: seed(4); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func _process(d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1; t += d
	if f == 4:
		g.dag.uur = 13.0; g.dag.loopt = false; g.spel.oma.wacht = 1e9; g.spel.vera.geweest = true; g.spel.figuren.pet_t = 1e9; P = [["dorp", Vector3(272, 0, 56)]]
		for k in ["klacht", "woede", "kip", "dummy"]: var p: Vector2 = g.spel.figuren.plek(k); P.append([k, Vector3(p.x, 0, p.y)])
		var S = g.Wereld.Kaartdata.laad(); var oud := []      # de hele kaart moet stad zijn, tot aan de rand
		for k in S.idx: if g.Wereld.soort(k.x, k.y) != "bolle" or k.x * 60.0 - 30.0 < S.GRENS_X: oud.append(k)
		eis(oud.is_empty(), "%d van %d kaartvakken worden niet als stad gezien %s" % [oud.size(), S.idx.size(), oud.slice(0, 3)]); P.append(["Haatland west", Vector3(4300, 0, -500)]); P.append(["Stadshagen, perron", Vector3(6338, 0, 4163)])
	if f < 40: t = 0.0; return false
	if i >= P.size(): print("KLAAR  %d goed, %d fout" % [goed, fout]); quit(1 if fout else 0); return true
	var p: Vector3 = P[i][1]
	match st:
		0: g.wereld.tik(p, true); p = g.wereld.duw_stil(p, .3); p.y = g.Wereld.hoogte(p); P[i][1] = p; g.jebbe.plaats(p, 0); g.vorig_p = Vector3.INF; erg = 0.0; laag = 9.0; hoog = -9.0; st = 1; t = 0.0
		1:
			g.jebbe.wil.move = Vector3(0, 0, -1).rotated(Vector3.UP, t)
			if t > .8: meet()
			if t < 4.0: return false
			eis(erg < .22, "%s: lopend op de grond (%.2f, grond %.2f)" % [P[i][0], erg, gr(p)]); eis(laag > .3 and hoog < 3.2, "%s: camera achter hem (%.2f - %.2f)" % [P[i][0], laag, hoog])
			w = g.verkeer.uit_parkeervak({"p": Vector3(g.jebbe.position.x + 2.0, 0, g.jebbe.position.z), "yaw": 0.0, "t": 0, "c": Color(.3, .03, .03), "k": 2, "nodes": [], "v": {"d": []}, "box": AABB()}); g.rijder.instappen(w); laag = 9.0; hoog = -9.0; st = 2; t = 0.0
		2:
			if t > 2.0: meet()
			if t < 4.0: return false
			eis(laag > .5 and hoog < 4.5, "%s: camera in de auto (%.2f - %.2f)" % [P[i][0], laag, hoog]); g.rijder.uitstappen(); st = 3; t = 0.0; erg = 0.0
		3:
			if t > 1.0: meet()
			if t < 2.0: return false
			eis(erg < .22, "%s: uitgestapt op de grond (%.2f)" % [P[i][0], erg]); st = 0; i += 1
	return false
