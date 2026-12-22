class_name CFBattleStartGuard
extends RefCounted
## One battle start only. The picker confirm on the last row and the START
## button can both land in the same frame, and a held key can repeat, so the
## guard takes the first request and drops every later one until the picker
## opens again. The main node arms it from _open_loadout().

## How many starts the guard let through. The suite reads it.
var starts: int = 0
var _taken: bool = false

## A new picker open clears the guard so the next battle can start.
func arm() -> void:
	_taken = false

## True when the battle may start now. The first request wins and counts.
func take() -> bool:
	if _taken:
		return false
	_taken = true
	starts += 1
	return true

func is_taken() -> bool:
	return _taken
