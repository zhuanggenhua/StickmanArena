extends Node3D
## No legacy controllers. The costume renderer supplies only a transparent 2D surface.
const BODY: PackedScene = preload("res://games/xubodang/classic/battle/duel_body.tscn")
const STAND: PackedScene = preload("res://games/xubodang/shared/playback/world_actor.tscn")
const SHEETS: Dictionary = {
	&"Idle":preload("res://assets/court/forgotten/cast/Plain.png"),
	&"Run":preload("res://assets/court/forgotten/cast/Run.png"),
	&"Hurt":preload("res://assets/court/forgotten/cast/Recoil.png"),
	&"Attack":preload("res://assets/court/forgotten/cast/Strike.png")
}
var stand: WorldActor
var body: DuelBody
var cue: StringName
var clock: float = 0.0

func setup(index: int, world: SubViewport) -> void:
	stand = STAND.instantiate()
	add_child(stand)
	stand.figure.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	if index < 3:
		var surface: SubViewport = SubViewport.new()
		surface.size = Vector2i(864,768)
		surface.transparent_bg = true
		surface.disable_3d = true
		surface.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		add_child(surface)
		body = BODY.instantiate()
		surface.add_child(body)
		body.position = Vector2(432,600)
		body.scale = Vector2.ONE*1.5
		body.dress(&"ninja",false)
		stand.attach(surface,0.00615)
		RenderingServer.viewport_set_parent_viewport(surface.get_viewport_rid(), world.get_viewport_rid())
		stand.place(0,0)
		if index > 0:
			stand.figure.modulate = Color("a4edffeb")
			scale = Vector3.ONE*.88
	else:
		stand.figure.pixel_size = .00615/.94
		stand.figure.flip_h = true
		stand.figure.offset = Vector2(-48,88)
	play(&"Idle")
	clock = index*.09

func play(action: StringName) -> void:
	cue = action
	clock = 0.0
	if body:
		body.play(&"NinjaPunch" if action == &"Attack" else action,1.0)
	else:
		stand.figure.texture = SHEETS[action]
		stand.figure.frame = 0
		stand.figure.hframes = 5 if action == &"Attack" else 4
		stand.figure.vframes = 4 if action == &"Attack" else 3

func _process(delta: float) -> void:
	clock += delta
	if body: return
	var count: int = stand.figure.hframes*stand.figure.vframes
	var speed: float = 12.0 if cue == &"Idle" else (28.0 if cue == &"Run" else count/.45)
	var sample: int = int(clock*speed)
	stand.figure.frame = sample%count if cue in [&"Idle",&"Run"] else mini(count-1,sample)
