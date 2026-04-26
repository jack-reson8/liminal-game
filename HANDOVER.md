# LIMINAL 界穿 — 开发者交接文档

> 引擎：Godot 4.6 · 分辨率：1280×720 · 渲染：GL Compatibility (移动端兼容)
> 本文件供后续开发者全面接管项目使用，请完整阅读后再开始开发。

---

## 1. 项目概述

**界穿 LIMINAL** 是一款 Pachinko（弹珠台）+ Roguelite 构筑游戏。

- 玩家从顶部发射小球，小球下落时碰撞各种柱子积累 **Chips** 和 **Mult**
- 球落入底部槽位后触发 `Chips × Mult × 槽倍率` 结算得分
- 每局（Blind）有目标分数，未达标 → Game Over；达标 → 进商店 → 下一个 Blind
- 核心灵感：**Balatro**（扑克 Roguelite）的得分公式 + **Peggle/Pachinko** 的物理玩法

---

## 2. 目录结构

```
vibe-game-jam/
├── project.godot          # Godot 项目文件
├── HANDOVER.md            # 本文件
├── scenes/
│   ├── Main.tscn          # 主游戏场景（含 HUD、Field、SlotRow、Launcher）
│   ├── Ball.tscn          # 小球场景
│   ├── Pin.tscn           # 柱子场景
│   ├── Shop.tscn          # 商店场景
│   ├── ResultScreen.tscn  # 结算界面
│   ├── TitleScreen.tscn   # 标题界面
│   └── SlotPopup.tscn     # 老虎机弹出（次级结算，可选）
├── scripts/
│   ├── GameState.gd       # ★ Autoload 单例：所有跨场景状态
│   ├── SceneManager.gd    # Autoload：场景切换
│   ├── GameManager.gd     # Main.tscn 的主控制器
│   ├── Ball.gd            # 小球物理 + per-ball Chips/Mult
│   ├── Pin.gd             # 柱子命中逻辑
│   ├── SlotRow.gd         # 底部槽位行（物理隔板 + 随机倍率）
│   ├── Launcher.gd        # 发射器 + 瞄准线
│   ├── Main.gd            # 场地搭建 + 球选择器 HUD
│   ├── Shop.gd            # 商店界面
│   ├── ResultScreen.gd    # 结算界面
│   └── SlotPopup.gd       # 老虎机弹窗（目前作为通关奖励）
└── assets/
    └── shaders/           # 波普风着色器
```

---

## 3. Autoload 单例说明

### 3.1 `GameState.gd`
**所有跨场景状态都在这里。** 关键变量：

| 变量 | 类型 | 说明 |
|------|------|------|
| `ante` | int | 当前 Ante（1-8） |
| `blind_idx` | int | 当前 Blind（0=Small, 1=Big, 2=Boss） |
| `score` | int | 本 Blind 累计分数 |
| `gold` | int | 金币（跨 Blind 保留） |
| `ball_inventory` | Array | `[{"type": BallType, "count": int}]` |
| `relics` | Array | 已装备遗物，最多 5 个 |

**关键函数：**
- `get_target_score()` → 当前 Blind 目标分数
- `commit_ball_score(chips, bmult, slot_mult)` → Chips × Mult × 槽倍率结算，加入 score
- `advance_blind()` → 推进到下一个 Blind（Boss Blind 后进入下一 Ante）
- `reset_round()` → 重置当前 Blind 状态（score、extra_balls 等）
- `pick_weighted_pin_type()` → 按权重随机生成柱子类型

### 3.2 `SceneManager.gd`
```gdscript
SceneManager.go_to("res://scenes/Shop.tscn")
```

---

## 4. 核心得分公式（Balatro 风格）

```
每球得分 = ball_chips × ball_mult × slot_multiplier
```

- **ball_chips**：存在 `Ball` 节点上，打中普通柱 +10、+分柱 +60、弹射柱 +15、炸弹柱 +30
- **ball_mult**：存在 `Ball` 节点上，打中 ×倍柱每次 +1.0（从 1.0 起叠加）
- **slot_multiplier**：底部槽位的倍率（×1、×2、×3、×5、×10、×20、TRAP=0）
- 多球同时飞行时各自独立结算，互不干扰

