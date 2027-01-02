extends RefCounted
## Bolle, Iesselmuden en Kampfen: nagebouwd uit de open kaartgegevens van de overheid (BGT, BAG, AHN, 3D-gebouwen, wegenbestand). De omzetting gebeurt buiten het spel
## (docs/stad_maker, uitvoer stad.res.dat); hier wordt het per vak van 60 x 120 meter opgebouwd. Een hulpdraad pakt uit en rekent, de hoofddraad zet het neer.
## Hoogtes zijn meters boven NAP. Plan = wereld min 6000 op x.
const Bw := preload("res://scripts/nl_bouw.gd"); const BB := preload("res://scripts/nl_borden_b.gd"); const Ramen := preload("res://scripts/nl_ramen.gd"); const Spul := preload("res://scripts/nl_straatspul.gd"); const PAD := "res://assets/kaart/stad.res.dat"; const SNIJ := 2330.0; const OX := 6000.0;
const GRENS_X := 3870.0; const KN := 100000
const MAT := ["asfalt", "keper", "elleboog", "parkeer", "betonlicht", "gras", "fietspad", "tegel", "terras", "aarde", "wit", "water", "beton", "steenkade", "zand", "grind", "kunststof", "hout"]
const BRUG_C := 0.8202204754; const BRUG_S := 0.5720475258
const BRUG_T0 := -147.7; const BRUG_T1 := 85.2
# [t, stoep|fietspad zuid, fietspad|weg, weg|fietspad, fietspad|stoep noord]; buitenranden zijn de leuninglijnen
const BRUG_BANDEN := [
	[-146.0, -5.4, -1.6, 6.0, 9.2], [-130.0, -5.4, -1.55, 6.0, 9.2], [-100.0, -5.4, -1.7, 5.6, 9.25],
	[-60.0, -6.05, -2.2, 5.4, 8.55], [-20.0, -6.3, -2.7, 4.7, 8.3], [0.0, -6.35, -2.8, 4.35, 8.25],
	[20.0, -6.7, -3.2, 3.95, 7.7], [40.0, -6.8, -3.1, 4.05, 7.85], [60.0, -7.05, -3.2, 3.75, 7.45],
	[70.0, -7.25, -3.6, 3.7, 7.3], [78.0, -7.5, -4.0, 3.25, 6.75], [83.5, -7.5, -4.0, 3.25, 6.75],
]
# [t, hoogte wegdek] zonder de AHN-bult op het hefgedeelte
const BRUG_PROFIEL := [
	[-150.0, 3.50], [-147.5, 3.58], [-140.0, 3.98], [-130.0, 4.35], [-120.0, 4.70], [-100.0, 5.29],
	[-80.0, 5.89], [-60.0, 6.49], [-40.0, 7.02], [-30.0, 7.22], [-20.0, 7.26], [-10.0, 7.25],
	[0.0, 7.22], [10.0, 7.15], [20.0, 6.95], [30.0, 6.38], [40.0, 6.02], [50.0, 5.69], [60.0, 5.36],
	[65.0, 5.18], [70.0, 4.97], [75.0, 4.77], [78.0, 4.65], [80.0, 4.56], [83.5, 4.42], [85.0, 4.37],
]
# gemeten oeverbestrating bij t = BRUG_T0 en BRUG_T1 voor d = -12..14 in stappen van 1 m
const BRUG_SW := [3.40, 3.43, 3.45, 3.47, 3.52, 3.53, 3.54, 3.56, 3.49, 3.53, 3.58, 3.62, 3.62, 3.60, 3.58, 3.61, 3.57, 3.59, 3.58, 3.63, 3.60, 3.57, 3.59, 3.59, 3.53, 3.49, 3.52]
const BRUG_SO := [4.30, 4.37, 4.41, 4.36, 4.36, 4.36, 4.38, 4.36, 4.38, 4.39, 4.38, 4.36, 4.37, 4.38, 4.39, 4.39, 4.38, 4.37, 4.33, 4.35, 4.35, 4.38, 4.26, 4.10, 3.65, 3.42, 3.20]
static func _over(q: PackedVector2Array) -> bool:
	for p in q: if p.y > SNIJ: return true
	return false
static var B = null      # de geladen stad, of niets
static func in_(x: float) -> bool: return x > GRENS_X
static func laad():
	if B == null: B = load("res://scripts/nl_kaartdata.gd").new(); B._lees()
	return B
var idx := {}; var hv: Array = []; var hx := PackedByteArray(); var gr: Array = []; var pt := PackedVector2Array(); var bi := {}; var bl := PackedFloat32Array(); var vb := PackedByteArray(); var spoor: Array = []; var pad_: Array = []; var link: Array = []; var klok := 0.0; var namen: Array = []; var basis := 0; var bestand: FileAccess; var slot := Mutex.new()
static func _uitpak(f: FileAccess) -> PackedByteArray: var n := f.get_32(); var m := f.get_32(); return f.get_buffer(m).decompress(n, FileAccess.COMPRESSION_BROTLI)
func _lees() -> void:
	var f := FileAccess.open(PAD, FileAccess.READ); basis = f.get_32(); var j: Dictionary = JSON.parse_string(_uitpak(f).get_string_from_utf8()); hx = _uitpak(f); pt = _uitpak(f).to_vector2_array(); bl = _uitpak(f).to_float32_array(); vb = _uitpak(f)
	bestand = f; hv = j.hoog; gr = j.gr; namen = j.namen; pad_ = j.pad; link = j.link; bi = j.bi; spoor = j.get("trein", []).filter(func(t): return not t.any(func(p): return p[2] > SNIJ))
	for k in j.idx:      # alles voorbij de snijlijn (Bolle) wordt niet geladen
		var q: PackedStringArray = k.split(",")
		if int(q[1]) <= 19: idx[Vector2i(int(q[0]), int(q[1]))] = PackedInt64Array(j.idx[k])
	for x in [[gr[0], -1.0, 0.0], [gr[2], 1.0, 0.0]]: grens.append(_o(x[0] - x[1] * 34.0, (gr[1] + gr[3]) * .5, 0.0, 1.0, (gr[3] - gr[1]) * .5, 3.5, -5.0, 9.0, 4))
	for x in [[gr[1], -1.0], [gr[3], 1.0]]: grens.append(_o((gr[0] + gr[2]) * .5, x[0] - x[1] * 64.0, 1.0, 0.0, (gr[2] - gr[0]) * .5, 3.5, -5.0, 9.0, 4))
	for x in range(int(gr[0]), int(gr[2]), 60): grens.append(_o(x + 30.0, SNIJ, 1.0, 0.0, 30.0, 3.5, -5.0, 9.0, 4))      # de snijlijn: Bolle begint hierachter
	for z in range(int(gr[1]), int(SNIJ), 60): grens.append(_o(gr[0] + 34.0, z + 30.0, 0.0, 1.0, 30.0, 3.5, -5.0, 9.0, 4))      # de westkant, waar vroeger de oude wijk aansloot
	_net_klaar(j); _paden_klaar(); _fiets_klaar(j)
func _deel(k: Vector2i, i: int) -> PackedByteArray:
	## een van de drie delen van een vak: 0 natuurkunde, 1 grond en spullen, 2 gebouwen
	var q: PackedInt64Array = idx[k]; slot.lock(); bestand.seek(basis + q[i * 3]); var b := bestand.get_buffer(q[i * 3 + 2]); slot.unlock(); return b.decompress(q[i * 3 + 1], FileAccess.COMPRESSION_BROTLI)
# ------------------------------------------------------------------ hoogte en ondergrond
func land(x: float, z: float) -> float:
	if x > 8900.0: return 0.0      # binnen in een huis (nl_binnen.gd)
	var u := clampf((x - hv[0]) / hv[2], 0, hv[3] - 1.001); var v := clampf((z - hv[1]) / hv[2], 0, hv[4] - 1.001); var i := int(u); var j := int(v); var a := u - i; var b := v - j; var n: int = int(hv[4]); var q := (i * n + j) * 2; var r := q + n * 2
	var y := (lerpf(hx.decode_s16(q), hx.decode_s16(r), a) * (1.0 - b) + lerpf(hx.decode_s16(q + 2), hx.decode_s16(r + 2), a) * b) * .01
	var k := Vector2i(roundi(x / 60.0) + 100, roundi(z / 120.0)); if not fijn.has(k): return y
	var F := _fijn(k); if F.is_empty(): return y
	u = clampf((x + OX - k.x * 60.0 + 30.0) * 2.0, 0, 119.999); v = clampf((z - k.y * 120.0 + 60.0) * 2.0, 0, 239.999); i = int(u); j = int(v); a = u - i; b = v - j; q = (j * 121 + i) * 2; r = q + 242
	return y + (lerpf(F.decode_s16(q), F.decode_s16(q + 2), a) * (1.0 - b) + lerpf(F.decode_s16(r), F.decode_s16(r + 2), a) * b) * .01
var fijn := {}; var fijn_d := {}; var fijn_slot := Mutex.new()
func _fijn(k: Vector2i) -> PackedByteArray:
	## de hulpdraden rekenen hier ook mee, dus dit gaat niet via de gewone vakkenlijst maar achter een eigen slot
	fijn_slot.lock(); var q = fijn_d.get(k)
	if q == null:
		if fijn_d.size() > 260: fijn_d.clear()
		var b := _deel(k, 0); var p := 28801 if b[0] == 255 else 1; p += 4 + b.decode_u32(p) * 36
		if b[p] == 1: p += 28800 + 61 * 121 * 2
		q = b.slice(p + 6) if b.size() > p + 5 and b[p + 5] == 1 else PackedByteArray(); fijn_d[k] = q
	fijn_slot.unlock(); return q
class Vak:
	var r := PackedByteArray(); var een := 5; var d := PackedByteArray(); var dh := PackedByteArray(); var peil := -1.0; var og := {}
var va := {}; static var LEEG := Vak.new()
func _va(x: float, z: float) -> Vak:
	## wat er in dit vak op de grond ligt en tegen je op kan botsen; pas gelezen als iemand het vraagt
	var k := Vector2i(roundi(x / 60.0) + 100, roundi(z / 120.0)); var q = va.get(k)
	if q != null: return q
	return _va_lees(k)
