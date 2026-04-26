extends Node2D

## 物理弹珠槽行：球落入后读取倍率并得分
## 每回合随机重排倍率，产生策略性随机感

signal ball_scored(final_score: int, multiplier: float)

## ─── 布局常数 ─────────────────────────────────────────
const BALL_R:    float = 13.0
const NUM_SLOTS: int   = 22          # 槽数
const ROW_H:     float = 72.0        # 行高
const DIV_W:     float = 6.0         # 物理隔板宽度
# 每槽宽 = (1280 - (NUM_SLOTS+1)*DIV_W) / NUM_SLOTS ≈ 52px ≈ 2×球直径
var SLOT_W: float

## ─── 倍率池 ──────────────────────────────────────────
## 每种倍率 [value, weight, color]
const MULT_POOL: Array = [
	[0.0,  2, Color(0.60, 0.08, 0.08)],   # TRAP  - 无得分
	[1.0,  7, Color(0.22, 0.22, 0.28)],   # ×1
	[2.0,  6, Color(0.15, 0.45, 0.25)],   # ×2
	[3.0,  4, Color(0.15, 0.58, 0.40)],   # ×3
	[5.0,  3, Color(0.70, 0.55, 0.05)],   # ×5
	[10.0, 2, Color(0.80, 0.30, 0.05)],   # ×10
	[20.0, 1, Color(0.75, 0.10, 0.45)],   # ×20 MEGA
]

## ─── 运行时 ──────────────────────────────────────────
var game_manager: Node
var _slot_data: Array = []         # 当前局的槽配置 [{mult, color}]
var _area_nodes: Array[Area2D] = [] # 所有 Area2D 引用，用于 flash

func _ready() -> void:
	game_manager = get_node("/root/Main/GameManager")
	SLOT_W = (1280.0 - (NUM_SLOTS + 1) * DIV_W) / NUM_SLOTS
	_generate_slots()
	_build_visuals()

## ─── 生成每局倍率 ──────────────────────────────────────
func _generate_slots() -> void:
	_slot_data.clear()
	# 用权重池填满 NUM_SLOTS 个值
	var pool: Array = []
	for entry in MULT_POOL:
		for _w in range(entry[1]):
			pool.append({"mult": entry[0], "color": entry[2]})
	pool.shuffle()

	# 循环取够数量
	for i in range(NUM_SLOTS):
		_slot_data.append(pool[i % pool.size()])

	# 保证至少一个高倍 (×10 或 ×20)
	var has_high := false
	for s in _slot_data:
		if s["mult"] >= 10.0: has_high = true; break
	if not has_high:
		_slot_data[randi() % NUM_SLOTS] = {"mult": 10.0, "color": Color(0.80, 0.30, 0.05)}

