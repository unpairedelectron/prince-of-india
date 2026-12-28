class_name OnePhone
extends RefCounted
## A duel against the computer, driven the same way as one over a line (Rollback).

var core: DuelCore
var mind: DuelMind
var me := 0
var turned_back := 0
var broken := false
var gone := false
var tick := 0


func _init(c: DuelCore, m: DuelMind) -> void:
	core = c
	mind = m


func advance(press: int) -> bool:
	core.step(press, mind.press())
	_new.append_array(core.told.duplicate(true))
	tick += 1
	return true


var _new := []


func news() -> Array:
	var out := _new
	_new = []
	return out
