extends SceneTree
## Searches how a body holds each gun on the sights: eye in line, stock on the shoulder, wrists as straight as they can be.
## The result goes by hand into Shoulder.AIM. A new gun needs its stock measured first (butt and drop below).
## sh tools/dev/shoot.sh pose_sights
var w: PerfWalker; var s: Skeleton3D; var r: RandomNumberGenerator = RandomNumberGenerator.new()
func _initialize() -> void: go()
const NAMES: Array = ["yaw","pitch","cant","elbow_r","elbow_l","neck","neck_roll","head","head_roll","blade","relief","-","-","shrug"]
var goal: Array; var wide: Array; var low: Array; var high: Array
func setup(id: String) -> void:
	goal = [30, 9, 0, 45, 22, 28, 6, 7, 12, 6, 0.11, 0, 0, 0]; wide = [8, 4, 2.0, 16, 12, 11, 6, 6, 7, 6, 0.035, 14, 10, 9]
	low = [12, 2, -5, 5, 5, 0, 0, -6, 0, 0, 0.04, 0, 0, -24]; high = [42, 18, 5, 65, 45, 38, 16, 20, 22, 16, 0.24, 24, 16, 24]
	if id == "heron": goal[10] = 0.17; goal[1] = 6
	if id == "bulkhead": goal[1] = 14
	if id == "swiftlet": goal[10] = 0.10; goal[4] = 16
	if id == "tern": goal = [7, 4, 0, 34, 32, 12, 2, 5, 5, 4, 0.42, 0, 0, 0]; wide = [6, 4, 2.0, 8, 8, 6, 3, 4, 3, 4, 0.008, 10, 10, 4]; high[10] = 0.7; low[0] = -4; low[3] = 24; low[4] = 22
func pose(id: String, p: Array) -> Dictionary:
	for b: String in ["pelvis", "spine_01", "spine_02", "spine_03"]:
		var i: int = s.find_bone(b)
		s.set_bone_pose_rotation(i, s.get_bone_rest(i).basis.get_rotation_quaternion())
	var N: Basis = Basis(Vector3.RIGHT, deg_to_rad(p[5])) * Basis(Vector3.BACK, deg_to_rad(p[6]))
	var H: Basis = Basis(Vector3.UP, deg_to_rad(p[0])) * Basis(Vector3.RIGHT, deg_to_rad(p[7] - p[1])) * Basis(Vector3.BACK, deg_to_rad(p[8]))
	w.pose_by("neck_01", N); w.pose_by("head", N.inverse() * H); w.pose_by("clavicle_r", Basis(Vector3.UP, deg_to_rad(p[13])) * Basis(Vector3.BACK, -deg_to_rad(p[9])))
	var eye: Vector3 = s.get_bone_global_pose(s.find_bone("eye_r")).origin
	var m: Dictionary = Hold.meta(id)
	var place: Array = [Vector3.ZERO, Vector3(p[0], p[1], p[2]), Vector2(p[3], p[4])]
	var by: Transform3D = Hold.frame(id, place)
	var f: Vector3 = Weapons._vec(m["forward"]); var up: Vector3 = Weapons._vec(m["up"]); var sight: Vector3 = Weapons._vec(m["sight"])
	var butt: float = {"ironhorn": 0.388, "swiftlet": 0.331, "bulkhead": 0.400, "heron": 0.409, "tern": 0.0}[id]
	var line: Vector3 = sight - f * (butt - p[10]) if id != "tern" else sight - f * p[10]
	place[0] = eye - by * line
	by = Hold.frame(id, place)
	var far: float = Hold.take(s, id, place)
	var d: Vector3 = Vector3.ZERO
	if id != "tern":
		var drop: float = {"ironhorn": -0.118, "swiftlet": -0.085, "bulkhead": -0.105, "heron": -0.145}[id]
		var pad: Vector3 = by * (sight - f * butt + up * drop)
		var c: Transform3D = s.get_bone_global_pose(s.find_bone("upperarm_r"))
		d = pad - (c.origin + Vector3(0.070, 0.005, 0.078))
	return {"place": place, "far": far, "r": Hold.wrist_bend(s, "r"), "l": Hold.wrist_bend(s, "l"), "butt": d, "eye": eye, "way": by.basis * f}
func cost(id: String, p: Array) -> float:
	var q: Dictionary = pose(id, p); var c: float = 0.0
	for i: int in p.size(): c += pow((p[i] - goal[i]) / wide[i], 2)
	var d: Vector3 = q["butt"]
	c += pow(d.x / 0.022, 2) + pow(d.y / 0.016, 2) + pow(d.z / 0.014, 2) + pow(q["far"] / 0.002, 2)
	for k: String in ["r", "l"]: c += pow(maxf(0.0, q[k] - 19.0) / 2.2, 2)
	return c
func go() -> void:
	var v: ModelViewer = ModelViewer.new(); root.add_child(v)
	for i: int in 3: await process_frame
	v.show_person("elias_marlow"); v.hold("ironhorn")
	for i: int in 6: await process_frame
	w = v.who; s = w.skeleton; v.set_process(false)
	if not w._bones.has("clavicle_r"): print("SHOT no clavicle"); quit(); return
	r.seed = 5
	for id: String in ["ironhorn", "swiftlet", "bulkhead", "heron", "tern"]:
		setup(id)
		var best: Array = goal.duplicate(); var c: float = cost(id, best)
		for start: int in 4:
			var now: Array = goal.duplicate(); var cn: float = cost(id, now); var size: float = 0.9
			for n: int in 3000:
				var t: Array = now.duplicate()
				for i: int in t.size():
					if r.randf() < 0.35: t[i] = clampf(t[i] + r.randfn(0, 1) * wide[i] * size, low[i], high[i])
				var ct: float = cost(id, t)
				if ct < cn: now = t; cn = ct
				size = maxf(0.03, size * 0.9988)
			if cn < c: best = now; c = cn
		var q: Dictionary = pose(id, best)
		var butt: Vector2 = Shoulder.AIM[id]["butt"]
		print('SHOT AIM "%s": {"way": Vector3(%.1f, %.1f, %.1f), "out": Vector2(%.0f, %.0f), "neck": Vector2(%.1f, %.1f), "head": Vector2(%.1f, %.1f), "blade": Vector2(%.1f, %.1f), "eye": %.3f, "butt": Vector2(%.3f, %.3f)},' % [id, best[0], best[1], best[2], best[3], best[4], best[5], best[6], best[7], best[8], best[9], best[13], best[10] if id == "tern" else butt.x - best[10], butt.x, butt.y])
		print("SHOT   cost %.1f  stock off %s cm  wrists %.0f %.0f  reach %.1f mm" % [c, (q["butt"] * 100.0).snapped(Vector3.ONE * 0.1), q["r"], q["l"], q["far"] * 1000])
	quit()
