extends FPSC_ServerTrigger
class_name FPSC_TriggerChangelevel

@export var other_level : PackedScene

@export var entrance_number := 0 ## Determines which entrance the player will start at in the next level.
@export var transfer_playerstate := false

func on_enter(body:Node3D):
	if body is FPSC_Player:
		FPSC_LevelManager.entrance_number = entrance_number
		if not transfer_playerstate:
			FPSC_LevelManager.ChangeLevel(other_level.resource_path)
		else:
			#OS.alert("Unimplemented transfer_playerstate mode in FPSC_TriggerChangelevel","MSTK - Reality Check Failed")
			#print("Masonry Toolkit - Reality Check Failed")
			#print("Fake error text:")
			#print("Unimplemented transfer_playerstate mode in FPSC_TriggerChangelevel")
			#print("Response:")
			#print("Don't care, using generic ChangeLevel")
			FPSC_LevelManager.PlayerRelPos = body.global_position - global_position
			FPSC_LevelManager.PlayerRelRot = body.global_rotation - global_rotation
			FPSC_LevelManager.PlayerHeldProp = body.host_object.duplicate() if body.host_object != null else null
			FPSC_LevelManager.PlayerPocketProp = body.pocket_object.duplicate() if body.pocket_object != null else null
			FPSC_LevelManager.ChangeLevel(other_level.resource_path)
