extends Node

## ─── 球类型枚举 ────────────────────────────────────────
enum BallType { NORMAL, BOMB, SPLIT, GOLDEN, GHOST }

const BALL_INFO := {
	BallType.NORMAL: {
		"name": "普通球",  "desc": "标准弹射，稳定得分",
		"color": Color(1.0, 0.95, 0.2),
		"rim":   Color(0.8, 0.6, 0.0),
		"cost": 0,
	},
	BallType.BOMB: {
		"name": "爆炸球",  "desc": "碰到柱子时爆炸，伤及周围",
		"color": Color(1.0, 0.25, 0.1),
		"rim":   Color(0.6, 0.0, 0.0),
		"cost": 4,
	},
	BallType.SPLIT: {
		"name": "裂变球",  "desc": "首次碰柱后一分为二",
		"color": Color(0.3, 1.0, 0.4),
		"rim":   Color(0.0, 0.5, 0.1),
		"cost": 5,
	},
	BallType.GOLDEN: {
		"name": "黄金球",  "desc": "所有得分 ×3",
		"color": Color(1.0, 0.85, 0.0),
		"rim":   Color(0.7, 0.45, 0.0),
		"cost": 8,
	},
	BallType.GHOST: {
		"name": "幽灵球",  "desc": "穿透柱子，槽位得分 ×2",
		"color": Color(0.7, 0.7, 1.0),
		"rim":   Color(0.3, 0.3, 0.8),
		"cost": 6,
	},
}

## ─── 柱子类型枚举 ──────────────────────────────────────
enum PinType { NORMAL, SCORE, MULT, BOMB, BOUNCE }

const PIN_INFO := {
	PinType.NORMAL: {
		"name": "普通柱", "color": Color(0.85, 0.82, 0.78),
		"rim": Color(0.5, 0.45, 0.4), "weight": 50,
	},
	PinType.SCORE: {
		"name": "+分柱",  "color": Color(0.2, 0.9, 0.4),
		"rim": Color(0.0, 0.5, 0.1), "weight": 20,
	},
	PinType.MULT: {
		"name": "×倍柱",  "color": Color(1.0, 0.95, 0.2),
		"rim": Color(0.7, 0.5, 0.0), "weight": 15,
	},
	PinType.BOMB: {
		"name": "爆炸柱", "color": Color(1.0, 0.25, 0.1),
		"rim": Color(0.6, 0.0, 0.0), "weight": 8,
	},
	PinType.BOUNCE: {
		"name": "弹射柱", "color": Color(0.3, 0.7, 1.0),
		"rim": Color(0.0, 0.3, 0.7), "weight": 12,
	},
}

## ════════════════════════════════════════════════════
##  BALATRO-STYLE 核心状态
##  Score = Chips × Mult  (每球独立结算)
## ════════════════════════════════════════════════════

## ─── Ante / Blind 定义 ─────────────────────────────
## 对标 Balatro 的 Ante 体系：
##   每个 Ante 包含 3 个 Blind（小盲/大盲/Boss盲）
##   通过 Boss盲 后进入下一 Ante，商店在每个盲注后开放
const BLIND_NAMES  := ["Small Blind", "Big Blind", "⚡ Boss Blind"]
const BLIND_MULTS  := [1.0, 2.0, 3.5]    # Small / Big / Boss 目标倍率
const ANTE_BASE    := [3000, 8000, 20000, 50000, 120000, 300000, 800000, 2000000]

## ─── 跨局持久状态 ──────────────────────────────────
var ante: int        = 1    # 当前 Ante (1-8)
var blind_idx: int   = 0    # 当前 Blind (0=Small 1=Big 2=Boss)
var round_num: int   = 1    # 兼容旧接口，等同于 ante
var gold: int        = 4    # 起始金币（参考 Balatro 的 $4）
var is_game_over: bool = false
var ball_inventory: Array = []   # [{"type": BallType, "count": int}]
var extra_balls: int = 0
var active_ball_idx: int = 0
var relics: Array = []       # 已装备遗物 [Relic dict]，最多 5 个

## ─── 回合内状态（每个 Blind 重置）────────────────────
var score: int    = 0    # 当前 Blind 总分

## ─── 目标分数计算 ──────────────────────────────────
func get_target_score() -> int:
	var base: int = ANTE_BASE[clampi(ante - 1, 0, ANTE_BASE.size() - 1)]
	var bm: float = BLIND_MULTS[clampi(blind_idx, 0, 2)]
	return int(base * bm)

func blind_name() -> String:
	return BLIND_NAMES[clampi(blind_idx, 0, 2)]

## ─── 推进 Blind/Ante ────────────────────────────────
func advance_blind() -> void:
	blind_idx += 1
	if blind_idx > 2:
		blind_idx = 0
		ante = min(ante + 1, 8)
	round_num = ante

## ─── 每个 Blind 开始时重置 ───────────────────────────
func reset_round() -> void:
	score = 0
	extra_balls = 0
	active_ball_idx = 0
	is_game_over = false
	round_num = ante

## ─── 单球得分结算（Chips × Mult × 槽位倍率）─────
## chips/mult 来自 Ball 节点，slot_mult 来自 SlotRow
func commit_ball_score(chips: int, bmult: float, slot_mult: float) -> int:
	# 遗物 on_commit 钉子（内联 relic dict 可修改 chips/bmult）
	for relic in relics:
		if relic.has("on_commit"):
			relic["on_commit"].call(self)
	
	var final_score: int = int(chips * bmult * slot_mult)
	score += final_score
	return final_score

## ─── 球管理 ────────────────────────────────────────
func get_active_ball_type() -> int:
	if ball_inventory.is_empty(): return BallType.NORMAL
	var slot = ball_inventory[active_ball_idx % ball_inventory.size()]
	return slot["type"]

func consume_ball() -> void:
	if ball_inventory.is_empty(): return
	var idx: int = active_ball_idx % ball_inventory.size()
	ball_inventory[idx]["count"] -= 1
	if ball_inventory[idx]["count"] <= 0:
		ball_inventory.remove_at(idx)
		active_ball_idx = 0

func total_balls_remaining() -> int:
	var total: int = 0
	for slot in ball_inventory:
		total += int(slot["count"])
	return total + extra_balls

## ─── 金币 ──────────────────────────────────────────
func earn_gold(amount: int) -> void:
	gold += amount

## ─── 旧接口兼容（SlotPopup 可能还在用）────────────────
func apply_slot_reward(reward: Dictionary) -> void:
	match reward.get("type", ""):
		"extra_balls": extra_balls += int(reward["value"])
		"gold":        gold += int(reward["value"])

## ─── 柱子类型权重随机 ──────────────────────────────
func pick_weighted_pin_type() -> int:
	var total: int = 0
	for info in PIN_INFO.values(): total += int(info["weight"])
	var roll: int = randi() % total
	var cum: int  = 0
	for t in PIN_INFO:
		cum += int(PIN_INFO[t]["weight"])
		if roll < cum: return t
	return PinType.NORMAL