func _va_lees(k: Vector2i) -> Vak:
	if not idx.has(k): return LEEG
	if va.size() > 1100:
		for n in va.keys(): if n.x < 240 and (absi(n.x - k.x) > 8 or absi(n.y - k.y) > 5): va.erase(n)      # de losse kamers blijven
	var b := _deel(k, 0); var v := Vak.new(); var p := 1; v.een = b[0]
	if v.een == 255: v.r = b.slice(1, 28801); p = 28801
	var n := b.decode_u32(p); p += 4
	for i in n: _zet_in(v, k, _o(b.decode_float(p), b.decode_float(p + 4), b.decode_float(p + 8), b.decode_float(p + 12), b.decode_float(p + 16), b.decode_float(p + 20), b.decode_float(p + 24), b.decode_float(p + 28), int(b.decode_float(p + 32)))); p += 36
	if b[p] == 1: v.d = b.slice(p + 1, p + 28801); v.dh = b.slice(p + 28801, p + 28801 + 61 * 121 * 2); p += 28800 + 61 * 121 * 2
	v.peil = b.decode_float(p + 1)
	for o in grens: if absf(o[0].x - k.x * 60.0) < 40.0 or absf(o[0].y - k.y * 120.0) < 70.0: _zet_in(v, k, o)
	va[k] = v; return v
static func _cel(k: Vector2i, x: float, z: float) -> int: return clampi(int((z - k.y * 120.0 + 60.0) * 2.0), 0, 239) * 120 + clampi(int((x + OX - k.x * 60.0 + 30.0) * 2.0), 0, 119)
func ruw(x: float, z: float) -> int:
	## de kaartcode: 0 plein, 1 rijweg, 2 water, 3 fietspad, 4 stoep, 5 gras, 6 gebouw, 7 struiken, 8 riet. Bruggen over water tellen als wat erop ligt
	var v := _va(x, z); var k := Vector2i(roundi(x / 60.0) + 100, roundi(z / 120.0)); var c := _cel(k, x, z)
	if _brug_buurt(x, z):
		var brug := _brug_model(x, z)
		if brug.x > 0.0: return int(brug.x) & 15
	if v.d.size(): var e: int = v.d[c]; if e > 0 and e < 16: return 0 if e == 9 else e
	return v.een if v.r.is_empty() else v.r[c]
func onder(x: float, z: float) -> int:
	## 0 plein, 1 rijweg, 2 water, 4 stoep, 5 gras
	var c := ruw(x, z); return c if c < 6 else 5 if c > 6 else 0
func vloer(x: float, z: float) -> float:
	## de hoogte van wat je betreedt: het dek van een brug, of anders de grond
	var e := dek(x, z); return e.y if e.x > 0.0 and (e.x < 16.0 or _brug_buurt(x, z) and _brug_model(x, z).x > 0.0) else land(x, z)
func dek(x: float, z: float) -> Vector2:
	if _brug_buurt(x, z):
		var m := _brug_model(x, z)
		if m.x > 0.0: return m
	var e := _dek_raw(x, z)
	if e.x > 0.0: e.y += _brug_verschuif(x, z)
	return e
static func _brug_buurt(x: float, z: float) -> bool: return x > 950.0 and x < 1160.0 and z > -110.0 and z < 50.0
static func brug_positie(x: float, z: float) -> Vector2:
	var dx := x - 1081.0; var dz := z + 48.0
	return Vector2(dx * BRUG_C - dz * BRUG_S, dx * BRUG_S + dz * BRUG_C)
static func _brug_punt(t: float, d: float) -> Vector2:
	return Vector2(1081.0 + t * BRUG_C + d * BRUG_S, -48.0 - t * BRUG_S + d * BRUG_C)
static func _hermite(t: float, rijen: Array, kol: int) -> float:
	if t <= rijen[0][0]: return float(rijen[0][kol])
	var n: int = rijen.size()
	if t >= rijen[n - 1][0]: return float(rijen[n - 1][kol])
	var i := 0
	while i < n - 2 and t > float(rijen[i + 1][0]): i += 1
	var t0: float = rijen[i][0]; var t1: float = rijen[i + 1][0]; var h := t1 - t0
	var y0: float = rijen[i][kol]; var y1: float = rijen[i + 1][kol]
	var ta: float = rijen[maxi(0, i - 1)][0]; var ya: float = rijen[maxi(0, i - 1)][kol]
	var tb: float = rijen[mini(n - 1, i + 2)][0]; var yb: float = rijen[mini(n - 1, i + 2)][kol]
	var m0 := (y1 - ya) / (t1 - ta) if t1 != ta else 0.0
	var m1 := (yb - y0) / (tb - t0) if tb != t0 else 0.0
	var u := (t - t0) / h; var u2 := u * u; var u3 := u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * y0 + (u3 - 2.0 * u2 + u) * h * m0 + (-2.0 * u3 + 3.0 * u2) * y1 + (u3 - u2) * h * m1
static func _brug_banden(t: float) -> PackedFloat32Array:
	## Zes dwarsgrenzen: buitenleuning zuid, stoep/fietspad, fietspad/weg, weg/fietspad, fietspad/stoep, buitenleuning noord.
	var tc := clampf(t, BRUG_T0, BRUG_T1)
	var b1 := _hermite(tc, BRUG_BANDEN, 1); var b2 := _hermite(tc, BRUG_BANDEN, 2)
	var b3 := _hermite(tc, BRUG_BANDEN, 3); var b4 := _hermite(tc, BRUG_BANDEN, 4)
	return PackedFloat32Array([-9.0 - .0106 * tc, b1, b2, b3, b4, 11.03 - .0108 * tc])
static func _oeverlijn(d: float, waarden: Array) -> float:
	var u := clampf(d + 12.0, 0.0, 25.999); var i := int(u)
	return lerpf(float(waarden[i]), float(waarden[i + 1]), u - i)
func _brug_hoogte(t: float, d: float) -> float:
	## Een enkele doorlopende hoogte voor alle vijf de stroken op dezelfde plek van de brug.
	if t <= BRUG_T0: return _oeverlijn(d, BRUG_SW)
	if t >= BRUG_T1: return _oeverlijn(d, BRUG_SO)
	var y := _hermite(t, BRUG_PROFIEL, 1)
	var ww := 1.0 - smoothstep(BRUG_T0, BRUG_T0 + 10.0, t)
	if ww > 0.0: y = lerpf(y, _oeverlijn(d, BRUG_SW), ww)
	var wo := smoothstep(BRUG_T1 - 11.0, BRUG_T1, t)
	if wo > 0.0: y = lerpf(y, _oeverlijn(d, BRUG_SO), wo)
	return y
func _brug_teken_hoogte(t: float, d: float) -> float:
	if t < BRUG_T0: return _brug_hoogte(BRUG_T0, d) - .02 * clampf((BRUG_T0 - t) / .35, 0.0, 1.0)
	if t > BRUG_T1: return _brug_hoogte(BRUG_T1, d) - .02 * clampf((t - BRUG_T1) / .35, 0.0, 1.0)
	return _brug_hoogte(t, d)
func _brug_strook(t: float, d: float, banden: PackedFloat32Array) -> int:
	if t < BRUG_T0 or t > BRUG_T1 or d < banden[0] or d > banden[5]: return -1
	for j in 4:
		if d < banden[j + 1]: return j
	return 4
func _brug_model(x: float, z: float) -> Vector2:
	## (code, hoogte) van het herbouwde brugdek; code 0 buiten het dek. +16 waar er een weg of pad onderdoor loopt.
	var p := brug_positie(x, z)
	var banden := _brug_banden(p.x)
	var strook := _brug_strook(p.x, p.y, banden)
	if strook < 0: return Vector2.ZERO
	var code: int = [4, 3, 1, 3, 4][strook]
	if _dek_raw(x, z).x >= 16.0: code += 16
	return Vector2(code, _brug_hoogte(p.x, p.y))
static func brug_lamp_plek(x: float, z: float) -> Vector2:
	## Plaats bruglantaarns strak tegen de buitenleuning, niet op voetpad of fietspad.
	var p := brug_positie(x, z)
	if p.x < BRUG_T0 or p.x > BRUG_T1 - 1.0: return Vector2(x, z)
	var zuid := p.y > -12.5 and p.y < -1.0
	var noord := p.y > 5.0 and p.y < 13.5
	if not (zuid or noord): return Vector2(x, z)
	if absf(absf(p.x) - 18.0) < 3.5: p.x = -14.0 if p.x < 0.0 else 14.0
	var banden := _brug_banden(p.x)
	return _brug_punt(p.x, banden[0] + .25 if zuid else banden[5] - .25)
static func brug_signaal_plek(x: float, z: float) -> Vector2:
	## Verkeerslichtpalen op de aanlopen staan op de buitenrand van de stoep, niet op het fietspad.
	var p := brug_positie(x, z)
	if p.x < BRUG_T0 or p.x > BRUG_T1 - 1.0: return Vector2(x, z)
	var banden := _brug_banden(p.x)
	if p.y < banden[2] and p.y > banden[0] - 3.0: return _brug_punt(p.x, banden[0] + .85)
	if p.y > banden[3] and p.y < banden[5] + 3.0: return _brug_punt(p.x, banden[5] - .85)
	return Vector2(x, z)
func _brug_verschuif(x: float, z: float) -> float:
	## Buiten het herbouwde model alleen de zijkanten van de brug (ty == 2) op dekhoogte houden.
	var p := brug_positie(x, z)
	if p.x < BRUG_T0 - 1.0 or p.x > BRUG_T1 + 1.0 or absf(p.y) > 14.0: return 0.0
	var echt := _dek_raw(x, z)
	if echt.x == 0.0: return 0.0
	var banden := _brug_banden(p.x)
	return _brug_hoogte(clampf(p.x, BRUG_T0, BRUG_T1), clampf(p.y, banden[0], banden[5])) - echt.y
func _dek_raw(x: float, z: float) -> Vector2:
	## ligt hier een brug of viaduct: (code, hoogte), code 0 als er niets is, plus 16 als er iets onderdoor gaat
	var v := _va(x, z); if v.d.is_empty(): return Vector2.ZERO
	var k := Vector2i(roundi(x / 60.0) + 100, roundi(z / 120.0)); var c: int = v.d[_cel(k, x, z)]; if c == 0: return Vector2.ZERO
	var u := clampf(x + OX - k.x * 60.0 + 30.0, 0, 59.999); var w := clampf(z - k.y * 120.0 + 60.0, 0, 119.999); var i := int(u); var j := int(w); var s := 0.0; var g := 0.0
	for q in 4: var a := i + (q & 1); var b := j + (q >> 1); var y := v.dh.decode_s16((b * 61 + a) * 2) * .01; if y > -90.0: var f := (u - i if q & 1 else 1.0 - u + i) * (w - j if q >> 1 else 1.0 - w + j) + .0001; s += y * f; g += f
	return Vector2(c, s / g if g > 0.0 else land(x, z))
static var speler := Vector3.ZERO      # waar de speler nu staat of rijdt, met hoogte (open_wereld houdt dit bij)
static func _gok(p: Vector3) -> float:
	## wie geen hoogte meegeeft en vlak bij de speler is, bedoelt de verdieping van de speler: op het viaduct, of eronder
	return speler.y + .5 if absf(p.x - speler.x) < 12.0 and absf(p.z - speler.z) < 12.0 else 0.0
