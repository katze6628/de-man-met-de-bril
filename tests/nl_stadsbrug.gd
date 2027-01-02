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
func _vlak_op(s, x: float, z: float, materialen := ["fietspad", "tegel"]) -> bool:
	var k := Vector2i(roundi((x + 6000.0) / 60.0), roundi(z / 120.0))
	var uit := {}
	s._reken_grond(k, uit)
	var p := Vector2(x - (k.x - 100) * 60.0, z - k.y * 120.0)
	for vlak in uit.grond:
		if vlak[0] not in materialen: continue
		var ar: Array = vlak[1]; var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ids: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		for i in range(0, ids.size(), 3):
			var a := Vector2(v[ids[i]].x, v[ids[i]].z); var b := Vector2(v[ids[i + 1]].x, v[ids[i + 1]].z); var c := Vector2(v[ids[i + 2]].x, v[ids[i + 2]].z)
			var ab := (b - a).cross(p - a); var bc := (c - b).cross(p - b); var ca := (a - c).cross(p - c)
			if (ab >= -.0001 and bc >= -.0001 and ca >= -.0001) or (ab <= .0001 and bc <= .0001 and ca <= .0001): return true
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
	var naden_ok := true
	for punt in [Vector2(-125, 9.25), Vector2(-90, -5.5), Vector2(-18, -6.5), Vector2(18, 7.75), Vector2(69, -7.0)]:
		var x: float = 1081.0 + punt.x * cos(.609) + punt.y * sin(.609)
		var z: float = -48.0 - punt.x * sin(.609) + punt.y * cos(.609)
		var e: Vector2 = s.dek(x, z)
		var ok: bool = s._dek_raw(x, z).x == 0.0 and e.x in [3.0, 4.0] and absf(K.h(Vector3(x + 6000.0, 60.0, z)) - e.y) < .15 and _vlak_op(s, x, z)
		if not ok: print("NAAD ", punt, " raw=", s._dek_raw(x, z), " dek=", e, " mesh=", _vlak_op(s, x, z))
		naden_ok = naden_ok and ok
	controle(naden_ok, "fietspad en voetpad zijn bij beide brughoofden en de torens zichtbaar verbonden")
	var landhoofden_ok := true
	for punt in [Vector2(-140, 10.2), Vector2(-140, -7.5), Vector2(80, 9.0), Vector2(80, -9.0)]:
		var x: float = 1081.0 + punt.x * cos(.609) + punt.y * sin(.609)
		var z: float = -48.0 - punt.x * sin(.609) + punt.y * cos(.609)
		var e: Vector2 = s.dek(x, z)
		landhoofden_ok = landhoofden_ok and e.x == 4.0 and absf(K.h(Vector3(x + 6000.0, 60.0, z)) - e.y) < .15 and _vlak_op(s, x, z, ["asfalt"])
	controle(landhoofden_ok, "de stoepen sluiten zichtbaar en op loophoogte aan op beide oevers")
	var lopen_ok := true
	for route in [[-147, -125, -7.5], [-147, -125, 10.2], [55, 85, -9.0], [55, 85, 9.0]]:
		var vorige := NAN
		for i in range((route[1] - route[0]) * 2 + 1):
			var langs: float = route[0] + i * .5; var dwars: float = route[2]
			var x: float = 1081.0 + langs * cos(.609) + dwars * sin(.609)
			var z: float = -48.0 - langs * sin(.609) + dwars * cos(.609)
			var h: float = K.h(Vector3(x + 6000.0, 60.0, z))
			var p := Vector3(x + 6000.0, h + 1.0, z)
			lopen_ok = lopen_ok and (is_nan(vorige) or absf(h - vorige) < .2) and s.duw(p, .3).distance_to(p) < .2
			vorige = h
	controle(lopen_ok, "beide voetpaden zijn vanaf beide oevers zonder sprong of blokkade te bewandelen")
	var lamp := K.brug_lamp_plek(996.808, 22.442)
	var oeverlamp := K.brug_lamp_plek(969.389, 41.956)
	controle(K.brug_positie(lamp.x, lamp.y).y > 11.5 and K.brug_positie(oeverlamp.x, oeverlamp.y).x > -138.0, "straatlantaarns staan aan de buitenrand, niet op het voetpad")
	var doorgang := true
	for langs in [-18.0, 18.0]:
		for dwars in [-7.8, 9.5]:
			var x: float = 1081.0 + langs * cos(.609) + dwars * sin(.609)
			var z: float = -48.0 - langs * sin(.609) + dwars * cos(.609)
			var y0: float = s.dek(x, z).y
			var p := Vector3(x + 6000.0, y0 + 1.0, z)
			var afstand: float = s.duw(p, .3).distance_to(p)
			if not (y0 > 6.0 and afstand < .2): print("DOORGANG ", langs, ",", dwars, " dek=", y0, " duw=", afstand)
			doorgang = doorgang and y0 > 6.0 and afstand < .2
	var mesh := Torens.stadsbrug()
	for vlak in mesh.get_surface_count():
		var ar: Array = mesh.surface_get_arrays(vlak); var punten: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		for v in punten:
			if absf(absf(v.x) - 18.0) < .5 and (absf(v.z + 7.8) < .8 or absf(v.z - 9.5) < .8) and v.y > 7.1 and v.y < 9.8: print("MESH DOORGANG ",v); doorgang = false
	controle(doorgang, "alle vier heftorens hebben een vrije voetgangersdoorgang")
	print("KLAAR  %d goed, %d fout" % [goed, fout])
	quit(1 if fout else 0)
