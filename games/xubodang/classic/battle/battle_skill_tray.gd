class_name BattleSkillTray
extends Node2D

signal skill_submitted(row: int, index: int, skill_id: String)

class Slot:
	var button: Button
	var command: Button
	var icon: TextureRect
	var eligible: bool = true
	var row: int
	var index: int
	var skill_id: String

	func _init(cell: Node, row_index: int, slot_index: int) -> void:
		button = cell.get_node("Action") as Button
		icon = cell.get_node("Image") as TextureRect
		row = row_index
		index = slot_index

enum Mode { PREVIEW, CHOOSE, LOCKED }

const COMMAND: PackedScene = preload("command.tscn")
@onready var _rows: Control = filter_box.get_node("Rows")
var _cost_dots := PackedVector2Array()
var _slide: Tween
var _menu_open: bool = false

const GLYPH: Material = preload("res://assets/presentation/ui/glyph.tres")
const ICON_DEFAULT: Color = Color("eeeae1")
const ICON_ACTIVE: Color = Color("ffd48e")
const ICON_FOCUS: Color = Color("c9e7ee")
const GESTURES: Array[String] = ["xu", "two", "four", "center", "xu", "center"]
const DRAG_THRESHOLD: float = 18.0
const HAND_AREA_SIZE: Vector2 = Vector2(216, 186)

@export var hands: Node2D
@export var hint: Node2D
@export var drag_icon: TextureRect
@export var filter_box: Node2D

var _slots: Array[Slot] = []
var _fighter: DuelRules.Fighter
var _mode: Mode = Mode.PREVIEW
var _submitted_id: String = ""
var _active_slot: Slot
var _drag_slot: Slot
var _drag_start: Vector2
var _dragging: bool = false
var _hand_pose: String = "normal"
var _filter_all: bool = false

@onready var _pointer_origin: Node2D = get_parent() as Node2D
@onready var _hint_text: Label = hint.get_node("Text") as Label
@onready var _available: Button = filter_box.get_node("Available") as Button
@onready var _all: Button = filter_box.get_node("All") as Button
@onready var _hand_left: TextureRect = hands.get_node("Hand1/Image") as TextureRect
@onready var _hand_right: TextureRect = hands.get_node("Hand2/Image") as TextureRect


func _ready() -> void:
	_rows.draw.connect(_draw_costs)
	_available.pressed.connect(_set_filter.bind(false))
	_all.pressed.connect(_set_filter.bind(true))
	for button in [_available, _all, get_parent().get_node("Back")]:
		_style_button(button)
	var face := _available.get_theme_font("font")
	hint.get_node("Title").add_theme_font_override("font",face)
	_hint_text.add_theme_font_override("font",face)
	_hint_text.add_theme_font_size_override("font_size",17)
	drag_icon.material = GLYPH
	drag_icon.self_modulate = ICON_ACTIVE
	drag_icon.size = Vector2(78, 78)
	drag_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for row: Node in get_children():
		for cell: Node in row.get_node("Skills").get_children():
			var slot: Slot = Slot.new(cell, row.get_index(), cell.get_index())
			slot.command = COMMAND.instantiate()
			_rows.add_child(slot.command)
			slot.command.pressed.connect(_on_slot_pressed.bind(slot))
			slot.icon.material = GLYPH
			slot.icon.position = Vector2(-24, -24)
			slot.icon.size = Vector2(48, 48)
			slot.icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			slot.button.pressed.connect(_on_slot_pressed.bind(slot))
			slot.button.focus_entered.connect(_color_icon.bind(slot))
			slot.button.focus_exited.connect(_color_icon.bind(slot))
			_slots.append(slot)
	set_process_input(false)


func show_actor(actor: String) -> void:
	clear_selection()
	for slot: Slot in _slots:
		slot.skill_id = DuelData.skill_at(actor, slot.row, slot.index)
		slot.eligible = true
		slot.icon.texture = null if slot.skill_id.is_empty() else DuelData.icon(DuelData.SKILLS[slot.skill_id]["particle"])
	_refresh_slots()


func show_round(mode: Mode, fighter: DuelRules.Fighter, submitted_id: String) -> void:
	_mode = mode
	_fighter = fighter
	_submitted_id = submitted_id
	visible = mode == Mode.PREVIEW
	var picking: bool = mode == Mode.CHOOSE and submitted_id.is_empty()
	if picking != _menu_open:
		if picking:
			_filter_all = false
			_available.set_pressed_no_signal(true)
			_all.set_pressed_no_signal(false)
		_menu_open = picking
		_slide_menu(picking)
	set_process_input(picking)
	if not picking and _drag_slot != null:
		_clear_drag()
	if picking or mode == Mode.PREVIEW:
		_refresh_slots()
	else:
		clear_selection()
		for slot in _slots:
			slot.button.disabled = true
			slot.command.disabled = true


func clear_selection() -> void:
	_active_slot = null
	hint.hide()


func _slide_menu(open: bool) -> void:
	if _slide:
		_slide.kill()
	if open:
		filter_box.position.x = 520
		filter_box.show()
	_slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_slide.tween_property(filter_box, "position:x", 0.0 if open else 520.0, 0.24)
	if not open:
		_slide.tween_callback(filter_box.hide)