static func h(p: Vector3) -> float:
	## de hoogte waar je op staat. Onder een viaduct hangt het ervan af of p.y eronder of erop is
	if p.y == 0.0: p.y = _gok(p)
	var b = B if B != null else laad(); var x := p.x - OX; var v: Vak = b._va(x, p.z); var k := Vector2i(roundi(x / 60.0) + 100, roundi(p.z / 120.0)); var c := _cel(k, x, p.z)
	var e: Vector2 = b.dek(x, p.z) if v.d.size() or _brug_buurt(x, p.z) else Vector2.ZERO
	if e.x > 0.0:
		var g := int(e.x)
		if g < 16 or p.y > e.y - 1.6:
			if _brug_buurt(x, p.z) and b._brug_model(x, p.z).x > 0.0: return e.y
			return e.y - (.07 if g & 15 == 1 else 0.0)
	var o: int = v.een if v.r.is_empty() else v.r[c]
	if o == 2: return v.peil - .7
	return b.land(x, p.z) - (.07 if o == 1 else 0.0)
# ------------------------------------------------------------------ schuine muren
const C := 8.0; var grens: Array = []
static func _o(x: float, z: float, ux: float, uz: float, a: float, b: float, y0: float, y1: float, wat: int) -> Array: return [Vector2(x + OX, z), Vector2(ux, uz), a, b, y0, y1, wat]
func _zet_in(v: Vak, k: Vector2i, o: Array) -> void:
	var u: Vector2 = o[1]; var rx: float = absf(u.x) * o[2] + absf(u.y) * o[3] + 1.2; var rz: float = absf(u.y) * o[2] + absf(u.x) * o[3] + 1.2; var m: Vector2 = o[0]
	for i in range(maxi(floori((m.x - rx) / C), floori((k.x * 60.0 - 30.0) / C)), mini(floori((m.x + rx) / C), floori((k.x * 60.0 + 30.0) / C)) + 1):
		for j in range(maxi(floori((m.y - rz) / C), floori((k.y * 120.0 - 60.0) / C)), mini(floori((m.y + rz) / C), floori((k.y * 120.0 + 60.0) / C)) + 1):
			var n := Vector2i(i, j)
			if v.og.has(n): v.og[n].append(o)
			else: v.og[n] = [o]
func bij(p: Vector2) -> Array: return _va(p.x - OX, p.y).og.get(Vector2i(floori(p.x / C), floori(p.y / C)), [])
static func duw_een(o: Array, p: Vector3, r: float) -> Vector3:
	## uit een gedraaide rechthoek duwen: [midden, as, halve lengte, halve breedte]
	var u: Vector2 = o[1]; var d: Vector2 = Vector2(p.x, p.z) - o[0]; var a: float = d.dot(u); var b: float = d.dot(Vector2(-u.y, u.x)); var A: float = o[2]; var D: float = o[3]
	if absf(a) >= A + r or absf(b) >= D + r: return p
	if absf(a) <= A and absf(b) <= D:
		if A - absf(a) < D - absf(b): a = (A + r) * (1.0 if a >= 0 else -1.0)
		else: b = (D + r) * (1.0 if b >= 0 else -1.0)
	else:
		var ca := clampf(a, -A, A); var cb := clampf(b, -D, D); var e := Vector2(a - ca, b - cb); var l := e.length(); if l >= r or l < .0001: return p
		e *= r / l; a = ca + e.x; b = cb + e.y
	var q: Vector2 = o[0] + u * a + Vector2(-u.y, u.x) * b; return Vector3(q.x, p.y, q.y)
func duw(p: Vector3, r: float) -> Vector3:
	if p.y == 0.0: p.y = _gok(p)
	var y_ := p.y; var e0 := dek(p.x - OX, p.z); p.y = maxf(y_, e0.y if e0.x > 0.0 and e0.x < 16.0 else land(p.x - OX, p.z))      # wie geen hoogte meegeeft staat op de grond of op de brug
	for ronde in 2:
		var was := p
		for o in bij(Vector2(p.x, p.z)):
			if p.y > o[5] or p.y + 1.0 < o[4]: continue
			p = duw_een(o, p, r)
		if p == was: break
	if r <= .15: p.y = y_; return p      # de camera mag wel boven het water hangen
	var e := dek(p.x - OX, p.z)
	if not (e.x > 0.0 and p.y > e.y - 1.6): p = _kant(p)
	p.y = y_; return p
func _nat(x: float, z: float) -> float:
	## hoeveel water er rond dit punt is, vloeiend van 0 naar 1, zodat je langs de kade glijdt
	var u := x * 2.0 - .5; var v := z * 2.0 - .5; var i := floori(u); var j := floori(v); var a := u - i; var b := v - j; var s := 0.0
	for y in range(-1, 3):
		var wy: float = [1.0 - b, 1.0, 1.0, b][y + 1]
		for k in range(-1, 3): if ruw((i + k) * .5 + .25, (j + y) * .5 + .25) == 2: s += wy * [1.0 - a, 1.0, 1.0, a][k + 1]
	return s / 9.0
func _kant(p: Vector3) -> Vector3:
	## te voet kom je de gracht niet in
	var x := p.x - OX; if onder(x - .6, p.z - .6) != 2 and onder(x + .6, p.z - .6) != 2 and onder(x - .6, p.z + .6) != 2 and onder(x + .6, p.z + .6) != 2: return p
	for i in 5:
		var w := _nat(p.x - OX, p.z); if w < .36: return p
		var g := Vector2(_nat(p.x - OX + .1, p.z) - _nat(p.x - OX - .1, p.z), _nat(p.x - OX, p.z + .1) - _nat(p.x - OX, p.z - .1)) * 5.0; var l := g.length_squared(); if l < .01: break
		g *= minf((w - .35) / l, .8 / sqrt(l)); p.x -= g.x; p.z -= g.y
	if _nat(p.x - OX, p.z) < .4: return p
	for r in [1.0, 2.0, 3.5, 5.5, 8.0, 11.0, 15.0, 20.0, 28.0]:      # midden in het water, dan naar de dichtste kant
		for i in 16: var q: Vector2 = Vector2.from_angle(TAU * i / 16.0) * r; if _nat(p.x - OX + q.x, p.z + q.y) < .01: return Vector3(p.x + q.x, p.y, p.z + q.y)
	return p
func zicht(a: Vector3, c: Vector3) -> bool:
	## staat er geen huis tussen?
	var p := Vector2(a.x, a.z); var q := Vector2(c.x, c.z); var L := p.distance_to(q); var n := int(L / (C * .7)) + 1; var gezien := {}
	for i in n + 1:
		for o in bij(p.lerp(q, float(i) / n)):
			if o[6] != 0 or gezien.has(o): continue
			gezien[o] = 1; if _snijdt(o, p, q) >= 0.0: return false
	return true
static func _snijdt(o: Array, p: Vector2, q: Vector2) -> float:
	## waar op de lijn (0..1) hij het blok raakt, of -1
	var u: Vector2 = o[1]; var w := Vector2(-u.y, u.x); var a := Vector2((p - o[0]).dot(u), (p - o[0]).dot(w)); var d := Vector2((q - p).dot(u), (q - p).dot(w)); var t0 := 0.0; var t1 := 1.0
	for i in 2:
		var m: float = o[2 + i]
		if absf(d[i]) < .00001:
			if absf(a[i]) > m: return -1.0
		else:
			var x: float = (-m - a[i]) / d[i]; var y: float = (m - a[i]) / d[i]; t0 = maxf(t0, minf(x, y)); t1 = minf(t1, maxf(x, y)); if t0 > t1: return -1.0
	return t0
func straal(a: Vector3, b: Vector3) -> float:
	var p := Vector2(a.x, a.z); var q := Vector2(b.x, b.z); var f := 1.0; var n := int(p.distance_to(q) / (C * .7)) + 1
	for i in n + 1:
		for o in bij(p.lerp(q, float(i) / n)): var t := _snijdt([o[0], o[1], o[2] + .16, o[3] + .16], p, q); if t >= 0.0 and t < f: var y := lerpf(a.y, b.y, t); if y < o[5] and y > o[4]: f = t
	return f
# ------------------------------------------------------------------ rekenen in een hulpdraad
class Opp:
	## punten voor een oppervlak; groeit tijdens het rekenen
	var V := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var U := PackedVector2Array(); var W := PackedVector2Array(); var K := PackedColorArray(); var I := PackedInt32Array()
	func punt(p: Vector3, n: Vector3, t: Vector3, u := Vector2.ZERO, w := Vector2.ZERO, k := Color.WHITE) -> void: V.append(p); N.append(n); T.append(t.x); T.append(t.y); T.append(t.z); T.append(1.0); U.append(u); W.append(w); K.append(k)
	func vier(a: Vector3, b: Vector3, c: Vector3, e: Vector3, n: Vector3, t: Vector3) -> void:
		var i := V.size(); punt(a, n, t); punt(b, n, t); punt(c, n, t); punt(e, n, t)
		if (b - a).cross(c - a).dot(n) > 0.0: I.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
		else: I.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	func klaar() -> Array: var a := []; a.resize(Mesh.ARRAY_MAX); a[0] = V; a[1] = N; a[2] = T; a[3] = K; a[4] = U; a[5] = W; a[12] = I; return a
func _reken(k: Vector2i, uit: Dictionary) -> void:
	_reken_grond(k, uit); _reken_huizen(k, uit, true)
