extends Area2D

@export var realm_index: int = 0
@export var realm_name: String = "尘世"

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body is RigidBody2D and body.has_method("enter_realm"):
		body.enter_realm(realm_index)
