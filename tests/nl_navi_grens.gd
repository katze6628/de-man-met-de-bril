extends SceneTree
## Navigatie wijst alleen naar Kampfen en Iesselmuden: ook zoekresultaten buiten die plaatsen vallen af.
var g; var f := 0; var fout := 0; var goed := 0
func eis(ok: bool, naam: String) -> void:
	if ok: goed += 1; print("GOED  " + naam)
	else: fout += 1; print("FOUT  " + naam)
func _initialize() -> void: seed(4); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func _process(_d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1
	if f < 30: return false
	var N = g.spel.navi
	eis(not N.binnen(Vector2(3000, 0)), "het oude wijkgebied kan geen doel zijn")
	eis(not N.binnen(Vector2(9387.4, 6177.6)), "de binnenstad kan geen doel zijn")
	eis(N.binnen(Vector2(6720.8, -244.4)), "De Uitbuiter (Kampfen) kan wel een doel zijn")
	var buiten := 0; var totaal := 0
	for q in ["a", "e", "o", "straat", "weg", "1", "laan", "de", "kade", "dorp", "1011", "1000", "2", "3"]:
		for r in N.zoek(q): totaal += 1; if not N.binnen(r[2]): buiten += 1
	eis(buiten == 0, "zoekresultaten buiten Kampfen en Iesselmuden: %d van %d" % [buiten, totaal])
	print("KLAAR  %d goed, %d fout" % [goed, fout]); quit(); return true
