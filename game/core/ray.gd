class_name Ray
extends RefCounted
## Rays against the map only. Layers: 1 map, 2 characters, 4 the player, 8 the edge of the map, which stops people and nothing else.

const MAP: int = 1
const EDGE: int = 8

static func make(from: Vector3, to: Vector3) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, MAP)

## For whatever has to stay on the map: people, bodies, helmets.
static func inside(from: Vector3, to: Vector3) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, MAP | EDGE)