func _reken_grond(k: Vector2i, uit: Dictionary) -> void:
	var b := _deel(k, 1); var n := b.decode_u32(0); var cel := b.decode_float(4); uit["o"] = JSON.parse_string(b.slice(8, 8 + n).get_string_from_utf8()); var p := 8 + n; var ox := (k.x - 100) * 60.0; var oz := k.y * 120.0; var M := {}; var X := Vector3.RIGHT
	var ng := b.decode_u32(p); var nw := b.decode_u32(p + 4); p += 8
	for q in ng:
		var m := b[p]; var ty := b[p + 1]; var dh := b.decode_s16(p + 2) * .001; var np := b.decode_u32(p + 4); var nv := b.decode_u32(p + 8); p += 12; if not M.has(m): M[m] = Opp.new()
		var o: Opp = M[m]; var pn := p; p += np * 2; var px := p; var pz := p + nv * 2; var py := p + nv * 4; p += nv * (4 if ty == 0 else 6)
		for i in np:
			var c := b.decode_u16(pn + i * 2); var P := PackedVector2Array(); P.resize(c); var sx := 0; var sz := 0; var sy := 0; var i0 := o.V.size()
			for j in c:
				sx += b.decode_s16(px); sz += b.decode_s16(pz); px += 2; pz += 2; var x := sx * .01; var z := sz * .01; P[j] = Vector2(x, z)
				if ty:
					sy += b.decode_s16(py); py += 2
					var y := sy * .01
					if y > 3.0: y += _brug_verschuif(x + ox, z + oz)
					o.punt(Vector3(x, y, z), Vector3.UP if ty == 1 else Vector3.DOWN, X)
			if ty: _driehoeken(o, P, i0, ty == 2); continue
			var mn := P[0]; var mx := P[0]; for v in P: mn = mn.min(v); mx = mx.max(v)
			var a0 := floori(mn.x / cel); var a1 := floori((mx.x - .001) / cel); var b0 := floori(mn.y / cel); var b1 := floori((mx.y - .001) / cel)
			if a0 == a1 and b0 == b1: _op_grond(o, P, ox, oz, dh, m == 7); continue
			for u in range(a0, a1 + 1):      # in stukken, zodat hij de bodem volgt
				var strook_ := [P] if a0 == a1 else Geometry2D.intersect_polygons(P, PackedVector2Array([Vector2(u * cel, mn.y - 1), Vector2((u + 1) * cel, mn.y - 1), Vector2((u + 1) * cel, mx.y + 1), Vector2(u * cel, mx.y + 1)]))
				for S1 in strook_:
					if b0 == b1: _op_grond(o, S1, ox, oz, dh, m == 7); continue
					var y0 := INF; var y1 := -INF; for v in S1: y0 = minf(y0, v.y); y1 = maxf(y1, v.y)
					for w in range(floori(y0 / cel), floori((y1 - .001) / cel) + 1): for S2 in Geometry2D.intersect_polygons(S1, PackedVector2Array([Vector2(u * cel - 1, w * cel), Vector2((u + 1) * cel + 1, w * cel), Vector2((u + 1) * cel + 1, (w + 1) * cel), Vector2(u * cel - 1, (w + 1) * cel)])): _op_grond(o, S2, ox, oz, dh, m == 7)
	for q in nw:
		var f := func(j: int) -> int: return b.decode_s16(p + (j * nw + q) * 2)
		var m: int = f.call(0); var ty: int = f.call(1); var a := Vector3(f.call(2) * .01, 0, f.call(3) * .01); var c := Vector3(f.call(4) * .01, 0, f.call(5) * .01); var y0: float = f.call(6) * .01; var y1: float = f.call(7) * .01; var y2: float = f.call(8) * .01; var y3: float = f.call(9) * .01
		var midden_x := a.x + ox + (c.x - a.x) * .5; var midden_z := a.z + oz + (c.z - a.z) * .5
		if _brug_buurt(midden_x, midden_z) and _brug_model(midden_x, midden_z).x > 0.0:
			var dx := c.x - a.x; var dz := c.z - a.z
			if ty != 1 or absf(dx * BRUG_S + dz * BRUG_C) > .25 * sqrt(dx * dx + dz * dz): continue
		if not M.has(m): M[m] = Opp.new()
		var o: Opp = M[m]; var d := (c - a).normalized(); var nn := Vector3(-d.z, 0, d.x)
		if ty <= 1:
			a.y = vloer(a.x + ox, a.z + oz); c.y = vloer(c.x + ox, c.z + oz); var dn := Vector3(0, -.075, 0); o.vier(a, c, c + dn, a + dn, nn, d)
			if ty == 1: var e := nn * -.13 + Vector3(0, .004, 0); a.y += .004; c.y += .004; o.vier(a, c, c + e, a + e, Vector3.UP, d)
		elif ty == 2:
			var aa := _brug_verschuif(a.x + ox, a.z + oz); var cc := _brug_verschuif(c.x + ox, c.z + oz)
			o.vier(Vector3(a.x, y0 + aa, a.z), Vector3(c.x, y1 + cc, c.z), Vector3(c.x, y3 + cc, c.z), Vector3(a.x, y2 + aa, a.z), nn, d)
		else:
			a.y = (vloer(a.x + ox, a.z + oz) if ty == 3 else y0) - .062; c.y = (vloer(c.x + ox, c.z + oz) if ty == 3 else y1) - .062; var e := nn * y2 * .5; o.vier(a - e, c - e, c + e, a + e, Vector3.UP, d)
	_brug_vlak_vervangen(ox, oz, M)
	var g := []; for m in M: if M[m].I.size(): g.append([MAT[m], M[m].klaar()])
	uit["grond"] = g
func _brug_masker(ox: float, oz: float) -> PackedVector2Array:
	var P := PackedVector2Array()
	var n := int(ceili((BRUG_T1 - BRUG_T0) / 2.0))
	for i in n + 1:
		var t := lerpf(BRUG_T0, BRUG_T1, float(i) / n)
		P.append(_brug_punt(t, _brug_banden(t)[0]) - Vector2(ox, oz))
	for i in range(n, -1, -1):
		var t := lerpf(BRUG_T0, BRUG_T1, float(i) / n)
		P.append(_brug_punt(t, _brug_banden(t)[5]) - Vector2(ox, oz))
	return P
func _brug_vlak_vervangen(ox: float, oz: float, M: Dictionary) -> void:
	## Vervang alle overlappende bronvlakken op het brugdek door één doorlopende mesh.
	if ox + 30.0 < 940.0 or ox - 30.0 > 1170.0 or oz + 60.0 < -115.0 or oz - 60.0 > 55.0: return
	var masker := _brug_masker(ox, oz)
	var mn := Vector2(INF, INF); var mx := Vector2(-INF, -INF)
	for v in masker: mn = mn.min(v); mx = mx.max(v)
	for mat in M.keys():
		if mat == 11: continue      # rivierwater blijft onder de brug zichtbaar
		var o: Opp = M[mat]; var oud := o.I; o.I = PackedInt32Array()
		for i in range(0, oud.size(), 3):
			var a: Vector3 = o.V[oud[i]]; var b: Vector3 = o.V[oud[i + 1]]; var c: Vector3 = o.V[oud[i + 2]]
			var tmn := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
			var tmx := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
			if tmx.x < mn.x or tmn.x > mx.x or tmx.y < mn.y or tmn.y > mx.y:
				o.I.append_array([oud[i], oud[i + 1], oud[i + 2]])
				continue
			var m := (a + b + c) / 3.0
			var bp := brug_positie(m.x + ox, m.z + oz)
			if maxf(a.y, maxf(b.y, c.y)) < _brug_hoogte(bp.x, bp.y) - 1.4:
				o.I.append_array([oud[i], oud[i + 1], oud[i + 2]])
				continue      # weg of kade ver onder het brugdek
			var P := PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)])
			var delen: Array = Geometry2D.clip_polygons(P, masker)
			if delen.size() == 1 and delen[0].size() == 3 and delen[0][0].distance_to(P[0]) < .0001 and delen[0][1].distance_to(P[1]) < .0001 and delen[0][2].distance_to(P[2]) < .0001:
				o.I.append_array([oud[i], oud[i + 1], oud[i + 2]])
				continue
			var ab := P[1] - P[0]; var ac := P[2] - P[0]; var det := ab.cross(ac)
			if absf(det) < .00001: continue
			var nrm: Vector3 = (o.N[oud[i]] + o.N[oud[i + 1]] + o.N[oud[i + 2]]).normalized()
			for deel in delen:
				var i0 := o.V.size()
				for v in deel:
					var q: Vector2 = v - P[0]
					var f := q.cross(ac) / det; var g := ab.cross(q) / det
					o.punt(Vector3(v.x, a.y * (1.0 - f - g) + b.y * f + c.y * g, v.y), nrm, Vector3.RIGHT)
				_driehoeken(o, deel, i0, false)
	var vak := PackedVector2Array([Vector2(-30, -60), Vector2(30, -60), Vector2(30, 60), Vector2(-30, 60)])
	var mats := [7, 6, 0, 6, 7]
	## Vanaf de knipgrens loopt het vlak 35 cm onder de oeverbestrating door, zodat er geen naad spleet kan openen.
	var punten := PackedFloat32Array([BRUG_T0 - .35, BRUG_T0 - .1])
	var stuks := int(ceili((BRUG_T1 - BRUG_T0) / .5))
	for i in stuks + 1: punten.append(BRUG_T0 + (BRUG_T1 - BRUG_T0) * i / stuks)
	punten.append(BRUG_T1 + .1); punten.append(BRUG_T1 + .35)
	for i in punten.size() - 1:
		var ta := punten[i]; var tb := punten[i + 1]
		var ba := _brug_banden(ta); var bb := _brug_banden(tb)
		for j in 5:
			var mat: int = mats[j]
			if not M.has(mat): M[mat] = Opp.new()
			var o: Opp = M[mat]
			var q := PackedVector2Array()
			for v in [Vector2(ta, ba[j]), Vector2(tb, bb[j]), Vector2(tb, bb[j + 1]), Vector2(ta, ba[j + 1])]:
				q.append(_brug_punt(v.x, v.y) - Vector2(ox, oz))
			for deel in Geometry2D.intersect_polygons(q, vak):
				var i0 := o.V.size()
				for v in deel:
					var p := brug_positie(v.x + ox, v.y + oz)
					o.punt(Vector3(v.x, _brug_teken_hoogte(p.x, p.y), v.y), Vector3.UP, Vector3.RIGHT)
				_driehoeken(o, deel, i0, false)
		## sluitende randbalk langs beide buitenleuningen
		for kant in [0, 5]:
			var richting := -1.0 if kant == 0 else 1.0
			var p0 := _brug_punt(ta, ba[kant]) - Vector2(ox, oz); var p1 := _brug_punt(tb, bb[kant]) - Vector2(ox, oz)
			if absf(p0.x) > 30.2 or absf(p1.x) > 30.2 or absf(p0.y) > 60.2 or absf(p1.y) > 60.2: continue
			var y0 := _brug_teken_hoogte(ta, ba[kant]); var y1 := _brug_teken_hoogte(tb, bb[kant])
			if not M.has(12): M[12] = Opp.new()
			var rand: Opp = M[12]
			var normaal := Vector3(richting * BRUG_S, 0, richting * BRUG_C)
			rand.vier(Vector3(p0.x, y0, p0.y), Vector3(p1.x, y1, p1.y), Vector3(p1.x, y1 - .55, p1.y), Vector3(p0.x, y0 - .55, p0.y), normaal, Vector3.RIGHT)
static var proef = null      # de test telt hiermee vlakken die niet te tekenen zijn
static func _driehoeken(o: Opp, P: PackedVector2Array, i0: int, onder_: bool) -> void:
	var t := Geometry2D.triangulate_polygon(P); if t.is_empty() and proef != null: proef.append(P)
	for j in range(0, t.size(), 3): var om := ((P[t[j + 1]] - P[t[j]]).cross(P[t[j + 2]] - P[t[j]]) > 0.0) != onder_; o.I.append(i0 + t[j]); o.I.append(i0 + (t[j + 1] if om else t[j + 2])); o.I.append(i0 + (t[j + 2] if om else t[j + 1]))
