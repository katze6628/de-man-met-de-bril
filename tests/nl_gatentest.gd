extends SceneTree
## Elk stuk grond en water van de drie plaatsen moet te tekenen zijn: telt veelhoeken die geen driehoeken opleveren (een gat in de grond)
func _process(_d: float) -> bool:
	var K = load("res://scripts/nl_kaartdata.gd"); var S = K.laad(); var n := 0; var t := 0; var opp := 0.0; var erg: Array = []; var deel := int(OS.get_environment("DEEL") if OS.has_environment("DEEL") else "1")
	for k in S.idx:
		t += 1; if t % deel: continue
		K.proef = []; S._reken_grond(k, {}); 
		for P in K.proef:
			var a := 0.0; for i in P.size(): a += P[i].cross(P[(i + 1) % P.size()])
			a = absf(a) * .5; if a < .05: continue
			n += 1; opp += a; erg.append([snappedf(a, .1), k, P.size(), P[0] + Vector2((k.x - 100) * 60.0, k.y * 120.0), P])
	erg.sort_custom(func(a, b): return a[0] > b[0]); for q in erg.slice(0, 6): print("FOUT gat van %.1f m2 bij %s (%d hoeken)" % [q[0], q[3], q[2]])
	var f := FileAccess.open("/tmp/gaten.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(erg.slice(0, 40).map(func(q): return [q[0], [q[1].x, q[1].y], Array(q[4]).map(func(v): return [v.x, v.y])])))
	print("KLAAR  %d vakken, %d gaten, samen %.0f m2" % [t / deel, n, opp]); quit(1 if opp > 60.0 else 0); return true
