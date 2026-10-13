extends Node3D
const Geo = preload("res://scripts/visuals/geo.gd")
var camera: Camera3D
var capital: Node3D
var hero: Node3D
var clock := 0.0
var base_camera: Vector3
var target: Vector3

func _ready() -> void:
 var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/title_screen.json"))
 capital = preload("res://scripts/cinematic/opening_sets.gd").new()
 capital.city_only = true
 add_child(capital)
 var environment := Environment.new()
 environment.background_mode = Environment.BG_SKY
 var sky := Sky.new()
 var sky_material := ProceduralSkyMaterial.new()
 sky_material.sky_top_color = Color(content.sky_top)
 sky_material.sky_horizon_color = Color(content.sky_horizon)
 sky_material.sky_curve = .4
 sky_material.ground_horizon_color = Color(content.ground_horizon)
 sky.sky_material = sky_material
 environment.sky = sky
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color("8b9fbd")
 environment.ambient_light_energy = .35
 environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
 environment.fog_enabled = true
 environment.fog_density = .0015
 environment.fog_light_color = Color("d8a593")
 if RenderingServer.get_current_rendering_method()=="forward_plus":
  environment.glow_enabled = true
  environment.glow_intensity = .35
  environment.ssao_enabled = true
 var holder := WorldEnvironment.new()
 holder.environment = environment
 add_child(holder)
 var sun := DirectionalLight3D.new()
 var rotation: Array = content.sun_rotation
 sun.rotation_degrees = Vector3(rotation[0],rotation[1],rotation[2])
 sun.light_color = Color(content.sun_color)
 sun.light_energy = .9
 sun.shadow_enabled = true
 sun.directional_shadow_max_distance = 150
 add_child(sun)
 camera = Camera3D.new()
 add_child(camera)
 var at: Array = content.camera
 var look: Array = content.target
 base_camera = Vector3(at[0],at[1],at[2])
 target = Vector3(look[0],look[1],look[2])
 camera.position = base_camera
 camera.look_at(target)
 camera.fov = content.fov
 camera.far = 400
 camera.current = true
 var offset: Array = content.hero_camera_offset
 var hero_at: Vector3 = camera.position+camera.basis*Vector3(offset[0],offset[1],offset[2])
 var ledge := Node3D.new()
 add_child(ledge)
 Geo.faceted(ledge,hero_at-Vector3(0,1.3,0),Vector3(2.8,1.3,2.3),Color("3c4649"),3)
 hero = preload("res://scripts/visuals/skinned_adventurer.gd").new()
 hero.with_sword = false
 hero.position = hero_at
 var facing := target-hero_at
 hero.rotation.y = atan2(-facing.x,-facing.z)
 add_child(hero)
 var rim := OmniLight3D.new()
 rim.position = hero_at+Vector3(2,2,-1)
 rim.light_color = Color("ffc184")
 rim.light_energy = 1.2
 rim.omni_range = 5
 add_child(rim)

func _process(delta: float) -> void:
 clock += delta
 camera.position = base_camera+Vector3(sin(clock*.05)*.8,sin(clock*.07)*.15,0)
 camera.look_at(target)
 capital.garden_stone.rotation.y = clock*.08
 for i in capital.citizens.size():
  var citizen: Node3D = capital.citizens[i]
  citizen.position.z = 11+fmod(clock*.5+i*4,27)
  citizen.pose("Walking_A",clock*.5+i)
