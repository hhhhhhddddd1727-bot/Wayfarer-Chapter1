extends Resource
class_name CourtyardLayout

# Reusable box entries: center, size, palette key. Colliders match geometry.
@export var boxes: Array[Dictionary] = [
	{"at": Vector3(0,-0.5,0), "size": Vector3(44,1,44), "color": "ground"},
	{"at": Vector3(0,0.015,0), "size": Vector3(6,0.03,38), "color": "path"},
	{"at": Vector3(0,0.02,-7), "size": Vector3(30,0.04,4), "color": "path"},
	{"at": Vector3(-12,0.4,-3), "size": Vector3(4,0.8,3), "color": "stone"},
	{"at": Vector3(-12,0.8,-6), "size": Vector3(4,1.6,3), "color": "stone"},
	{"at": Vector3(-12,1.2,-9), "size": Vector3(4,2.4,3), "color": "stone"},
	{"at": Vector3(-12,1.6,-12), "size": Vector3(4,3.2,3), "color": "stone"},
	{"at": Vector3(7,0.25,3), "size": Vector3(4,0.5,4), "color": "stone"},
	{"at": Vector3(12,0.6,1), "size": Vector3(3,1.2,3), "color": "stone"},
	{"at": Vector3(16,1.05,-2), "size": Vector3(3,2.1,3), "color": "stone"},
	{"at": Vector3(16,1.4,-7), "size": Vector3(3,2.8,3), "color": "stone"},
	{"at": Vector3(0,1,-18), "size": Vector3(10,2,2), "color": "stone"},
	{"at": Vector3(-5.5,3.5,-17), "size": Vector3(1.4,7,1.4), "color": "stone"},
	{"at": Vector3(5.5,3.5,-17), "size": Vector3(1.4,7,1.4), "color": "stone"},
	{"at": Vector3(0,7,-17), "size": Vector3(12.4,1,1.6), "color": "stone"},
]
@export var tree_positions: Array[Vector3] = [Vector3(-18,0,8),Vector3(-17,0,-16),Vector3(18,0,12),Vector3(10,0,16),Vector3(-10,0,17),Vector3(18,0,-16)]
