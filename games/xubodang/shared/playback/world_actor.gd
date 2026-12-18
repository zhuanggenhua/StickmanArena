class_name WorldActor
extends Node3D

# The rig renders only its own transparent texture. The ring, floor and
# contact shadow stay in world space and are depth-tested by the stage camera.
@onready var figure: Sprite3D = $Figure


func attach(surface: SubViewport, unit: float) -> void:
	figure.texture = surface.get_texture()
	figure.pixel_size = unit / 1.5



func place(x: float, height: float) -> void:
	position.x = x
	figure.position.y = height + 216.0 * figure.pixel_size + 0.008
	$Shadow.scale = Vector3.ONE * clampf(1.0 - height * 0.33, 0.48, 1.0)
