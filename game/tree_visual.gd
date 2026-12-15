extends Node2D

@export_enum("oak", "fig", "life", "knowledge") var kind: String = "oak"
@export var fruit_taken: bool = false
@export var clock: float = 0.0
@export var canopy_only: bool = false


func _process(delta: float) -> void:
	clock += delta
	$GroundShadow.visible = not canopy_only
	$Trunk.visible = not canopy_only
	$CanopyGroup/FigLeaves.visible = kind == "fig"
	$CanopyGroup/LifeFruit.visible = kind == "life"
	$CanopyGroup/KnowledgeFruit.visible = kind == "knowledge"
	$CanopyGroup/LifeGlow.visible = kind == "life"
	$CanopyGroup/KnowledgeFruit/Fruit3.visible = not fruit_taken
	$CanopyGroup.rotation = sin(clock * 0.5) * 0.015
	$CanopyGroup/LifeGlow.scale = Vector2.ONE * (1.0 + sin(clock * 2.0) * 0.03)
