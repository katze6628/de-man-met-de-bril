extends Node3D
## De echte stad uit de verte: per vak dezelfde huizen, maar zonder kozijnen. Een vak dat van dichtbij gebouwd is, verdwijnt hier.
const RX := 15; const RZ := 8; const TEGELIJK := 3
var er := {}; var bezig := {}; var mid := Vector2i(9999, 9999); var rij: Array = []; var t := 0
func tik(w, p: Vector3, alles := false) -> void:
	if get_node_or_null("torens") == null: var n := Node3D.new(); n.name = "torens"; add_child(n); load("res://scripts/nl_torens.gd").alle(n, w)
	var S = w.Kaartdata.laad(); var c := Vector2i(roundi(p.x / 60.0), roundi(p.z / 120.0)); t += 1
	if c != mid:
		mid = c; rij = []
		for x in range(-RX, RX + 1): for z in range(-RZ, RZ + 1): var k := c + Vector2i(x, z); if not er.has(k) and not bezig.has(k) and S.heeft(k): rij.append(k)
		rij.sort_custom(func(a, b): return Vector2(a.x - c.x, (a.y - c.y) * 2).length_squared() < Vector2(b.x - c.x, (b.y - c.y) * 2).length_squared())
		for k in er.keys(): if absi(k.x - c.x) > RX + 2 or absi(k.y - c.y) > RZ + 1: if er[k]: er[k].queue_free()
		for k in er.keys(): if absi(k.x - c.x) > RX + 2 or absi(k.y - c.y) > RZ + 1: er.erase(k)
	while rij.size() and bezig.size() < (TEGELIJK if not alles else 8):
		var k: Vector2i = rij.pop_front(); var u := {}; bezig[k] = [WorkerThreadPool.add_task(S._reken_huizen.bind(k, u, false)), u]
	for k in bezig.keys():
		if not WorkerThreadPool.is_task_completed(bezig[k][0]): continue
		WorkerThreadPool.wait_for_task_completion(bezig[k][0]); var g: Array = bezig[k][1].get("huis", []); bezig.erase(k)
		if g.is_empty(): er[k] = null
		else: var x := MeshInstance3D.new(); x.mesh = S.mesh_van(g); x.position = Vector3(k.x * 60.0, 0, k.y * 120.0); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(x); er[k] = x; x.visible = not _dichtbij(w, k)
		if not alles: break      # een per beeld is genoeg
	if t % 6 == 0 or alles: for k in er: if er[k]: er[k].visible = not _dichtbij(w, k)
func _dichtbij(w, k: Vector2i) -> bool: return w.vakken.has(k) and w.vakken[k].get("ver_klaar", false)
func _exit_tree() -> void:
	for k in bezig: WorkerThreadPool.wait_for_task_completion(bezig[k][0])
