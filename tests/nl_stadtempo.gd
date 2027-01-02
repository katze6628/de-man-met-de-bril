extends SceneTree
## Hoe zwaar is de stad: starttijd, geheugen, en de langste beelden terwijl je er met 100 km/u doorheen gaat
var g; var f := 0; var t0 := 0; var pad: PackedVector2Array; var s := 0.0; var l: Array = []; var vorig := 0; var start := 0; var B
func _initialize() -> void: seed(4); start = Time.get_ticks_msec(); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func _process(_d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1; var nu := Time.get_ticks_usec()
	if f == 2: print("KLAAR  start %.1f s, geheugen %d MB" % [(Time.get_ticks_msec() - start) / 1000.0, OS.get_static_memory_usage() / 1048576])
	if f == 60: B = g.wereld.Kaartdata.laad(); g.dag.uur = 13.0; _pad(Vector2(6363, 4171), Vector2(9388, 6178))
	if f < 90: vorig = nu; return false
	if f > 91: l.append((nu - vorig) / 1000.0)
	vorig = nu; s += 28.0 / 60.0; var i := int(s / 2.0)
	if i >= pad.size() - 1:
		var o := l.duplicate(); o.sort(); var n := o.size(); print("KLAAR  %d m, %d beelden: midden %.1f ms, 95%% %.1f, 99%% %.1f, langste %.0f, boven 33 ms: %d, geheugen %d MB, piek %d" % [int(s), n, o[n / 2], o[int(n * .95)], o[int(n * .99)], o[-1], o.filter(func(x): return x > 33.0).size(), OS.get_static_memory_usage() / 1048576, OS.get_static_memory_peak_usage() / 1048576]); quit(); return true
	var p := pad[i].lerp(pad[i + 1], fmod(s / 2.0, 1.0)); var q := Vector3(p.x, 0, p.y); q.y = g.wereld.get_script().hoogte(Vector3(p.x, g.jebbe.position.y + 1.0, p.y)); g.jebbe.plaats(q, 0); g.vorig_p = Vector3.INF
	return false
func _pad(a: Vector2, b: Vector2) -> void:
	var st := AStar2D.new(); for i in B.plek_.size(): st.add_point(i, B.plek_[i])
	for T in B.tak: if T.a != T.b: st.connect_points(T.a, T.b)
	var w := st.get_id_path(st.get_closest_point(a), st.get_closest_point(b)); var u := Curve2D.new()
	for i in w.size() - 1:
		for x in B.arm_[w[i]]:
			var T: Dictionary = B.tak[x[0]]; if (T.b if x[1] == 0 else T.a) != w[i + 1]: continue
			var q: Array = Array(T.p)
			if x[1] == 1: q.reverse()
			for v in q: u.add_point(v)
			break
	u.bake_interval = 2.0; pad = u.get_baked_points()
