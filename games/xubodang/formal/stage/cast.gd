extends Node3D
## The stage places the feet. A costume's existing player owns its rig and poses.
const BODY: PackedScene = preload("res://games/xubodang/classic/battle/duel_body.tscn")
const STAND: PackedScene = preload("res://games/xubodang/shared/playback/world_actor.tscn")
const UNIT: float = 0.00615
const FOOTPRINT: Shader = preload("spatial_footprint.gdshader")
const ACTOR_LIGHT: Shader = preload("spatial_actor.gdshader")
# Sky fill and the backlight along the court's diagonal shaft, in encounter order.
const SKY: Array[Color] = [Color("d2dce6"), Color("e1cfbe"), Color("d1dfdc"),
	Color("eadacb"), Color("d2dce6"), Color("acced5")]
const KEY: Array[Color] = [Color("fff0be"), Color("ffca83"), Color("fff0c9"),
	Color("ffad62"), Color("ffeab9"), Color("def7ee")]
const SHADOW_HEIGHT: float = 0.012 # Above the raised court inlay (0.009).
const SPARTAN_SOLE: float = -4.0 # Ground row in 28_02_PF, before scaling.
const Score := preload("res://games/xubodang/classic/battle/skill_score.gd")
const Spear := preload("res://games/xubodang/classic/battle/spartan_flash.gd")
const Charge := preload("res://games/xubodang/shared/skills/charge.gd")
const TUNING := preload("res://games/xubodang/classic/battle/skill_feedback.json")
var strike: Dictionary
const ATTACKS: Dictionary[StringName, StringName] = {
	&"ninja": &"NinjaPunch",
	&"spartan": &"SpartanThrust",
	&"martial": &"MartialLight"
}
const SHEETS: Dictionary[StringName, Texture2D] = {
	&"Idle": preload("res://assets/court/forgotten/cast/Plain.png"),
	&"Run": preload("res://assets/court/forgotten/cast/Run.png"),
	&"Hurt": preload("res://assets/court/forgotten/cast/Recoil.png"),
	&"Attack": preload("res://assets/court/forgotten/cast/Strike.png")
}
# Map companion, baked from art/forgotten_land/prologue/bake_route_roles.py.
const BANNER: Texture2D = preload("res://assets/court/forgotten/cast/Companion.png")
const RALLY: Texture2D = preload("res://assets/court/forgotten/cast/Rally.png")
const SIGNAL_RATE := 18.
const TEAM := preload("res://assets/rigs/ninja_spiral_team.json")
const SOLO := preload("res://assets/rigs/ninja_spiral_solo.json")
const RECOVERY := preload("res://assets/court/forgotten/cast/Recovery.svg")
const COMPRESSION := preload("res://assets/court/forgotten/cast/Compression.svg")
static var _spiral_tracks: Dictionary
# Original round-head centres in the local spaces of 05_03 bone 30 and
# 28_02 bone 5, respectively. Their unscaled white discs have unit radius.
const HEAD_05 := Vector2(.442, -.546)
const HEAD_28 := Vector2(.33, -.64)
static var _baked_heads: Dictionary = {}
var stand: WorldActor
var body: DuelBody
var outfit: StringName
var cue: StringName
var clock: float = 0.0
var _shadow: MeshInstance3D
var _shade: ShaderMaterial
var _light: ShaderMaterial
var _courtyard: bool = false

func setup(role: StringName, world: SubViewport, sacred: bool) -> void:
	outfit = role
	stand = STAND.instantiate()
	add_child(stand)
	_shadow = stand.get_node("Shadow")
	stand.figure.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	if outfit in [&"lost", &"banner"]:
		stand.figure.pixel_size = UNIT / 0.94
		scale = Vector3.ONE * (1.14 if outfit == &"banner" else 1.06)
	else:
		assert(ATTACKS.has(outfit))
		_attach_rig(world)
	# Keep the figure, projected silhouette and contact reach in the same units.
	if sacred:
		scale *= 1.04
	_prepare_materials()
	play(&"Idle")
	set_facing(outfit == &"lost")
	set_opacity(1.0)
	set_process(body == null)

