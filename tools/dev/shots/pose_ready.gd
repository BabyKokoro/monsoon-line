extends SceneTree
## Searches the ready position of each gun, so that the wrists stay straight on the whole way from carried to the sights.
## Run it after pose_sights. The result goes by hand into Shoulder.WAIT. sh tools/dev/shoot.sh pose_ready
var w: PerfWalker; var s: Skeleton3D; var r: RandomNumberGenerator = RandomNumberGenerator.new()
var goal: Array; var wide: Array; var low: Array; var high: Array
const NAMES: Array = ["yaw","pitch","cant","er","el","dx","dy","dz","-","-"]
func _initialize() -> void: go()
func straight() -> void:
	for b: String in ["pelvis", "spine_01", "spine_02", "spine_03"]:
		var i: int = s.find_bone(b); s.set_bone_pose_rotation(i, s.get_bone_rest(i).basis.get_rotation_quaternion())
func ready(id: String, p: Array) -> Array:
	var up: Array = Shoulder.places(w, id)[2]
	var m: Dictionary = Hold.meta(id); var butt: Vector2 = Shoulder.AIM[id]["butt"]
	var stock: Vector3 = Weapons._vec(m["sight"]) - Weapons._vec(m["forward"]) * butt.x - Weapons._vec(m["up"]) * butt.y
	var q: Array = [Vector3.ZERO, Vector3(p[0], p[1], p[2]), Vector2(p[3], p[4])]
	q[0] = Hold.frame(id, up) * stock + Vector3(p[5], p[6], p[7]) - Hold.frame(id, q) * stock
	return q
func cost(id: String, p: Array) -> Array:
	var c: float = 0.0
	for i: int in p.size(): c += pow((p[i] - goal[i]) / wide[i], 2)
	var all: Array = Shoulder.places(w, id); all[1] = ready(id, p)
	var o: String = ""
	for at: float in [0.5, 1.0, 1.3, 1.6]:
		straight(); var far: float = Shoulder.hold(w, id, at)
		var a: float = Hold.wrist_bend(s, "r"); var b: float = Hold.wrist_bend(s, "l")
		c += pow(maxf(0, a - 22.0) / 3.0, 2) + pow(maxf(0, b - 22.0) / 3.0, 2) + pow(far / 0.002, 2)
		o += " %.0f/%.0f/%.0fmm" % [a, b, far * 1000]
	return [c, o]
func go() -> void:
	var v: ModelViewer = ModelViewer.new(); root.add_child(v)
	for i: int in 3: await process_frame
	v.show_person("elias_marlow"); v.hold("ironhorn")
	for i: int in 6: await process_frame
	w = v.who; s = w.skeleton; v.set_process(false); r.seed = 3
	for id: String in Shoulder.AIM:
		var way: Vector3 = Shoulder.AIM[id]["way"]
		straight()
		if id == "tern":
			goal = [12, -20, 0, 28, 34, 0.0, -0.17, -0.02, 0, 0]; wide = [6, 6, 4, 14, 14, 0.02, 0.05, 0.05, 12, 12]
			low = [-8, -34, -8, 5, 5, -0.05, -0.30, -0.24, 0, 0]; high = [16, -14, 8, 45, 45, 0.05, -0.05, 0.04, 24, 24]
		else:
			goal = [way.x, way.y - 30, 0, 40, 25, 0.0, -0.05, 0.0, 0, 0]; wide = [7, 6, 4, 18, 14, 0.02, 0.03, 0.02, 14, 12]
			low = [10, way.y - 40, -10, 5, 5, -0.04, -0.13, -0.02, 0, 0]; high = [46, way.y - 19, 10, 70, 50, 0.05, -0.01, 0.06, 26, 20]
		var best: Array = goal.duplicate(); var c: float = cost(id, best)[0]
		for start: int in 3:
			var now: Array = goal.duplicate(); var cn: float = cost(id, now)[0]; var size: float = 0.9
			for n: int in 1500:
				var t: Array = now.duplicate()
				for i: int in t.size():
					if r.randf() < 0.35: t[i] = clampf(t[i] + r.randfn(0, 1) * wide[i] * size, low[i], high[i])
				var ct: float = cost(id, t)[0]
				if ct < cn: now = t; cn = ct
				size = maxf(0.03, size * 0.9975)
			if cn < c: best = now; c = cn
		print('SHOT WAIT "%s": {"way": Vector3(%.1f, %.1f, %.1f), "out": Vector2(%.0f, %.0f), "down": Vector3(%.3f, %.3f, %.3f)},' % [id, best[0], best[1], best[2], best[3], best[4], best[5], best[6], best[7]])
		print("SHOT   cost %.1f  wrists right/left/reach on the way: %s" % [c, cost(id, best)[1]])
	quit()
