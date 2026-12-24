extends FPSC_Activatable
class_name ATC_PackMountActivatable
# Mounts a game pack

@export var target_pck = "" # e.g. res://CH1PT_ASSETS.pck
@export var override_ch2pt_files = false
@export_group("Changelevel Options")
@export var target_level = ""

func on_enter(_body:Node3D):
	var ok = ProjectSettings.load_resource_pack(target_pck,override_ch2pt_files) # you can't use this to override base files
	if ok:
		if target_level != "":
			FPSC_LevelManager.ChangeLevel(target_level)