func set_lighting(act: int, sunlight: Vector3) -> void:
	_courtyard = act == 0 or act == 4
	var ray := Vector2(-0.53, 1.0) * (0.67 if act == 3 else 0.61)
	if _courtyard:
		# The displacement per unit of height comes from the actual world light.
		ray = Vector2(sunlight.x,sunlight.z) / -sunlight.y
	_light.set_shader_parameter(&"sky", SKY[act])
	_light.set_shader_parameter(&"key", KEY[act])
	_light.set_shader_parameter(&"arena", act == 3)
	_light.set_shader_parameter(&"courtyard", _courtyard)
	_shade.set_shader_parameter(&"courtyard", _courtyard)
	_light.set_shader_parameter(&"ray", ray)
	_shade.set_shader_parameter(&"ray", ray)
	_shade.set_shader_parameter(&"ink", Color("331820") if act in [1,3] else Color("080e21"))
	# The rig advances at priority zero. Read its current pose before drawing.
	if body:
		process_priority = 1
		set_process(_courtyard)
	elif _courtyard:
		_atlas_light()

func emphasize(value: float) -> void:
	_light.set_shader_parameter("aim_side",value)

func set_impact_light(at: Vector3, tint: Color, strength: float) -> void:
	# The strike event owns the timing and the point, even during camera moves.
	if strength > 0.0:
		_light.set_shader_parameter(&"impact_tint", tint)
	_light.set_shader_parameter(&"impact", Vector4(at.x, at.y, at.z, strength))

# Replay the original 003 track on the existing costume. The figure faces the
# camera around Y, so the rim must follow that same plane rather than the pitch.
func gather(camera: Camera3D) -> void:
	var field := Charge.create_field(stand,outfit)
	var tuning: Dictionary = TUNING.data["003."+str(outfit)]
	field.tune(tuning.light,tuning.rim)
	var duration := Charge.length(outfit)
	var track := Charge.clip(outfit)
	var sample := func(t: float) -> void:
		var at := minf(t,duration-.0001)
		body.sample_charge(at)
		var plane := Basis(Vector3.UP,camera.global_rotation.y)
		var anchor := body.charge_anchor(track,int(at*Charge.RATE))*stand.figure.pixel_size
		field.sample(at/duration,plane,anchor)
	await create_tween().tween_method(sample,0.,duration,duration).finished
	field.hide()
	field.queue_free()
	play(&"Idle")

func _prepare_materials() -> void:
	_light = ShaderMaterial.new()
	_light.shader = ACTOR_LIGHT
	stand.figure.material_override = _light
	# One ground plane takes both the cast silhouette and per-foot contact.
	# Replace this instance only. Other modes still use WorldActor's soft disc.
	var patch: PlaneMesh = PlaneMesh.new()
	patch.size = Vector2(5.6, 3.65)
	patch.center_offset = Vector3(-0.56, 0, 0.54)
	_shadow.mesh = patch
	_shadow.position.y = SHADOW_HEIGHT / scale.y
	# WorldActor shrinks its disc on lift. This projection already accounts for
	# the actual shoe row, so its coordinates must stay in the same units.
	_shadow.scale = Vector3.ONE
	_shade = ShaderMaterial.new()
	_shade.shader = FOOTPRINT
	_shade.render_priority = -4
	_shade.set_shader_parameter(&"spread", 0.81 if body else 0.54)
	_shadow.material_override = _shade
	if body:
		# Live rigs draw into the same viewport texture for every action.
		_pose_texture()

func _pose_texture() -> void:
	_light.set_shader_parameter(&"pose", stand.figure.texture)
	_shade.set_shader_parameter(&"pose", stand.figure.texture)
	_pose_frame()

func _pose_frame() -> void:
	var figure: Sprite3D = stand.figure
	var grid: Vector2 = Vector2(figure.hframes, figure.vframes)
	var cell: Vector2 = figure.frame_coords
	var frame := Vector4(cell.x / grid.x, cell.y / grid.y, 1.0 / grid.x, 1.0 / grid.y)
	_shade.set_shader_parameter(&"frame", frame)
	_light.set_shader_parameter(&"frame", frame)
	if not body and _courtyard: _atlas_light()

func _head_uv(at: Vector2, radius: float, size: Vector2) -> void:
	_light.set_shader_parameter(&"head_uv", Vector4(at.x / size.x, at.y / size.y, radius / size.x, radius / size.y))

