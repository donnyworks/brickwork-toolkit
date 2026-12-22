@tool
extends FPSC_Trigger
class_name FPSC_TriggerCatapult

@export var destination : Marker3D

@export var push_force : float = 10.0

@export var minimal_threshold : float = 0.0

var simulator = false

var simulatedBody = CharacterBody3D.new()

var fps = true

var spos = Vector3.ZERO
var srot = Vector3.ZERO

func _togglefps():
	fps = not fps

func praisedrays(body:Node3D):
	print("BODY ENTERED IN EDITOR! Body:",body.name)
	if body is CharacterBody3D:
		editorPlayer = body
	if body is RigidBody3D:
		editorPlayer = body
	

var bodies_inside = []

func on_enter(body:Node3D):
	if body is CharacterBody3D:
		print("Checking that ",body.velocity.length()," is above ",minimal_threshold)
		if abs(body.velocity.length()) > minimal_threshold:
			bodies_inside.append(body)
	if body is RigidBody3D:
		if abs(body.linear_velocity.length()) > minimal_threshold:
			bodies_inside.append(body)

func on_exit(_body): pass

var editorPlayer = null

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if simulator:
			#print("Simulating...")
			if simulatedBody is CharacterBody3D:
				simulatedBody.velocity = simulatedBody.global_position.direction_to(destination.global_position) * push_force
			else:
				simulatedBody.linear_velocity = simulatedBody.global_position.direction_to(destination.global_position) * push_force
				simulatedBody.angular_velocity = Vector3.ONE*2
			if destination.global_position.distance_to(simulatedBody.global_position) < 0.25:
				simulator = false
		if editorPlayer != null:
			if editorPlayer is CharacterBody3D:
				editorPlayer.velocity = editorPlayer.global_position.direction_to(destination.global_position) * push_force
			else:
				editorPlayer.linear_velocity = editorPlayer.global_position.direction_to(destination.global_position) * push_force
				editorPlayer.angular_velocity = Vector3.ONE*2
			if destination.global_position.distance_to(editorPlayer.global_position) < 0.25:
				editorPlayer = null
		return
	for body in bodies_inside:
		if not is_instance_valid(body): continue
		if body is CharacterBody3D:
			body.velocity = body.global_position.direction_to(destination.global_position) * push_force
			if destination.global_position.distance_to(body.global_position) < 0.25:
				bodies_inside.erase(body)
		if body is RigidBody3D:
			body.linear_velocity = body.global_position.direction_to(destination.global_position) * push_force
			body.angular_velocity = Vector3.ONE*2
			if destination.global_position.distance_to(body.global_position) < 0.25:
				bodies_inside.erase(body)
				#body.angular_velocity = Vector3.ONE

#func _physics_process(delta):
#	if Engine.is_editor_hint():
#		if simulatedBody.is_inside_tree():
#			simulatedBody._physics_process(delta)
