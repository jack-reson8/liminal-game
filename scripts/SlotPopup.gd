extends CanvasLayer

## 老虎机弹出面板
## 界能满时弹出，3 个转轮依次停下，给出奖励

signal spin_complete(reward: Dictionary)

const SYMBOLS := ["💎", "⭐", "🎰", "💣", "🔥", "👑", "7️⃣"]
const SYMBOL_WEIGHTS := [5, 10, 8, 15, 12, 3, 1]   # 越小越稀有

const REWARDS := {
	"💎💎💎": {"type": "score_mult", "value": 5.0,  "label": "×5 JACKPOT!!"},
	"👑👑👑": {"type": "score_mult", "value": 8.0,  "label": "×8 ROYAL!!"},
	"7️⃣7️⃣7️⃣": {"type": "score_mult", "value": 20.0, "label": "×20 LIMINAL!!"},
	"⭐⭐⭐": {"type": "extra_balls", "value": 3,    "label": "+3 BALLS!!"},
	"🔥🔥🔥": {"type": "score_mult", "value": 3.0,  "label": "×3 HOT!!"},
	"🎰🎰🎰": {"type": "score_mult", "value": 2.0,  "label": "×2 LUCKY!!"},
	"💣💣💣": {"type": "reset_score","value": 0,    "label": "BOMB!!"},
}

var _reels: Array = []       # 每个转轮的 Label
var __reel_symbols: Array = []# 每个转轮当前滚动的符号列表（暂未使用）
var _stopped: Array = [false, false, false]
var _final_symbols: Array = ["", "", ""]
var _spinning: bool = false
var _panel: Polygon2D
var _result_label: Label
var _continue_btn: Polygon2D

func _ready() -> void:
	layer = 50
	visible = false
	_build_ui()

func _build_ui() -> void:
	# 半透明遮罩
	var mask := ColorRect.new()
	mask.anchors_preset = Control.PRESET_FULL_RECT
	mask.color = Color(0.05, 0.03, 0.08, 0.85)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(mask)

	# 主面板（斜切波普大框）
	var container := Control.new()
	container.set_anchors_preset(Control.PRESET_CENTER)
	container.size = Vector2(800, 420)
	container.position = Vector2(240, 150)
	add_child(container)

	# 背景多边形
	_panel = Polygon2D.new()
	_panel.polygon = PackedVector2Array([
		Vector2(0, 20), Vector2(790, 0),
		Vector2(800, 400), Vector2(10, 420)
	])
	_panel.color = Color(0.08, 0.06, 0.12)
	container.add_child(_panel)

	# 黄色顶边
	var top_line := Polygon2D.new()
	top_line.polygon = PackedVector2Array([
		Vector2(0, 20), Vector2(790, 0),
		Vector2(790, 22), Vector2(0, 42)
	])
	top_line.color = Color(1.0, 0.95, 0.2)
	container.add_child(top_line)

	# 标题
	var title := Label.new()
	title.text = "★  SLOT MACHINE  ★"
	title.position = Vector2(150, 28)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.1, 0.08, 0.12))
	container.add_child(title)

	# 说明
	var hint := Label.new()
	hint.text = "界能已满！触发老虎机奖励"
	hint.position = Vector2(200, 70)
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(1.0, 0.2, 0.5))
	container.add_child(hint)

	# 三个转轮框
	for i in range(3):
		var reel_bg := Polygon2D.new()
		var rx: float = 80.0 + i * 220.0
		reel_bg.polygon = PackedVector2Array([
			Vector2(rx, 110), Vector2(rx + 180, 105),
			Vector2(rx + 185, 280), Vector2(rx + 5, 285)
		])
		reel_bg.color = Color(0.15, 0.12, 0.2)
		container.add_child(reel_bg)

		var reel_border := Line2D.new()
		reel_border.points = reel_bg.polygon
		reel_border.closed = true
		reel_border.width = 5.0
		reel_border.default_color = Color(1.0, 0.95, 0.2)
		container.add_child(reel_border)

		var reel_label := Label.new()
		reel_label.position = Vector2(rx + 20, 130)
		reel_label.size = Vector2(160, 130)
		reel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		reel_label.add_theme_font_size_override("font_size", 72)
		reel_label.add_theme_color_override("font_color", Color(1, 1, 1))
		reel_label.text = "?"
		container.add_child(reel_label)
		_reels.append(reel_label)

	# 结果标签
	_result_label = Label.new()
	_result_label.position = Vector2(80, 300)
	_result_label.size = Vector2(640, 60)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 40)
	_result_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
	_result_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.2, 0.5))
	_result_label.add_theme_constant_override("shadow_offset_x", 4)
	_result_label.add_theme_constant_override("shadow_offset_y", 4)
	_result_label.visible = false
	container.add_child(_result_label)

	# 继续按钮
	var btn_bg := Polygon2D.new()
	btn_bg.position = Vector2(270, 360)
	btn_bg.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(265, -5),
		Vector2(260, 46), Vector2(5, 50)
	])
	btn_bg.color = Color(1.0, 0.2, 0.5)
	btn_bg.visible = false
	container.add_child(btn_bg)
	_continue_btn = btn_bg

	var btn_label := Label.new()
	btn_label.text = "CONTINUE  ▶"
	btn_label.position = Vector2(275, 366)
	btn_label.add_theme_font_size_override("font_size", 26)
	btn_label.add_theme_color_override("font_color", Color(1, 1, 1))
	btn_label.visible = false
	container.add_child(btn_label)

	# 点击继续
	var click_area := ColorRect.new()
	click_area.position = Vector2(270, 360)
	click_area.size = Vector2(265, 50)
	click_area.color = Color(0, 0, 0, 0)
	container.add_child(click_area)

	# 存一下引用
	_continue_btn.set_meta("label", btn_label)

	var _btn_area := Area2D.new()
	# 用输入事件处理更简单
	mask.gui_input.connect(_on_mask_input)

