extends CanvasLayer

@onready var boundary_flash: ColorRect = $BoundaryFlash
@onready var collapse_overlay: ColorRect = $CollapseOverlay
@onready var grain_overlay: ColorRect = $GrainOverlay

# Shader 材质需在 Inspector 中分配
func _ready() -> void:
	boundary_flash.modulate.a = 0.0
	collapse_overlay.modulate.a = 0.0

	var gm = get_node_or_null("/root/Main/GameManager")
	if gm:
		gm.realm_collapsed.connect(_play_realm_collapse)
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node is RigidBody2D and node.has_signal("boundary_crossed"):
		node.boundary_crossed.connect(_play_boundary_flash)

func _play_boundary_flash(from_realm: int, to_realm: int) -> void:
	var tween = create_tween()
	tween.tween_property(boundary_flash, "modulate:a", 0.6, 0.05)
	tween.tween_property(boundary_flash, "modulate:a", 0.0, 0.15)
	# 根据目标界设置 flash 颜色
	boundary_flash.color = _realm_flash_color(to_realm)

func _play_realm_collapse() -> void:
	var tween = create_tween()
	tween.tween_property(collapse_overlay, "modulate:a", 1.0, 0.1)
	tween.tween_interval(0.3)
	tween.tween_property(collapse_overlay, "modulate:a", 0.0, 1.5)

func _realm_flash_color(realm: int) -> Color:
	match realm:
		0: return Color(1.0, 0.8, 0.4)   # 尘世 琥珀
		1: return Color(0.8, 0.5, 1.0)   # 幻境 紫粉
		2: return Color(0.2, 0.9, 1.0)   # 深渊 青
		3: return Color(1.0, 0.3, 0.1)   # 炽界 炽橙
		4: return Color(1.0, 1.0, 1.0)   # 虚空 纯白
	return Color.WHITE
