extends Resource
class_name CombatConfig

@export var max_stamina := 100.0
@export var stamina_regen := 24.0
@export var regen_delay := 0.65
@export var sprint_drain := 4.0
@export var dodge_cost := 22.0
@export var dodge_duration := 0.56
@export var dodge_startup := 0.055
@export var dodge_iframe_end := 0.31
@export var dodge_recovery := 0.38
@export var dodge_speed := 11.5
@export var buffer_window := 0.30
@export var player_poise := 35.0
@export var poise_reset_delay := 2.0
@export var stagger_duration := 0.38
@export var lock_range := 18.0
@export var lock_obstruction_grace := 0.35
@export var light_attacks: Array[Dictionary] = [
	{"startup":0.18,"active":0.12,"recovery":0.30,"cost":15.0,"damage":25,"poise":18.0,"reach":2.2,"arc":0.15},
	{"startup":0.16,"active":0.13,"recovery":0.29,"cost":18.0,"damage":25,"poise":24.0,"reach":2.3,"arc":0.05},
	{"startup":0.24,"active":0.14,"recovery":0.38,"cost":22.0,"damage":30,"poise":35.0,"reach":2.4,"arc":0.0}]
@export var heavy_attack: Dictionary = {"startup":0.48,"active":0.18,"recovery":0.48,"cost":32.0,"damage":45,"poise":65.0,"reach":2.6,"arc":0.20}
