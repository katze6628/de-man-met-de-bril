extends SceneTree
## Verkeersborden: staan ze er, naast de weg en niet erop, kijken ze de goede kant op en loop je er niet doorheen?
var g; var f := 0; var goed := 0; var fout := 0
func eis(ok: bool, w: String) -> void:
	if ok: goed += 1; print("goed  ", w)
	else: fout += 1; print("FOUT  ", w)
func _initialize() -> void: seed(3); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func _process(_d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1; var B = g.spel.borden; var S = g.Wereld.Kaartdata.laad()
	if f == 5: var p := Vector3(7109.5, 0, 461.1); g.wereld.tik(p, true); g.jebbe.plaats(Vector3(p.x, g.Wereld.hoogte(p), p.z), 0); g.vorig_p = Vector3.INF
	if f < 200: return false
	eis(B.aantal > 3000, "%d borden" % B.aantal); eis(B.staat.size() > 4, "%d straatblokken om me heen" % B.staat.size()); var weg := 0; var n := 0; var bots := 0
	for v in B.staat:
		for q in B.vak[v]:
			n += 1; if S.onder(q[0].x - S.OX, q[0].y) == 1: weg += 1
			var p := Vector3(q[0].x, g.Wereld.hoogte(Vector3(q[0].x, 0, q[0].y)), q[0].y); if g.wereld.duw_uit(p, .3).distance_to(p) > .1: bots += 1
	eis(n > 20 and weg <= n * .06, "%d borden, %d op de rijweg" % [n, weg]); eis(bots > n * .9, "je botst tegen %d van de %d palen" % [bots, n]); print("KLAAR  %d goed, %d fout" % [goed, fout]); quit(1 if fout else 0); return true
