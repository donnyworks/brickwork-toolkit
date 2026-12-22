extends FPSC_Activatable
class_name FPSC_VisibilityChangeActivatableUnassuming

@export var node_a : Node

@export var node_b : Node

@export var toggle_back := false

func _ready():
	if node_a != null: node_a.visible = true
	if node_b != null: node_b.visible = false

func on_enter(_body:Node3D):
	if node_a != null: node_a.visible = false
	if node_b != null: node_b.visible = true

func on_exit(_body:Node3D):
	if not toggle_back: return
	if node_a != null: node_a.visible = true
	if node_b != null: node_b.visible = false
