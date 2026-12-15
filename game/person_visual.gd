extends Node2D

@export_enum("adam", "eve") var who: String = "adam"
@export var dress: String = "fern"
@export var facing: Vector2 = Vector2.DOWN
@export var moving: bool = false
@export var clock: float = 0.0


func _process(_delta: float) -> void:
	_sync_visual()


func _sync_visual() -> void:
	var back_view: bool = facing.y < -0.5
	$VisualBob/HairBack.visible = who == "eve"
	$VisualBob/HairBackTop.visible = back_view
	$VisualBob/HairFront.visible = not back_view
	$VisualBob/Beard.visible = who == "adam" and not back_view
	$VisualBob/Eyes.visible = not back_view
	$VisualBob/SideHair.visible = who == "eve" and not back_view
	$VisualBob/SideHairRight.visible = who == "eve" and not back_view
	$VisualBob/Earrings.visible = who == "eve" and not back_view
	$FernDress.visible = dress == "fern"
	$FigDress.visible = dress == "fig"
	$SkinDress.visible = dress == "skins"
	$VisualBob.position.y = sin(clock * 12.0) * 1.5 if moving else 0.0
	var look: float = clampf(facing.x, -1.0, 1.0) * 3.0
	$VisualBob/Eyes.position.x = look