func _atlas_light() -> void:
	# Reproduce bake_actors.py / bake_route_roles.py frame selection once per
	# sheet. The atlas keeps playing its own cels, including recoil and run.
	var figure: Sprite3D = stand.figure
	var sheet: Texture2D = figure.texture
	if sheet == RECOVERY or sheet == COMPRESSION:
		var heads: Array = SOLO.data.heads if sheet == RECOVERY else SOLO.data.pressure_heads
		var center: Array = heads[figure.frame]
		_head_uv(Vector2(center[0],center[1]),37.,Vector2(480,480))
		return
	if not _baked_heads.has(sheet):
		var banner := sheet == BANNER or sheet == RALLY
		var rig: Dictionary = DuelBody.SPARTAN.data if banner else DuelBody.MARTIAL.data
		var clip: Dictionary = rig.motions[&"Idle" if banner else (&"Attack01" if cue == &"Attack" else cue)]
		var poses: PackedFloat32Array = Marshalls.base64_to_raw(clip.frames).to_float32_array()
		var cells: int = figure.hframes * figure.vframes
		var centres := PackedVector3Array()
		for cel: int in cells:
			var sample: float = cel * float(clip.orders.size()) / cells
			# The original Python baker rounds exact halves to the even sample.
			var index := roundi(sample)
			if index % 2 and index - sample == .5: index -= 1
			var i: int = (index * int(rig.bones) + (5 if banner else 30)) * 6
			var bone := Transform2D(Vector2(poses[i],poses[i+1]), Vector2(poses[i+2],poses[i+3]), Vector2(poses[i+4],poses[i+5]))
			var centre := Vector2(192,328) + .94 * (bone * (HEAD_28 if banner else HEAD_05))
			centres.append(Vector3(centre.x, centre.y, .94 * bone.x.length()))
		_baked_heads[sheet] = centres
	var head: Vector3 = _baked_heads[sheet][figure.frame]
	_head_uv(Vector2(head.x, head.y), head.z, sheet.get_size() / Vector2(figure.hframes, figure.vframes))

func _attach_rig(world: SubViewport) -> void:
	var surface: SubViewport = SubViewport.new()
	surface.size = Vector2i(864, 768)
	surface.transparent_bg = true
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(surface)
	body = BODY.instantiate()
	surface.add_child(body)
	body.position = Vector2(432, 600)
	body.scale = Vector2.ONE * 1.5
	body.dress(outfit, false)
	var clip: Dictionary = Score.find(Score.clips("000."+str(outfit)),"strike")
	strike = Score.strike_plan(clip,true,false)
	assert(strike.motion == ATTACKS[outfit])
	stand.attach(surface, UNIT)
	RenderingServer.viewport_set_parent_viewport(surface.get_viewport_rid(), world.get_viewport_rid())
	stand.place(0, SPARTAN_SOLE * UNIT if outfit == &"spartan" else 0.0)

func approach_reach() -> float:
	return (strike.reach * UNIT if body else .92) * scale.x

func spiral_reach(solo: bool) -> float:
	var source := SOLO if solo else TEAM
	return float(source.data.reach)*UNIT*scale.x+.075

func begin_spiral(source: JSON, assisting := false) -> void:
	assert(outfit==&"ninja")
	cue = &"Attack"
	var key: Variant = &"assist" if assisting else source
	if not _spiral_tracks.has(key):
		var clip: Dictionary = (source.data.helper if assisting else source.data).duplicate()
		clip.frames = Marshalls.base64_to_raw(clip.frames).to_float32_array()
		_spiral_tracks[key] = clip
	body.play_track(_spiral_tracks[key],1.,0.)
	body.set_process(false)

func launch_pose(height: float, roll: float) -> void:
	# Rotate about the hips. Ground marker and health follow the footprint.
	var lift := Vector2(height,roll)
	_light.set_shader_parameter("lift",lift)
	_shade.set_shader_parameter("lift",lift)

func begin_launch() -> void:
	assert(outfit==&"lost" and cue==&"Hurt")
	compress(0)
	launch_pose(.18,.49)

# Run cels 3 and 9 have the supporting foot under the hip. Match the
# planted foot at both ends of the stride, even on a shorter return.
func return_step(progress: float) -> void:
	var figure: Sprite3D = stand.figure
	set_process(false)
	var step := (3 + roundi(progress * 12.)) % 12
	if figure.frame != step:
		figure.frame = step
		_pose_frame()

func compress(frame: int) -> void:
	_reaction(COMPRESSION,8,7,mini(frame,SOLO.data.pressure_heads.size()-1))

func land(frame: int) -> void:
	_reaction(RECOVERY,6,6,frame)

func _reaction(sheet: Texture2D, cols: int, rows: int, frame: int) -> void:
	var figure: Sprite3D = stand.figure
	if figure.texture!=sheet:
		set_process(false)
		figure.frame = 0
		figure.texture = sheet
		figure.hframes = cols
		figure.vframes = rows
		_pose_texture()
	elif figure.frame == frame: return
	figure.frame = frame
	_pose_frame()

