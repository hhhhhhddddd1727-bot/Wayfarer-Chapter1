extends Resource
class_name EnemyCombatConfig
@export var poise_max := 55.0
@export var poise_delay := 2.5
@export var stagger_duration := 0.70
@export var basic: Dictionary = {"startup":0.45,"active":0.10,"recovery":1.25,"damage":12,"poise":12.0,"range":1.9}
@export var heavy: Dictionary = {"startup":0.85,"active":0.12,"recovery":1.70,"damage":24,"poise":40.0,"range":2.25}
