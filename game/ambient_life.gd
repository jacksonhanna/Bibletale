extends Node2D

var room_seed: int = 0
var clock: float = 0.0


func _process(delta: float) -> void:
	clock += delta
	for i in $Butterflies.get_child_count():
		var butterfly: Node2D = $Butterflies.get_child(i)
		var k: float = float(room_seed + i)
		butterfly.position = Vector2(
			fposmod(k * 173.0 + 100.0, 952.0),
			fposmod(k * 97.0 + 90.0, 428.0)
		) + Vector2(cos(clock * 0.7 + k) * 60.0, sin(clock * 1.1 + k * 2.0) * 30.0)
		butterfly.rotation = sin(clock * 14.0 + k) * 0.15
	for i in $Birds.get_child_count():
		var bird: Line2D = $Birds.get_child(i)
		var k: float = float(room_seed + i * 3)
		bird.position = Vector2(
			fposmod(clock * (50.0 + i * 12.0) + k * 211.0, 1252.0) - 50.0,
			70.0 + fposmod(k * 53.0, 160.0) + sin(clock * 2.0 + k) * 10.0
		)
		bird.rotation = sin(clock * 9.0 + k) * 0.2
