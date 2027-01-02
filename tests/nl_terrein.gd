extends SceneTree
## Het land: ten westen van de kaart vlak, in Kampfen dezelfde hoogte als de kaartgegevens.
const Kaartdata := preload("res://scripts/nl_kaartdata.gd")
const Terrein := preload("res://scripts/nl_terrein.gd")
var goed := 0; var fout := 0
func eis(ok: bool, naam: String) -> void:
	if ok: goed += 1; print("GOED  " + naam)
	else: fout += 1; print("FOUT  " + naam)
func _initialize() -> void:
	Kaartdata.laad()
	eis(Terrein.hoogte(Vector3(3000, 0, 0)) == 0.0, "west van de kaart is vlak")
	eis(Terrein.droog(Vector3(3000, 0, 0)) == 0.0, "west van de kaart is droog")
	eis(Terrein.op_gras(Vector3(3000, 0, 0)), "west van de kaart is gras")
	for p in [Vector3(6720.8, 0, -244.4), Vector3(7560.3, 0, -961.4), Vector3(7109.5, 0, 461.1)]:
		eis(Terrein.hoogte(p) == Kaartdata.h(p), "Kampfen en Iesselmuden: hoogte uit de kaart op %s" % p)
	print("KLAAR  %d goed, %d fout" % [goed, fout]); quit()
