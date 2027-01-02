extends SceneTree
## Over elke brug en elk viaduct rijden: kom je eroverheen, blijf je op het dek, en sta je na het uitstappen nog steeds boven?
var g; var S; var f := 0; var goed := 0; var fout := 0; var L: Array = []; var i := 0; var st := 0; var t := 0.0; var s := 0.0; var w; var P: PackedVector2Array; var vast := 0.0; var mis := 0.0; var klem_ := []; var under := []; var uit_ := []; var uitna := 8.0
func _stil() -> Array: return [0.0, 0.0, false]
func _initialize() -> void: seed(4); g = load("res://scenes/open_wereld.tscn").instantiate(); root.add_child(g)
func _erbij(k: int, e: Vector2, ri: Vector2) -> PackedVector2Array:
	## het stuk weg dat hier het meest rechtdoor op aansluit, hooguit 30 meter
	var best := PackedVector2Array(); var hoek := .7
	for j in S.tak.size():
		if j == k: continue
		var p: PackedVector2Array = S.tak[j].p; if p[0].distance_to(e) > 1.0 and p[p.size() - 1].distance_to(e) > 1.0: continue
		if p[0].distance_to(e) > 1.0: p = p.duplicate(); p.reverse()
		var c := (p[1] - p[0]).normalized().dot(ri); if c > hoek: hoek = c; best = p
	var u := PackedVector2Array(); var l := 0.0
	for z in range(1, best.size()): l += best[z].distance_to(best[z - 1]); if l > 32.0: break
	for z in range(1, best.size()): if best[0].distance_to(best[z]) < 30.0: u.append(best[z])
	return u
func _process(d: float) -> bool:
	if not g.is_node_ready(): return false
	f += 1; t += d
	if f == 5:
		S = g.Wereld.Kaartdata.laad(); g.dag.uur = 13.0; g.dag.loopt = false; g.verkeer.aantal = 0; g.buurt.aantal_l = 0; g.buurt.aantal_f = 0; g.spel.vera.geweest = true; g.spel.oma.wacht = 1e9; g.spel.figuren.pet_t = 1e9
		var kies := OS.get_environment("TAK")
		for k in S.tak.size():
			var T: Dictionary = S.tak[k]; if not T.dek or kies != "" and str(k) != kies: continue
			var u: Dictionary = S.baan(S.KN + T.a if false else 0, 0, g.verkeer) if false else {}; var p: PackedVector2Array = T.p; if T.r == -1: p = p.duplicate(); p.reverse()
			var lang := 0.0; for z in p.size() - 1: lang += p[z].distance_to(p[z + 1])
			var na := _erbij(k, p[p.size() - 1], (p[p.size() - 1] - p[p.size() - 2]).normalized()); var voor := _erbij(k, p[0], (p[0] - p[1]).normalized()); voor.reverse(); p = voor + p + na; lang = 0.0      # ook de aanloop en de afrit
			for z in p.size() - 1: lang += p[z].distance_to(p[z + 1])
			if lang > 14.0: L.append([k, T.n, p, lang, 0.0 if T.r != 0 else 1.4])
		print("%d stukken weg op een brug" % L.size())
	if f < 20: return false
	if i >= L.size():
		print("klem: ", klem_.slice(0, 20)); print("ernaast: ", under.slice(0, 20)); print("uitstappen: ", uit_.slice(0, 20))
		for q in [[klem_, "je komt over elke brug heen"], [under, "de auto blijft op het dek"], [uit_, "na het uitstappen sta je op het dek"]]: if q[0].is_empty(): goed += 1; print("goed  ", q[1]) 
		else: fout += 1; print("FOUT  %s: %d niet" % [q[1], q[0].size()])
		print("KLAAR  %d goed, %d fout" % [goed, fout]); quit(1 if fout else 0); return true
	if f % 200 == 0: print("st ", st, " t ", snappedf(t, .1), " s ", snappedf(s, .1), " ", L[i][0], " ", L[i][1], " ", snappedf(L[i][3], 1), " rijdt ", g.verkeer.rijdt != null)
	var q: Array = L[i]; P = q[2]
	match st:
		0:
			var a: Vector2 = P[0]; var ri := (P[1] - P[0]).normalized(); var y: float = g.Wereld.hoogte(Vector3(a.x, 60, a.y)); g.wereld.tik(Vector3(a.x, 0, a.y), true); g.jebbe.plaats(Vector3(a.x, y, a.y), 0); g.vorig_p = Vector3.INF; st = 1; t = 0.0
		1:
			if t < .4: return false
			var a: Vector2 = P[0]; var ri := (P[1] - P[0]).normalized(); w = g.verkeer.uit_parkeervak({"p": Vector3(a.x, g.Wereld.hoogte(Vector3(a.x, 60, a.y)), a.y), "yaw": atan2(-ri.x, -ri.y), "t": 0, "c": Color(.3, .03, .03), "k": 2, "nodes": [], "v": {"d": []}, "box": AABB()})
			w.y = g.Wereld.hoogte(Vector3(a.x, 60, a.y)); w.pos = a + Vector2(-ri.y, ri.x) * q[4]; w.fwd = ri; g.verkeer.botsen._na(w); g.rijder.instappen(w); g.rijder.invoer = _stil; s = 0.0; st = 2; t = 0.0; vast = 0.0; mis = 0.0; uitna = 8.0
		2:
			var len := 0.0; var doel: Vector2 = P[P.size() - 1]; var ri := Vector2.RIGHT
			for z in P.size() - 1:
				var e: float = P[z].distance_to(P[z + 1]); if len + e >= s or z == P.size() - 2: ri = (P[z + 1] - P[z]).normalized(); doel = P[z] + ri * clampf(s - len, 0, e) + Vector2(-ri.y, ri.x) * q[4]; break
				len += e
			var af: float = doel.distance_to(w.pos); vast = maxf(vast, af); w.fwd = ri; w.gw = 0.0; w.vel = (doel - w.pos).limit_length(1.0) * 6.0 + ri * 9.0; s += 9.0 * d
			var hy: float = g.Wereld.hoogte(Vector3(w.pos.x, 60, w.pos.y)); if t > .5: mis = maxf(mis, absf(w.y - hy))
			if af > 3.0 or not w in g.verkeer.wagens: klem_.append([q[0], q[1], (w.pos - Vector2(6000, 0)).snapped(Vector2.ONE)]); st = 4; return false
			if s > uitna: uitna += 13.0; w.vel = Vector2.ZERO; g.rijder.uitstappen(); st = 3; t = 0.0; return false
			if s >= q[3] - 1.0: st = 4
		3:
			w.vel = Vector2.ZERO
			if t < .5: return false
			var j: Vector3 = g.jebbe.position; var hy: float = g.Wereld.hoogte(Vector3(j.x, 60, j.z)); if g.verkeer.rijdt or absf(j.y - hy) > .5: uit_.append([q[0], q[1], snappedf(j.y - hy, .1), (Vector2(j.x, j.z) - Vector2(6000, 0)).snapped(Vector2.ONE)])
			g.rijder.instappen(w); g.rijder.invoer = _stil; st = 2; t = 0.0
		4:
			if mis > .7: under.append([q[0], q[1], snappedf(mis, .1), (w.pos - Vector2(6000, 0)).snapped(Vector2.ONE)])
			if g.verkeer.rijdt: w.vel = Vector2.ZERO; g.rijder.uitstappen()
			if w in g.verkeer.wagens: g.verkeer._weg(w)
			print("brug ", q[0], " ", q[1], " ", snappedf(q[3], 1), " m, beeld ", f); i += 1; st = 0; t = 0.0
	return false
