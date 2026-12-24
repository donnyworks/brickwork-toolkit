extends Node3D
class_name ATC_Steve

var mi : MeshInstance3D
var im : ImmediateMesh

var mat : StandardMaterial3D

class Vertex:
	var pos: Vector3
	var u: float
	var v: float
	
	func _init(p: Vector3, u_val: float, v_val: float):
		pos = p
		u = u_val
		v = v_val
		
	func remap(new_u: float, new_v: float) -> Vertex:
		return Vertex.new(pos, new_u, new_v)


class Polygon:
	var vertices: Array = []
	var vertex_count: int = 0
	
	func _init(verts: Array, u0: int = -1, v0: int = -1, u1: int = -1, v1: int = -1):
		vertices = verts.duplicate()
		vertex_count = vertices.size()
		
		# Recreate UV remapping from original Java Polygon constructor
		if u0 != -1 and v0 != -1 and u1 != -1 and v1 != -1:
			vertices[0] = vertices[0].remap(float(u1), float(v0))
			vertices[1] = vertices[1].remap(float(u0), float(v0))
			vertices[2] = vertices[2].remap(float(u0), float(v1))
			vertices[3] = vertices[3].remap(float(u1), float(v1))
			
	func render(imm_mesh: ImmediateMesh, transform: Transform3D) -> void:
		# Rubydung uses GL_QUADS (4 vertices). Convert to 2 triangles.
		var quad = [vertices[3], vertices[2], vertices[1], vertices[0]]
		
		# Triangle 1 (Indices 0, 1, 2)
		for i in [0, 2, 1]:
			var v = quad[i]
			imm_mesh.surface_set_uv(Vector2(v.u / 64.0, v.v / 32.0))
			imm_mesh.surface_add_vertex(transform * v.pos)
			
		# Triangle 2 (Indices 0, 2, 3)
		for i in [0, 3, 2]:
			var v = quad[i]
			imm_mesh.surface_set_uv(Vector2(v.u / 64.0, v.v / 32.0))
			imm_mesh.surface_add_vertex(transform * v.pos)


class Cube:
	var vertices: Array = []
	var polygons: Array = []
	var xTexOffs: int
	var yTexOffs: int
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var xRot: float = 0.0
	var yRot: float = 0.0
	var zRot: float = 0.0
	
	func _init(xTexOffs: int, yTexOffs: int):
		self.xTexOffs = xTexOffs
		self.yTexOffs = yTexOffs
		
	func setTexOffs(xTexOffs: int, yTexOffs: int) -> void:
		self.xTexOffs = xTexOffs
		self.yTexOffs = yTexOffs
		
	func setPos(x: float, y: float, z: float) -> void:
		self.x = x
		self.y = y
		self.z = z
		
	func addBox(x0: float, y0: float, z0: float, w: int, h: int, d: int) -> void:
		self.vertices.resize(8)
		self.polygons.resize(6)
		
		var x1 = x0 + float(w)
		var y1 = y0 + float(h)
		var z1 = z0 + float(d)
		
		var u0 = Vertex.new(Vector3(x0, y0, z0), 0.0, 0.0)
		var u1 = Vertex.new(Vector3(x1, y0, z0), 0.0, 8.0)
		var u2 = Vertex.new(Vector3(x1, y1, z0), 8.0, 8.0)
		var u3 = Vertex.new(Vector3(x0, y1, z0), 8.0, 0.0)
		var l0 = Vertex.new(Vector3(x0, y0, z1), 0.0, 0.0)
		var l1 = Vertex.new(Vector3(x1, y0, z1), 0.0, 8.0)
		var l2 = Vertex.new(Vector3(x1, y1, z1), 8.0, 8.0)
		var l3 = Vertex.new(Vector3(x0, y1, z1), 8.0, 0.0)
		
		self.vertices[0] = u0
		self.vertices[1] = u1
		self.vertices[2] = u2
		self.vertices[3] = u3
		self.vertices[4] = l0
		self.vertices[5] = l1
		self.vertices[6] = l2
		self.vertices[7] = l3
		
		self.polygons[0] = Polygon.new([l1, u1, u2, l2], self.xTexOffs + d + w, self.yTexOffs + d, self.xTexOffs + d + w + d, self.yTexOffs + d + h)
		self.polygons[1] = Polygon.new([u0, l0, l3, u3], self.xTexOffs + 0, self.yTexOffs + d, self.xTexOffs + d, self.yTexOffs + d + h)
		self.polygons[2] = Polygon.new([l1, l0, u0, u1], self.xTexOffs + d, self.yTexOffs + 0, self.xTexOffs + d + w, self.yTexOffs + d)
		self.polygons[3] = Polygon.new([u2, u3, l3, l2], self.xTexOffs + d + w, self.yTexOffs + 0, self.xTexOffs + d + w + w, self.yTexOffs + d)
		self.polygons[4] = Polygon.new([u1, u0, u3, u2], self.xTexOffs + d, self.yTexOffs + d, self.xTexOffs + d + w, self.yTexOffs + d + h)
		self.polygons[5] = Polygon.new([l0, l1, l2, l3], self.xTexOffs + d + w + d, self.yTexOffs + d, self.xTexOffs + d + w + d + w, self.yTexOffs + d + h)

	func render(imm_mesh: ImmediateMesh, root_trans:Transform3D) -> void:
		# Recreate the glPushMatrix -> glTranslatef -> glRotatef stack operations
		var transform = Transform3D()
		transform = transform.translated(Vector3(self.x, self.y, self.z))
		transform = transform.rotated_local(Vector3.FORWARD, self.zRot)
		transform = transform.rotated_local(Vector3.UP, self.yRot)
		transform = transform.rotated_local(Vector3.RIGHT, self.xRot)
		transform = root_trans * transform
		for i in range(self.polygons.size()):
			self.polygons[i].render(imm_mesh, transform)

