extends RigidBody2D

signal boundary_crossed(from_realm: int, to_realm: int)

const RADIUS: float = 13.0
const TRAIL_LENGTH: int = 12

var ball_type: int = 0  # GameState.BallType
var current_realm: int = 0
var _split_done: bool = false
var trail: Line2D

## 每球独立积累（支持多球同时飞行不干扰）
var ball_chips: int   = 0
var ball_mult: float  = 1.0

const REALM_PHYSICS = [
	{"gravity": 1.0, "damp": 0.0, "bounce": 0.5},
	{"gravity": 0.5, "damp": 0.2, "bounce": 0.7},
	{"gravity": 1.8, "damp": 0.0, "bounce": 0.3},
	{"gravity": 1.0, "damp": 0.0, "bounce": 0.6},
	{"gravity": 1.0, "damp": 0.0, "bounce": 0.8},
]

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 6

	# 幽灵球穿透
	if ball_type == GameState.BallType.GHOST:
		set_collision_mask_value(1, false)

	trail = Line2D.new()
	trail.width = RADIUS * 1.6
	var bc = _ball_color()
	trail.default_color = Color(bc.r, bc.g, bc.b, 0.55)
	trail.show_behind_parent = true
	trail.top_level = true
	var wc = Curve.new()
	wc.add_point(Vector2(0, 0))
	wc.add_point(Vector2(0.5, 1))
	wc.add_point(Vector2(1, 0))
	trail.width_curve = wc
	add_child(trail)

	body_entered.connect(_on_body_entered)

func _ball_color() -> Color:
	return GameState.BALL_INFO[ball_type]["color"]

func _on_body_entered(body: Node) -> void:
	# 幽灵球跳过柱子效果
	if ball_type == GameState.BallType.GHOST and body.has_method("on_hit"):
		return

	if body.has_method("on_hit"):
		body.on_hit(self)
	if body.has_method("play_hit_anim"):
		body.play_hit_anim()

	var main = get_node_or_null("/root/Main")
	if main and main.has_method("shake_camera"):
		main.shake_camera(5.0, 0.08)

	# 爆炸球：碰柱爆炸
	if ball_type == GameState.BallType.BOMB:
		_explode()

	# 裂变球：首次碰柱分裂
	if ball_type == GameState.BallType.SPLIT and not _split_done:
		_split_done = true
		_do_split()

	_spawn_hit_star()

func _explode() -> void:
	var c = _ball_color()
	var boom := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a = (PI * 2.0 / 16.0) * i
		var r = RADIUS * (4.0 if i % 2 == 0 else 2.0)
		pts.append(Vector2(cos(a), sin(a)) * r)
	boom.polygon = pts
	boom.color = c
	boom.top_level = true
	boom.global_position = global_position
	get_parent().add_child(boom)
	var tw = create_tween()
	tw.tween_property(boom, "scale", Vector2(2.2, 2.2), 0.18)
	tw.parallel().tween_property(boom, "modulate:a", 0.0, 0.18)
	tw.tween_callback(boom.queue_free)

	# 冲击附近柱子
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var circ := CircleShape2D.new()
	circ.radius = RADIUS * 6.0
	query.shape = circ
	query.transform = Transform2D(0.0, global_position)
	var hits := space.intersect_shape(query, 8)
	for h in hits:
		if h["collider"] != self and h["collider"].has_method("play_hit_anim"):
			h["collider"].play_hit_anim()

func _do_split() -> void:
	var spawn := get_node_or_null("/root/Main")
	if not spawn: return
	var ball_scene := load("res://scenes/Ball.tscn")
	for side in [-1, 1]:
		var nb = ball_scene.instantiate()
		nb.ball_type = GameState.BallType.NORMAL
		spawn.add_child(nb)
		nb.global_position = global_position
		nb.apply_central_impulse(Vector2(side * 180, -80))
		var gm = get_node_or_null("/root/Main/GameManager")
		if gm: gm.on_ball_launched()

func _spawn_hit_star() -> void:
	var c = _ball_color()
	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(20):
		var a = (PI * 2.0 / 20.0) * i
		var r = RADIUS * (3.2 if i % 2 == 0 else 1.4)
		pts.append(Vector2(cos(a), sin(a)) * r)
	ring.polygon = pts
	ring.color = c
	ring.z_index = 5
	add_child(ring)
	var tw = create_tween()
	tw.tween_property(ring, "scale", Vector2(1.4, 1.4), 0.08)
	tw.tween_property(ring, "scale", Vector2(0.0, 0.0), 0.08)
	tw.tween_callback(ring.queue_free)

func _draw() -> void:
	var c: Color = _ball_color()
	var rim: Color = GameState.BALL_INFO[ball_type]["rim"]
	# 3D 落地阴影（椭圆偏移）
	draw_circle(Vector2(5, 8), RADIUS * 0.85, Color(0, 0, 0, 0.35))
	# 粗轮廓
	draw_circle(Vector2.ZERO, RADIUS + 4.0, Color(0.08, 0.06, 0.1))
	# 彩色边缘光（rim light，模拟3D球体背光）
	draw_circle(Vector2(2, 2), RADIUS + 1.5, rim)
	# 主体色
	draw_circle(Vector2.ZERO, RADIUS, c)
	# 底部暗部（伪球体阴影）
	draw_circle(Vector2(3, 4), RADIUS * 0.75, Color(c.r*0.5, c.g*0.5, c.b*0.5, 0.55))
	# 主高光
	draw_circle(Vector2(-RADIUS*0.28, -RADIUS*0.3), RADIUS * 0.38, Color(1, 1, 1, 0.95))
	# 副高光（小圆点）
	draw_circle(Vector2(-RADIUS*0.1, -RADIUS*0.45), RADIUS * 0.15, Color(1, 1, 1, 0.7))
	# 幽灵球特效：虚线轮廓
	if ball_type == GameState.BallType.GHOST:
		for i in range(8):
			var a = (PI * 2.0 / 8.0) * i
			draw_circle(Vector2(cos(a), sin(a)) * (RADIUS + 6), 2.5, Color(0.7, 0.7, 1.0, 0.6))

func _process(_delta: float) -> void:
	if trail:
		trail.add_point(global_position)
		if trail.get_point_count() > TRAIL_LENGTH:
			trail.remove_point(0)
	if global_position.y > 800 or global_position.x < -100 or global_position.x > 1380:
		var gm = get_node_or_null("/root/Main/GameManager")
		if gm: gm.on_ball_settled()
		if trail: trail.queue_free()
		queue_free()

func enter_realm(realm_index: int) -> void:
	if realm_index == current_realm: return
	var prev = current_realm
	current_realm = realm_index
	_apply_realm_physics(realm_index)
	queue_redraw()
	emit_signal("boundary_crossed", prev, realm_index)

func _apply_realm_physics(realm_index: int) -> void:
	var p = REALM_PHYSICS[realm_index]
	gravity_scale = p["gravity"]
	linear_damp = p["damp"]
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = p["bounce"]

func get_score_multiplier() -> float:
	match ball_type:
		GameState.BallType.GOLDEN: return 3.0
		GameState.BallType.GHOST:  return 2.0
		_: return 1.0
