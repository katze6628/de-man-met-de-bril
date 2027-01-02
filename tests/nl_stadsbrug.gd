extends SceneTree
## Het hefdeel is vlak en sluit aan; bestrating van het brughoofd ligt niet op de rijbaan.
const K := preload("res://scripts/nl_kaartdata.gd")
const Torens := preload("res://scripts/nl_torens.gd")
var goed := 0
var fout := 0
func controle(ok: bool, naam: String) -> void:
	if ok: goed += 1; print("GOED  ", naam)
	else: fout += 1; print("FOUT  ", naam)
func _tegel_op_weg(s, wx: float, z: float) -> bool:
	var k := Vector2i(roundi(wx / 60.0), roundi(z / 120.0))
	var uit := {}
	s._reken_grond(k, uit)
	var p := Vector2(wx - k.x * 60.0, z - k.y * 120.0)
	for vlak in uit.grond:
		if vlak[0] != "tegel": continue
		var ar: Array = vlak[1]
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		for i in range(0, ids.size(), 3):
			var a := Vector2(v[ids[i]].x, v[ids[i]].z)
			var b := Vector2(v[ids[i + 1]].x, v[ids[i + 1]].z)
			var c := Vector2(v[ids[i + 2]].x, v[ids[i + 2]].z)
			var ab := (b - a).cross(p - a)
			var bc := (c - b).cross(p - b)
			var ca := (a - c).cross(p - c)
			if (ab >= 0.0 and bc >= 0.0 and ca >= 0.0) or (ab <= 0.0 and bc <= 0.0 and ca <= 0.0): return true
	return false
func _initialize() -> void:
	var s = K.laad()
	var y: float = s.dek(1081.0, -48.0).y
	controle(absf(y - 7.15) < .15, "hefdeel heeft geen kunstmatige bult")
	var hoogte_ok := true
	for langs in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		var x: float = 1081.0 + langs * cos(.609)
		var z: float = -48.0 - langs * sin(.609)
		hoogte_ok = hoogte_ok and absf(s.dek(x, z).y - y) < .25 and absf(K.h(Vector3(x + 6000.0, 60.0, z)) - s.dek(x, z).y) < .15
	controle(hoogte_ok, "wegdek en botsing blijven samen vlak")
	controle(not _tegel_op_weg(s, 7065.1, -36.2) and not _tegel_op_weg(s, 7068.3, -34.27), "geen bestrating door de asfaltstrook")
	controle(Torens.stadsbrug().get_aabb().end.y < 24.0, "heftorens blijven op schaal")
	print("KLAAR  %d goed, %d fout" % [goed, fout])
	quit(1 if fout else 0)
