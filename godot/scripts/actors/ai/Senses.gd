extends RefCounted
## Shared perception for every creature. Nothing here reads the player's position directly unless
## the caller is testing what it can physically see or hear.

## Fraction of a sound's radius that survives going round or through a wall.
const OCCLUDED := 0.6

static func blocked(level, from: Vector3, to: Vector3, height := 1.0) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, height, 0), to + Vector3(0, height, 0), 1)
	return not level.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Can a creature at `ear` hear a noise made at `source` with this carry radius?
static func hears(level, ear: Vector3, source: Vector3, radius: float) -> bool:
	if level.masked(source):
		return false
	var d := Vector2(source.x - ear.x, source.z - ear.z).length()
	if d > radius:
		return false
	return d <= radius * OCCLUDED or not blocked(level, ear, source)
