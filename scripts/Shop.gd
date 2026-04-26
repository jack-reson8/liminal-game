extends Node2D

## 回合间商店：买球、换柱子配置

const SHOP_ITEMS_COUNT := 4

var _offered: Array = []   # Array of {type, kind, name, desc, cost, color}
var _gold_label: Label

func _ready() -> void:
	_build_bg()
	_generate_offers()
	_build_gold_bar()
	_build_items()

func _build_bg() -> void:
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = Color(0.06, 0.04, 0.10)
	add_child(bg)

	# 顶部品红斜条
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(1280, 0),
		Vector2(1230, 88), Vector2(50, 96)
	])
	top.color = Color(1.0, 0.25, 0.55)
	add_child(top)

	var title := Label.new()
	title.text = "SHOP  — A%d %s" % [GameState.ante, GameState.blind_name()]
	title.position = Vector2(320, 18)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(1, 1, 1))
	title.add_theme_color_override("font_shadow_color", Color(0.08, 0.06, 0.12))
	title.add_theme_constant_override("shadow_offset_x", 5)
	title.add_theme_constant_override("shadow_offset_y", 5)
	add_child(title)

func _build_gold_bar() -> void:
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.12, 0.10, 0.18)
	bar_bg.size = Vector2(300, 48)
	bar_bg.position = Vector2(940, 18)
	add_child(bar_bg)

	_gold_label = Label.new()
	_gold_label.text = "💰  %d GOLD" % GameState.gold
	_gold_label.position = Vector2(950, 26)
	_gold_label.add_theme_font_size_override("font_size", 28)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
	add_child(_gold_label)

func _generate_offers() -> void:
	_offered.clear()
	# 随机抽 SHOP_ITEMS_COUNT 个球类型（去重）
	var types := [
		GameState.BallType.BOMB,
		GameState.BallType.SPLIT,
		GameState.BallType.GOLDEN,
		GameState.BallType.GHOST,
		GameState.BallType.NORMAL,
	]
	types.shuffle()
	for i in range(min(SHOP_ITEMS_COUNT, types.size())):
		var t: int = types[i]
		var info: Dictionary = GameState.BALL_INFO[t]
		_offered.append({
			"kind": "ball",
			"ball_type": t,
			"name": info["name"],
			"desc": info["desc"],
			"cost": info["cost"] + randi() % 3,
			"color": info["color"],
		})

func _build_items() -> void:
	var cols := 2
	var card_w := 520.0
	var card_h := 200.0
	var pad_x := (1280.0 - cols * card_w) / (cols + 1)
	var pad_y := 140.0

	for i in range(_offered.size()):
		var offer = _offered[i]
		var col := i % cols
		var row := i / cols
		var cx := pad_x + col * (card_w + pad_x)
		var cy := pad_y + row * (card_h + 28)
		_build_card(offer, cx, cy, card_w, card_h, i)

	# 跳过 / 继续按钮
	_build_btn("跳过，直接出发", Vector2(440, 640), Color(0.3, 0.3, 0.4), func():
		GameState.advance_blind()
		SceneManager.go_to("res://scenes/Main.tscn")
	)

