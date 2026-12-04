extends Node

signal shame_changed(value: float)
signal phase_requested(phase: String)

const SPECIES_ORDER: Array[String] = ["horse", "sheep", "rabbit", "monkey", "parrot", "lion", "elephant"]

const SPECIES: Dictionary = {
	"horse": {
		"kind": "horse",
		"names": ["Horse", "Galloper", "Swiftmane"],
		"intro": "A tall creature with a flowing mane trots up and nuzzles your shoulder.",
		"lines": [
			"{name}! I like it. It sounds fast.",
			"Walk off the edge of any clearing and you will find more of the garden. North, south, east, west. It is all ours to keep.",
			"A river flows out of Eden and splits into four. One runs toward a land where the gold is good.",
		],
		"laugh": "NEIGH-HEH-HEH!",
		"taunts": ["HEH", "NEIGH", "LOOK!", "HEH HEH"],
		"pattern": "sweep",
	},
	"sheep": {
		"kind": "sheep",
		"names": ["Sheep", "Woolly", "Cloudfleece"],
		"intro": "A soft, round creature wanders over, chewing, and leans against your leg.",
		"lines": [
			"{name}. Mm. Soft name. I like soft things.",
			"Do you see the tall bushes? Step inside one and nobody can see you at all. Not that anyone would ever need to hide.",
		],
		"laugh": "BAAA-HA-HA!",
		"taunts": ["BAA", "HA", "BAA-HA", "BARE!"],
		"pattern": "rain",
	},
	"rabbit": {
		"kind": "rabbit",
		"names": ["Rabbit", "Hopper", "Thistle"],
		"intro": "A small creature with very long ears freezes, sniffs at you, then hops closer.",
		"lines": [
			"{name}! Oh, that is a good one.",
			"I notice things. An animal only sees the way it is facing. If one of us is looking away, we cannot see you. Why would that matter? I do not know. I just like to notice.",
		],
		"laugh": "*snicker snicker*",
		"taunts": ["hee", "tee-hee", "psst", "LOOK"],
		"pattern": "aimed",
	},
	"monkey": {
		"kind": "monkey",
		"names": ["Monkey", "Scamper", "Banjo"],
		"intro": "A creature drops out of a tree, lands on its hands, and grins at you upside down.",
		"lines": [
			"{name}! {name}! Say it again! No, wait, I will say it. {name}!",
			"I climb every tree in the garden. Every tree except one, the one in the north. He said not to, so I do not.",
		],
		"laugh": "OOH OOH HA HA HA!",
		"taunts": ["OOH", "HA HA", "OOH OOH", "NAKED"],
		"pattern": "bounce",
	},
	"parrot": {
		"kind": "parrot",
		"names": ["Parrot", "Echo", "Ruby"],
		"intro": "A bright red bird lands on a branch above you and tilts its head.",
		"lines": [
			"{name}! {name}! I will repeat it forever!",
			"I repeat everything I hear. Everything. So be careful what you say near me, Adam. Ha! As if you would say anything bad.",
		],
		"laugh": "NAKED! NAKED! SQUAWK!",
		"taunts": ["NAKED", "SQUAWK", "LOOK", "NAKED!"],
		"pattern": "rain",
	},
	"lion": {
		"kind": "lion",
		"names": ["Lion", "Goldmane", "Roar"],
		"intro": "A great golden animal pads up to you, yawns hugely, and lies down at your feet.",
		"lines": [
			"{name}. A strong name. I will wear it well.",
			"I eat the green plants He gave us. Every creature that breathes eats green plants here. Nothing in Eden is afraid of me.",
		],
		"laugh": "HRRMPH-HA-HA!",
		"taunts": ["HA", "HRRM", "WEAK", "HA HA"],
		"pattern": "aimed",
	},
	"elephant": {
		"kind": "elephant",
		"names": ["Elephant", "Trunkle", "Remembrance"],
		"intro": "An enormous gray creature lumbers over, sniffs your hair with its long nose, and rumbles.",
		"lines": [
			"{name}. I will remember that. I remember everything.",
			"I remember before the rain. A mist went up from the earth and watered the ground. Then He formed you from that dust.",
		],
		"laugh": "PHWAAA-HA-HA!",
		"taunts": ["PHWAA", "HA", "HAAA", "LOOK"],
		"pattern": "sweep",
	},
}

var phase: String = "intro"
var names: Dictionary = {}
var talk_index: Dictionary = {}
var defeated: Dictionary = {}
var shame: float = 0.0
var dialogue_open: bool = false
var cutscene: bool = false
var in_battle: bool = false
var dialogue_closed_frame: int = -10
var debug_args: Dictionary = {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var kv: PackedStringArray = arg.substr(2).split("=", true, 1)
			debug_args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	randomize()


func debug(key: String) -> bool:
	return debug_args.has(key)


func frozen() -> bool:
	return dialogue_open or cutscene or in_battle


func can_act() -> bool:
	return not frozen() and Engine.get_process_frames() - dialogue_closed_frame > 2


func request_phase(new_phase: String) -> void:
	phase_requested.emit(new_phase)


func name_of(species: String) -> String:
	return names.get(species, "the " + species)


func named_count() -> int:
	var count: int = 0
	for sp in SPECIES_ORDER:
		if names.has(sp):
			count += 1
	return count


func all_named() -> bool:
	return named_count() == SPECIES_ORDER.size()


func ensure_default_names() -> void:
	for sp in SPECIES_ORDER:
		if not names.has(sp):
			names[sp] = SPECIES[sp]["names"][1]


func set_shame(value: float) -> void:
	shame = clampf(value, 0.0, 100.0)
	shame_changed.emit(shame)


func add_shame(amount: float) -> void:
	set_shame(shame + amount)


func fill(text: String, species: String = "") -> String:
	var out: String = text
	if species != "":
		out = out.replace("{name}", name_of(species))
	for sp in SPECIES_ORDER:
		out = out.replace("{" + sp + "}", name_of(sp))
	return out


func reset_story() -> void:
	names.clear()
	talk_index.clear()
	defeated.clear()
	shame = 0.0
	dialogue_open = false
	cutscene = false
	in_battle = false
