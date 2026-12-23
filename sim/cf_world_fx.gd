class_name CFWorldFx
extends RefCounted
## The battle's effects and decals: the short lived puffs, sparks, debris and
## smoke, and the long lived decals under them. One area of sim_world.gd, moved
## here by C3 step 1 with no behaviour change.
##
## Every function takes the world as its first argument, the same shape as
## CFCover and CFPickerInput, so the world keeps its own names as one line
## wrappers and every call site stays the same. Seed order, cap order and the
## world's own random number generator do not move, so a battle runs the same
## frames and the same numbers.
##
## Save and load state are not here and stay in sim_world.gd, untouched.

## The caps on live effects and decals. An effect past the cap pushes the oldest
## one out, so a long battle never grows without bound.
const EFFECTS_MAX: int = 260
const DECALS_MAX: int = 190


## The next seed for one effect. The counter lives on the world, so the order is
## the same as before this split.
static func next_seed(w: SimWorld) -> int:
	w._effect_counter += 1
	return w._effect_counter


static func add_effect(w: SimWorld, e: Dictionary) -> void:
	if w.effects.size() >= EFFECTS_MAX:
		w.effects.pop_front()
	w.effects.append(e)


static func add_decal(w: SimWorld, d: Dictionary) -> void:
	if w.decals.size() >= DECALS_MAX:
		w.decals.pop_front()
	w.decals.append(d)

static func update(w: SimWorld, dt: float) -> void:
	var i: int = 0
	while i < w.effects.size():
		var e: Dictionary = w.effects[i]
		e["life"] = float(e["life"]) - dt
		if float(e["life"]) <= 0.0:
			w.effects.remove_at(i)
			continue
		e["pos"] = (e["pos"] as Vector2) + (e["vel"] as Vector2) * dt
		i += 1
	# Smoke, fire embers and ruin dust from every building with active damage or fires.
	var any_fire: bool = false
	for b in w.buildings:
		if (b as CFBuilding).fires.size() > 0:
			any_fire = true
			break
	w._building_smoke_timer -= dt
	if w._building_smoke_timer <= 0.0:
		if any_fire:
			w._building_smoke_timer = 0.20
			var live_fires: Array = []
			for b in w.buildings:
				for f in (b as CFBuilding).fires:
					live_fires.append(f)
			if live_fires.size() > 0:
				var f: Dictionary = live_fires[w.rng.randi_range(0, live_fires.size() - 1)]
				var fpos: Vector2 = f["pos"]
				add_effect(w, {"type": "smoke", "pos": fpos + Vector2(w.rng.randf_range(-8.0, 8.0), w.rng.randf_range(-8.0, 4.0)), "vel": Vector2(w.rng.randf_range(-5.0, 6.0), w.rng.randf_range(-24.0, -13.0)), "life": w.rng.randf_range(2.6, 4.0), "max_life": 4.0, "radius": w.rng.randf_range(15.0, 25.0), "seed": next_seed(w)})
				if w.rng.randf() < 0.7:
					add_effect(w, {"type": "ember", "pos": fpos + Vector2(w.rng.randf_range(-10.0, 10.0), w.rng.randf_range(-8.0, 8.0)), "vel": Vector2(w.rng.randf_range(-6.0, 6.0), w.rng.randf_range(-28.0, -10.0)), "life": w.rng.randf_range(0.6, 1.2), "max_life": 1.2, "radius": 2.6, "seed": next_seed(w)})
		else:
			w._building_smoke_timer = 0.70
			for b in w.buildings:
				var bld: CFBuilding = b
				if bld.state <= CF.BuildingState.SCARRED:
					continue
				if bld.state == CF.BuildingState.GROUND_CLEARED:
					continue
				if w.rng.randf() > (0.85 if bld.state >= CF.BuildingState.PARTIALLY_COLLAPSED else 0.45):
					continue
				var origin: Vector2 = bld.rect.position + Vector2(w.rng.randf_range(30.0, bld.rect.size.x - 30.0), w.rng.randf_range(24.0, bld.rect.size.y - 24.0))
				if bld.breaches.size() > 0 and w.rng.randf() < 0.6:
					origin = bld.breaches[w.rng.randi_range(0, bld.breaches.size() - 1)]["pos"]
				var dark: bool = bld.state >= CF.BuildingState.PARTIALLY_COLLAPSED
				add_effect(w, {"type": "smoke" if dark else "dust", "pos": origin, "vel": Vector2(w.rng.randf_range(-6.0, 9.0), w.rng.randf_range(-20.0, -9.0)), "life": w.rng.randf_range(1.8, 3.2), "max_life": 3.2, "radius": w.rng.randf_range(10.0, 18.0), "seed": next_seed(w)})
	# Smoke from the tank.
	for v in w.vehicles:
		if v.alive and v.hp < v.max_hp * 0.5:
			v.smoke_timer -= dt
			if v.smoke_timer <= 0.0:
				v.smoke_timer = 0.25
				add_effect(w, {"type": "smoke", "pos": v.pos + Vector2(w.rng.randf_range(-9.0, 9.0), w.rng.randf_range(-9.0, 4.0)), "vel": Vector2(w.rng.randf_range(-4.0, 4.0), -18.0), "life": 2.0, "max_life": 2.0, "radius": w.rng.randf_range(8.0, 13.0), "seed": next_seed(w)})
		elif not v.alive:
			v.smoke_timer -= dt
			if v.smoke_timer <= 0.0:
				v.smoke_timer = 0.22
				add_effect(w, {"type": "smoke", "pos": v.pos + Vector2(w.rng.randf_range(-18.0, 18.0), w.rng.randf_range(-12.0, 10.0)), "vel": Vector2(w.rng.randf_range(-5.0, 6.0), -22.0), "life": 2.6, "max_life": 2.6, "radius": w.rng.randf_range(12.0, 21.0), "seed": next_seed(w)})
				if w.rng.randf() < 0.5:
					add_effect(w, {"type": "ember", "pos": v.pos + Vector2(w.rng.randf_range(-14.0, 14.0), w.rng.randf_range(-9.0, 9.0)), "vel": Vector2(w.rng.randf_range(-5.0, 5.0), -24.0), "life": 0.8, "max_life": 0.8, "radius": 2.6, "seed": next_seed(w)})
