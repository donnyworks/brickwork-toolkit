extends FPSC_Activatable
class_name FPSC_ImpulseDamageActivatable

@export var damage_delt : float = 0.0

@export var kill_rigidibodies := false

func on_enter(_body:Node3D):
	if "health" in _body:
		_body.health -= damage_delt
	if kill_rigidibodies and _body is RigidBody3D and (owner_world.name == "SV_Level" if not owner_world == null else not BWTK_Coordinator.is_client):
		BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_FREE_SCENE_NODE,_body.get_path())
		#FPSC_MultiplayerFramework.cached_entities.erase(_body)
		_body.queue_free()
