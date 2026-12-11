extends Node3D

@export var layout: CourtyardLayout = preload("res://data/courtyard.tres")
const PALETTE := {"ground": Color("526b60"), "path": Color("9b9981"), "stone": Color("b1b8ac"), "wood": Color("5e5141"), "leaf": Color("2d5550"), "accent": Color("e9ad62")}

func _ready() -> void:
	for entry in layout.boxes:
		box(entry.at, entry.size, PALETTE[entry.color])
	# A solid ramp tilted 20 degrees, ending at the raised terrace.
	var ramp := box(Vector3(-6,0.8,8), Vector3(4,0.5,7), PALETTE.stone)
	ramp.rotation.x = deg_to_rad(20)
	box(Vector3(-6,0.95,3), Vector3(4,1.9,4), PALETTE.stone)
	for index in range(8):
		box(Vector3(-6,0.12 * (index+1),-1.0-index*0.6), Vector3(4,0.24*(index+1),0.6), PALETTE.stone)
	for at in layout.tree_positions:
		box(at+Vector3(0,1.3,0), Vector3(0.6,2.6,0.6), PALETTE.wood)
		var crown := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 2.1
		cone.height = 4.8
		cone.radial_segments = 7
		crown.mesh = cone
		crown.material_override = material(PALETTE.leaf)
		add_child(crown)
		crown.position = at + Vector3(0,4.1,0)
	for at in [Vector3(-4,0,11),Vector3(4,0,11),Vector3(-4,0,-10),Vector3(4,0,-10)]:
		box(at+Vector3(0,0.5,0),Vector3(0.45,1,0.45),PALETTE.wood)
		box(at+Vector3(0,1.05,0),Vector3(0.6,0.15,0.6),PALETTE.accent)
	label_at("THE COURTYARD", Vector3(0,3.7,-17))
	label_at("01  /  RAMP + STAIRS", Vector3(-6,3,4))
	label_at("02  /  JUMP TRAIL", Vector3(11,3.8,4))
	label_at("03  /  HIGH STEPS", Vector3(-12,4,-12))
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("9bb4bb")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("d4e0dc")
	settings.ambient_light_energy = 0.35
	settings.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.environment = settings
	add_child(environment)
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-55,-30,0)
	sunlight.light_color = Color("ffedcf")
	sunlight.light_energy = 0.8
	sunlight.shadow_enabled = true
	add_child(sunlight)

func material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 1.0
	return result

func box(at: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var primitive := BoxMesh.new()
	primitive.size = size
	mesh.mesh = primitive
	mesh.material_override = material(color)
	body.add_child(mesh)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	body.position = at
	return body

func label_at(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 42
	label.pixel_size = 0.006
	label.modulate = Color("ffedcf")
	label.outline_modulate = Color("273b3b")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	label.position = at