**平衡参考（Ante 1）：**
- 一球平均打中 6-8 根柱子 → ~150 chips，~2.0 mult
- 平均槽位倍率 ~3.0（含 TRAP 概率）
- 单球期望得分：150 × 2.0 × 3.0 = 900
- 5 球期望总分：~4,500
- Ante 1 Small Blind 目标：3,000（较轻松）
- Ante 1 Big Blind 目标：6,000（需较好运气）
- Ante 1 Boss Blind 目标：10,500（需商店加成）

---

## 5. Ante / Blind 体系

```
ANTE_BASE = [3000, 8000, 20000, 50000, 120000, 300000, 800000, 2000000]
BLIND_MULTS = [1.0, 2.0, 3.5]  # Small / Big / Boss
```

**游戏流程：**
```
[标题] → Main（A1 Small Blind）
   ↓ 球用完 + 达标
[商店] → Main（A1 Big Blind）
   ↓ 球用完 + 达标
[商店] → Main（A1 Boss Blind）
   ↓ 球用完 + 达标 + advance_blind → ante=2
[商店] → Main（A2 Small Blind）... 以此类推到 A8 Boss
```

**每个 Blind 开始时补充：**
- 普通球补至 5 个（`BALLS_PER_BLIND = 5`，在 `GameManager._replenish_balls()` 里）

**通关奖励金币：** `3 + (ante - 1)` 金币

---

## 6. 球类型（BallType）

| 类型 | 效果 | 商店价格 |
|------|------|----------|
| NORMAL | 标准，无特殊效果 | 免费（每局补充） |
| BOMB | 碰柱时爆炸，AOE +30 chips | 4G |
| SPLIT | 首次碰柱一分为二（生成 2 个 NORMAL 子球） | 5G |
| GOLDEN | `get_score_multiplier()` 返回 3.0，最终分×3 | 8G |
| GHOST | 穿透柱子（不触发 on_hit），`get_score_multiplier()` 返回 2.0 | 6G |

---

## 7. 柱子类型（PinType）

| 类型 | 效果（写入 ball.ball_chips/mult） | 权重 |
|------|----------------------------------|------|
| NORMAL | +10 chips | 50 |
| SCORE | +60 chips（+分柱） | 20 |
| MULT | +1.0 mult（×倍柱） | 15 |
| BOUNCE | +15 chips + 向上冲量 | 12 |
| BOMB | +30 chips + 爆炸周围柱子 | 8 |

---

## 8. 底部槽行（SlotRow）

- 22 个槽位，每槽 ≈52px 宽（约 2 球直径），有物理隔板（StaticBody2D）
- 每局开始 `_generate_slots()` 随机重排倍率（权重池）
- 保证至少 1 个 ×10 或 ×20 高倍槽
- 倍率池：TRAP(0)×2, ×1×7, ×2×6, ×3×4, ×5×3, ×10×2, ×20×1

---

## 9. 商店（Shop）

当前商店只卖球（4 种随机 BallType）。

**待实现：遗物（Relics/Jokers）系统**
- 遗物是全局被动效果，存在 `GameState.relics[]`，最多 5 个
- 遗物 dict 结构：`{"name", "desc", "cost", "on_commit": Callable}`
- `on_commit` 在 `commit_ball_score()` 内触发，可修改得分逻辑

**遗物设计草案（未实现）：**

| 遗物名 | 效果 |
|--------|------|
| 炸弹专家 | 每次 BOMB 柱爆炸，额外 +50 chips |
| 乘法狂人 | 最终 Mult 翻倍 |
| 黄金触感 | GOLDEN 球额外×2 |
| 槽位读心 | ×10+ 槽命中时再摸 1 分 |
| 铁壁 | 每局第 1 个 TRAP 不生效 |

---

## 10. HUD 布局（Main.tscn）