## ─── 构建视觉与碰撞 ──────────────────────────────────
func _build_visuals() -> void:
	# 行背景
	var row_bg := ColorRect.new()
	row_bg.color = Color(0.06, 0.05, 0.10)
	row_bg.size  = Vector2(1280, ROW_H)
	row_bg.position = Vector2.ZERO
	add_child(row_bg)

	# 顶部分割线（粗白线）
	var top_line := ColorRect.new()
	top_line.color = Color(1, 1, 1, 0.15)
	top_line.size  = Vector2(1280, 2)
	top_line.position = Vector2(0, 0)
	add_child(top_line)

	for i in range(NUM_SLOTS):
		var slot: Dictionary = _slot_data[i]
		var sx: float = DIV_W + i * (SLOT_W + DIV_W)

		# ── 物理隔板（左侧） ──
		var div := StaticBody2D.new()
		div.position = Vector2(sx - DIV_W * 0.5, ROW_H * 0.5)
		add_child(div)
		var div_sh := CollisionShape2D.new()
		var div_rect := RectangleShape2D.new()
		div_rect.size = Vector2(DIV_W, ROW_H)
		div_sh.shape = div_rect
		div.add_child(div_sh)

		# 隔板视觉（深色竖线）
		var dv := ColorRect.new()
		dv.color    = Color(0.06, 0.05, 0.10)
		dv.size     = Vector2(DIV_W, ROW_H)
		dv.position = Vector2(sx - DIV_W, 0)
		add_child(dv)

		# ── 槽体背景 ──
		var slot_bg := ColorRect.new()
		slot_bg.color    = slot["color"]
		slot_bg.size     = Vector2(SLOT_W, ROW_H - 4)
		slot_bg.position = Vector2(sx, 2)
		add_child(slot_bg)

		# ── 倍率文字 ──
		var txt: String
		if slot["mult"] == 0.0:
			txt = "TRAP"
		elif slot["mult"] >= 20.0:
			txt = "×20\n★"
		else:
			txt = "×%d" % int(slot["mult"])

		var lbl := Label.new()
		lbl.text = txt
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		lbl.size     = Vector2(SLOT_W, ROW_H)
		lbl.position = Vector2(sx, 0)
		lbl.add_theme_font_size_override("font_size", _font_size(slot["mult"]))
		lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		add_child(lbl)

		# ── 碰撞区域（检测球进入） ──
		var area := Area2D.new()
		area.position = Vector2(sx + SLOT_W * 0.5, ROW_H * 0.5)
		add_child(area)
		_area_nodes.append(area)

		var a_sh := CollisionShape2D.new()
		var a_rect := RectangleShape2D.new()
		a_rect.size = Vector2(SLOT_W - 2, ROW_H)
		a_sh.shape = a_rect
		area.add_child(a_sh)

		var idx: int = i
		area.body_entered.connect(func(body: Node): _on_ball_entered(body, idx))

	# 最右侧隔板
	var last_div := StaticBody2D.new()
	last_div.position = Vector2(1280 - DIV_W * 0.5, ROW_H * 0.5)
	add_child(last_div)
	var ld_sh := CollisionShape2D.new()
	var ld_rect := RectangleShape2D.new()
	ld_rect.size = Vector2(DIV_W, ROW_H)
	ld_sh.shape = ld_rect
	last_div.add_child(ld_sh)

func _font_size(mult: float) -> int:
	if mult == 0.0: return 13
	if mult >= 20.0: return 13
	if mult >= 10.0: return 18
	if mult >= 5.0:  return 20
	return 22

## ─── 球进槽 ──────────────────────────────────────────
func _on_ball_entered(body: Node, slot_idx: int) -> void:
	if not (body is RigidBody2D): return

	var slot: Dictionary = _slot_data[slot_idx]
	var mult: float = slot["mult"]

	# 球类型额外 Mult（Golden×3, Ghost×2）
	var type_mult: float = 1.0
	if body.has_method("get_score_multiplier"):
		type_mult = body.get_score_multiplier()

	var chips: int   = max(body.ball_chips, 5)  # 至少 5 chips
	var bmult: float = body.ball_mult * type_mult

	# Balatro 公式： Chips × Mult × 槽倍率
	var final_score: int = GameState.commit_ball_score(chips, bmult, mult if mult > 0.0 else 0.0)
	
	emit_signal("ball_scored", final_score, mult)
	_flash_slot(slot_idx, slot["color"], mult)

	body.queue_free()
	if game_manager:
		game_manager.on_ball_settled()

## ─── 槽闪光动画 ─────────────────────────────────────
func _flash_slot(idx: int, col: Color, mult: float) -> void:
	var area: Area2D = _area_nodes[idx]
	var flash := ColorRect.new()
	flash.color    = Color(1, 1, 1, 0.95)
	flash.size     = Vector2(SLOT_W, ROW_H)
	flash.position = Vector2(-SLOT_W * 0.5, -ROW_H * 0.5)
	area.add_child(flash)

	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.35)
	tw.tween_callback(flash.queue_free)

	# 高倍槽：额外放大震动
	if mult >= 5.0:
		var tw2 := create_tween()
		tw2.tween_property(area, "scale", Vector2(1.15, 1.15), 0.08)
		tw2.tween_property(area, "scale", Vector2(1.0, 1.0), 0.12)
