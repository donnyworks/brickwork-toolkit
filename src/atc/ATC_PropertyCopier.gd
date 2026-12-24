extends Node
class_name ATC_PropertyCopier

@export var origin_node : Node
@export var target_property : StringName
@export var target_node : Node

func _process(delta: float) -> void:
	target_node.set(target_property,origin_node.get(target_property))
