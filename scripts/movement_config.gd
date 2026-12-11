extends Resource
class_name MovementConfig

@export_range(1.0, 20.0) var walk_speed: float = 5.0
@export_range(1.0, 30.0) var sprint_speed: float = 8.5
@export_range(1.0, 60.0) var acceleration: float = 25.0
@export_range(1.0, 60.0) var braking: float = 30.0
@export_range(0.0, 0.5) var step_height: float = 0.28
@export_range(1.0, 20.0) var jump_velocity: float = 8.0
@export_range(1.0, 50.0) var gravity: float = 22.0
@export_range(1.0, 100.0) var terminal_velocity: float = 45.0
@export_range(0.0001, 0.02) var mouse_sensitivity: float = 0.0025
@export var minimum_pitch: float = -65.0
@export var maximum_pitch: float = 25.0
@export var fall_reset_height: float = -12.0
@export_range(3.0,8.0) var follow_distance: float = 5.4
@export_range(5.0,30.0) var camera_follow_speed: float = 18.0
@export var turn_speed: float = 18.0
@export var camera_return_speed: float = 6.0
@export var lock_camera_speed: float = 6.0
