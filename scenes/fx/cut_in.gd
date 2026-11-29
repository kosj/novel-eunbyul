class_name CutIn
extends Control
## Emotional-peak cut-in (the reference's "shattered glass" refutation beat,
## re-themed for Hotel Amour as a shattering band of playing cards):
##   white flash → diagonal crimson band sweeps across → the character slams in
##   large over it → the band cracks into card shards that fly off → fade out.
##
## Created by ScreenFX.cut_in(); awaitable through `play()`.

const BAND_ANGLE := -11.0          # degrees
const BAND_HEIGHT := 300.0
const SHARD_COUNT := 46
const SUIT_COLORS := {
	"heart": Color(0.78, 0.09, 0.2), "diamond": Color(0.86, 0.32, 0.12),
	"spade": Color(0.2, 0.16, 0.42), "club": Color(0.1, 0.36, 0.3),
}

var texture: Texture2D
var suit := "heart"
var _band_t := 0.0                 # 0..1 band sweep progress
var _crack := 0.0                  # 0..1 crack lines growth
var _shards: Array[Dictionary] = []
var _burst := false
var _char: TextureRect
var _flash: ColorRect
var _dim: ColorRect


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play(strength := 1.0) -> void:
	var size_v := get_viewport_rect().size
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.0, 0.06, 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	move_child(_dim, 0)

	if texture:
		_char = TextureRect.new()
		_char.texture = texture
		_char.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_char.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var h := size_v.y * 1.55
		var w := h * texture.get_width() / texture.get_height()
		_char.size = Vector2(w, h)
		_char.pivot_offset = Vector2(w * 0.5, h * 0.18)
		# frame the face: upper body fills the screen
		_char.position = Vector2(size_v.x * 0.5 - w * 0.5 + size_v.x * 0.6, -h * 0.06)
		_char.modulate.a = 0.0
		_char.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_char)

	_flash = ColorRect.new()
	_flash.color = Color(1, 0.98, 0.94, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	var t := create_tween()
	# 1. white flash
	t.tween_property(_flash, "color:a", 0.95 * strength, 0.07)
	t.tween_property(_dim, "color:a", 0.55, 0.01)
	t.tween_property(_flash, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# 2. band sweep + character slam (parallel with the flash fade)
	t.parallel().tween_method(func(v: float) -> void: _band_t = v; queue_redraw(), 0.0, 1.0, 0.32) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if _char:
		var end_x := size_v.x * 0.5 - _char.size.x * 0.5 - size_v.x * 0.12
		_char.scale = Vector2.ONE * 1.08
		t.parallel().tween_property(_char, "position:x", end_x, 0.36).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(_char, "modulate:a", 1.0, 0.12)
		t.parallel().tween_property(_char, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 3. hold, cracks spread
	t.tween_method(func(v: float) -> void: _crack = v; queue_redraw(), 0.0, 1.0, 0.55) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	# 4. shatter
	t.tween_callback(_shatter.bind(size_v))
	t.tween_interval(0.75)
	# 5. leave
	if _char:
		t.tween_property(_char, "modulate:a", 0.0, 0.3)
		t.parallel().tween_property(_char, "position:x", -size_v.x * 0.08, 0.3).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_dim, "color:a", 0.0, 0.35)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.4)
	await t.finished
	queue_free()


func _process(delta: float) -> void:
	if not _burst:
		return
	for s in _shards:
		s.vel.y += 1400.0 * delta
		s.pos += s.vel * delta
		s.rot += s.spin * delta
	queue_redraw()


func _band_rect(size_v: Vector2) -> Transform2D:
	var center := Vector2(size_v.x * 0.5, size_v.y * 0.56)
	return Transform2D(deg_to_rad(BAND_ANGLE), center)


func _draw() -> void:
	var size_v := get_viewport_rect().size
	var col: Color = SUIT_COLORS.get(suit, SUIT_COLORS.heart)
	if not _burst and _band_t > 0.0:
		draw_set_transform_matrix(_band_rect(size_v))
		var half_w := size_v.x * 0.85
		var x0 := -half_w
		var x1 := -half_w + 2.0 * half_w * _band_t
		var hh := BAND_HEIGHT * 0.5
		# band body: dark crimson with a lighter stained-glass core
		draw_rect(Rect2(x0, -hh, x1 - x0, BAND_HEIGHT), col.darkened(0.35))
		draw_rect(Rect2(x0, -hh * 0.62, x1 - x0, BAND_HEIGHT * 0.62), col)
		# repeating suit motif (cards seen edge-on)
		var step := 120.0
		var x := x0 + 40.0
		while x < x1 - 30.0:
			_draw_suit_mark(Vector2(x, 0), 26.0, col.lightened(0.45))
			x += step
		# gilt edges
		draw_line(Vector2(x0, -hh), Vector2(x1, -hh), Color(1.0, 0.82, 0.45, 0.95), 5.0)
		draw_line(Vector2(x0, hh), Vector2(x1, hh), Color(1.0, 0.82, 0.45, 0.95), 5.0)
		# cracks radiating from an impact point
		if _crack > 0.0:
			var impact := Vector2(size_v.x * 0.18, -10.0)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for i in 14:
				var a := rng.randf_range(0, TAU)
				var length := rng.randf_range(90, 420) * _crack
				var p := impact
				for seg in 4:
					var q := p + Vector2.from_angle(a + rng.randf_range(-0.35, 0.35)) * length / 4.0
					draw_line(p, q, Color(1, 1, 1, 0.85), 2.0)
					p = q
			draw_circle(impact, 18.0 * _crack, Color(1, 1, 1, 0.9))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for s in _shards:
		draw_set_transform(s.pos, s.rot, Vector2.ONE)
		var pts: PackedVector2Array = s.pts
		draw_colored_polygon(pts, s.col)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 0.9, 0.6, 0.8), 1.5)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _shatter(size_v: Vector2) -> void:
	var col: Color = SUIT_COLORS.get(suit, SUIT_COLORS.heart)
	var xf := _band_rect(size_v)
	var impact := xf * Vector2(size_v.x * 0.18, -10.0)
	for i in SHARD_COUNT:
		var local := Vector2(randf_range(-size_v.x * 0.8, size_v.x * 0.8), randf_range(-BAND_HEIGHT * 0.5, BAND_HEIGHT * 0.5))
		var pos := xf * local
		var r := randf_range(18, 64)
		var pts := PackedVector2Array()
		var n := randi_range(3, 4)
		for k in n:
			pts.append(Vector2.from_angle(TAU * k / n + randf_range(-0.4, 0.4)) * r * randf_range(0.6, 1.2))
		var away := (pos - impact).normalized()
		var white := randf() < 0.3
		_shards.append({
			"pos": pos, "pts": pts, "rot": randf() * TAU,
			"vel": away * randf_range(500, 1500) + Vector2(0, -randf_range(150, 500)),
			"spin": randf_range(-9, 9),
			"col": Color(0.97, 0.94, 0.9) if white else col.lightened(randf_range(-0.2, 0.3)),
		})
	_burst = true
	var t := create_tween()
	t.tween_property(_flash, "color:a", 0.5, 0.04)
	t.tween_property(_flash, "color:a", 0.0, 0.25)


func _draw_suit_mark(c: Vector2, r: float, color: Color) -> void:
	match suit:
		"spade", "club":
			draw_circle(c + Vector2(0, -r * 0.2), r * 0.55, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.25, r * 0.2), c + Vector2(r * 0.25, r * 0.2), c + Vector2(0, r * 0.9)]), color)
		"diamond":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0), c + Vector2(0, r), c + Vector2(-r * 0.7, 0)]), color)
		_:
			draw_circle(c + Vector2(-r * 0.32, -r * 0.2), r * 0.42, color)
			draw_circle(c + Vector2(r * 0.32, -r * 0.2), r * 0.42, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.72, -r * 0.05), c + Vector2(r * 0.72, -r * 0.05), c + Vector2(0, r * 0.85)]), color)
