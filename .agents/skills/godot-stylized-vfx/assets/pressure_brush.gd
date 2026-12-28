extends RefCounted
# Godot 4. Invoke from CanvasItem._draw(), e.g. Brush.ribbon(self, tail, tip, 22, 7).
const PALETTE := [Color("0a3842"), Color("19d6c4"), Color("edfff5")]

static func _paint(c: CanvasItem, points: PackedVector2Array, color: Color, opacity: float) -> void:
	color.a *= clampf(opacity, 0.0, 1.0)
	c.draw_colored_polygon(points, color)

static func stroke(c: CanvasItem, root: Vector2, tip: Vector2, width: float, opacity := 1.0, palette := PALETTE) -> void:
	if root.distance_squared_to(tip) < 2.0 or width <= 0.0 or opacity <= 0.0:
		return
	var normal := (tip - root).orthogonal().normalized()
	for layer in 3:
		var start := root.lerp(tip, [0.0, 0.02, 0.06][layer])
		var middle := start.lerp(tip, 0.26)
		var reach: Vector2 = normal * width * [1.25, 1.0, 0.53][layer]
		_paint(c, PackedVector2Array([start, middle+reach, tip, middle-reach]), palette[layer], opacity)

static func ribbon(c: CanvasItem, root: Vector2, tip: Vector2, bow: float, width: float, opacity := 1.0, palette := PALETTE, samples := 26) -> void:
	if root.distance_squared_to(tip) < 9.0 or width <= 0.0 or opacity <= 0.0:
		return
	var normal := (tip - root).orthogonal().normalized()
	var steps := clampi(samples, 4, 64)
	for layer in 3:
		var points := PackedVector2Array()
		points.resize(steps * 2)
		points[0] = root
		points[steps] = tip
		for i in range(1, steps):
			var f := float(i) / steps
			var k := sin(f * PI)
			var p := root.lerp(tip, f) + normal * bow * k
			var reach: float = width * k * (0.54 + 0.9 * f) * [1.2, 1.0, 0.49][layer]
			points[i] = p + normal * reach
			points[steps * 2 - i] = p - normal * reach
		_paint(c, points, palette[layer], opacity)

# Use the actual time the leading edge crossed each location, including non-linear motion.
# Leave crossed_at negative until contact. Continue aging after the projectile is gone.
static func wake_opacity(now: float, crossed_at: float, lifetime := 0.35) -> float:
	if crossed_at < 0.0 or now < crossed_at or lifetime <= 0.0:
		return 0.0
	return 1.0 - smoothstep(0.0, lifetime, now - crossed_at)
