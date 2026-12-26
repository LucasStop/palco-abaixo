class_name LevelEffects
extends Node3D

## Som e poeira da fase: nota o que mudou no estado que está na tela e responde uma
## vez em cada computador. Nada aqui altera o jogo (GDD §9).

## Algo importante que talvez não esteja à vista: chave da legenda.
signal noted(key: String)

const DIR: String = "res://assets/audio/sfx/%s.wav"
## Na ordem de `Balance.Who`.
const STEPS: Array[String] = ["seamstress", "accordionist", "vendor", "builder"]
const DUST: Color = Color("#E8D6B0")
const SPRAY: Color = Color("#FFFAF0")
const EMBERS: Array[Color] = [Color("#F9B233"), Color("#E8742C"), Color("#D7263D")]
const PARTY: Array[Color] = [Color("#D7263D"), Color("#F9B233"), Color("#1F6F54")]
## Volume cai 1,2 dB por metro até quem joga; além de `EARSHOT`, silêncio.
const FALLOFF: float = 1.2
const EARSHOT: float = 16.0
const CREAK_DUST_EVERY: float = 0.25

## Cor e quantidade do pó de cada coisa que uma pessoa faz.
const PUFFS: Dictionary[StringName, int] = {
	&"jump": 4, &"land": 6, &"double_jump": 8, &"slam": 18, &"push": 6
}

## Os sons que já tocaram, para os testes.
var heard: Array[StringName] = []

var _arena: Arena
var _voices: AudioStreamPlayer = AudioStreamPlayer.new()
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
var _was: Dictionary[StringName, Variant] = {}
var _dust_in: float = 0.0


func _init(arena: Arena) -> void:
	_arena = arena
	var stream: AudioStreamPolyphonic = AudioStreamPolyphonic.new()
	stream.polyphony = 24
	_voices.stream = stream
	_voices.bus = &"Sfx"
	add_child(_voices)
	for player: Player in arena.players:
		player.did.connect(_on_did.bind(player))


func _ready() -> void:
	_voices.play()
	if _arena.players.any(func(player: Player) -> bool: return player.crown.visible):
		ring(&"crown")


## Toca uma vez, mais baixo quanto mais longe de quem joga.
func ring(sound: StringName, at: Vector3 = Vector3.INF) -> void:
	heard.append(sound)
	var away: float = _away(at)
	var voices: AudioStreamPlaybackPolyphonic = _voices.get_stream_playback()
	if voices != null and away <= EARSHOT:
		voices.play_stream(load(DIR % sound), 0.0, -FALLOFF * away)


## Liga ou desliga um som contínuo.
func hum(sound: StringName, on: bool, at: Vector3 = Vector3.INF) -> void:
	on = on and _away(at) <= EARSHOT
	if not _loops.has(sound):
		if not on:
			return
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = load(DIR % sound)
		player.bus = &"Sfx"
		add_child(player)
		_loops[sound] = player
	if on:
		_loops[sound].volume_db = -FALLOFF * _away(at)
	if on != _loops[sound].playing:
		if on:
			heard.append(sound)
		_loops[sound].playing = on


## Cubinhos que saltam e somem.
func puff(at: Vector3, colors: Array[Color], amount: int, rise: float = 2.0) -> void:
	if Options.current.reduce_motion:
		amount = ceili(amount / 3.0)
	for index: int in colors.size():
		var cloud: CPUParticles3D = CPUParticles3D.new()
		var cube: BoxMesh = BoxMesh.new()
		cube.size = Vector3.ONE * 0.12
		cube.material = Models.flat_paint(colors[index])
		cloud.mesh = cube
		cloud.amount = maxi(1, amount / colors.size())
		cloud.lifetime = 0.5
		cloud.one_shot = true
		cloud.explosiveness = 1.0
		cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		cloud.emission_sphere_radius = 0.25
		cloud.direction = Vector3.UP
		cloud.spread = 70.0
		cloud.initial_velocity_min = rise * 0.5
		cloud.initial_velocity_max = rise
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.finished.connect(cloud.queue_free)
		cloud.position = at
		add_child(cloud)
		cloud.emitting = true


func _away(at: Vector3) -> float:
	var mine: Player = _arena.player_with(multiplayer.get_unique_id())
	return 0.0 if mine == null or not at.is_finite() else at.distance_to(mine.position)


func _on_did(what: StringName, player: Player) -> void:
	var at: Vector3 = player.position
	if what == &"step":
		ring(&"step_%s_%d" % [STEPS[player.walker.who], randi_range(1, 3)], at)
		return
	ring(what, at)
	if what == &"fall":
		_splash(at)
	elif PUFFS.has(what):
		puff(at, [DUST], PUFFS[what], 4.0 if what == &"slam" else 2.0)


func _splash(at: Vector3) -> void:
	noted.emit("CAP_FALL")
	var boss: Boss = _arena.stage.boss
	if boss != null and at.x > boss.rims[0].data.top.x:
		puff(at, EMBERS, 18, 5.0)
	elif _arena.has_sea():
		ring(&"splash", at)
		puff(at, [SPRAY], 18, 5.0)


