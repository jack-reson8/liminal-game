extends Node2D

## ─── 布局常量 ───────────────────────────────────────
const HUD_H:    float = 80.0   # 顶部 HUD 高度
const SLOT_H:   float = 72.0   # 底部槽行高度 (SlotRow.ROW_H)
const FIELD_H:  float = 720.0 - HUD_H - SLOT_H  # = 568
const REALM_H:  float = FIELD_H / 5.0
const FIELD_Y:  float = HUD_H
const SLOT_Y:   float = HUD_H + FIELD_H  # = 648

## ─── 各界配色（波普漫画高饱和 / CMYK）──────────────────
const REALM_BG: Array[Color] = [
	Color(0.96, 0.92, 0.88),  # 纸白/浅米
	Color(1.00, 0.85, 0.20),  # 明黄 (Y)
	Color(0.00, 0.75, 0.85),  # 青蓝 (C)
	Color(1.00, 0.25, 0.55),  # 品红 (M)
	Color(0.12, 0.10, 0.15),  # 墨黑 (K)
]
const REALM_ACCENT: Array[Color] = [
	Color(0.1, 0.1, 0.1),     # 纸白配黑点
	Color(0.0, 0.0, 0.0),     # 明黄配黑线
	Color(1.0, 1.0, 0.0),     # 青蓝配黄点
	Color(0.0, 1.0, 1.0),     # 品红配青蓝
	Color(1.0, 0.2, 0.5),     # 墨黑配品红
]
const REALM_NAMES: Array[String] = ["PAPER", "YELLOW", "CYAN", "MAGENTA", "INK"]

func _ready() -> void:
	_setup_halftone_shader()
	_build_field()
	_build_walls()
	_build_ball_selector()
	
	# 添加全局相机（用于打击震动）
	var cam = Camera2D.new()
	cam.name = "MainCamera"
	cam.position = Vector2(640, 360)
	add_child(cam)

func _setup_halftone_shader() -> void:
	# 开启波普风半调 Shader
	var warp := get_node("/root/Main/ScreenFX/HalftoneShader")
	if warp:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/comic_halftone.gdshader")
		mat.set_shader_parameter("dot_size", 5.0)
		mat.set_shader_parameter("contrast", 1.8)
		mat.set_shader_parameter("jitter_speed", 12.0)
		mat.set_shader_parameter("jitter_amount", 0.003)
		warp.material = mat
		warp.visible = true


## ─── 场地：波普色块与粗线切分 ────────────────────────
func _build_field() -> void:
	var field: Node2D = $Field

	# 底层网格纸色
	var full_bg := ColorRect.new()
	full_bg.size = Vector2(1280, FIELD_H)
	full_bg.position = Vector2(0, FIELD_Y)
	full_bg.color = Color(0.95, 0.93, 0.88)
	full_bg.z_index = -10
	field.add_child(full_bg)

	for i in range(5):
		var y_top: float = FIELD_Y + i * REALM_H
		var y_bot: float = y_top + REALM_H
		# 斜切的层（模拟撕纸/漫画格子错位）
		var skew: float = int(i % 2 == 0) * 40.0 - 20.0
		
		var bg := Polygon2D.new()
		bg.polygon = PackedVector2Array([
			Vector2(-20, y_top + skew), Vector2(1300, y_top - skew),
			Vector2(1300, y_bot + skew), Vector2(-20, y_bot - skew)
		])
		bg.color = REALM_BG[i]
		bg.z_index = -5
		field.add_child(bg)
		
		# 粗黑分割线
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(-20, y_top + skew), Vector2(1300, y_top - skew)])
		line.width = 8.0
		line.default_color = Color(0.1, 0.1, 0.1)
		line.z_index = -3
		field.add_child(line)

		# 大色块漫画拟声词占位背景（半透明）
		var name_lbl := Label.new()
		name_lbl.text = REALM_NAMES[i]
		name_lbl.add_theme_font_size_override("font_size", 48)
		name_lbl.add_theme_color_override("font_color", Color(REALM_ACCENT[i].r, REALM_ACCENT[i].g, REALM_ACCENT[i].b, 0.4))
		name_lbl.size = Vector2(1280, REALM_H)
		name_lbl.position = Vector2(0, y_top)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.rotation = -skew / 1000.0
		name_lbl.z_index = -4
		field.add_child(name_lbl)

		# RealmLayer 碰撞区域（保持水平长矩形不影响物理）
		var layer := Area2D.new()
		layer.name = "RealmLayer%d" % i
		layer.set_script(load("res://scripts/RealmLayer.gd"))
		layer.set("realm_index", i)
		var ls := CollisionShape2D.new()
		var lr := RectangleShape2D.new()
		lr.size = Vector2(1280, REALM_H)
		ls.shape = lr
		layer.position = Vector2(640, y_top + REALM_H * 0.5)
		layer.add_child(ls)
		field.add_child(layer)

	_build_pins(field)

