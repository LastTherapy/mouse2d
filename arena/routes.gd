extends RefCounted

const STEPS := {"right": Vector2.RIGHT, "down": Vector2.DOWN, "left": Vector2.LEFT, "up": Vector2.UP}

# Search only as far as the mouse can travel this turn.
static func reachable(origin: Vector2, budget: int, terrain: Dictionary) -> Dictionary:
	var paths := {origin: []}
	var frontier: Array[Vector2] = [origin]
	for _distance in range(budget):
		var next: Array[Vector2] = []
		for current in frontier:
			for direction in STEPS.values():
				var p: Vector2 = current + direction
				if paths.has(p) or terrain.get(p, false):
					continue
				paths[p] = paths[current] + [[int(p.x), int(p.y)]]
				next.append(p)
		frontier = next
		if frontier.is_empty():
			break
	return paths

static func toward(paths: Dictionary, destination: Vector2, reserved: Dictionary) -> Array:
	var best := INF
	var route: Array = []
	for p in paths:
		if reserved.has(p) or paths[p].is_empty():
			continue
		var distance: float = p.distance_squared_to(destination)
		if distance < best or (distance == best and paths[p].size() < route.size()):
			best = distance
			route = paths[p]
	return route
