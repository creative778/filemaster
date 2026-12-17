extends Node3D

const RADIUS_X := 38.0
const RADIUS_Z := 25.0
const ROAD_WIDTH := 13.0

func _ready() -> void:
	_build_ground()
	_build_road()
	_build_barriers()
	_build_environment_props()

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(180, 150)
	ground.mesh = mesh
	ground.position.y = -0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.018, 0.028, 0.043)
	material.roughness = 1.0
	ground.material_override = material
	add_child(ground)

func _build_road() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var segments := 192
	for i in range(segments + 1):
		var a := TAU * float(i) / float(segments)
		var center := Vector3(RADIUS_X * cos(a), 0.0, RADIUS_Z * sin(a))
		var tangent := Vector3(-RADIUS_X * sin(a), 0.0, RADIUS_Z * cos(a)).normalized()
		var side := Vector3(-tangent.z, 0.0, tangent.x)
		vertices.append(center + side * ROAD_WIDTH * 0.5)
		vertices.append(center - side * ROAD_WIDTH * 0.5)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		if i < segments:
			var base := i * 2
			indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var road := MeshInstance3D.new()
	var road_mesh := ArrayMesh.new()
	road_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	road.mesh = road_mesh
	var road_material := StandardMaterial3D.new()
	road_material.albedo_color = Color(0.045, 0.052, 0.07)
	road_material.roughness = 0.86
	road.material_override = road_material
	add_child(road)

	_add_edge(1.0, Color(0.0, 0.82, 1.0))
	_add_edge(-1.0, Color(1.0, 0.06, 0.42))

func _add_edge(side: float, tint: Color) -> void:
	var edge := MeshInstance3D.new()
	var immediate := ImmediateMesh.new()
	immediate.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in range(193):
		var a := TAU * float(i) / 192.0
		immediate.surface_add_vertex(Vector3((RADIUS_X + side * ROAD_WIDTH * 0.5) * cos(a), 0.16, (RADIUS_Z + side * ROAD_WIDTH * 0.5) * sin(a)))
	immediate.surface_end()
	edge.mesh = immediate
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	edge.material_override = material
	add_child(edge)

func _build_barriers() -> void:
	for i in range(48):
		var a := TAU * float(i) / 48.0
		var post := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.5, 1.8, 0.5)
		post.mesh = mesh
		post.position = Vector3((RADIUS_X + ROAD_WIDTH + 3.0) * cos(a), 0.4, (RADIUS_Z + ROAD_WIDTH + 3.0) * sin(a))
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.02, 0.09, 0.14)
		material.emission_enabled = true
		material.emission = Color(0.0, 0.25, 0.42)
		material.emission_energy_multiplier = 1.2
		post.material_override = material
		add_child(post)

func _build_environment_props() -> void:
	for i in range(24):
		var a := TAU * float(i) / 24.0
		var tree := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(2.8, 5.0, 2.8)
		tree.mesh = mesh
		tree.position = Vector3((RADIUS_X + 19.0) * cos(a), 2.0, (RADIUS_Z + 19.0) * sin(a))
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.025, 0.16, 0.19)
		tree.material_override = material
		add_child(tree)
