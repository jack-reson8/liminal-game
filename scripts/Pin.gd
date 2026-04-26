extends StaticBody2D

const RADIUS: float = 10.0

var pin_type: int = 0       # GameState.PinType
var realm_color: Color = Color.WHITE  # fallback，类型覆盖后不用

var current_scale: float = 1.0
var _hit_flash: float = 0.0   # 0..1 闪亮强度
var is_dead: bool = false     # 标记已死，防止一帧内多次触发

func _ready() -> void:
	queue_redraw()

func _pin_color() -> Color:
	if GameState.PIN_INFO.has(pin_type):
		return GameState.PIN_INFO[pin_type]["color"]
	return realm_color

func _pin_rim() -> Color:
	if GameState.PIN_INFO.has(pin_type):
		return GameState.PIN_INFO[pin_type]["rim"]
	return Color(0.4, 0.4, 0.4)

func _draw() -> void:
	if is_dead and current_scale <= 0.01: return
	var br = RADIUS * current_scale
	var c = _pin_color().lerp(Color(1, 1, 1), _hit_flash * 0.6)
	var rim = _pin_rim()

	# 3D 落地阴影
	draw_circle(Vector2(4, 6), br * 0.9, Color(0, 0, 0, 0.3 * current_scale))
	# 粗外轮廓
	draw_circle(Vector2.ZERO, br + 3.5, Color(0.08, 0.06, 0.1, current_scale))
	# 彩色边缘背光
	draw_circle(Vector2(1.5, 1.5), br + 1.5, rim * Color(1,1,1,current_scale))
	# 主体
	draw_circle(Vector2.ZERO, br, c * Color(1,1,1,current_scale))
	# 底部暗区（球体阴影感）
	draw_circle(Vector2(2.5, 3.5), br * 0.72, Color(c.r*0.45, c.g*0.45, c.b*0.45, 0.6 * current_scale))
	# 主高光
	draw_circle(Vector2(-br * 0.27, -br * 0.3), br * 0.36, Color(1, 1, 1, 0.92 * current_scale))
	# 副高光
	draw_circle(Vector2(-br * 0.08, -br * 0.48), br * 0.14, Color(1, 1, 1, 0.65 * current_scale))

	# 特殊柱子图标（中心小符号）
	if current_scale > 0.5:
		match pin_type:
			GameState.PinType.SCORE:
				draw_string(ThemeDB.fallback_font, Vector2(-5, 4), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.1, 0.08, 0.1))
			GameState.PinType.MULT:
				draw_string(ThemeDB.fallback_font, Vector2(-5, 4), "×", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.1, 0.08, 0.1))
			GameState.PinType.BOMB:
				draw_string(ThemeDB.fallback_font, Vector2(-5, 4), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.1, 0.08, 0.1))
			GameState.PinType.BOUNCE:
				draw_string(ThemeDB.fallback_font, Vector2(-6, 4), "↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.1, 0.08, 0.1))

func on_hit(ball: Node) -> void:
	if is_dead: return
	is_dead = true

	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	# ── Balatro 风格：写入球节点的 ball_chips/ball_mult（支持多球同飞）──
	if ball != null:
		match pin_type:
			GameState.PinType.NORMAL:
				ball.ball_chips += 10
			GameState.PinType.SCORE:
				ball.ball_chips += 60
			GameState.PinType.MULT:
				ball.ball_mult  += 1.0
			GameState.PinType.BOUNCE:
				ball.ball_chips += 15
				if ball is RigidBody2D:
					ball.apply_central_impulse(Vector2(0, -380))
			GameState.PinType.BOMB:
				ball.ball_chips += 30
				_explode_nearby()

	play_death_anim()

func _explode_nearby() -> void:
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 80.0
	query.shape = circle
	query.transform = Transform2D(0, global_position)
	query.collision_mask = collision_layer
	for result in space.intersect_shape(query):
		var obj: Object = result["collider"]
		if obj != self and obj.has_method("on_hit") and not obj.is_dead:
			obj.on_hit(null)

func play_death_anim() -> void:
	var tw = create_tween()
	# 先极速膨胀闪白
	_hit_flash = 1.0
	tw.tween_property(self, "current_scale", 1.8, 0.06)
	# 然后收缩到0
	tw.tween_property(self, "current_scale", 0.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	
	var rd = create_tween()
	rd.tween_method(func(_v): queue_redraw(), 0.0, 1.0, 0.2)
	
	tw.finished.connect(queue_free)
