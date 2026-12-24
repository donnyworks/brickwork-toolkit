extends FPSC_Activatable
class_name ATC_ActivatableCloseGame

func on_enter(node:Node3D):
	if node is FPSC_Player:
		get_tree().quit()
