class_name GameLobby
extends Node

## Quem está na sala e em que tela quem hospeda está, igual em todos os lados. Quem
## hospeda é o dono da lista e a manda inteira a cada mudança; o convidado só pede o
## próprio personagem.

signal changed
## O personagem pedido já tinha dono.
signal refused


class Member:
	extends RefCounted

	var id: int = 0
	## Ao entrar, o primeiro personagem livre.
	var who: Balance.Who = Balance.Who.SEAMSTRESS
	## Já confirmou o personagem.
	var chosen: bool = false
	## Relógio acertado: pode entrar na próxima fase.
	var ready: bool = false
	## Está na fase de agora.
	var playing: bool = false
	## Aceitou pular a cena de agora.
	var skipping: bool = false


## Em ordem de entrada. Vazia fora de sala.
var members: Array[Member] = []
## Tela de quem hospeda: `room`, `map`, `pick`, `before`, `level` ou `after`.
var place: StringName = &"room"
var level: StringName = &""
var difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM
## As cidades vencidas por quem abriu a sala, como em `Journey.saved`.
var won: Dictionary[StringName, Vector2i] = {}


func _init() -> void:
	# O RPC acha o nó pelo caminho, que precisa ser igual em todos.
	name = "Lobby"


func is_open() -> bool:
	return not members.is_empty()


func me() -> Member:
	return find(multiplayer.get_unique_id())


func find(id: int) -> Member:
	for member: Member in members:
		if member.id == id:
			return member
	return null


func owner_of(who: Balance.Who) -> Member:
	for member: Member in members:
		if member.who == who:
			return member
	return null


## Quantas pessoas entram na próxima fase.
func count_ready() -> int:
	return members.filter(func(member: Member) -> bool: return member.ready).size()


## Quantas dessas aceitaram pular a cena.
func count_skipping() -> int:
	return members.filter(func(one: Member) -> bool: return one.ready and one.skipping).size()


## Quem já acertou o relógio e ainda não confirmou o personagem.
func undecided() -> Member:
	for member: Member in members:
		if member.id != 1 and member.ready and not member.chosen:
			return member
	return null


func clear() -> void:
	members.clear()
	place = &"room"
	changed.emit()


## De quem hospeda, com a sala aberta.
func open(who: Balance.Who, how_hard: Balance.Difficulty, which: StringName) -> void:
	difficulty = how_hard
	level = which
	add(1)
	me().who = who
	me().chosen = true
	me().ready = true
	share()


func add(id: int) -> void:
	if find(id) != null:
		return
	var member: Member = Member.new()
	member.id = id
	for who: int in Balance.Who.values():
		if owner_of(who as Balance.Who) == null:
			member.who = who as Balance.Who
			break
	members.append(member)
	share()


func remove(id: int) -> void:
	var member: Member = find(id)
	if member != null:
		members.erase(member)
		share()


func mark_ready(id: int) -> void:
	var member: Member = find(id)
	if member != null and not member.ready:
		member.ready = true
		share()


func go_to(where: StringName) -> void:
	place = where
	for member: Member in members:
		member.playing = false
		member.skipping = false
	share()


## Começa a fase com quem está pronto, e devolve o personagem de cada um.
func begin(which: StringName) -> Dictionary[int, int]:
	var crew: Dictionary[int, int] = {}
	level = which
	place = &"level"
	for member: Member in members:
		member.playing = member.ready
		if member.ready:
			crew[member.id] = member.who
	share()
	return crew


func set_level(which: StringName) -> void:
	level = which
	share()


func set_difficulty(how_hard: Balance.Difficulty) -> void:
	difficulty = how_hard
	share()


## Pede o personagem para quem joga aqui.
func choose(who: Balance.Who) -> void:
	if multiplayer.is_server():
		_give(1, who)
	else:
		_ask.rpc_id(1, who)


@rpc("any_peer", "call_remote", "reliable")
func _ask(who: int) -> void:
	if multiplayer.is_server():
		_give(multiplayer.get_remote_sender_id(), who)


## O pedido vem da rede: só vale de quem está na sala, na hora da escolha.
func _give(id: int, who: int) -> void:
	var member: Member = find(id)
	if member == null or place == &"level" or who < 0 or who >= Balance.Who.size():
		return
	var owner_now: Member = owner_of(who as Balance.Who)
	if owner_now != null and owner_now != member and not owner_now.chosen:
		# Ainda era só a sugestão da entrada: troca com quem escolheu.
		owner_now.who = member.who
	elif owner_now != null and owner_now != member:
		if id == 1:
			refused.emit()
		else:
			_refuse.rpc_id(id)
		return
	member.who = who as Balance.Who
	member.chosen = true
	share()


## Aceita pular a cena, ou volta atrás.
func skip(on: bool) -> void:
	if multiplayer.is_server():
		_mark_skip(1, on)
	else:
		_ask_skip.rpc_id(1, on)


@rpc("any_peer", "call_remote", "reliable")
func _ask_skip(on: bool) -> void:
	if multiplayer.is_server():
		_mark_skip(multiplayer.get_remote_sender_id(), on)


## O pedido pode chegar com a cena já acabada.
func _mark_skip(id: int, on: bool) -> void:
	var member: Member = find(id)
	if member == null or not place in [&"before", &"after"] or member.skipping == on:
		return
	member.skipping = on
	share()


@rpc("authority", "call_remote", "reliable")
func _refuse() -> void:
	refused.emit()


func share() -> void:
	if multiplayer.is_server():
		won = Journey.saved()
		var rows: Array[Array] = []
		for member: Member in members:
			var state: Array = [member.chosen, member.ready, member.playing, member.skipping]
			rows.append([member.id, member.who] + state)
		for peer: int in multiplayer.get_peers():
			_receive.rpc_id(peer, rows, place, level, difficulty, won)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive(
	rows: Array,
	where: StringName,
	which: StringName,
	how_hard: int,
	done: Dictionary[StringName, Vector2i]
) -> void:
	members.clear()
	for row: Array in rows:
		var member: Member = Member.new()
		member.id = row[0]
		member.who = posmod(row[1], Balance.Who.size()) as Balance.Who
		member.chosen = row[2]
		member.ready = row[3]
		member.playing = row[4]
		member.skipping = row[5]
		members.append(member)
	place = where
	level = which
	won = done
	difficulty = clampi(how_hard, 0, 2) as Balance.Difficulty
	changed.emit()