func _op_grond(o: Opp, P: PackedVector2Array, ox: float, oz: float, dh: float, tegel := false) -> void:
	if tegel and absf(ox - 1080.0) < 100.0 and absf(oz + 48.0) < 100.0:
		## Een stuk bestrating van het brughoofd stak dwars door de rijbaan.
		## Alleen die strook uit de tegelvlakken halen; stoep en landhoofden blijven.
		var snede := PackedVector2Array()
		for p in [Vector2(-28, -4.5), Vector2(28, -4.5), Vector2(28, 4.5), Vector2(-28, 4.5)]:
			snede.append(Vector2(1081.0 + p.x * cos(.609) + p.y * sin(.609) - ox, -48.0 - p.x * sin(.609) + p.y * cos(.609) - oz))
		for deel in Geometry2D.clip_polygons(P, snede): _op_grond(o, deel, ox, oz, dh)
		return
	var i0 := o.V.size()
	var mid := Vector2.ZERO; var fijn_ := fijn.has(Vector2i(roundi(ox / 60.0) + 100, roundi(oz / 120.0)))
	if fijn_: for v in P: mid += v / P.size()
	for v in P:
		var wx := v.x + ox; var wz := v.y + oz; var e := dek(wx, wz); var op_dek := e.x > 0.0 and e.x < 16.0
		var y := e.y if op_dek else land(wx, wz)
		if fijn_:
			var s := v + (mid - v).limit_length(.45); var y2 := vloer(s.x + ox, s.y + oz)
			if absf(y2 - y) > .22 and (not op_dek or dek(s.x + ox, s.y + oz).x > 0.0): y = y2      # niet door het brugdek heen naar de grond springen
		var nx := (vloer(wx - 1.0, wz) - vloer(wx + 1.0, wz)) if op_dek else (land(wx - 1.0, wz) - land(wx + 1.0, wz))
		var nz := (vloer(wx, wz - 1.0) - vloer(wx, wz + 1.0)) if op_dek else (land(wx, wz - 1.0) - land(wx, wz + 1.0))
		o.punt(Vector3(v.x, y + dh, v.y), Vector3(nx * .5, 1.0, nz * .5).normalized(), Vector3.RIGHT)
	_driehoeken(o, P, i0, false)
func _reken_huizen(k: Vector2i, uit: Dictionary, dicht: bool) -> void:
	## muren met gaten voor de ramen (dicht = van dichtbij), daken, en waar de kozijnen, goten en puien komen
	var b := _deel(k, 2); var nh := b.decode_u32(0); var nm := b.decode_u32(4); var l1 := b.decode_u32(16); var l2 := b.decode_u32(20); var l3 := b.decode_u32(24); var ph := 32; var pm := ph + nh * 16; var pr := 0; var pl := pm + l1 + l2; var pd := pl + l3; var R16 := PackedByteArray()
	if dicht: R16.resize(l2); var n16 := l2 / 16; for i in l2: R16[i] = b[pm + l1 + (i % 16) * n16 + i / 16]
	if nh == 0: uit["huis"] = []; return
	var mu := Opp.new(); var pan := Opp.new(); var plat := Opp.new(); var ramen := {}; var rand := [[], [], []]; var pui: Array = []
	for hi in nh:
		var kl := Color(b[ph] / 255.0, b[ph + 1] / 255.0, b[ph + 2] / 255.0, b[ph + 3] / 255.0); var wt := b[ph + 4]; var pk := Color(b[ph + 5] / 255.0, b[ph + 6] / 255.0, b[ph + 7] / 255.0, kl.a); var y0 := b.decode_s16(ph + 8) * .01; var nd := b.decode_u16(ph + 10); var n_ := b.decode_u16(ph + 12); var rm := b[ph + 14]; ph += 16
		for mi in n_:
			var o := Vector3(b.decode_s16(pm) * .01, 0, b.decode_s16(pm + 2) * .01); var hk := b.decode_s16(pm + 4) * .0001; var np := b[pm + 6]; var nr := b[pm + 7]; var nl := b[pm + 8]; pm += 10; var n := Vector3(sin(hk), 0, cos(hk)); var u := Vector3(n.z, 0, -n.x); var P := PackedVector2Array(); P.resize(np)
			for i in np: P[i] = Vector2(b.decode_s16(pm + i * 4) * .01, b.decode_s16(pm + i * 4 + 2) * .01)
			pm += np * 4; var W2 := Vector2(wt, kl.a) if dicht else Vector2(wt, rm if nr > 1 else 0); var gat: Array = []
			if dicht:
				for i in nr:
					var ty := R16[pr]; var vl := R16[pr + 1]; var zd := R16[pr + 2] / 255.0; var s := R16.decode_s16(pr + 4) * .01; var y := R16.decode_s16(pr + 6) * .01; var br := R16.decode_s16(pr + 8) * .01; var hg := R16.decode_s16(pr + 10) * .01; var c := Color(R16[pr + 12] / 255.0, R16[pr + 13] / 255.0, R16[pr + 14] / 255.0); pr += 16
					gat.append(Rect2(s - br * .5, y - hg * .5, br, hg)); var q := o + u * s; if ty == 5 and hg >= 2.45: ty = 12
					if ty == 7: pui.append([Vector3(q.x, y + hg * .5 + .30, q.z) + n * .05, hk, minf(br, 4.2), R16[pr - 14]])
					for t in ([ty, 13] if vl & 32 and y - hg * .5 - y0 > 2.0 else [ty]):
						if not ramen.has(t): ramen[t] = PackedFloat32Array()
						ramen[t].append_array([u.x, 0.0, n.x, q.x, 0.0, 1.0, 0.0, y, u.z, 0.0, n.z, q.z, c.r, c.g, c.b, 1.0, br, hg, zd, float(vl & 31)])
				for i in nl:
					var a := Vector3(0, b.decode_s16(pl + 2) * .01, 0) + o + u * (b.decode_s16(pl) * .01); var c := Vector3(0, b.decode_s16(pl + 6) * .01, 0) + o + u * (b.decode_s16(pl + 4) * .01); var t := b[pl + 8]; pl += 10; var d := c - a; var L := d.length(); d /= L; rand[t].append(Transform3D(Basis(d * L, n.cross(d), n), (a + c) * .5))
			else: pr += nr * 16; pl += nl * 10
			_muur(mu, P, gat, o, u, n, y0, W2, kl)
		for i in nd / 3:
			var a := Vector3(b.decode_s16(pd), b.decode_s16(pd + 2), b.decode_s16(pd + 4)) * .01; var c := Vector3(b.decode_s16(pd + 6), b.decode_s16(pd + 8), b.decode_s16(pd + 10)) * .01; var e := Vector3(b.decode_s16(pd + 12), b.decode_s16(pd + 14), b.decode_s16(pd + 16)) * .01; pd += 18; var n := (e - a).cross(c - a); if n.length_squared() < .000001: continue
			n = n.normalized(); var hz := Vector3(n.z, 0, -n.x); hz = hz.normalized() if hz.length() > .05 else Vector3.RIGHT; var op := n.cross(hz); var o_: Opp = pan if n.y < .970 and wt != 2 else plat; var kk := pk if o_ == pan or wt != 2 else Color(kl.r * .7, kl.g * .7, kl.b * .7, kl.a)
			if o_ == plat and wt != 2 and rm > 0: kk = Color(.10, .10, .105, kl.a)
			var j := o_.V.size(); for q in [a, c, e]: o_.punt(q, n, hz, Vector2(q.dot(hz), -q.dot(op)), Vector2.ZERO, kk)
			o_.I.append(j); o_.I.append(j + 1); o_.I.append(j + 2)
	var g := []; for q in [[mu, "muur" if dicht else "ver"], [pan, "pan_v"], [plat, "platdak"]]: if q[0].I.size(): g.append([q[1], q[0].klaar()])
	uit["huis"] = g; uit["ramen"] = ramen; uit["rand"] = rand; uit["pui"] = pui
static func _muur(m: Opp, P: PackedVector2Array, gat: Array, o: Vector3, u: Vector3, n: Vector3, y0: float, w: Vector2, k: Color) -> void:
	if gat.is_empty():
		var t := Geometry2D.triangulate_polygon(P)
		if t.size():
			var i := m.V.size(); for q in P: m.punt(o + u * q.x + Vector3(0, q.y, 0), n, u, Vector2(q.x, q.y - y0), w, k)
			for q in range(0, t.size(), 3):
				var a := P[t[q]]; var b := P[t[q + 1]]; var c := P[t[q + 2]]; var om := (b - a).cross(c - a) > 0.0; m.I.append(i + t[q]); m.I.append(i + (t[q + 2] if om else t[q + 1])); m.I.append(i + (t[q + 1] if om else t[q + 2]))
			return
	# in stroken: tussen elke twee opeenvolgende hoeken of raamranden een rechte strook, met de gaten eruit
	var xs := PackedFloat32Array(); for q in P: xs.append(q.x)
	for g in gat: xs.append(g.position.x); xs.append(g.end.x)
	xs.sort(); var np := P.size()
	for i in xs.size() - 1:
		var a := xs[i]; var b := xs[i + 1]; if b - a < .006: continue
		var c := (a + b) * .5; var l: Array = []
		for j in np:
			var p := P[j]; var q := P[(j + 1) % np]; if (p.x <= c) == (q.x <= c): continue
			var r := (q.y - p.y) / (q.x - p.x); l.append([p.y + r * (c - p.x), p.y + r * (a - p.x), p.y + r * (b - p.x)])
		l.sort_custom(func(x, y): return x[0] < y[0]); var gl: Array = []
		for g in gat: if g.position.x < c and g.end.x > c: gl.append(g)
		gl.sort_custom(func(x, y): return x.position.y < y.position.y)
		for j in range(0, l.size() - 1, 2):
			var la: float = l[j][1]; var lb: float = l[j][2]; var ta: float = l[j + 1][1]; var tb: float = l[j + 1][2]
			for g in gl:
				if g.end.y < minf(la, lb) or g.position.y > maxf(ta, tb): continue
				_strook(m, a, b, la, lb, g.position.y, g.position.y, o, u, n, y0, w, k); la = g.end.y; lb = g.end.y
			_strook(m, a, b, la, lb, ta, tb, o, u, n, y0, w, k)
static func _strook(m: Opp, a: float, b: float, la: float, lb: float, ta: float, tb: float, o: Vector3, u: Vector3, n: Vector3, y0: float, w: Vector2, k: Color) -> void:
	if ta - la < .004 and tb - lb < .004: return
	var i := m.V.size(); for q in [Vector2(a, la), Vector2(b, lb), Vector2(b, tb), Vector2(a, ta)]: m.punt(o + u * q.x + Vector3(0, q.y, 0), n, u, Vector2(q.x, q.y - y0), w, k)
	m.I.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
