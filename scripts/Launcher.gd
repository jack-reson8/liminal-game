extends Node2D

@export var ball_scene: PackedScene
@export var launch_speed: float = 800.0

var aim_angle: float = PI / 2.0
var game_manager: Node

@onready var aim_line: Line2D = $AimLine

func _ready() -> void:
	game_manager = get_node("/root/Main/GameManager")
	if not ball_scene:
		ball_scene = load("res://scenes/Ball.tscn")

func _draw() -> void:
	# 炮口：粗黑三角
	draw_colored_polygon(
		PackedVector2Array([Vector2(-16, 0), Vector2(16, 0), Vector2(0, 28)]),
		Color(1.0, 0.95, 0.2)
	)
	draw_polyline(
		PackedVector2Array([Vector2(-16, 0), Vector2(0, 28), Vector2(16, 0), Vector2(-16, 0)]),
		Color(0.1, 0.1, 0.1), 4.0
	)

func _input(event: InputEvent) -> void:
	if game_manager.state != 0:  # 0 == State.LAUNCHING
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_launch()
		return

	if event is InputEventMouseMotion:
		var dir = (event.position - global_position).normalized()
		# 限制只能向下发射（避免向上）
		if dir.y < 0.1:
			dir = Vector2(dir.x, 0.1).normalized()
		aim_angle = atan2(dir.y, dir.x)
		_update_aim_line(dir)

func _update_aim_line(direction: Vector2) -> void:
	aim_line.clear_points()
	var step: float = 18.0
	var gap: float  = 9.0
	var total: float = 280.0
	var d: float = 0.0
	var drawing: bool = true
	while d < total:
		if drawing:
			aim_line.add_point(direction * d)
			aim_line.add_point(direction * min(d + step, total))
		d += step + gap
		drawing = !drawing

func _launch() -> void:
	if not ball_scene: return
	if GameState.total_balls_remaining() <= 0: return

	var btype: int = GameState.get_active_ball_type()
	GameState.consume_ball()

	var ball = ball_scene.instantiate()
	ball.ball_type = btype
	get_parent().add_child(ball)
	ball.global_position = global_position
	var direction = Vector2(cos(aim_angle), sin(aim_angle))
	ball.apply_central_impulse(direction * launch_speed)
	game_manager.on_ball_launched()
	aim_line.clear_points()

	# 刷新选球 HUD
	var main = get_node_or_null("/root/Main")
	if main and main.has_method("_refresh_ball_selector"):
		main._refresh_ball_selector()
