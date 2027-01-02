extends RefCounted
## Het land waar je op loopt: hoogte, nat of droog, en gras. Alleen Kampfen en Iesselmuden hebben echte grond (nl_kaartdata).
## Ten westen van de kaart (x <= GRENS_X) is er niets meer: een vlakke wei.
const Kaartdata := preload("res://scripts/nl_kaartdata.gd")

static func hoogte(p: Vector3) -> float: return Kaartdata.h(p) if p.x > Kaartdata.GRENS_X else 0.0
static func droog(p: Vector3) -> float:
	## lager dan NAT is nat: de sloot en het water
	if p.x <= Kaartdata.GRENS_X: return 0.0
	return -1.2 if Kaartdata.laad().ruw(p.x - Kaartdata.OX, p.z) == 2 else 0.0
static func op_gras(p: Vector3) -> bool:
	## waar je voetstappen in het gras klinken
	if p.x > Kaartdata.GRENS_X: return Kaartdata.laad().onder(p.x - Kaartdata.OX, p.z) == 5
	return true
