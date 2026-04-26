extends Node2D

@export var pin_scene: PackedScene
@export var columns: int = 9
@export var rows: int = 14
@export var spacing_x: float = 120.0
@export var spacing_y: float = 46.0
@export var offset_x_odd: float = 60.0

func _ready() -> void:
	_generate_grid()

func _generate_grid() -> void:
	for row in range(rows):
		var cols = columns if row % 2 == 0 else columns - 1
		var row_offset = offset_x_odd if row % 2 == 1 else 0.0
		for col in range(cols):
			var pin = pin_scene.instantiate()
			pin.position = Vector2(
				row_offset + col * spacing_x,
				row * spacing_y
			)
			add_child(pin)
