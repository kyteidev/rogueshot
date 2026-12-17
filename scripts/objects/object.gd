class_name WorldObject
extends CharacterBody2D

const OUTLINE_SHADER = preload("res://shaders/outline.gdshader")
const OUTLINE_WIDTH = 1.0
const OUTLINE_COLOR = Color("faffc2")

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = OUTLINE_SHADER
	sprite.material.set("shader_parameter/outline_color", OUTLINE_COLOR)
	sprite.material.set("shader_parameter/outline_size", 0.0)


func show_outline() -> void:
	sprite.material.set("shader_parameter/outline_size", OUTLINE_WIDTH)


func hide_outline() -> void:
	sprite.material.set("shader_parameter/outline_size", 0.0)
