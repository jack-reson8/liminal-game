extends Node2D

## 标题界面：波普大字 + 闪烁动画 + 任意键开始

const CMYK_COLORS = [
	Color(1.0, 0.95, 0.2),   # 亮黄
	Color(1.0, 0.2, 0.5),    # 品红
	Color(0.0, 0.75, 0.85),  # 青蓝
]

var _color_timer: float = 0.0
var _color_idx: int = 0
var _title_label: Label
var _sub_label: Label
var _prompt_label: Label
var _bg_polys: Array = []
var _can_start: bool = false

var _ball_positions: Array = []
var _ball_colors: Array = []
var _ball_radii: Array = []

func _ready() -> void:
	_build_bg()
	_build_title()
	_animate_in()

func _build_bg() -> void:
	# 全屏黑底
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = Color(0.08, 0.06, 0.1)
	add_child(bg)

	# 大斜面色块（波普背景）
	var positions := [
		[Vector2(0, 0), Vector2(700, 0), Vector2(550, 720), Vector2(0, 720), Color(1.0, 0.95, 0.2, 0.12)],
		[Vector2(580, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(730, 720), Color(1.0, 0.2, 0.5, 0.10)],
	]
	for p in positions:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([p[0], p[1], p[2], p[3]])
		poly.color = p[4]
		add_child(poly)
		_bg_polys.append(poly)

	# 横向扫描线组（漫画印刷感）
	for i in range(0, 720, 12):
		var line := ColorRect.new()
		line.size = Vector2(1280, 1)
		line.position = Vector2(0, i)
		line.color = Color(1, 1, 1, 0.025)
		add_child(line)

func _build_title() -> void:
	# 超大标题字（带黑色重影）
	var shadow := Label.new()
	shadow.text = "LIMINAL"
	shadow.position = Vector2(58, 178)
	shadow.add_theme_font_size_override("font_size", 160)
	shadow.add_theme_color_override("font_color", Color(0.1, 0.08, 0.12))
	add_child(shadow)

	_title_label = Label.new()
	_title_label.text = "LIMINAL"
	_title_label.position = Vector2(50, 170)
	_title_label.add_theme_font_size_override("font_size", 160)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
	add_child(_title_label)

	# 副标题（粗黑框里的汉字）
	var sub_box := Polygon2D.new()
	sub_box.polygon = PackedVector2Array([
		Vector2(50, 345), Vector2(560, 340),
		Vector2(575, 395), Vector2(45, 400)
	])
	sub_box.color = Color(0.1, 0.08, 0.12)
	add_child(sub_box)

	_sub_label = Label.new()
	_sub_label.text = "  界  穿  ·  五  境  弹  珠 "
	_sub_label.position = Vector2(55, 345)
	_sub_label.add_theme_font_size_override("font_size", 36)
	_sub_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
	add_child(_sub_label)

	# 游戏说明短文
	var desc := Label.new()
	desc.text = "发射弹珠 穿越五界 触发老虎机 赢取最高倍率"
	desc.position = Vector2(55, 420)
	desc.add_theme_font_size_override("font_size", 22)
	desc.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	add_child(desc)

	# 按键提示（闪烁）
	_prompt_label = Label.new()
	_prompt_label.text = "▶  点击任意处开始"
	_prompt_label.position = Vector2(55, 620)
	_prompt_label.add_theme_font_size_override("font_size", 28)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.5))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.1, 0.08, 0.12))
	_prompt_label.add_theme_constant_override("shadow_offset_x", 3)
	_prompt_label.add_theme_constant_override("shadow_offset_y", 3)
	add_child(_prompt_label)

	# 右侧装饰：弹珠示意图
	_build_decorative_balls()

func _build_decorative_balls() -> void:
	_ball_colors = [Color(1.0, 0.95, 0.2), Color(1.0, 0.2, 0.5), Color(0.0, 0.75, 0.85)]
	_ball_positions = [Vector2(970, 270), Vector2(1075, 400), Vector2(1160, 295)]
	_ball_radii = [55.0, 38.0, 28.0]
	queue_redraw()

func _draw() -> void:
	for i in range(_ball_positions.size()):
		var pos: Vector2 = _ball_positions[i]
		var c: Color = _ball_colors[i]
		var r: float = _ball_radii[i]
		draw_circle(pos, r + 5.0, Color(0.1, 0.1, 0.12))
		draw_circle(pos, r, c)
		draw_circle(pos + Vector2(-r * 0.25, -r * 0.25), r * 0.32, Color(1, 1, 1))

func _animate_in() -> void:
	_title_label.modulate.a = 0.0
	_sub_label.modulate.a = 0.0
	_prompt_label.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(_title_label, "modulate:a", 1.0, 0.6)
	tw.tween_property(_sub_label, "modulate:a", 1.0, 0.4)
	tw.tween_callback(func(): _can_start = true)

func _process(delta: float) -> void:
	_color_timer += delta * 1.8
	if _color_timer > 1.0:
		_color_timer = 0.0
		_color_idx = (_color_idx + 1) % CMYK_COLORS.size()
		_title_label.add_theme_color_override("font_color", CMYK_COLORS[_color_idx])

	# 提示文字闪烁
	if _can_start:
		var alpha = (sin(Time.get_ticks_msec() * 0.005) + 1.0) * 0.5
		_prompt_label.modulate.a = lerpf(0.4, 1.0, alpha)

func _input(event: InputEvent) -> void:
	if not _can_start:
		return
	if event is InputEventMouseButton and event.pressed:
		_can_start = false
		SceneManager.go_to("res://scenes/Main.tscn")
	elif event is InputEventKey and event.pressed and not event.echo:
		_can_start = false
		SceneManager.go_to("res://scenes/Main.tscn")

