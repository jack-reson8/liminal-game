extends Node

## 全局场景管理器（Autoload）
## 负责带转场动画的场景切换

signal transition_finished

var _overlay: ColorRect
var _transitioning: bool = false

func _ready() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.05, 0.05, 0.05, 0.0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 100
	var canvas = CanvasLayer.new()
	canvas.layer = 100
	canvas.add_child(_overlay)
	add_child(canvas)

func go_to(path: String, fade_duration: float = 0.35) -> void:
	if _transitioning:
		return
	_transitioning = true
	_overlay.size = get_viewport().get_visible_rect().size
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw = create_tween()
	tw.tween_property(_overlay, "color:a", 1.0, fade_duration)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	_overlay.size = get_viewport().get_visible_rect().size
	var tw2 = create_tween()
	tw2.tween_property(_overlay, "color:a", 0.0, fade_duration)
	await tw2.finished
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transitioning = false
	emit_signal("transition_finished")
