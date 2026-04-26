extends Node

signal realm_collapsed

## ─── 状态机 ────────────────────────────────────────────
enum State { LAUNCHING, BALL_ACTIVE, SLOT_SPINNING, ROUND_OVER }

var state: State = State.LAUNCHING
var _balls_in_flight: int = 0

## ─── HUD 节点引用 ──────────────────────────────────────
@onready var score_label:    Label     = get_node("/root/Main/HUD/ScoreLabel")
@onready var ball_counter:   Label     = get_node("/root/Main/HUD/BallCounter")
@onready var progress_bar:   ColorRect = get_node("/root/Main/HUD/ProgressBar")
@onready var target_label:   Label     = get_node("/root/Main/HUD/TargetLabel")
@onready var gold_label:     Label     = get_node("/root/Main/HUD/GoldLabel")
@onready var mult_label:     Label     = get_node("/root/Main/HUD/MultLabel")
@onready var round_label:    Label     = get_node("/root/Main/HUD/RoundLabel")
@onready var slot_popup              = get_node_or_null("/root/Main/SlotPopup")

const PROGRESS_W: float = 400.0   # ProgressBar 最大宽度 (840-440)

const BALLS_PER_BLIND: int = 5   # 每个 Blind 补充的普通球

func _ready() -> void:
	GameState.reset_round()
	_replenish_balls()
	if slot_popup and slot_popup.has_signal("spin_complete"):
		slot_popup.spin_complete.connect(_on_slot_reward)
	_refresh_hud()

## ─── 球管理 ────────────────────────────────────────────
func on_ball_launched() -> void:
	_balls_in_flight += 1
	state = State.BALL_ACTIVE
	_refresh_hud()

func on_ball_settled() -> void:
	_balls_in_flight = max(0, _balls_in_flight - 1)
	var balls_left: int = GameState.total_balls_remaining()
	if _balls_in_flight == 0 and balls_left <= 0:
		_end_round()
	elif _balls_in_flight == 0:
		state = State.LAUNCHING
	_refresh_hud()

## ─── 分数 ──────────────────────────────────────────────
## SlotRow.commit_ball_score 应用后调用，或柱子直接加分时用
func add_score(value: int) -> void:
	GameState.score += value
	_refresh_score()
	_show_popup_text(value)

func _refresh_score() -> void:
	if score_label:
		score_label.text = str(GameState.score)
	_update_progress_bar()
	if mult_label:
		mult_label.text = "×%.1f" % GameState.ball_mult

## 实时 Chips 显示（柱子命中时调用）
func refresh_live_chips() -> void:
	if mult_label:
		mult_label.text = "×%.1f" % GameState.ball_mult
	if score_label:
		score_label.text = "%d" % GameState.score

## ─── 全局 HUD 刷新 ──────────────────────────────────────
func _refresh_hud() -> void:
	if score_label:   score_label.text  = str(GameState.score)
	if round_label:   round_label.text  = "A%d · %s" % [GameState.ante, GameState.blind_name()]
	if gold_label:    gold_label.text   = "💰 %d" % GameState.gold
	if target_label:  target_label.text = "TARGET: %d" % GameState.get_target_score()
	if mult_label:    mult_label.text   = "×%.1f" % GameState.ball_mult
	_refresh_ball_counter()
	_update_progress_bar()

func _refresh_ball_counter() -> void:
	var total: int = GameState.total_balls_remaining()
	if ball_counter:
		ball_counter.text = "● ".repeat(max(total, 0)).strip_edges()

func _update_progress_bar() -> void:
	if not progress_bar: return
	var target: float = float(GameState.get_target_score())
	var pct: float = clampf(float(GameState.score) / target, 0.0, 1.0)
	var new_w: float = PROGRESS_W * pct
	# 颜色随进度变化：绿→黄→红（反向压力感）
	var col := Color(0.0, 0.85, 0.65)
	if pct > 0.7: col = Color(1.0, 0.85, 0.1)
	if pct >= 1.0: col = Color(0.2, 1.0, 0.4)
	progress_bar.size = Vector2(new_w, progress_bar.size.y)
	progress_bar.color = col

## ─── 补球 ────────────────────────────────────────
func _replenish_balls() -> void:
	# 找到库存中的普通球 slot
	var found := false
	for slot in GameState.ball_inventory:
		if slot["type"] == GameState.BallType.NORMAL:
			slot["count"] = max(slot["count"], BALLS_PER_BLIND)
			found = true
			break
	if not found:
		GameState.ball_inventory.insert(0, {"type": GameState.BallType.NORMAL, "count": BALLS_PER_BLIND})

## ─── 结局 ────────────────────────────────────────
func _end_round() -> void:
	if state == State.ROUND_OVER: return
	state = State.ROUND_OVER
	if GameState.score < GameState.get_target_score():
		GameState.is_game_over = true
		SceneManager.go_to("res://scenes/ResultScreen.tscn")
		return
	# 通关奖励：基础 3 金币 + 每个 Ante 额外 1 金币
	var gold_earn: int = 3 + (GameState.ante - 1)
	GameState.earn_gold(gold_earn)
	if slot_popup and slot_popup.has_method("show_popup"):
		slot_popup.show_popup()
	else:
		await get_tree().create_timer(1.2).timeout
		SceneManager.go_to("res://scenes/ResultScreen.tscn")

func _on_slot_reward(reward: Dictionary) -> void:
	GameState.apply_slot_reward(reward)
	if state != State.ROUND_OVER:
		state = State.LAUNCHING
	_refresh_hud()

## ─── 浮动得分 ──────────────────────────────────────────
func _show_popup_text(value: int) -> void:
	if value <= 0: return
	var lbl := Label.new()
	lbl.text = "+%d" % value
	lbl.add_theme_font_size_override("font_size", 40)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
	lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.10))
	lbl.add_theme_constant_override("shadow_offset_x", 3)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.position = Vector2(randf_range(360, 860), 580)
	get_tree().root.get_node("Main").add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 90, 0.65)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.65)
	tw.tween_callback(lbl.queue_free)

## ─── 相机震动（供 Ball.gd 调用） ───────────────────────
func shake_camera() -> void:
	var main = get_node_or_null("/root/Main")
	if main and main.has_method("shake_camera"):
		main.shake_camera()