func _build_pins(field: Node2D) -> void:
	var pin_scene: PackedScene = load("res://scenes/Pin.tscn")
	var cols: int  = 7
	var sx: float  = 1280.0 / (cols + 1)
	var sy: float  = REALM_H / 2.5
	var rows: int  = 12
	var y0: float  = FIELD_Y + sy * 0.5

	for row in range(rows):
		var py: float    = y0 + row * sy
		var realm_i: int = clampi(int((py - FIELD_Y) / REALM_H), 0, 4)
		var odd: bool    = row % 2 == 1
		var count: int   = cols - 1 if odd else cols
		var ox: float    = sx * 0.5 if odd else 0.0

		for col in range(count):
			var pin = pin_scene.instantiate()
			pin.position = Vector2(sx + ox + col * sx, py)
			pin.pin_type = GameState.pick_weighted_pin_type()
			pin.realm_color = REALM_ACCENT[realm_i]
			field.add_child(pin)

func _build_walls() -> void:
	var field: Node2D = $Field
	_make_wall(field, Vector2(-12, 360), Vector2(24, 720))
	_make_wall(field, Vector2(1292, 360), Vector2(24, 720))

func shake_camera(intensity: float = 5.0, duration: float = 0.1) -> void:
	var cam = get_node_or_null("MainCamera")
	if not cam: return
	var tw = create_tween()
	var shake_vec = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * intensity
	tw.tween_property(cam, "position", Vector2(640, 360) + shake_vec, duration * 0.5)
	tw.tween_property(cam, "position", Vector2(640, 360) - shake_vec * 0.5, duration * 0.25)
	tw.tween_property(cam, "position", Vector2(640, 360), duration * 0.25)

func _make_wall(parent: Node, pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	var sh := CollisionShape2D.new()
	var rc := RectangleShape2D.new()
	rc.size = size
	sh.shape = rc
	body.add_child(sh)
	parent.add_child(body)

## ─── 球库存选择器条 ──────────────────────────────────
var _ball_selector_nodes: Array = []

func _build_ball_selector() -> void:
	var cl := CanvasLayer.new()
	cl.name = "BallSelectorLayer"
	cl.layer = 20
	add_child(cl)

	var bar := ColorRect.new()
	bar.color = Color(0.08, 0.06, 0.12, 0.95)
	bar.size = Vector2(1280, 50)
	bar.position = Vector2(0, 670)
	cl.add_child(bar)

	var hint := Label.new()
	hint.text = "BALLS:"
	hint.position = Vector2(12, 677)
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	cl.add_child(hint)

	_refresh_ball_selector(cl)

func _refresh_ball_selector(cl: CanvasLayer = null) -> void:
	if cl == null:
		cl = get_node_or_null("BallSelectorLayer")
	if cl == null: return
	for n in _ball_selector_nodes: n.queue_free()
	_ball_selector_nodes.clear()

	var x: float = 80.0
	for slot in GameState.ball_inventory:
		var btype: int = slot["type"]
		var count: int = slot["count"]
		var info: Dictionary = GameState.BALL_INFO[btype]

		# 色块背景
		var bg := ColorRect.new()
		bg.color = info["color"]
		bg.size = Vector2(110, 36)
		bg.position = Vector2(x, 675)
		cl.add_child(bg)
		_ball_selector_nodes.append(bg)

		# 名称 + 数量
		var lbl := Label.new()
		lbl.text = "%s ×%d" % [info["name"], count]
		lbl.position = Vector2(x + 6, 678)
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(0.1, 0.08, 0.12))
		cl.add_child(lbl)
		_ball_selector_nodes.append(lbl)

		x += 118.0