func _process(delta: float) -> void:
	var stage: Stage = _arena.stage
	var now: Dictionary[StringName, Variant] = {
		&"values": stage.pieces.map(func(piece: Piece) -> float: return piece.value),
		&"taken": stage.taken.duplicate(),
		&"flag": _arena.reached_flag(),
		&"lives": stage.lives,
		&"home": stage.walkers.filter(stage.is_home).size(),
		&"props": stage.props.map(_state_of),
		&"turned": 0 if stage.boss == null else stage.boss.turned,
		&"held": 0.0 if stage.boss == null else stage.boss.held,
	}
	if not _was.is_empty():
		_watch_pieces(now, delta)
		_watch_party(now)
		_watch_props(now)
		_watch_boss(now)
	_was = now
	hum(&"glide_loop", _is_anyone(&"glide"))
	hum(&"slide_loop", _is_anyone(&"slide"))
	var spinning: Vector3 = Vector3.INF
	for piece: Piece in stage.pieces:
		if piece.data.kind == SolidData.Kind.SPIT and piece.value != 0.0:
			spinning = _nearer(piece.data.top, spinning)
	hum(&"skewer_loop", spinning.is_finite(), spinning)


func _is_anyone(doing: StringName) -> bool:
	return _arena.players.any(
		func(player: Player) -> bool:
			return player.doing() == doing and _away(player.position) <= EARSHOT
	)


func _watch_pieces(now: Dictionary[StringName, Variant], delta: float) -> void:
	var stage: Stage = _arena.stage
	var creaking: Vector3 = Vector3.INF
	var lifting: Vector3 = Vector3.INF
	_dust_in -= delta
	for index: int in stage.pieces.size():
		var piece: Piece = stage.pieces[index]
		var top: Vector3 = piece.frame() * piece.data.top
		var moved: bool = now[&"values"][index] != _was[&"values"][index]
		if piece.data.kind == SolidData.Kind.PLATE and moved:
			ring(&"latch", top)
			puff(top, PARTY, 12, 3.0)
			noted.emit("CAP_GATE")
		elif piece.data.kind == SolidData.Kind.LIFT and moved:
			lifting = _nearer(top, lifting)
		elif piece.is_broken() and now[&"values"][index] > _was[&"values"][index]:
			ring(&"board_snap", top)
			puff(top, [DUST], 18, 4.0)
			noted.emit("CAP_SNAP")
		if piece.is_strained(stage.balance):
			creaking = _nearer(top, creaking)
			if _dust_in <= 0.0:
				puff(top + Vector3.DOWN * 0.3, [DUST], 4)
	if _dust_in <= 0.0:
		_dust_in = CREAK_DUST_EVERY
	var was_lifting: bool = _loops.has(&"lift_loop") and _loops[&"lift_loop"].playing
	var was_creaking: bool = _loops.has(&"creak_loop") and _loops[&"creak_loop"].playing
	hum(&"lift_loop", lifting.is_finite(), lifting)
	if was_lifting and not lifting.is_finite():
		ring(&"lift_stop")
	hum(&"creak_loop", creaking.is_finite(), creaking)
	if not was_creaking and creaking.is_finite() and _away(creaking) <= EARSHOT:
		noted.emit("CAP_CREAK")


## A grelha range quando o peso certo chega, e derruba brasa quando vira.
func _watch_boss(now: Dictionary[StringName, Variant]) -> void:
	var boss: Boss = _arena.stage.boss
	if boss == null:
		return
	if now[&"held"] > 0.0 and _was[&"held"] == 0.0:
		noted.emit("CAP_GRILL")
	if now[&"turned"] > _was[&"turned"]:
		var tipped: Vector3 = boss.middle()
		tipped.x += boss.side_at(now[&"turned"] - 1) * 2.5
		ring(&"grill_tip", tipped)
		puff(tipped + Vector3.DOWN, EMBERS, 36, 7.0)
		noted.emit("CAP_GRILL_TIP")


func _nearer(one: Vector3, two: Vector3) -> Vector3:
	return one if not two.is_finite() or _away(one) < _away(two) else two


func _watch_party(now: Dictionary[StringName, Variant]) -> void:
	var stage: Stage = _arena.stage
	for index: int in stage.taken.size():
		if now[&"taken"][index] != 0 and _was[&"taken"][index] == 0:
			ring(&"piece")
			puff(stage.level.shards[index] + Vector3.UP * 0.5, PARTY, 18, 4.0)
			noted.emit("CAP_PIECE")
	if now[&"flag"] > _was[&"flag"]:
		ring(&"flag")
		puff(stage.level.flags[now[&"flag"]] + Vector3.UP, PARTY, 12, 3.0)
	if now[&"lives"] < _was[&"lives"]:
		ring(&"danger" if now[&"lives"] == 1 else &"life_lost")
	if now[&"home"] > _was[&"home"]:
		ring(&"goal")
		puff(stage.level.goal + Vector3.UP, PARTY, 24, 5.0)


## De quem é, se está no chão e se está na fase.
func _state_of(prop: Prop) -> Array:
	return [prop.held_by, prop.on != Body.AIR, prop.is_out()]


func _watch_props(now: Dictionary[StringName, Variant]) -> void:
	for index: int in _arena.stage.props.size():
		var prop: Prop = _arena.stage.props[index]
		var state: Array = now[&"props"][index]
		var before: Array = _was[&"props"][index]
		var at: Vector3 = _arena.shown_thing(index)
		if prop.is_power() and state[0] != before[0]:
			ring(&"power_on" if state[0] != 0 else &"power_off", at)
			puff(at, PARTY, 9, 3.0)
		elif state[1] and not before[1] and not before[2]:
			ring(&"sack_drop", at)
			puff(at, [DUST], 5)