func _build_card(offer: Dictionary, x: float, y: float, w: float, h: float, idx: int) -> void:
	# 卡片背景
	var card := Polygon2D.new()
	card.polygon = PackedVector2Array([
		Vector2(x, y + 8), Vector2(x + w - 5, y),
		Vector2(x + w, y + h - 5), Vector2(x + 5, y + h)
	])
	card.color = Color(0.12, 0.10, 0.18)
	add_child(card)

	# 左侧彩条
	var strip := Polygon2D.new()
	strip.polygon = PackedVector2Array([
		Vector2(x, y + 8), Vector2(x + 16, y + 6),
		Vector2(x + 16, y + h - 6), Vector2(x, y + h)
	])
	strip.color = offer["color"]
	add_child(strip)

	# 粗边框
	var border := Line2D.new()
	border.points = card.polygon
	border.closed = true
	border.width = 4.0
	border.default_color = offer["color"]
	add_child(border)

	# 球颜色预览圆
	var preview := Node2D.new()
	preview.position = Vector2(x + 55, y + h * 0.5 - 5)
	add_child(preview)
	var draw_node := _make_ball_preview(offer["color"])
	draw_node.position = preview.position
	add_child(draw_node)

	# 名字
	var name_lbl := Label.new()
	name_lbl.text = offer["name"]
	name_lbl.position = Vector2(x + 90, y + 24)
	name_lbl.add_theme_font_size_override("font_size", 32)
	name_lbl.add_theme_color_override("font_color", offer["color"])
	add_child(name_lbl)

	# 描述
	var desc_lbl := Label.new()
	desc_lbl.text = offer["desc"]
	desc_lbl.position = Vector2(x + 90, y + 68)
	desc_lbl.add_theme_font_size_override("font_size", 20)
	desc_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	desc_lbl.size = Vector2(w - 100, 60)
	add_child(desc_lbl)

	# 价格
	var cost_bg := ColorRect.new()
	cost_bg.color = Color(1.0, 0.95, 0.2)
	cost_bg.size = Vector2(90, 38)
	cost_bg.position = Vector2(x + w - 110, y + h - 52)
	add_child(cost_bg)

	var cost_lbl := Label.new()
	cost_lbl.text = "💰 %d" % offer["cost"]
	cost_lbl.position = Vector2(x + w - 106, y + h - 48)
	cost_lbl.add_theme_font_size_override("font_size", 22)
	cost_lbl.add_theme_color_override("font_color", Color(0.1, 0.08, 0.12))
	add_child(cost_lbl)

	# 购买点击区
	var click := ColorRect.new()
	click.color = Color(0, 0, 0, 0)
	click.position = Vector2(x, y)
	click.size = Vector2(w, h)
	click.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(click)

	var cap_offer = offer
	var cap_click = click
	click.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_buy(cap_offer, cap_click)
	)

func _buy(offer: Dictionary, click_node: Node) -> void:
	if GameState.gold < offer["cost"]:
		_shake_gold_label()
		return
	GameState.gold -= offer["cost"]
	_gold_label.text = "💰  %d GOLD" % GameState.gold

	match offer["kind"]:
		"ball":
			# 加入库存
			var found := false
			for slot in GameState.ball_inventory:
				if slot["type"] == offer["ball_type"]:
					slot["count"] += 1
					found = true
					break
			if not found:
				GameState.ball_inventory.append({"type": offer["ball_type"], "count": 1})

	# 购买成功动画：卡片变暗
	var tw = create_tween()
	tw.tween_property(click_node, "color", Color(0, 0.8, 0.2, 0.25), 0.15)

func _shake_gold_label() -> void:
	var tw = create_tween()
	tw.tween_property(_gold_label, "position:x", _gold_label.position.x + 8, 0.05)
	tw.tween_property(_gold_label, "position:x", _gold_label.position.x - 8, 0.05)
	tw.tween_property(_gold_label, "position:x", _gold_label.position.x, 0.05)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.1))
	await get_tree().create_timer(0.3).timeout
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))

func _build_btn(label_text: String, pos: Vector2, color: Color, action: Callable) -> void:
	var bg := Polygon2D.new()
	bg.position = pos
	bg.polygon = PackedVector2Array([
		Vector2(0, 5), Vector2(395, 0),
		Vector2(390, 55), Vector2(5, 60)
	])
	bg.color = color
	add_child(bg)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.position = pos + Vector2(50, 12)
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	add_child(lbl)

	var area := ColorRect.new()
	area.position = pos
	area.size = Vector2(395, 60)
	area.color = Color(0, 0, 0, 0)
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			action.call()
	)
	add_child(area)

## 球预览绘图节点（inline）
func _make_ball_preview(col: Color) -> Node2D:
	var n := Node2D.new()
	# 用一个 CanvasItem 的 draw 来画
	var r := 24.0
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return n