func activate() -> void:
	visible = true
	_spinning = true
	_stopped = [false, false, false]
	_result_label.visible = false
	_continue_btn.visible = false
	if _continue_btn.has_meta("label"):
		_continue_btn.get_meta("label").visible = false

	# 决定最终结果
	_final_symbols[0] = _weighted_symbol()
	_final_symbols[1] = _weighted_symbol()
	_final_symbols[2] = _weighted_symbol()

	# 依次滚动后停下
	_spin_reel(0, 1.5)
	_spin_reel(1, 2.5)
	_spin_reel(2, 3.5)

func _spin_reel(idx: int, stop_after: float) -> void:
	var label: Label = _reels[idx]
	var _elapsed: float = 0.0
	var interval: float = 0.08

	var tw = create_tween()
	tw.set_loops(int(stop_after / interval))
	tw.tween_callback(func():
		label.text = SYMBOLS[randi() % SYMBOLS.size()]
	).set_delay(interval)

	await tw.finished
	label.text = _final_symbols[idx]
	_stopped[idx] = true

	# 停止时缩放弹跳
	var bounce = create_tween()
	bounce.tween_property(label, "scale", Vector2(1.3, 1.3), 0.1)
	bounce.tween_property(label, "scale", Vector2(1.0, 1.0), 0.15)

	# 全部停下后显示结果
	if _stopped.all(func(v): return v):
		await get_tree().create_timer(0.3).timeout
		_show_result()

func _show_result() -> void:
	var key = _final_symbols[0] + _final_symbols[1] + _final_symbols[2]
	var reward: Dictionary
	if REWARDS.has(key):
		reward = REWARDS[key]
	else:
		# 至少两个相同 → 小奖励
		if _final_symbols[0] == _final_symbols[1] or _final_symbols[1] == _final_symbols[2]:
			reward = {"type": "score_mult", "value": 1.5, "label": "×1.5 NICE!"}
		else:
			reward = {"type": "score_mult", "value": 1.0, "label": "NO MATCH..."}

	_result_label.text = reward["label"]
	_result_label.visible = true

	var tw = create_tween()
	tw.tween_property(_result_label, "scale", Vector2(1.4, 1.4), 0.15)
	tw.tween_property(_result_label, "scale", Vector2(1.0, 1.0), 0.2)

	await get_tree().create_timer(0.5).timeout
	_continue_btn.visible = true
	if _continue_btn.has_meta("label"):
		_continue_btn.get_meta("label").visible = true

	_spinning = false
	emit_signal("spin_complete", reward)

func _on_mask_input(event: InputEvent) -> void:
	if not _spinning and event is InputEventMouseButton and event.pressed:
		visible = false

func _weighted_symbol() -> String:
	var total = 0
	for w in SYMBOL_WEIGHTS: total += w
	var roll = randi() % total
	var cumulative = 0
	for i in range(SYMBOLS.size()):
		cumulative += SYMBOL_WEIGHTS[i]
		if roll < cumulative:
			return SYMBOLS[i]
	return SYMBOLS[0]
