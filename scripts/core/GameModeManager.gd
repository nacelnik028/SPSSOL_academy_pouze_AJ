extends RefCounted

# SPŠSOL Academy – Angličtina has one classroom: 04 / Konverzace v angličtině.
# MAIN = the player is not (yet) inside it (main menu before the first entry);
# ENGLISH = inside room 04. The numbers stay those of the full game.
enum Mode { MAIN = 0, ENGLISH = 3 }
var current: Mode = Mode.MAIN

func is_english() -> bool:
	return current == Mode.ENGLISH

func is_away() -> bool:
	return current != Mode.MAIN

func switch_to(value: Mode) -> bool:
	if current == value: return false
	current = value
	return true