static var mats := {}
static func stof(n: String) -> Material:
	if not mats.has(n):
		match n:
			"muur": mats[n] = Bw._sh("muur", {"tk": Bw.tex("gevel_k"), "tn": Bw.tex("gevel_n"), "to_": Bw.tex("gevel_o"), "bk": Bw.tex("beton_k"), "bn": Bw.tex("beton_n")})
			"pan_v": mats[n] = Bw._sh("pan_v", {"tk": Bw.tex("pan_k"), "tn": Bw.tex("pan_n"), "to_": Bw.tex("pan_o")})
			"platdak": mats[n] = Bw._sh("platdak", {"bk": Bw.tex("beton_k"), "bn": Bw.tex("beton_n")})
			"ver": mats[n] = Bw._sh("verhuis")
			"zand": mats[n] = Bw._sh("straat", {"soort": 6, "tint": Color(1, 1, 1), "tk": Bw.tex("tegel_k"), "tn": Bw.tex("tegel_n"), "to_": Bw.tex("tegel_o"), "bk": Bw.tex("beton_k"), "bn": Bw.tex("beton_n")})
			"steenkade": mats[n] = Bw.mat("beton")
			"grind": mats[n] = Bw.mat("beton")
			"kunststof": mats[n] = Bw.mat("fietspad")
			_: mats[n] = Bw.mat(n)
	return mats[n]
static func mesh_van(l: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for q in l: m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[1]); m.surface_set_material(m.get_surface_count() - 1, stof(q[0])); m.surface_set_name(m.get_surface_count() - 1, q[0])
	return m
# ------------------------------------------------------------------ een vak bouwen
var wees: Array = []
func heeft(k: Vector2i) -> bool: return idx.has(k)
func vak(w, k: Vector2i, v: Dictionary) -> void:
	v["c"] = []; if not idx.has(k): return
	wees = wees.filter(func(t): if WorkerThreadPool.is_task_completed(t): WorkerThreadPool.wait_for_task_completion(t); return false; return true)
	BB.start(w, namen); v["uit"] = {}; v["taak"] = WorkerThreadPool.add_task(_reken.bind(k, v.uit)); w.rij.append([k, _grond.bind(w, k, v)]); w.rij.append([k, _huizen.bind(w, k, v)]); w.rij.append([k, _spul.bind(w, k, v)]); w.rij.append([k, w._mm_klaar.bind(k, v)])
func _wacht(w, v: Dictionary) -> bool:
	## tot de hulpdraad klaar is. Waar = het vak is intussen weg
	if v.taak < 0: return false
	while not w._alles and not WorkerThreadPool.is_task_completed(v.taak): await w.verder
	WorkerThreadPool.wait_for_task_completion(v.taak); v.taak = -1; return not is_instance_valid(v.n) or v.get("weg", false)
func _grond(w, k: Vector2i, v: Dictionary) -> void:
	if await _wacht(w, v): return
	var m := ArrayMesh.new()
	for q in v.uit.grond:
		if await w._adem(v): return
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[1]); m.surface_set_material(m.get_surface_count() - 1, stof(q[0]))
	var gm = w._i(v.n, m, Vector3.ZERO, 0); gm.name = "grond"; gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _huizen(w, k: Vector2i, v: Dictionary) -> void:
	if not v.uit.has("huis"): return
	var u: Dictionary = v.uit; var o: Dictionary = u.o
	if u.huis.size():
		var m := ArrayMesh.new()
		for q in u.huis:
			if await w._adem(v): return
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[1]); m.surface_set_material(m.get_surface_count() - 1, stof(q[0]))
		var x = w._i(v.n, m, Vector3.ZERO, 0); x.name = "huizen"; var dl: Array = []      # de voordeuren: plek en kijkrichting
		for t in [5, 12]:
			var a: PackedFloat32Array = u.ramen.get(t, PackedFloat32Array())
			for i in range(0, a.size(), 20): dl.append([v.n.position + Vector3(a[i + 3], a[i + 7] - a[i + 17] * .5, a[i + 11]), Vector2(a[i + 2], a[i + 10])])
		v["deuren"] = dl
		for t in u.ramen:
			if await w._adem(v): return
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = Ramen.vorm(t); mm.instance_count = u.ramen[t].size() / 20; mm.buffer = u.ramen[t]; var y := MultiMeshInstance3D.new(); y.multimesh = mm; y.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if t != 13 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; v.n.add_child(y)
		for i in 3: if u.rand[i].size(): v.mm["lijst:%d" % i] = u.rand[i]
		for q in u.pui:
			if await w._adem(v): return
			w._bordje(v, BB.winkel(q[3]), q[0], q[1], Vector2(q[2], q[2] * .125), false, 120.0, BB.mat)
	v["ver_klaar"] = true
	for q in o.get("sch", []): w._mm(v, "schoorsteen", Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2])))
	var i := 0; var b := _va((k.x - 100) * 60.0, k.y * 120.0)      # voor auto's: dozen om de schuine dingen heen
	var gez := {}
	for c in b.og:
		for q in b.og[c]:
			if gez.has(q): continue
			gez[q] = true; i += 1; var uu: Vector2 = q[1]; var rx: float = absf(uu.x) * q[2] + absf(uu.y) * q[3]; var rz: float = absf(uu.y) * q[2] + absf(uu.x) * q[3]; if absf(q[0].x - k.x * 60.0) > 30.0 + rx or absf(q[0].y - k.y * 120.0) > 60.0 + rz: continue
			var d := AABB(Vector3(q[0].x - rx, q[4], q[0].y - rz), Vector3(rx * 2.0, q[5] - q[4], rz * 2.0)); v.c.append(d); w.schuin[d] = [q[0], uu, q[2], q[3]]
			if i % 40 == 0 and await w._adem(v): return
	w.raster.clear(); w.raster_b.clear()
func _op(x: float, z: float, k: Vector2i, boven := true) -> Vector3:
	## plan naar plek in het vak, op de grond (of op de brug)
	var e := dek(x, z); return Vector3(x - (k.x - 100) * 60.0, e.y if e.x > 0.0 and (boven or e.x < 16.0) else land(x, z), z - k.y * 120.0)
func _spul(w, k: Vector2i, v: Dictionary) -> void:
	if not v.uit.has("o"): return
	var o: Dictionary = v.uit.o; var q = w._rng(k, 5); var ox := (k.x - 100) * 60.0; var oz := k.y * 120.0
	for a in o.get("l", []):
		if await w._adem(v): return
		var p := _op(a[0], a[1], k)
		var plek := brug_lamp_plek(a[0], a[1])
		if plek != Vector2(a[0], a[1]):
			var e := dek(plek.x, plek.y)
			p = Vector3(plek.x - ox, e.y if e.x > 0.0 else p.y, plek.y - oz)
		w._lamp(v, p, a[3] > .5, a[2])
	var n := 0
	for a in o.get("b", []):
		n += 1; if n > 60: break
		if await w._adem(v): return
		_boom(w, v, _op(a[0], a[1], k), a[2], q)
	n = 0
	for a in o.get("a", []):
		n += 1; if n > 24: break
		if await w._adem(v): return
		var p := _op(a[0], a[1], k, false); p.y -= .07; w._auto(v, p, a[2], q)
	for a in o.get("n", []):
		if await w._adem(v): return
		var p := _op(a[0], a[1], k); w._z(v, "paal", p, a[2], {}, 120.0); var f := Basis(Vector3.UP, a[2])
		for e in [1.0, -1.0]: w._bordje(v, BB.straat(namen[int(a[3])]), p + Vector3(0, 2.62, 0) + f * Vector3(0, 0, .04 * e), a[2] + (0.0 if e > 0 else PI), Vector2(1.04, .13), false, 70.0, BB.naam_mat(int(a[3])))
	for a in o.get("wz", []):      # wegwijzers naar Bolle, Kampfen en Iesselmuden
		if await w._adem(v): return
		var p := _op(a[0], a[1], k); var b = Bw.Bouw.new(); b.rond("staal", p, p + Vector3(0, 3.25, 0), .045, .045, 10); b.doos("beton", p + Vector3(0, .05, 0), Vector3(.35, .14, .35)); w._i(v.n, b.klaar(), Vector3.ZERO, 0, {}, 170.0); var y := 3.05
		for x in a[2]: var f := Basis(Vector3.UP, x[1]); var c := p + Vector3(0, y, 0) + f.x * .92; w._bordje(v, BB.wijzer(int(x[0]), false), c + f.z * .05, x[1], Vector2(1.95, .244), false, 170.0, BB.mat); w._bordje(v, BB.wijzer(int(x[0]), true), c - f.z * .05, x[1] + PI, Vector2(1.95, .244), false, 170.0, BB.mat); y -= .30
		w._dicht(v, p - Vector3(.06, 0, .06), p + Vector3(.06, 3, .06))
	for a in o.get("kom", []): w._kom(v, _op(a[0], a[1], k), a[2], BB.PLAATS[int(a[3])], ["gemeente Kampfen", "gemeente Kampfen", "gemeente Iesselmuden"][int(a[3])])
	if await w._adem(v): return
	await Spul.zet(self, w, k, v, o, q)
	if not is_instance_valid(v.n) or v.get("weg", false): return
	for a in o.get("s", []): _rij(w, v, a, k, "schutting", 1.84)
	if await w._adem(v): return
	for a in o.get("g", []): _rij(w, v, a, k, ["heg:0", "beuk:0", "heg:2"][int(a[4])], .5)
	if await w._adem(v): return
	var va_ := _va(ox, oz)
	for i in 3600:      # gras waar gras ligt, struiken in de perken, riet langs de sloot
		var x: float = q.randf_range(-30, 30); var z: float = q.randf_range(-60, 60); var c: int = va_.een if va_.r.is_empty() else va_.r[clampi(int((z + 60.0) * 2.0), 0, 239) * 120 + clampi(int((x + 30.0) * 2.0), 0, 119)]
		if c == 5: w._mm(v, "gras:%d" % (i % 3), Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * q.randf_range(.8, 1.5)), Vector3(x, land(x + ox, z + oz) + .01, z)))
		elif c == 7 and Vector2(x + ox - 1636.9, z + oz - 2151.8).length() < 16.5:      # de open plek waar het begin zich afspeelt
			if i % 3 > 0: w._mm(v, "gras:%d" % (i % 3), Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * q.randf_range(.5, .9)), Vector3(x, land(x + ox, z + oz) - .02, z)))
		elif c == 7: w._mm(v, "struik:%d" % (i % 3), Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * q.randf_range(.7, 1.3)), Vector3(x, land(x + ox, z + oz) - .02, z)))
		elif c == 8: w._mm(v, "riet:%d" % (i % 2), Transform3D(Basis(Vector3.UP, q.randf() * TAU).scaled(Vector3.ONE * q.randf_range(.8, 1.2)), Vector3(x, land(x + ox, z + oz) - .05, z)))
		if i % 200 == 199 and await w._adem(v): return
	v.erase("uit")
