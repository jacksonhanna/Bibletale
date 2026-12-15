extends Control


func set_portrait(key: String) -> void:
	for actor in $Actors.get_children():
		actor.hide()
	var normalized: String = key.trim_suffix("_fallen").trim_suffix("_skins")
	match normalized:
		"adam":
			$Actors/Adam.show()
			$Actors/Adam.set("dress", "skins" if key.ends_with("_skins") else "fig" if key.ends_with("_fallen") else "fern")
		"eve":
			$Actors/Eve.show()
			$Actors/Eve.set("dress", "skins" if key.ends_with("_skins") else "fig" if key.ends_with("_fallen") else "fern")
		"god":
			$Actors/God.show()
		"serpent":
			$Actors/Serpent.show()
		"horse", "sheep", "rabbit", "monkey", "parrot", "lion", "elephant":
			$Actors.get_node(key).show()
