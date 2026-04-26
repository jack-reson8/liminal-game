extends Node2D

## 回合结算界面

var _final_score: int = 0
var _round_num: int = 1

func _ready() -> void:
	_final_score = GameState.score
	_round_num = GameState.round_num
	_build_ui()
	_animate_in()

func _build_ui() -> void:
	# 背景
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = Color(0.06, 0.04, 0.1)
	add_child(bg)

	if GameState.is_game_over:
		_build_game_over_ui()
	else:
		_build_victory_ui()

func _build_game_over_ui() -> void:
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(1280, 0),
		Vector2(1240, 90), Vector2(40, 100)
	])
	top.color = Color(1.0, 0.1, 0.2)
	add_child(top)

	var top_title := Label.new()
	top_title.text = "GAME OVER"
	top_title.position = Vector2(430, 20)
	top_title.add_theme_font_size_override("font_size", 64)
	top_title.add_theme_color_override("font_color", Color(0.1, 0.08, 0.12))
	add_child(top_title)

	var fail_lbl := Label.new()
	fail_lbl.text = "SCORE: %d\nTARGET: %d" % [_final_score, GameState.get_target_score()]
	fail_lbl.position = Vector2(380, 260)
	fail_lbl.add_theme_font_size_override("font_size", 64)
	fail_lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	add_child(fail_lbl)

	var msg := Label.new()
	msg.text = "YOU FAILED TO REACH THE TARGET."
	msg.position = Vector2(380, 430)
	msg.add_theme_font_size_override("font_size", 32)
	msg.add_theme_color_override("font_color", Color(1.0, 0.3, 0.4))
	add_child(msg)

	_build_btn("返回主界面", Vector2(440, 560), Color(0.0, 0.75, 0.85), "title")

func _build_victory_ui() -> void:
	# 顶部斜切黄条
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(1280, 0),
		Vector2(1240, 90), Vector2(40, 100)
	])
	top.color = Color(1.0, 0.95, 0.2)
	add_child(top)

	var top_title := Label.new()
	top_title.text = "ROUND  CLEAR"
	top_title.position = Vector2(380, 20)
	top_title.add_theme_font_size_override("font_size", 56)
	top_title.add_theme_color_override("font_color", Color(0.1, 0.08, 0.12))
	add_child(top_title)

	# 分数展示
	var score_shadow := Label.new()
	score_shadow.text = str(_final_score)
	score_shadow.position = Vector2(368, 198)
	score_shadow.add_theme_font_size_override("font_size", 120)
	score_shadow.add_theme_color_override("font_color", Color(0.1, 0.08, 0.12))
	add_child(score_shadow)

	var score_lbl := Label.new()
	score_lbl.name = "ScoreVal"
	score_lbl.text = "0"
	score_lbl.position = Vector2(360, 190)
	score_lbl.add_theme_font_size_override("font_size", 120)
	score_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
	add_child(score_lbl)

	# 计数动画
	var tw = create_tween()
	var counted := [0]
	tw.tween_method(func(v):
		score_lbl.text = str(int(v))
	, 0.0, float(_final_score), 1.2)

	var sub := Label.new()
	sub.text = "PTS"
	sub.position = Vector2(830, 270)
	sub.add_theme_font_size_override("font_size", 40)
	sub.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	add_child(sub)

	# 等级评价
	var rank: String = _get_rank(_final_score)
	var rank_lbl := Label.new()
	rank_lbl.text = rank
	rank_lbl.position = Vector2(440, 350)
	rank_lbl.add_theme_font_size_override("font_size", 64)
	rank_lbl.add_theme_color_override("font_color", Color(1.0, 0.2, 0.5))
	rank_lbl.add_theme_color_override("font_shadow_color", Color(0.1, 0.08, 0.12))
	rank_lbl.add_theme_constant_override("shadow_offset_x", 5)
	rank_lbl.add_theme_constant_override("shadow_offset_y", 5)
	add_child(rank_lbl)

	# 金币收益（得分 / 100）
	var gold_earn: int = max(1, _final_score / 100)
	GameState.earn_gold(gold_earn)
	var gold_lbl := Label.new()
	gold_lbl.text = "💰 +%d GOLD" % gold_earn
	gold_lbl.position = Vector2(460, 490)
	gold_lbl.add_theme_font_size_override("font_size", 30)
	gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
	add_child(gold_lbl)

	# 按钮区
	_build_btn("进商店", Vector2(200, 570), Color(1.0, 0.25, 0.55), "shop")
	_build_btn("返回主界面", Vector2(680, 570), Color(0.0, 0.75, 0.85), "title")

func _build_btn(label_text: String, pos: Vector2, color: Color, action: String) -> void:
	var btn := Polygon2D.new()
	btn.position = pos
	btn.polygon = PackedVector2Array([
		Vector2(0, 5), Vector2(370, 0),
		Vector2(365, 58), Vector2(5, 62)
	])
	btn.color = color
	add_child(btn)

	var border := Line2D.new()
	border.position = pos
	border.points = btn.polygon
	border.closed = true
	border.width = 5.0
	border.default_color = Color(0.1, 0.08, 0.12)
	add_child(border)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.position = pos + Vector2(60, 10)
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	add_child(lbl)

	# 点击区域
	var area := ColorRect.new()
	area.position = pos
	area.size = Vector2(370, 62)
	area.color = Color(0, 0, 0, 0)
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			match action:
				"shop":
					SceneManager.go_to("res://scenes/Shop.tscn")
				"title":
					GameState.ante = 1
					GameState.blind_idx = 0
					GameState.round_num = 1
					GameState.gold = 4
					GameState.ball_inventory = [{"type": GameState.BallType.NORMAL, "count": 5}]
					GameState.relics.clear()
					GameState.reset_round()
					SceneManager.go_to("res://scenes/TitleScreen.tscn")
	)
	add_child(area)

func _animate_in() -> void:
	modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.5)

func _get_rank(score: int) -> String:
	if score >= 5000: return "★ S  LEGENDARY"
	if score >= 2000: return "A  EXCELLENT"
	if score >= 800:  return "B  GREAT"
	if score >= 300:  return "C  GOOD"
	return "D  KEEP TRYING"