static var boomh := []
func _boom(w, v: Dictionary, p: Vector3, h_: float, q: RandomNumberGenerator) -> void:
	if boomh.is_empty(): for i in 3: boomh.append((Bw.stuk("boom:%d" % i) as ArrayMesh).get_aabb().end.y)
	var i := q.randi() % 3; var x = w._z(v, "boom:%d" % i, p - Vector3(0, .05, 0), q.randf() * TAU); var s: float = clampf(h_ / boomh[i], .35, 2.6); x.scale = Vector3(s * q.randf_range(.8, 1.05), s, s * q.randf_range(.8, 1.05)); x.visibility_range_end = 260; w._dicht(v, p - Vector3(.13, 0, .13) * s, p + Vector3(.13 * s, 3, .13 * s))
func _rij(w, v: Dictionary, s: Array, k: Vector2i, n: String, maat: float) -> void:
	var a := _op(s[0], s[1], k); var b := _op(s[2], s[3], k); var ox := (k.x - 100) * 60.0; var oz := k.y * 120.0; a.y = 0; b.y = 0; var L := a.distance_to(b); if L < .1: return
	var c := maxi(1, int(round(L / maat))); var d := (b - a) / L
	for i in c: var p := a + d * L * i / c; p.y = land(p.x + ox, p.z + oz); w._mm(v, n, Transform3D(Basis(d * (L / c / maat), Vector3.UP, d.cross(Vector3.UP)), p))
static func ondergrond() -> Node3D:
	## het hele land in een keer, grof, net onder het echte: zo zie je de stad en de polder van ver
	var b = laad(); var n := Node3D.new(); var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true; s.roughness = .9; var g: PackedByteArray = b.vb; var p := 4
	for i in g.decode_u32(0):
		var x0 := g.decode_s32(p); var z0 := g.decode_s32(p + 4); var L := g.decode_u32(p + 8); p += 12; if z0 > SNIJ: p += L; continue      # voorbij de snijlijn: Bolle, niet tekenen
		var nv := g.decode_u32(p); var ni := g.decode_u32(p + 4); var lv := g.decode_u32(p + 8); var la := g.decode_u32(p + 12); var li := g.decode_u32(p + 16); var f := g.slice(p + 20, p + 60).to_float32_array(); var q := p + 60; var m := ArrayMesh.new()
		m._set_surfaces([{"primitive": 3, "format": 34896613439, "vertex_data": g.slice(q, q + lv), "attribute_data": g.slice(q + lv, q + lv + la), "vertex_count": nv, "index_data": g.slice(q + lv + la, q + lv + la + li), "index_count": ni, "aabb": AABB(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5])), "uv_scale": Vector4(f[6], f[7], f[8], f[9]), "material": s}])
		var x := MeshInstance3D.new(); x.mesh = m; x.position = Vector3(x0 + OX, 0, z0); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.add_child(x); p += L
	var pl := PlaneMesh.new(); pl.size = Vector2(16000, 16000); var y := MeshInstance3D.new(); y.mesh = pl; var t := StandardMaterial3D.new(); t.albedo_color = Color(.095, .125, .042); t.roughness = .95; y.material_override = t; y.position = Vector3((b.gr[0] + b.gr[2]) * .5 + OX, -4.2, (b.gr[1] + b.gr[3]) * .5); y.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.add_child(y); return n
# ------------------------------------------------------------------ verkeer: knooppunten en takken
var keer_: Array = []; var arm_: Array = []; var tak: Array = []; var zone_: Array = []; var plek_: Array = []; var paden := {}; var takvak := {}; const TV := 120.0
var vri: Array = []
func _net_klaar(j: Dictionary) -> void:
	vri = j.get("vri", []).filter(func(v): return v[1] <= SNIJ)
	for q in j.get("fijn", []): if int(q[1]) <= 19: fijn[Vector2i(int(q[0]), int(q[1]))] = true
	for p in j.kn: arm_.append([]); plek_.append(Vector2(p[0] + OX, p[1]))
	for e in j.E:
		var q := pt.slice(int(e[2]), int(e[2]) + int(e[3])); for i in q.size(): q[i].x += OX
		if _over(q): continue
		var i := tak.size(); tak.append({"a": int(e[0]), "b": int(e[1]), "k": e[9], "p": q, "K": [e[4], "", 0, 0, 0, e[5], e[6]], "n": namen[int(e[8])] if e[8] >= 0 else "", "m": q[q.size() / 2], "r": int(e[7]), "dek": e.size() > 10 and e[10] > 0}); arm_[int(e[0])].append([i, 0]); arm_[int(e[1])].append([i, 1]); var gz := {}
		for n in range(0, q.size(), 8): var c := Vector2i(floori(q[n].x / TV), floori(q[n].y / TV)); if not gz.has(c): gz[c] = 1; (takvak[c] if takvak.has(c) else _leeg(takvak, c)).append(i)
	for i in arm_.size():
		arm_[i].sort_custom(func(x, y): return _uit(x).angle() < _uit(y).angle()); var br := 0.0; for x in arm_[i]: br = maxf(br, tak[x[0]].K[0] * .5)
		zone_.append(br + 4.2 if arm_[i].size() > 2 else 3.0); keer_.append(plek_[i])
static func _leeg(d: Dictionary, c) -> Array: d[c] = []; return d[c]
func _uit(x: Array) -> Vector2: var q: PackedVector2Array = tak[x[0]].p; return (q[mini(4, q.size() - 1)] - q[0]) if x[1] == 0 else (q[maxi(0, q.size() - 5)] - q[q.size() - 1])
static func id(i: int) -> Vector2i: return Vector2i(KN + i, 0)
func plek(k: Vector2i) -> Vector2: return plek_[k.x - KN]
func arm(k: Vector2i, d: int) -> bool:
	## mag je vanaf hier deze arm in? Eenrichtingsstraten alleen aan de goede kant
	var a: Array = arm_[k.x - KN]; return d < a.size() and (a[d][1] == 0 or tak[a[d][0]].r == 0)
func buur(k: Vector2i, d: int) -> Vector2i: var x: Array = arm_[k.x - KN][d]; return id(tak[x[0]].b if x[1] == 0 else tak[x[0]].a)
func straat(k: Vector2i, d: int) -> String: return tak[arm_[k.x - KN][d][0]].k if d < arm_[k.x - KN].size() else "straat"
func baan(k: Vector2i, d: int, V) -> Dictionary:
	var key := Vector4i(k.x, k.y, d, -1); if paden.has(key): return paden[key]
	var i := k.x - KN; var x: Array = arm_[i][d]; var T: Dictionary = tak[x[0]]; var q: PackedVector2Array = T.p.duplicate(); if x[1] == 1: q.reverse()
	var j: int = T.b if x[1] == 0 else T.a; var L := 0.0; for n in range(1, q.size()): L += q[n].distance_to(q[n - 1])
	var z0: float = zone_[i]; var z1: float = zone_[j]; if z0 + z1 > L * .7: var f: float = L * .7 / (z0 + z1); z0 *= f; z1 *= f
	var o: float = T.K[0] * .25 if T.r == 0 else 0.0; if T.r == 0 and T.K[0] < 4.6: o = clampf(T.K[0] * .5 - 1.15, 0.0, 1.2)
	var u := PackedVector2Array(); var s := 0.0
	for n in q.size():
		if n: s += q[n].distance_to(q[n - 1])
		if s < z0 or s > L - z1: continue
		var t := (q[mini(n + 1, q.size() - 1)] - q[maxi(n - 1, 0)]).normalized(); u.append(q[n] + Vector2(-t.y, t.x) * o)
	if u.size() < 2: var t := (q[-1] - q[0]).normalized(); var a := q[0].lerp(q[-1], z0 / L); var b := q[0].lerp(q[-1], 1.0 - z1 / L); u = PackedVector2Array([a + Vector2(-t.y, t.x) * o, b + Vector2(-t.y, t.x) * o])
	var r: Dictionary = V._pad(u, T.K[5]); var da := 0; for n in arm_[j].size(): if arm_[j][n][0] == x[0] and arm_[j][n][1] == 1 - x[1]: da = n
	r.merge({"van": k, "naar": id(j), "d": d, "da": (da + 2) % 4, "knoop": false, "st_": T.k, "stop": 99.0, "dek": T.dek}); paden[key] = r; return r
func kruising(k: Vector2i, d: int, e: int, V) -> Dictionary:
	## d = hoe hij binnenkomt (arm + 2), e = de arm waar hij uitgaat
	var key := Vector4i(k.x, k.y, d, e); if paden.has(key): return paden[key]
	var i := k.x - KN; var ai := (d + 2) % 4; var x: Array = arm_[i][ai]; var T: Dictionary = tak[x[0]]; var bk := buur(k, ai); var bd := 0; for n in arm_[bk.x - KN].size(): if arm_[bk.x - KN][n][0] == x[0] and arm_[bk.x - KN][n][1] == 1 - x[1]: bd = n
	var A := baan(bk, bd, V); var U := baan(k, e, V); var p0: Vector2 = A.p[A.p.size() - 1]; var t0: Vector2 = (p0 - A.p[A.p.size() - 2]).normalized(); var p1: Vector2 = U.p[0]; var t1: Vector2 = (U.p[1] - p1).normalized(); var pn := PackedVector2Array([p0])
	var l := p0.distance_to(p1) * (.36 + .10 * (1.0 - absf(t0.dot(t1)))); for n in range(1, 24): pn.append(p0.bezier_interpolate(p0 + t0 * l, p1 - t1 * l, p1, n / 24.0))
	pn.append(p1); var h_: float = T.K[6]; var links := t0.angle_to(t1) < -.4; var r: Dictionary = V._pad(pn, minf(T.K[5], tak[arm_[i][e][0]].K[5])); r.merge({"stop": .5, "van": k, "naar": k, "d": d, "e": e, "knoop": true, "ring": false, "rang": h_ * 2.0 + (0.0 if links else 1.0)}); paden[key] = r; return r
func keuze(l: Dictionary, r: RandomNumberGenerator) -> int:
	var k: Vector2i = l.naar; var n: int = arm_[k.x - KN].size(); var t: int = (int(l.da) + 2) % 4; if n == 1: return 0
	var som := 0.0; var g: Array = []; for e in n: var x: float = 0.0 if e == t or not arm(k, e) else [.25, .8, 1.6, 2.4, 3.0][int(tak[arm_[k.x - KN][e][0]].K[6])]; g.append(x); som += x
	if som <= 0.0: return t
	var q := r.randf() * som; for e in n: q -= g[e]; if q <= 0.0 and g[e] > 0.0: return e
	for e in n: if g[e] > 0.0: return e
	return t