```
y=0  ┌──────────────────────────────────────────┐
     │ A1·Small Blind   [当前分数]   💰 Gold     │  h=80
     │ ●●●●●           [====进度===] MULT×2.0    │
y=80 ├──────────────────────────────────────────┤
     │                                           │
     │              场地 (Field)                 │  h=568
     │               柱子 (Pins)                 │
     │                                           │
y=648├──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┤
     │×1│×3│×2│TRAP│×5│×1│×10│×2│×3│×1│×2│×20│  h=72 (SlotRow)
y=720└──┴──┴──┴──┴──┴──┴──┴──┴──┴──┴──┴──┴──┴──┘
```

**节点引用路径（GameManager 通过 @onready 获取）：**
- `/root/Main/HUD/ScoreLabel`
- `/root/Main/HUD/BallCounter`
- `/root/Main/HUD/ProgressBar`
- `/root/Main/HUD/TargetLabel`
- `/root/Main/HUD/GoldLabel`
- `/root/Main/HUD/MultLabel`
- `/root/Main/HUD/RoundLabel`

---

## 11. 已知问题 / 技术债

| 问题 | 位置 | 优先级 |
|------|------|--------|
| SlotPopup（老虎机）仍存在但与新 SlotRow 逻辑冲突，需决定保留还是移除 | `SlotPopup.gd` | 中 |
| `refresh_live_chips()` 仅更新 Mult 显示，Chips 没有实时显示 | `GameManager.gd:59` | 低 |
| `_make_ball_preview()` 在 Shop 里返回空节点，球预览不显示 | `Shop.gd:241` | 低 |
| 球出界（x<-100 或 x>1380）时直接 queue_free，没有结算得分 | `Ball.gd:160` | 高 |
| Boss Blind 没有特殊 debuff（Balatro 风格的限制机制） | 未实现 | 中 |

---

## 12. 待完成功能（优先级排序）

### 🔴 高优先级
1. **球出界修复**：Ball 出界时（x 越界，非落入 SlotRow）应走 `on_ball_settled()` + 结算 0 分
2. **遗物系统**：在 Shop 里加入遗物卡牌，实现 `on_commit` 钩子链
3. **Boss Blind debuff**：随机抽取一个限制（如"所有 ×Mult 柱子隐藏"/"球速加倍"等）

### 🟡 中优先级
4. **5界视觉**：场地按 5 段实现不同配色（水墨/水彩/霓虹/赛璐璐/线稿），当前只有色块
5. **音效**：碰柱声（pitch 随 Mult 升高）、入槽声（高倍槽特效）、购买声
6. **ResultScreen 优化**：显示本局最高 Mult、最大单球得分

### 🟢 低优先级
7. **更多柱子类型**：玻璃柱（命中后碎裂再生）、黑洞柱（吸引附近球）
8. **更多球类型**：套娃球（落槽后弹出子球）、磁力球（吸附柱子）
9. **排行榜/成就系统**

---

## 13. 运行方式

1. 安装 Godot 4.6
2. 打开 `vibe-game-jam/` 文件夹（`project.godot`）
3. F5 运行，主场景为 `Main.tscn`（或 `TitleScreen.tscn` 作为入口）

**Autoload 配置（project.godot 里已配置）：**
- `GameState` → `res://scripts/GameState.gd`
- `SceneManager` → `res://scripts/SceneManager.gd`

---

## 14. 代码规范

- GDScript 4，严格类型注解（`var x: int = 0`，不使用无类型 `:=` 读取 Dictionary 值）
- 所有 Array 从 Dictionary 读取必须显式类型：`var obj: Object = dict["key"]`
- `_` 前缀表示私有函数/变量
- 信号命名：`snake_case`，函数命名：`_on_signal_name`

---

## 15. 开发团队 / 联系

- **项目发起**：Jack（Game Jam 组织者）
- **引擎**：Godot 4.6
- **开发周期**：7-10 天 Game Jam
- **风格参考**：Balatro（得分机制）、Peggle（弹珠物理）、波普艺术（视觉）

---

*最后更新：2026-04-26*