# Mirror spatial_actor's fixed-Y billboard. Sample this pose, including
# the held wind-up, rather than borrowing the eventual contact position.
func palm(camera: Camera3D) -> Vector3:
	var pixel := body.transform * body.punch_axis().origin - Vector2(432,384)
	var plane := Basis(Vector3.UP,camera.global_rotation.y)
	return stand.figure.to_global(plane * Vector3(pixel.x,-pixel.y,0.) * stand.figure.pixel_size)

func contact_delay() -> float:
	if not body: return .185
	var pose: int = strike.pose
	if outfit == &"spartan":
		# A thrust starts at the authored contact pose. At native scale the point
		# reaches the torso two samples later, as the front arm extends.
		while pose+1 < DuelBody.THRUST.data.orders.size():
			if (body.thrust_shaft(pose)*Vector2(Spear.TIP,0)).x >= strike.reach-13: break
			pose += 1
	return (pose+1)/60.0

func contact_position() -> Vector3:
	var sample: int = roundi(contact_delay()*60.0)-1
	var point: Vector2 = body.punch_axis(sample).origin
	if outfit == &"spartan":
		point = body.thrust_shaft(sample)*Vector2(Spear.TIP,0)
		# Stop the spark at the surface of the target when the tip crosses it.
		point.x = minf(point.x,strike.reach-8)
	var local: Vector2 = body.transform * point - Vector2(432,384)
	return stand.figure.to_global(Vector3(local.x,-local.y,0)*stand.figure.pixel_size)

func set_facing(left: bool) -> void:
	var figure: Sprite3D = stand.figure
	figure.flip_h = left
	if not body:
		# 480px cells, x origin 192. Last opaque rows are 323 (flag) and 322 (lost).
		figure.offset = Vector2(-48 if left else 48, 84 if outfit == &"banner" else 83)
	var pixels: Vector2 = figure.texture.get_size() / Vector2(figure.hframes, figure.vframes)
	var axis: Vector2 = Vector2(-1.0 if left else 1.0, -1.0)
	var sole: Vector2 = figure.offset
	if body:
		sole.y = body.position.y - pixels.y * 0.5
		if outfit == &"spartan": sole.y += SPARTAN_SOLE * body.scale.y
	_shade.set_shader_parameter(&"sole", Vector2(0.5, 0.5) - sole * axis / pixels)
	_shade.set_shader_parameter(&"uv_per_unit", axis / (pixels * figure.pixel_size))
	_light.set_shader_parameter(&"uv_per_unit", axis / (pixels * figure.pixel_size))

func set_opacity(value: float) -> void:
	# A fully faded sprite still draws its full billboard (and can keep a
	# rig viewport rendering). Keep the actor active for rules and routes.
	stand.figure.visible = value>0.
	stand.figure.modulate.a = value
	_shadow.visible = value > 0.02
	_shade.set_shader_parameter(&"opacity", value)

func play(action: StringName) -> void:
	cue = action
	clock = 0.0
	if body:
		var motion: StringName = action
		match action:
			&"Attack": motion = ATTACKS[outfit]
			&"Guard": motion = DuelBody.BLOCK_MOTIONS[outfit]
			&"clone": assert(outfit == &"ninja")
		body.play(motion, 1.0)
		return
	if outfit == &"banner":
		stand.figure.texture = RALLY if cue == &"Rally" else BANNER
	else:
		stand.figure.texture = SHEETS[action]
	stand.figure.frame = 0
	stand.figure.hframes = 5 if cue == &"Attack" else 4
	stand.figure.vframes = 4 if cue == &"Attack" else 3
	_pose_texture()

func _process(delta: float) -> void:
	if body:
		var spartan := outfit == &"spartan"
		var bone: Transform2D = body.transform * body.pose_matrix(5 if spartan else 30)
		_head_uv(bone * (HEAD_28 if spartan else HEAD_05), bone.x.length(), stand.figure.texture.get_size())
		return
	clock += delta
	if cue == &"Rally" and clock >= 12./SIGNAL_RATE:
		play(&"Idle")
		return
	var count: int = stand.figure.hframes * stand.figure.vframes
	var speed: float = 12.0 if cue == &"Idle" else (28.0 if cue == &"Run" else count / 0.45)
	if cue == &"Rally": speed = SIGNAL_RATE
	var sample: int = int(clock * speed)
	var next: int = sample % count if cue in [&"Idle", &"Run"] else mini(count - 1, sample)
	if next != stand.figure.frame:
		stand.figure.frame = next
		_pose_frame()
