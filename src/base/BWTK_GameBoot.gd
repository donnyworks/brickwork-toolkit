extends Node

func _ready() -> void:
	if "-server" in OS.get_cmdline_args():
		FPSC_LevelManager.ChangeLevel("res://maps/holyshit.tscn" if FPSC_LevelManager.SpecialLaunchMap == "" else FPSC_LevelManager.SpecialLaunchMap)
	else:
		if not "-ip" in OS.get_cmdline_args():
			BWTK_Coordinator.start_client("127.0.0.1:22013")
		else:
			BWTK_Coordinator.start_client(OS.get_cmdline_args()[OS.get_cmdline_args().find("-ip") + 1])