func dichtbij(p: Vector2, _nu := 0.0) -> Array:
	var u := {}; var c := Vector2i(floori(p.x / TV), floori(p.y / TV))
	for i in range(-2, 3): for j in range(-2, 3): for q in takvak.get(c + Vector2i(i, j), []): u[q] = 1
	return u.keys()
func lane(i: int, om: int) -> Array:
	if om == 1 and tak[i].r != 0: return []
	var n: int = tak[i].a if om == 0 else tak[i].b; for d in arm_[n].size(): if arm_[n][d][0] == i and arm_[n][d][1] == om: return [id(n), d]
	return []
func voor(k: Vector2i, d: int) -> Array:
	## uit welke straten kun je deze straat inrijden
	var u := []; var n := k.x - KN; for e in arm_[n].size(): if e != d: var x: Array = arm_[n][e]; var l := lane(x[0], 1 - x[1]); if l.size(): u.append(l)
	return u
func strook(p: Vector2, nu: float, r: RandomNumberGenerator) -> Array:
	## een willekeurige rijstrook in de buurt: [knooppunt, arm]
	var l := dichtbij(p, nu); if l.is_empty(): return []
	var i: int = l[r.randi() % l.size()]; return lane(i, 0 if tak[i].r != 0 else r.randi() % 2)
# ------------------------------------------------------------------ lopen
var stoepvak := {}; const SV := 40.0
func _paden_klaar() -> void:
	var goed := PackedByteArray(); goed.resize(pad_.size())
	for i in pad_.size():
		goed[i] = 1; for n in range(int(pad_[i][0]), int(pad_[i][0]) + int(pad_[i][1])): if pt[n].y > SNIJ: goed[i] = 0
	var veranderd := true
	while veranderd:      # een pad dat naar een weggevallen pad loopt, valt ook weg
		veranderd = false
		for i in pad_.size():
			if goed[i] == 0: continue
			for e in 2: for q in link[i][e]: if goed[int(q[0])] == 0 and goed[i] == 1: goed[i] = 0; veranderd = true
	for i in pad_.size():
		if goed[i] == 0: link[i] = [[], []]; continue
		for e in 2: link[i][e] = link[i][e].filter(func(q): return goed[int(q[0])] == 1)
	for i in pad_.size():
		if goed[i] == 0: continue
		var gz := {}; for n in range(int(pad_[i][0]), int(pad_[i][0]) + int(pad_[i][1])): var c := Vector2i(floori((pt[n].x + OX) / SV), floori(pt[n].y / SV)); if not gz.has(c): gz[c] = 1; (stoepvak[c] if stoepvak.has(c) else _leeg(stoepvak, c)).append(i)
func _pd(i: int, z: int) -> Vector2: var q: Array = pad_[i]; var p := pt[int(q[0]) + (0 if z == 0 else int(q[1]) - 1)]; return Vector2(p.x + OX, p.y)
func _stoepen(p: Vector2, r: float) -> Array:
	var u := {}; var c := Vector2i(floori(p.x / SV), floori(p.y / SV)); var n := ceili(r / SV)
	for i in range(-n, n + 1): for j in range(-n, n + 1): for q in stoepvak.get(c + Vector2i(i, j), []): u[q] = 1
	return u.keys()
func stoep(p: Vector2, r: RandomNumberGenerator) -> Array:
	## een stuk stoep in de buurt: [nummer, richting]
	var l := _stoepen(p, 90.0); return [] if l.is_empty() else [l[r.randi() % l.size()], r.randi() % 2]
func stoep_pad(i: int, om: int) -> PackedVector2Array:
	var u := pt.slice(int(pad_[i][0]), int(pad_[i][0]) + int(pad_[i][1])); for n in u.size(): u[n].x += OX
	if om == 1: u.reverse()
	return u
func stoep_verder(i: int, om: int, r: RandomNumberGenerator, vrij: Callable) -> Array:
	## aan het eind: de hoek om, oversteken als het kan, of omkeren
	var einde := 1 if om == 0 else 0; var l: Array = link[i][einde]; var a: Array = []; var p := _pd(i, einde)
	for q in l: if int(q[2]) == 0 or r.randf() < .5 and vrij.call(p, _pd(int(q[0]), int(q[1]))): a.append(q)
	if a.is_empty(): return [i, 1 - om]
	var q: Array = a[r.randi() % a.size()]; return [int(q[0]), 0 if int(q[1]) == 0 else 1]
func dichtste_stoep(p: Vector2, minst := 0.0) -> Array:
	var b := INF; var u := []
	for i in _stoepen(p, 80.0):
		for j in int(pad_[i][1]): var c := pt[int(pad_[i][0]) + j]; var d := Vector2(c.x + OX, c.y).distance_to(p); if d < b and d >= minst: b = d; u = [i, j]
	return u
# ------------------------------------------------------------------ fietsen: echte fietspaden en rustige straten, knopen tellen vanaf FN
const FN := 200000; var farm: Array = []; var ftak: Array = []; var fplek: Array = []; var fpad := {}; var fvak := {}
func _fiets_klaar(j: Dictionary) -> void:
	for p in j.get("fkn", []): farm.append([]); fplek.append(Vector2(p[0] + OX, p[1]))
	for e in j.get("fE", []):
		var q := pt.slice(int(e[2]), int(e[2]) + int(e[3])); for i in q.size(): q[i].x += OX
		if _over(q): continue
		var i := ftak.size(); ftak.append({"a": int(e[0]), "b": int(e[1]), "p": q, "w": e[4], "fp": e[5] > 0}); farm[int(e[0])].append([i, 0]); farm[int(e[1])].append([i, 1]); var gz := {}
		for n in range(0, q.size(), 8): var c := Vector2i(floori(q[n].x / TV), floori(q[n].y / TV)); if not gz.has(c): gz[c] = 1; (fvak[c] if fvak.has(c) else _leeg(fvak, c)).append(i)
func farm_ok(k: Vector2i, d: int) -> bool: return d < farm[k.x - FN].size()
func fbuur(k: Vector2i, d: int) -> Vector2i: var x: Array = farm[k.x - FN][d]; return Vector2i(FN + (ftak[x[0]].b if x[1] == 0 else ftak[x[0]].a), 0)
func fbaan(k: Vector2i, d: int, U) -> Dictionary:
	var key := Vector4i(k.x, 0, d, -1); if fpad.has(key): return fpad[key]
	var x: Array = farm[k.x - FN][d]; var T: Dictionary = ftak[x[0]]; var q: PackedVector2Array = T.p.duplicate(); if x[1] == 1: q.reverse()
	var L := 0.0; for n in range(1, q.size()): L += q[n].distance_to(q[n - 1])
	var o: float = clampf(T.w * .24, .35, 1.0) if T.fp else maxf(.5, T.w * .5 - .75); var z := minf(3.2 if T.fp else 4.6, L * .32); var u := PackedVector2Array(); var s := 0.0
	for n in q.size():
		if n: s += q[n].distance_to(q[n - 1])
		if s < z or s > L - z: continue
		var t := (q[mini(n + 1, q.size() - 1)] - q[maxi(n - 1, 0)]).normalized(); u.append(q[n] + Vector2(-t.y, t.x) * o)
	if u.size() < 2: var t := (q[-1] - q[0]).normalized(); u = PackedVector2Array([q[0].lerp(q[-1], z / L) + Vector2(-t.y, t.x) * o, q[0].lerp(q[-1], 1.0 - z / L) + Vector2(-t.y, t.x) * o])
	var b := fbuur(k, d); var da := 0; for n in farm[b.x - FN].size(): if farm[b.x - FN][n][0] == x[0] and farm[b.x - FN][n][1] == 1 - x[1]: da = n
	var r: Dictionary = U._pad(u, 2); r.merge({"van": k, "naar": b, "d": d, "da": (da + 2) % 4, "knoop": false, "st_": "straat"}); fpad[key] = r; return r
func fkruising(k: Vector2i, d: int, e: int, U) -> Dictionary:
	var key := Vector4i(k.x, 0, d, e); if fpad.has(key): return fpad[key]
	var ai := (d + 2) % 4; var x: Array = farm[k.x - FN][ai]; var bk := fbuur(k, ai); var bd := 0; for n in farm[bk.x - FN].size(): if farm[bk.x - FN][n][0] == x[0] and farm[bk.x - FN][n][1] == 1 - x[1]: bd = n
	var A := fbaan(bk, bd, U); var V := fbaan(k, e, U); var p0: Vector2 = A.p[A.p.size() - 1]; var t0: Vector2 = (p0 - A.p[A.p.size() - 2]).normalized(); var p1: Vector2 = V.p[0]; var t1: Vector2 = (V.p[1] - p1).normalized(); var pn := PackedVector2Array([p0]); var l := p0.distance_to(p1) * .38
	for n in range(1, 14): pn.append(p0.bezier_interpolate(p0 + t0 * l, p1 - t1 * l, p1, n / 14.0))
	pn.append(p1); var r: Dictionary = U._pad(pn, 3); var stop := -1.0; var over := Vector2.ZERO
	if ftak[x[0]].fp:      # van het fietspad de rijbaan over: eerst kijken
		for i in r.p.size(): if onder(r.p[i].x - OX, r.p[i].y) == 1: over = r.p[i]; if stop < 0.0: stop = maxf(0.0, i * r.st - .4)
	r.merge({"van": k, "naar": k, "d": d, "e": e, "knoop": true, "stop": stop, "over": over}); fpad[key] = r; return r
func fkeus(l: Dictionary, r: RandomNumberGenerator) -> int:
	var k: Vector2i = l.naar; var t: int = (int(l.da) + 2) % 4; var n: int = farm[k.x - FN].size(); var a: Array = []
	for e in n: if e != t: a.append(e); if ftak[farm[k.x - FN][e][0]].fp: a.append(e)      # liever het fietspad
	return t if a.is_empty() else a[r.randi() % a.size()]
func fstrook(p: Vector2, r: RandomNumberGenerator) -> Array:
	var u := {}; var c := Vector2i(floori(p.x / TV), floori(p.y / TV)); for i in range(-1, 2): for j in range(-1, 2): for q in fvak.get(c + Vector2i(i, j), []): u[q] = 1
	if u.is_empty(): return []
	var l := u.keys(); var i: int = l[r.randi() % l.size()]; var om := r.randi() % 2; var n: int = ftak[i].a if om == 0 else ftak[i].b
	for d in farm[n].size(): if farm[n][d][0] == i and farm[n][d][1] == om: return [Vector2i(FN + n, 0), d]
	return []
