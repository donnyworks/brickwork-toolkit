@tool
extends FPSC_Activatable
class_name ATC_AutoAntlineMaker
### A Node that creates antlines.

@export var points : Array[Marker3D] = []

@export var follow_rotation := false

var points_internal : Array[Sprite3D] = []

var point_positions = []

var lf_points = points

var lf_point_positions = []

var antline_tex = preload("res://textures/afc/indicator_light.png")

var sign_unlit = preload("res://textures/afc/sign_incomplete.png")
var sign_lit = preload("res://textures/afc/sign_complete.png")

func force_update():
	for element in points_internal:
		element.queue_free()
		points_internal.erase(element)
	lf_points = []
	
@export_tool_button("Force Update") var fupd = force_update

@export var trigger_on_lit : FPSC_Activatable

var bodies = []

func on_enter(_body:Node3D):
	bodies.append(_body)
	for point in points_internal:
		await get_tree().create_timer(0.05).timeout
		if point.name != "sign":
			point.modulate = Color("00ffff")
		else:
			point.texture = sign_lit
			if trigger_on_lit != null: trigger_on_lit._delay_on_enter(_body)

func on_exit(_body:Node3D):
	bodies = bodies.filter(func(obj): return is_instance_valid(obj))
	bodies.erase(_body)
	if not is_inside_tree():
		push_warning("SLA probably in effect! WARNING!")
		return
	if len(bodies) == 0:
		for point in points_internal:
			await get_tree().create_timer(0.05).timeout
			if point.name != "sign":
				point.modulate = Color("ff8000")
			else:
				point.texture = sign_unlit
				if trigger_on_lit != null: trigger_on_lit._delay_on_exit(_body)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	point_positions = []
	for point in points:
		if point == null or not is_instance_valid(point): continue
		point_positions.append(point.global_position)
	if points != lf_points or point_positions != lf_point_positions:
		if len(points) > 1:
			#for element in points_internal:
			#	element.queue_free()
			#	points_internal.erase(element)
			for element in points_internal:
				remove_child(element)
				points_internal.erase(element)
			var lastPoint = points[0]
			var lastPt = Sprite3D.new()
			lastPt.texture = antline_tex
			add_child(lastPt)
			points_internal.append(lastPt)
			lastPt.global_position = lastPoint.global_position
			lastPt.axis = 1
			for point in points:
				if point == null or not is_instance_valid(point): continue
				if point != points[0]:
					var pt = Sprite3D.new()
					add_child(pt)
					points_internal.append(pt)
					pt.texture = antline_tex
					pt.global_position = point.global_position# - lastPt.global_basis*Vector3(0,0,1.0/8.5)
					lastPt.look_at(pt.global_position)
					if follow_rotation: lastPt.global_rotation_degrees += lastPoint.global_rotation_degrees
					lastPt.region_enabled = true
					lastPt.axis = 1
					lastPt.modulate = Color("ff8000")
					#var length = lastPoint.global_position.direction_to(point.global_position) * lastPoint.global_position.distance_to(point.global_position)
					var dt = lastPoint.global_position.distance_to(point.global_position)
					#print(length)
					lastPt.region_rect = Rect2(0,0,64,(dt*5 + 1)*64)
					#lastPt.region_rect = Rect2(0,0,64 if length.x == 0 else (length.x * 5)*64,64 if length.z == 0 else (length.z * 5)*64)
					lastPt.global_position -= lastPt.global_basis*Vector3(0,0,(dt*5 + 1)/5/2)
					lastPt.pixel_size = 0.003
					#print(dt)
					lastPoint = point
					lastPt = pt
			lastPt.texture = sign_unlit
			lastPt.pixel_size = 0.0125
			lastPt.render_priority = 1
			lastPt.name = "sign"
			lastPt.global_rotation = lastPoint.global_rotation
	lf_points = points
	lf_point_positions = point_positions
