class_name ProgressFile
extends RefCounted

## Fases vencidas (US-18): JSON com `version` e, por fase, a melhor dificuldade e os
## pedaços já achados, com cópia `.bak`. O arquivo é editável por quem joga, então
## tudo o que vem dele é conferido antes de usar.

const VERSION: int = 1
## Limite contra arquivo estragado, não de balanceamento.
const MAX_BYTES: int = 1 << 20

## Vazio não lê nem grava. Sem janela não há quem jogue: assim teste e robô nunca
## tocam no progresso de verdade. O teste que precisa de arquivo troca o caminho.
static var path: String = "" if DisplayServer.get_name() == "headless" else "user://progress.json"


## Maior dificuldade em que a fase foi vencida, ou -1.
static func best(level: StringName) -> int:
	return _levels().get(String(level), {}).get("difficulty", -1)


## Índices dos pedaços já achados na fase, somando todas as vitórias.
static func shards(level: StringName) -> Array:
	return _levels().get(String(level), {}).get("shards", [])


## Guarda a vitória, se trouxer algo novo. Falso se não gravou.
static func record(
	level: StringName, difficulty: Balance.Difficulty, found: PackedInt32Array = []
) -> bool:
	if path == "":
		return false
	var main: Dictionary = _read(path)
	# Regravar um formato que este jogo não conhece apagaria o que veio depois.
	if _is_newer(main) or _is_newer(_read(path + ".bak")):
		return false
	var all: Array = shards(level)
	for shard: int in found:
		if not all.has(shard):
			all.append(shard)
	if best(level) >= difficulty and all.size() == shards(level).size():
		return true
	var levels: Dictionary = _levels()
	levels[String(level)] = {"difficulty": maxi(best(level), difficulty), "shards": all}
	return _store(levels, not main.is_empty())


## Escreve ao lado, confere e troca. `keep`: o arquivo de agora presta e vira cópia.
static func _store(levels: Dictionary, keep: bool) -> bool:
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "levels": levels}))
	file.close()
	# Disco cheio deixa o arquivo pela metade: só troca o que abre de volta.
	if _read(temporary).is_empty():
		return false
	# Principal estragado não pode substituir a cópia que ainda abre.
	if keep and DirAccess.copy_absolute(path, path + ".bak") != OK:
		return false
	return DirAccess.rename_absolute(temporary, path) == OK


## Leva os dados de qualquer versão antiga à atual, um passo por versão.
static func upgrade(data: Dictionary) -> Dictionary:
	var upgraded: Dictionary = data.duplicate()
	# 0: só a lista `won`, sem `version` nem dificuldade.
	if upgraded.get("version", 0) == 0:
		var levels: Dictionary = {}
		if upgraded.get("won") is Array:
			for level: Variant in upgraded["won"]:
				levels[level] = {"difficulty": Balance.Difficulty.EASY}
			upgraded["levels"] = levels
		upgraded["version"] = 1
	return upgraded


static func _levels() -> Dictionary:
	if path == "":
		return {}
	var data: Dictionary = _read(path)
	if data.is_empty():
		data = _read(path + ".bak")
	return data.get("levels", {})


## A versão e as fases, já com números inteiros. Vazio quando não abre ou o conteúdo
## não vale. De uma versão mais nova vem a versão e, se der para entender, as fases.
static func _read(from: String) -> Dictionary:
	if not FileAccess.file_exists(from):
		return {}
	var file: FileAccess = FileAccess.open(from, FileAccess.READ)
	# Grande demais para ler pode ser de uma versão mais nova: não se regrava.
	if file == null or file.get_length() > MAX_BYTES:
		return {} if file == null else {"version": VERSION + 1}
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	var version: Variant = data.get("version", 0)
	if not _is_count(version):
		return {}
	# Um número enorme viraria negativo em `int` e pareceria versão antiga.
	var known: int = int(minf(version, VERSION + 1))
	if known <= VERSION:
		data = upgrade(data)
	var saved: Variant = data.get("levels")
	if saved is Dictionary and saved.keys().all(_is_level.bind(saved)):
		var levels: Dictionary = {}
		for id: String in saved:
			var found: Array = saved[id].get("shards", []).map(
				func(at: float) -> int: return int(at)
			)
			levels[id] = {"difficulty": int(saved[id]["difficulty"]), "shards": found}
		return {"version": maxi(known, VERSION), "levels": levels}
	return {"version": known} if known > VERSION else {}


static func _is_level(id: Variant, saved: Dictionary) -> bool:
	if not (id is String and saved[id] is Dictionary):
		return false
	var difficulty: Variant = saved[id].get("difficulty")
	if not _is_count(difficulty) or difficulty > Balance.Difficulty.HARD:
		return false
	var found: Variant = saved[id].get("shards", [])
	return found is Array and found.all(_is_count)


## O JSON da Godot entrega todo número como `float`.
static func _is_count(value: Variant) -> bool:
	if not (value is float or value is int):
		return false
	var number: float = value
	return is_finite(number) and number >= 0.0 and number == floorf(number)


static func _is_newer(data: Dictionary) -> bool:
	return data.get("version", 0) > VERSION
