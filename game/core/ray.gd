class_name Ray
extends RefCounted
## Rays against the map only. Layers: 1 map, 2 characters, 4 the player.

static func make(from: Vector3, to: Vector3) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, 1)
