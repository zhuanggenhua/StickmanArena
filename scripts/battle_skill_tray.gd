class_name BattleSkillTray
extends Node2D

signal skill_submitted(row: int, index: int, skill_id: String)

class Slot:
	var button: Button
	var icon: TextureRect
	var frame: TextureRect
	var row: int
	var index: int
	var skill_id: String

	func _init(cell: Node, row_index: int, slot_index: int) -> void:
		button = cell.get_node("Action") as Button
		icon = cell.get_node("SkillIcon-001/Image") as TextureRect
		frame = cell.get_node("Image") as TextureRect
		row = row_index
		index = slot_index

enum Mode { PREVIEW, CHOOSE, LOCKED }

const FRAME: Texture2D = preload("res://assets/ui/skills/kuang.png")
const SELECTED_FRAME: Texture2D = preload("res://assets/ui/skills/fangkuang.png")
const GESTURES: Array[String] = ["xu", "two", "four", "center", "xu", "center"]
const DRAG_THRESHOLD: float = 36.0
const HAND_AREA_SIZE: Vector2 = Vector2(450, 200)

@export var hands: Node2D
@export var hint: Node2D
@export var drag_icon: TextureRect

var _slots: Array[Slot] = []
var _fighter: DuelRules.Fighter
var _mode: Mode = Mode.PREVIEW
var _submitted_id: String = ""
var _active_slot: Slot
var _drag_slot: Slot
var _drag_start: Vector2
var _dragging: bool = false
var _hand_pose: String = "normal"

@onready var _pointer_origin: Node2D = get_parent() as Node2D
@onready var _hint_text: Label = hint.get_node("Text") as Label
@onready var _hand_left: TextureRect = hands.get_node("Hand1/Image") as TextureRect
@onready var _hand_right: TextureRect = hands.get_node("Hand2/Image") as TextureRect


func _ready() -> void:
	for row: Node in get_children():
		var cells: Array[Node] = row.get_node("Skills").get_children()
		for cell: Node in cells:
			var slot: Slot = Slot.new(cell, row.get_index(), cell.get_index())
			slot.button.pressed.connect(_on_slot_pressed.bind(slot))
			_slots.append(slot)
	set_process_input(false)


func show_actor(actor: String) -> void:
	clear_selection()
	for slot: Slot in _slots:
		slot.skill_id = DuelData.skill_at(actor, slot.row, slot.index)
		slot.button.get_parent().visible = not slot.skill_id.is_empty()
		if not slot.skill_id.is_empty():
			slot.icon.texture = DuelData.icon(DuelData.SKILLS[slot.skill_id]["particle"])
	_refresh_slots()


func show_round(mode: Mode, fighter: DuelRules.Fighter, submitted_id: String) -> void:
	_mode = mode
	_fighter = fighter
	_submitted_id = submitted_id
	var picking: bool = mode == Mode.CHOOSE and submitted_id.is_empty()
	set_process_input(picking)
	if not picking and _drag_slot != null:
		_clear_drag()
	_refresh_slots()


func clear_selection() -> void:
	_active_slot = null
	hint.hide()


func _refresh_slots() -> void:
	for slot: Slot in _slots:
		var available: bool = _mode == Mode.PREVIEW or _mode == Mode.CHOOSE and DuelRules.can_use(_fighter, slot.skill_id)
		var submitted: bool = not _submitted_id.is_empty() and slot.skill_id == _submitted_id
		slot.frame.texture = SELECTED_FRAME if slot == _active_slot else FRAME
		slot.button.get_parent().modulate.a = 1.0 if available or submitted else 0.40
		slot.button.disabled = _mode == Mode.LOCKED or not _submitted_id.is_empty() or slot.skill_id.is_empty()


func _can_submit(slot: Slot) -> bool:
	return _mode == Mode.CHOOSE and _submitted_id.is_empty() and DuelRules.can_use(_fighter, slot.skill_id)


func _on_slot_pressed(slot: Slot) -> void:
	if slot.button.disabled:
		return
	if _active_slot == slot and _can_submit(slot):
		skill_submitted.emit(slot.row, slot.index, slot.skill_id)
		return
	_active_slot = slot
	var move: Dictionary = DuelData.SKILLS[slot.skill_id]
	var label: String = move["name"]
	if _mode == Mode.CHOOSE:
		label += " · %d 气" % DuelRules.cost(_fighter, slot.skill_id)
	_hint_text.text = "%s\n%s" % [label, move["desc"]]
	hint.show()
	_refresh_slots()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position)
		else:
			_drop(_pointer_origin.to_local(event.position))
	elif event is InputEventMouseMotion and _drag_slot != null:
		_move_drag(_pointer_origin.to_local(event.position))


func _begin_drag(pointer: Vector2) -> void:
	_drag_start = _pointer_origin.to_local(pointer)
	for slot: Slot in _slots:
		if slot.button.get_global_rect().has_point(pointer) and _can_submit(slot):
			_drag_slot = slot
			return


func _move_drag(pointer: Vector2) -> void:
	if not _dragging:
		if pointer.distance_to(_drag_start) <= DRAG_THRESHOLD:
			return
		_dragging = true
		drag_icon.texture = _drag_slot.icon.texture
		drag_icon.show()
		hint.hide()
	drag_icon.position = pointer - drag_icon.size / 2.0
	var types: Array = DuelData.SKILLS[_drag_slot.skill_id]["type"]
	_set_hands(GESTURES[int(types[0])] if _hand_area().has_point(pointer) else "normal")


func _drop(pointer: Vector2) -> void:
	var slot: Slot = _drag_slot
	var dropped: bool = _dragging and _hand_area().has_point(pointer)
	_clear_drag()
	if dropped and slot != null and _can_submit(slot):
		skill_submitted.emit(slot.row, slot.index, slot.skill_id)


func _hand_area() -> Rect2:
	return Rect2(hands.position - HAND_AREA_SIZE / 2.0, HAND_AREA_SIZE)


func _clear_drag() -> void:
	_drag_slot = null
	_dragging = false
	drag_icon.hide()
	_set_hands("normal")


func _set_hands(pose: String) -> void:
	if pose == _hand_pose:
		return
	_hand_pose = pose
	var texture: Texture2D = DuelData.icon("hand/hand-" + pose)
	_hand_left.texture = texture
	_hand_right.texture = texture
