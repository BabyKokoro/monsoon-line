extends SceneTree
## Hands at work, from near: the bolt or the pump after a shot, and the handle at the end of a reload, 24 pictures in one sheet.
## Prints for each of them how far both wrists bend, how far each hand turned and moved since the picture before, and how deep it is in the gun.
## Usage: sh tools/dev/shoot.sh work heron:shot 1280x720      or   ironhorn, swiftlet, heron, tern (the reload from 0.60 on)
const N: int = 24
var w: Weapons
var tri: Array = []
var verts: Dictionary = {"l": [], "r": []}   # [bone, weight, point in the bone] of some points of each hand
func _initialize() -> void: go()

func pick() -> void:
	var m: ArrayMesh = w.hands.mesh.mesh
	var a: Array = m.surface_get_arrays(0)
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var skin: Skin = w.hands.mesh.skin
	var each: int = B.size() / P.size()
	for i: int in range(0, P.size(), 3):
		var bones: Array = []; var side: String = ""
		var best: float = 0.0
		for k: int in each:
			if W[i * each + k] <= 0.001: continue
			var bind: int = B[i * each + k]
			var n: String = skin.get_bind_name(bind)
			if n.is_empty(): n = w.hands.skeleton.get_bone_name(skin.get_bind_bone(bind))
			bones.append([w.hands.skeleton.find_bone(n), W[i * each + k], skin.get_bind_pose(bind) * P[i]])
			if W[i * each + k] > best:
				best = W[i * each + k]
				side = n.right(1) if not n.contains("arm") else ""
		if side in ["l", "r"]: verts[side].append(bones)

## Which way a face looks. The engine turns the normal that it returns towards the ray.
func _out(m: MeshInstance3D, face: int) -> Vector3:
	if not m.has_meta("faces"): m.set_meta("faces", (m.get_meta("tri") as TriangleMesh).get_faces())
	var f: PackedVector3Array = m.get_meta("faces")
	return Plane(f[face * 3], f[face * 3 + 1], f[face * 3 + 2]).normal

## Metres that the deepest point of a hand is inside the gun.
func deep(side: String) -> float:
	var s: Skeleton3D = w.hands.skeleton
	var poses: Dictionary = {}
	var worst: float = 0.0
	for v: Array in verts[side]:
		var p: Vector3 = Vector3.ZERO
		for b: Array in v:
			if not poses.has(b[0]): poses[b[0]] = s.global_transform * s.get_bone_global_pose(b[0])
			p += (poses[b[0]] as Transform3D) * (b[2] as Vector3) * float(b[1])
		for part: String in w._parts[w.current]:
			var m: MeshInstance3D = w._parts[w.current][part]
			if not m.visible: continue
			if not m.has_meta("tri"): m.set_meta("tri", m.mesh.generate_triangle_mesh())
			var at: Vector3 = m.global_transform.affine_inverse() * p
			if not m.get_aabb().has_point(at): continue
			var least: float = 9.0
			for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var h: Dictionary = (m.get_meta("tri") as TriangleMesh).intersect_ray(at, d)
				if h.is_empty() or _out(m, int(h["face_index"])).dot(d) < 0.0:
					least = 0.0
					break
				least = minf(least, at.distance_to(h["position"]))
			worst = maxf(worst, least)
	return worst

func go() -> void:
	seed(5)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 4: await process_frame
	s.player.remote = true
	s.start()
	for t: PracticeTarget in s.targets: t.visible = false
	s.player.global_position = Vector3(-12.0, 0.05, 1.0)
	s.player.heading = 80
	s.hud.visible = false
	s.safe = 0.0; Fading.take_off(s.weapons)
	var ask: PackedStringArray = OS.get_environment("ONLY").split(":")
	var id: String = ask[0]
	w = s.weapons
	w.refill(Weapons.ALL); w.carried[0] = id; w.select(id, true)
	pick()
	for i: int in 60: await process_frame
	var frames: int = 84 if ask[0] == "heron" else 48
	if ask.size() > 1:
		w.trigger = true
		for i: int in 2: await physics_frame
		w.trigger = false
	else:
		w.ammo[id] = int(w.ammo[id]) - 3
		w.reload()
		while w.reloading > float(w.data["reload"]) * 0.40: await process_frame
		frames = int(w.reloading * 60.0) + 6
	var sheet: Image = Image.create(6 * 400, 4 * 300, false, Image.FORMAT_RGB8)
	var was: Dictionary = {}
	for i: int in frames:
		await process_frame
		for side: String in ["l", "r"]:
			var now: Transform3D = (w._left_now if side == "l" else w._right_now).at
			if was.has(side): was[side + "turn"] = maxf(was.get(side + "turn", 0.0), rad_to_deg((was[side] as Transform3D).basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion())) * 60.0)
			if was.has(side): was[side + "go"] = maxf(was.get(side + "go", 0.0), (was[side] as Transform3D).origin.distance_to(now.origin) * 60.0)
			was[side] = now
		if i * N / frames == (i - 1) * N / frames and i > 0: continue
		var n: int = i * N / frames
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var p: Image = root.get_texture().get_image()
		p.convert(Image.FORMAT_RGB8)
		p = p.get_region(Rect2i(350, 240, 640, 480))
		p.resize(400, 300, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(p, Rect2i(0, 0, 400, 300), Vector2i(n % 6 * 400, n / 6 * 300))
		var said: String = ""
		for side: String in ["l", "r"]:
			said += "   %s wrist %2.0f deg, in the gun %4.1f mm, turns %4.0f deg/s, moves %.1f m/s" % [side, w.hands.bent[side], deep(side) * 1000.0, was.get(side + "turn", 0.0), was.get(side + "go", 0.0)]
			was.erase(side + "turn"); was.erase(side + "go")
		print("SHOT %2d  %s%s" % [n, ("%.2f s" % w._chambering) if ask.size() > 1 else ("%.3f" % (1.0 - w.reloading / float(w.data["reload"]))), said])
	sheet.save_png(OS.get_environment("OUT") + "work_%s.png" % "_".join(ask))
	quit()
