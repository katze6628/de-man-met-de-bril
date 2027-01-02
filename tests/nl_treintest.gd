extends SceneTree
## De stoptrein: rijdt hij, stopt hij op tijd voor wie op het spoor staat, rijdt hij daarna door, en wachten auto's bij de overweg?
var g; var T; var t; var f := 0; var s := 0; var tt := 0.0; var goed := 0; var fout := 0; var m := {}; var vp := Vector3.INF; var sprong := 0.0; var over: Array = []; var B
func eis(ok: bool, wat: String) -> void:
	if ok: goed += 1; print("goed  ", wat)
	else: fout += 1; print("FOUT  ", wat)
func zet(p: Vector3) -> void: g.wereld.tik(p, true); g.jebbe.plaats(p, 0); g.vorig_p = Vector3.INF
func verder() -> void: s += 1; tt = 0.0
func _initialize() -> void: seed(4); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func _process(d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1; tt += d
	if f == 4: B = g.wereld.Kaartdata.laad(); g.dag.uur = 13.0; g.dag.loopt = false; g.verkeer.aantal = 0; g.buurt.aantal_l = 0; g.buurt.aantal_f = 0; g.spel.vera.geweest = true; g.spel.oma.wacht = 1e9; zet(Vector3(6363.4, 2, 4185))
	if f < 20: tt = 0.0; return false
	T = g.spel.trein; t = T.treinen[1]
	var mid: Vector3 = t.plek(t.s); if vp != Vector3.INF: sprong = maxf(sprong, mid.distance_to(vp))
	vp = mid
	if OS.has_environment("SPOOR") and s == 1 and f % 1200 == 0: print("KLAARs ", snappedf(t.s, 1), " v ", snappedf(t.v, .1), " halte ", t.halte, " L ", t.L, " wacht ", t.wacht, " voor ", T._voor(t), " ", t.plek(t.s) - Vector3(6000, 0, 0))
	match s:
		0:
			eis(T.treinen.size() == 2 and t.halte.size() == 3, "twee lijnen, en de lange stopt in Stadshagen"); t.wacht = 1.0; m["s0"] = t.s; verder()
		1:
			if t.rit > 0 or tt > 240.0: eis(t.rit > 0 and absf(t.s - t.halte[1]) < 1.0, "hij stopt bij station Stadshagen na %.0f s" % tt); eis(sprong < .6, "nergens een sprong (%.2f m per beeld)" % sprong); verder()
		2:      # op het spoor gaan staan, 150 meter verderop
			if not m.has("p"): t.wacht = .5; m["x"] = t.s + 150.0; m["p"] = t.plek(m.x); zet(m.p)
			if tt > 45.0: var kop: Vector3 = t.plek(t.s); var af: float = kop.distance_to(g.jebbe.position); eis(t.v < .1 and af > 3.0 and af < 25.0, "hij staat stil op %.1f m van je af" % af); eis(not g.jebbe.ligt(), "je staat nog overeind"); m["s1"] = t.s; var ri: Vector3 = t.plek(m.x + 5.0) - t.plek(m.x - 5.0); zet(m.p + Vector3(-ri.z, 0, ri.x).normalized() * 14.0); verder()
		3:
			if tt > 20.0: eis(t.s > m.s1 + 40.0, "daarna rijdt hij door (%.0f m)" % (t.s - m.s1)); verder()
		4:      # alle rijstroken langs: waar ligt een overweg?
			for i in B.arm_.size():
				var k = B.id(i)
				for q in B.arm_[i].size():
					if not B.arm(k, q): continue
					var b: Dictionary = B.baan(k, q, g.verkeer.get_script()); var x: float = T.snij(b); if x > 25.0: over.append([b, x])
			eis(over.size() > 1, "%d rijstroken over een overweg" % over.size()); verder()
		5:
			if over.is_empty(): verder(); return false
			var c: Array = over[0]; var b: Dictionary = c[0]; var tr = T.treinen[b.rail_t[0]]
			if not m.has("w"):
				var p: Vector2 = b.p[int((c[1] - 22.0) / b.st)]; zet(Vector3(p.x + 5.0, 2, p.y + 5.0)); var a: Dictionary = g.wereld.autos.values()[0] if g.wereld.autos.size() else {}
				g.verkeer.aantal = 24; m["w"] = 1; tr.ri = 1; tr.s = b.rail_t[1] * 4.0 - 60.0; tr.wacht = 6.0; tr.v = 0.0; m["over"] = 0; m["stil"] = 0
			tr.s = b.rail_t[1] * 4.0 - 60.0; tr.wacht = 3.0; tr.v = 0.0      # net voor de overweg: de bomen zijn dicht
			for w in g.verkeer.wagens:
				if w.los or w.pad.get("rail_t", []).is_empty(): continue
				var x: float = T.snij(w.pad); if x < 0.0: continue
				if w.v > .5 and absf(w.s - x) < 2.0 and T.dicht(w.pad): m.over += 1
				if w.v < .1 and x - w.s > 2.0 and x - w.s < 30.0: m.stil += 1
			if tt > 60.0: eis(m.over < 5, "niemand rijdt over de dichte overweg (%d beelden)" % m.over); print("KLAAR  wachtende beelden ", m.stil); verder()
		6: print("KLAAR  %d goed, %d fout" % [goed, fout]); quit(1 if fout else 0); return true
	return false
