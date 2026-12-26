class_name Ray
extends RefCounted
## Rays against the map only. Layers: 1 map, 2 characters, 4 the player, 8 the edge of the map, which stops people and nothing else,
## 16 window glass, which can be seen through: eyes ignore it, bullets, blades and grenades break it.

const MAP: int = 1
const EDGE: int = 8
const GLASS: int = 16

static func make(from: Vector3, to: Vector3) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, MAP)

## For a blade, which feels the glass as well.
static func touch(from: Vector3, to: Vector3) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, MAP | GLASS)

static func glass(from: Vector3, to: Vector3) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, GLASS)

## For whatever has to stay on the map: people, bodies, helmets.
static func inside(from: Vector3, to: Vector3) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, MAP | EDGE)
