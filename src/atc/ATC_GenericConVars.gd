extends Node
class_name ATC_GenericConVars

static var host_timescale = 1.0:
	set(v):
		Engine.time_scale = v
	get():
		return Engine.time_scale
