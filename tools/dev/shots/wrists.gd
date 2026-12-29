extends SceneTree
## How far every wrist is bent in Fighters, in degrees: all, and how much of it up (+) or down (-). Prints only.
func _initialize() -> void:
	go()
func go() -> void:
	var v: ModelViewer = ModelViewer.new()
	root.add_child(v)
	for i: int in 3: await process_frame
	v.show_person("elias_marlow")
	for id: String in Weapons.ALL + [Hold.NOTHING]:
		v.hold(id)
		for i: int in 6: await process_frame
		var b: Skeleton3D = v.who.skeleton
		var line: String = ""
		for s: String in ["r", "l"]:
			var elbow: Vector3 = b.get_bone_global_pose(b.find_bone("lowerarm_" + s)).origin
			var hand: Transform3D = b.get_bone_global_pose(b.find_bone("hand_" + s))
			var low: Vector3 = (hand.origin - elbow).normalized()
			var on: Vector3 = (b.get_bone_global_pose(b.find_bone("middle_01_" + s)).origin - hand.origin).normalized()
			line += "  %s %3.0f (up %3.0f, side %3.0f) elbow %s" % [s, rad_to_deg(low.angle_to(on)), rad_to_deg(asin(on.y) - asin(low.y)), rad_to_deg(wrapf(atan2(on.x, on.z) - atan2(low.x, low.z), -PI, PI)), elbow.snapped(Vector3.ONE * 0.01)]
		print("SHOT %-12s%s" % [id, line])
	quit()
