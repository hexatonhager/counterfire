class_name CFGeo
extends RefCounted
## Geometry helpers used by line of sight, ballistics and path smoothing.

## Entry parameter t in [0,1] of segment a->b into rect, or -1.0 if there is no hit.
static func seg_rect_t(a: Vector2, b: Vector2, r: Rect2) -> float:
	var d: Vector2 = b - a
	var tmin: float = 0.0
	var tmax: float = 1.0
	if absf(d.x) < 0.000001:
		if a.x < r.position.x or a.x > r.end.x:
			return -1.0
	else:
		var t1: float = (r.position.x - a.x) / d.x
		var t2: float = (r.end.x - a.x) / d.x
		if t1 > t2:
			var tmp: float = t1
			t1 = t2
			t2 = tmp
		tmin = maxf(tmin, t1)
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return -1.0
	if absf(d.y) < 0.000001:
		if a.y < r.position.y or a.y > r.end.y:
			return -1.0
	else:
		var t1y: float = (r.position.y - a.y) / d.y
		var t2y: float = (r.end.y - a.y) / d.y
		if t1y > t2y:
			var tmpy: float = t1y
			t1y = t2y
			t2y = tmpy
		tmin = maxf(tmin, t1y)
		tmax = minf(tmax, t2y)
		if tmin > tmax:
			return -1.0
	return tmin

static func seg_rect_intersects(a: Vector2, b: Vector2, r: Rect2) -> bool:
	return seg_rect_t(a, b, r) >= 0.0

static func seg_point_dist(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab: Vector2 = b - a
	var l2: float = ab.length_squared()
	if l2 < 0.000001:
		return a.distance_to(p)
	var t: float = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return (a + ab * t).distance_to(p)

static func seg_point_t(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab: Vector2 = b - a
	var l2: float = ab.length_squared()
	if l2 < 0.000001:
		return 0.0
	return clampf((p - a).dot(ab) / l2, 0.0, 1.0)

static func rect_circle_overlap(r: Rect2, c: Vector2, radius: float) -> bool:
	var closest: Vector2 = Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	return closest.distance_squared_to(c) <= radius * radius

## Push a circle out of an axis-aligned rectangle. Returns the new center.
static func resolve_circle_rect(c: Vector2, radius: float, r: Rect2) -> Vector2:
	var closest: Vector2 = Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	var diff: Vector2 = c - closest
	var d2: float = diff.length_squared()
	if d2 >= radius * radius:
		return c
	if d2 > 0.000001:
		return closest + diff / sqrt(d2) * radius
	# Center is inside the rect: push out by the shortest side.
	var left: float = c.x - r.position.x
	var right: float = r.end.x - c.x
	var top: float = c.y - r.position.y
	var bottom: float = r.end.y - c.y
	var m: float = minf(minf(left, right), minf(top, bottom))
	if m == left:
		return Vector2(r.position.x - radius, c.y)
	if m == right:
		return Vector2(r.end.x + radius, c.y)
	if m == top:
		return Vector2(c.x, r.position.y - radius)
	return Vector2(c.x, r.end.y + radius)

static func point_in_rect(p: Vector2, r: Rect2) -> bool:
	return p.x >= r.position.x and p.x <= r.end.x and p.y >= r.position.y and p.y <= r.end.y

static func dist_to_rect(p: Vector2, r: Rect2) -> float:
	var closest: Vector2 = Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_to(closest)

static func nearest_point_on_rect_border(p: Vector2, r: Rect2) -> Vector2:
	var cx: float = clampf(p.x, r.position.x, r.end.x)
	var cy: float = clampf(p.y, r.position.y, r.end.y)
	var candidates: Array[Vector2] = [
		Vector2(cx, r.position.y), Vector2(cx, r.end.y),
		Vector2(r.position.x, cy), Vector2(r.end.x, cy)
	]
	var best: Vector2 = candidates[0]
	var best_d: float = p.distance_squared_to(best)
	for i in range(1, 4):
		var d: float = p.distance_squared_to(candidates[i])
		if d < best_d:
			best_d = d
			best = candidates[i]
	return best

static func rand_point_in_circle(rng: RandomNumberGenerator, center: Vector2, radius: float) -> Vector2:
	var ang: float = rng.randf_range(0.0, TAU)
	var rad: float = sqrt(rng.randf()) * radius
	return center + Vector2(cos(ang), sin(ang)) * rad