func _set_filter(show_all: bool) -> void:
	if not _menu_open: return
	_filter_all = show_all
	_all.set_pressed_no_signal(show_all)
	_available.set_pressed_no_signal(not show_all)
	if _active_slot != null:
		clear_selection()
	_refresh_slots()


func _refresh_slots() -> void:
	var groups := {}
	for row: Node in get_children():
		row.hide()
	for slot: Slot in _slots:
		if _mode == Mode.CHOOSE:
			slot.eligible = DuelRules.can_use(_fighter, slot.skill_id)
		var submitted: bool = not _submitted_id.is_empty() and slot.skill_id == _submitted_id
		var available: bool = _mode == Mode.PREVIEW or slot.eligible or submitted
		var cell: Node2D = slot.button.get_parent() as Node2D
		cell.visible = not slot.skill_id.is_empty() and (available or _filter_all)
		slot.command.disabled = not _menu_open
		slot.command.visible = cell.visible and _menu_open
		if cell.visible:
			cell.get_parent().get_parent().show()
			if _menu_open:
				var price := DuelRules.cost(_fighter, slot.skill_id)
				if not groups.has(price):
					groups[price] = []
				groups[price].append(slot.command)
		_color_icon(slot)
		cell.modulate.a = 1.0 if available else 0.4
		slot.button.disabled = _mode == Mode.LOCKED or not _submitted_id.is_empty() or slot.skill_id.is_empty()
	_layout_commands(groups)
	var visible_rows: int = 0
	for row: Node2D in get_children():
		if row.visible:
			visible_rows += 1
	var x: float = (1 - visible_rows) * 83.0
	for row: Node2D in get_children():
		if row.visible:
			row.position.x = x
			x += 166.0


func _layout_commands(groups: Dictionary) -> void:
	var prices := groups.keys()
	prices.sort()
	var y := 690.0 - prices.size() * 94
	_available.position.y = y - 50
	_all.position.y = y - 50
	_cost_dots.clear()
	for price: int in prices:
		var buttons: Array = groups[price]
		var zoom := minf(1.0, 4.0 / buttons.size())
		for i in price:
			_cost_dots.append(Vector2(884, y + 44 + (i - (price - 1) * 0.5) * 13))
		for i in buttons.size():
			var button: Button = buttons[i]
			button.scale = Vector2.ONE * zoom
			button.position = Vector2(884 + i * 95 * zoom, y + 44 * (1.0 - zoom))
		y += 94
	_rows.queue_redraw()


func _draw_costs() -> void:
	for point in _cost_dots:
		_rows.draw_circle(point, 5.0, Color("006aff"), true, -1, true)


func _color_icon(slot: Slot) -> void:
	var selected: bool = slot == _active_slot or not _submitted_id.is_empty() and slot.skill_id == _submitted_id
	slot.command.present(slot.icon.texture,selected,slot.eligible)
	if selected:
		slot.icon.self_modulate = ICON_ACTIVE
	else:
		slot.icon.self_modulate = ICON_FOCUS if slot.button.has_focus() else ICON_DEFAULT


func _can_submit(slot: Slot) -> bool:
	return _mode == Mode.CHOOSE and _submitted_id.is_empty() and DuelRules.can_use(_fighter, slot.skill_id)


func _on_slot_pressed(slot: Slot) -> void:
	if slot.button.disabled or not _menu_open:
		return
	if _active_slot == slot and _can_submit(slot):
		skill_submitted.emit(slot.row, slot.index, slot.skill_id)
		return
	_active_slot = slot
	var move: Dictionary = DuelData.SKILLS[slot.skill_id]
	var label: String = move["name"]
	_hint_text.text = move["desc"]
	hint.get_node("Title").text = label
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
		if slot.command.is_visible_in_tree() and slot.command.get_global_rect().has_point(pointer) and _can_submit(slot):
			_drag_slot = slot
			return


func _move_drag(pointer: Vector2) -> void:
	if not _dragging:
		if pointer.distance_to(_drag_start) <= DRAG_THRESHOLD:
			return
		_dragging = true
		hands.show()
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
	hands.hide()
	drag_icon.hide()
	_set_hands("normal")


func _set_hands(pose: String) -> void:
	if pose == _hand_pose:
		return
	_hand_pose = pose
	var texture: Texture2D = load("res://assets/presentation/ui/hand-%s.png" % pose) as Texture2D
	_hand_left.texture = texture
	_hand_right.texture = texture

func _style_button(button: Button) -> void:
	var ink := Color("0b1232")
	var font := SystemFont.new()
	font.font_names = ["Microsoft YaHei","Noto Sans CJK SC"]
	font.font_weight = 900
	button.add_theme_font_override("font",font)
	button.add_theme_font_size_override("font_size",20)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for state in ["normal","pressed","hover","hover_pressed","disabled"]:
		var box := StyleBoxFlat.new()
		var on: bool = state in ["pressed","hover_pressed","hover"]
		box.bg_color = Color("ffdf19") if on else ink
		box.skew = Vector2(.21,0)
		box.set_border_width_all(2)
		box.border_color = ink if on else Color.WHITE
		box.shadow_size = 2
		box.shadow_offset = Vector2(1,3)
		button.add_theme_stylebox_override(state,box)
		button.add_theme_color_override("font_"+state+"_color",ink if on else Color.WHITE)
	button.add_theme_color_override("font_color",Color.WHITE)