var head : Cube
var body : Cube
var arm0 : Cube
var arm1 : Cube
var leg0 : Cube
var leg1 : Cube

var speed : float = 1.0

var timeOffs : float = randf() * 1239813.0
var rot : float = randf() * PI * 2.0

func _ready() -> void:
	mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = load("res://textures/minecraft/char.png")
	mi = MeshInstance3D.new()
	add_child(mi)
	im = ImmediateMesh.new()
	mi.mesh = im
	head = Cube.new(0,0)
	head.addBox(-4.0, -8.0, -4.0, 8, 8, 8)
	body = Cube.new(16, 16);
	body.addBox(-4.0, 0.0, -2.0, 8, 12, 4);
	arm0 = Cube.new(40, 16);
	arm0.addBox(-3.0, -2.0, -2.0, 4, 12, 4);
	arm0.setPos(-5.0, 2.0, 0.0);
	arm1 = Cube.new(40, 16);
	arm1.addBox(-1.0, -2.0, -2.0, 4, 12, 4);
	arm1.setPos(5.0, 2.0, 0.0);
	leg0 = Cube.new(0, 16);
	leg0.addBox(-2.0, 0.0, -2.0, 4, 12, 4);
	leg0.setPos(-2.0, 12.0, 0.0);
	leg1 = Cube.new(0, 16);
	leg1.addBox(-2.0, 0.0, -2.0, 4, 12, 4);
	leg1.setPos(2.0, 12.0, 0.0);

var size : float = 0.058333334

func _process(delta: float) -> void:
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	var time: float = (Time.get_ticks_usec() / 1000000.0) * 10.0 * speed + timeOffs
	var root_transform = Transform3D().scaled(Vector3(size, -size, size))
	head.yRot = sin(time * 0.83) * 1.0;
	head.xRot = sin(time) * 0.8;
	arm0.xRot = sin(time * 0.6662 + PI) * 2.0;
	arm0.zRot = (sin(time * 0.2312) + 1.0) * 1.0;
	arm1.xRot = sin(time * 0.6662) * 2.0;
	arm1.zRot = (sin(time * 0.2812) - 1.0) * 1.0;
	leg0.xRot = sin(time * 0.6662) * 1.4;
	leg1.xRot = sin(time * 0.6662 + PI) * 1.4;
	head.render(im,root_transform);
	body.render(im,root_transform);
	arm0.render(im,root_transform);
	arm1.render(im,root_transform);
	leg0.render(im,root_transform);
	leg1.render(im,root_transform);
	im.surface_end()
