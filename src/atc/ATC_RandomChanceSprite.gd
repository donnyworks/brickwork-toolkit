extends Sprite3D
class_name ATC_RandomChanceSprite

@export var chance = 128

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	visible = randi_range(0,chance) == 0
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
