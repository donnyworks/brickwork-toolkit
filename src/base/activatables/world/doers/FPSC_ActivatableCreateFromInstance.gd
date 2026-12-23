extends FPSC_Activatable
class_name FPSC_InstanceActivatable

@export var instance : Node3D

@export var instantiation_position : Marker3D

@export var preserve_original := true

@export var destroy_preexisting := false ## Destroy the one that already exists

@export var follow_position_rotation := false ## Set the instances' rotation to the rotation of the instantation marker

@export var maximum_amount_allowed := 1

@onready var inst

static var instance_id = 0

var just_spawned_node = false

var new_insts : Array[Node3D]

func FPSC_GetMPState():
	var arr = [just_spawned_node]
	just_spawned_node = false
	return arr

func FPSC_ApplyMPState(state):
	if state[0]:
		on_enter(Node3D.new())

func _ready():
	if instance == null:
		queue_free()
		return
	BWTK_Coordinator.BroadcastMessageToClients(BWTK_CoordinatorCore.BMSG_FREE_SCENE_NODE,instance.get_path())
	inst = instance.duplicate()
	if not preserve_original: instance.queue_free() # We fucking kill the original for existing

func on_enter(_body:Node3D):
	if not _body.is_inside_tree():
		push_warning("ATTEMPTED TO INTERACT WITH NULLFIIED OBJECT: UH, NO.")
		return
	print("($m) CONTACT COLLISION WITH $e FROM WORLD $w".replace("$m","CLIENT" if BWTK_Coordinator.is_client or BWTK_Coordinator.get_node_or_null("C_World") != null else "SERVER").replace("$e",_body.name).replace("$w",_body.get_parent().name))
	if BWTK_Coordinator.is_client or _body.get_parent().name == "C_Level":
		print("THIS OBJECT CANNOT EXIST CLIENT-SIDE!")
		return # We cannot. Just can't.
	#if new_inst != null and destroy_preexisting: new_inst.queue_free()
	print(len(new_insts))
	if len(new_insts) >= maximum_amount_allowed and destroy_preexisting:
		if is_instance_valid(new_insts[0]):
			BWTK_Coordinator.BroadcastMessageToClients(BWTK_CoordinatorCore.BMSG_FREE_SCENE_NODE,new_insts[0].get_path())
			new_insts[0].queue_free()
		new_insts.remove_at(0)
	var new_inst = inst.duplicate()
	#get_tree().current_scene.add_child(new_inst)
	# get_tree().current_scene.add_child doesn't work here because current_scene is the game launcher
	if BWTK_Coordinator.SV_targetMap != "": # targetMap != "", get SV_Level
		BWTK_Coordinator.get_node("SV_Level").add_child(new_inst) # adds it to replication list
	new_inst.name = inst.name + str(instance_id)
	instance_id += 1
	new_inst.global_position = instantiation_position.global_position
	print("rot is ",instantiation_position.global_rotation)
	if follow_position_rotation: new_inst.global_rotation = instantiation_position.global_rotation
	new_insts.append(new_inst)
	if new_inst.has_method("FPSC_GetMPState") or new_inst is RigidBody3D:
		FPSC_LevelManager.set_owner_recursive(new_inst,new_inst)
		var ps = PackedScene.new()
		ps.pack(new_inst)
		BWTK_Coordinator.BroadcastMessageToClients(BWTK_CoordinatorCore.BMSG_SEND_PACKED_NODE,[var_to_bytes_with_objects(ps),new_inst.get_path()])
	just_spawned_node = true
