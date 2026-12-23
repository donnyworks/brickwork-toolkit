extends FPSC_ServerTrigger
class_name FPSC_TriggerDestroyPortals

func on_enter(body:Node3D):
	if body is FPSC_Player:
		if body.currentWeapon is FPSC_WeaponPortalgun:
			var cw : FPSC_WeaponPortalgun = body.currentWeapon
			if cw.current_portal1 != null:
				BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_FREE_SCENE_NODE,cw.current_portal1.get_path())
				cw.current_portal1.queue_free()
				cw.current_portal1 = null
			if cw.current_portal2 != null:
				BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_FREE_SCENE_NODE,cw.current_portal2.get_path())
				cw.current_portal2.queue_free()
				cw.current_portal2 = null
