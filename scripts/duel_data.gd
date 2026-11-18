class_name DuelData
extends RefCounted

const CATALOG = preload("res://assets/duel_catalog.gd")
const ACTORS: Dictionary = CATALOG.ACTORS
const SKILLS: Dictionary = CATALOG.SKILLS
const UI: String = "res://assets/ui/"


static func skill_at(actor: String, row: int, slot: int) -> String:
	if not ACTORS.has(actor):
		return ""
	var rows: Array = ACTORS[actor]["skills"]
	if row < 0 or row >= rows.size() or slot < 0 or slot >= rows[row].size():
		return ""
	return rows[row][slot]


static func texture(path: String) -> Texture2D:
	return load(UI + path + ".png") as Texture2D


static func icon(path: String) -> Texture2D:
	return texture("skills/" + path)
