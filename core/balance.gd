class_name Balance
extends Resource

## Números do jogo, seção 4 do GDD. Os valores moram em `data/balance.tres`.
## Ângulos em graus, distâncias em metros, tempo em segundos.

enum Difficulty { EASY, MEDIUM, HARD }
enum Who { SEAMSTRESS, ACCORDIONIST, VENDOR, MASON }
## Balão e milho são poderes: vestem quem encosta e não ocupam as mãos.
enum Thing { SACK, BOX, BARREL, BALLOON, CORN }

@export_group("Peso")
## Por personagem, na ordem de `Who`.
@export var who_weight: PackedInt32Array
## Por objeto, na ordem de `Thing`.
@export var thing_weight: PackedInt32Array

@export_group("Movimento")
@export var walk_speed: float
## Quanto cada unidade de peso carregada tira da velocidade.
@export var speed_per_weight: float
@export var min_speed: float
@export var gravity: float
@export var jump_height: float
@export var respawn_after: float
## Desnível que se sobe andando.
@export var step_up: float

@export_group("Habilidades")
@export var second_jump_height: float
## Queda da costureira com o pano aberto, em metros por segundo.
@export var glide_fall: float
## Peso que a pancada do pedreiro soma, e por quanto tempo.
@export var slam_weight: int
@export var slam_seconds: float

@export_group("Vidas")
## Da equipe com uma pessoa, na ordem de `Difficulty`.
@export var lives: PackedInt32Array
@export var lives_per_extra: int
## Distância, no plano, em que se encosta numa bandeira.
@export var flag_reach: float

@export_group("Agarrar e arremessar")
@export var grab_reach: float
## Por personagem, na ordem de `Who`, medido no chão de quem arremessa.
@export var throw_distance: PackedFloat32Array
## Quanto o arremesso sobe acima da mão.
@export var throw_height: float
@export var thing_back_after: float

@export_group("Empurrão")
@export var push_distance: float
## Quanto dura o tranco: a distância sai em velocidade constante.
@export var push_seconds: float
@export var push_reach: float
## Intervalo entre dois empurrões da mesma pessoa.
@export var push_every: float
## Quanto quem voltou de uma queda fica sem poder ser empurrado.
@export var push_grace: float

@export_group("Poderes")
## Peso de quem está com o balão, e quanto o milho soma.
@export var balloon_weight: int
@export var corn_weight: int
## Conta desde que alguém pega, e não recomeça ao passar adiante.
@export var power_seconds: float
@export var power_reach: float

@export_group("Pedaços")
@export var shard_reach: float

@export_group("Boia")
@export var buoy_sink: float
@export var buoy_max: float
@export var buoy_speed: float

@export_group("Elevador")
## Quanto cada lado sobe ou desce a partir do meio.
@export var lift_travel: float
@export var lift_speed: float

@export_group("Gangorra")
## Graus por unidade de peso e metro, na ordem de `Difficulty`.
@export var seesaw_stiffness: PackedFloat32Array
@export var seesaw_speed: float
@export var seesaw_max: float
@export var slip_angle: float
## Velocidade ao passar do ângulo de escorregar, mais um tanto por grau acima.
@export var slide_base: float
@export var slide_per_degree: float
@export var slide_max: float

## Parte do limite a partir da qual a peça range e treme.
@export var strain: float

@export_group("Trava")
## Metros por segundo com que a passagem aberta desce.
@export var gate_speed: float

@export_group("Tábua frágil")
## Quanto fica quebrada.
@export var plank_back_after: float

@export_group("Chefe")
## Distância da borda ao centro da grelha, em metros.
@export var boss_arm: float
## Peso vezes distância que vira a grelha, na ordem de `Difficulty`, e por quanto tempo.
@export var boss_need: PackedInt32Array
@export var boss_hold: float
## Quanto o espeto arrasta quem pisa nele, em metros por segundo. Um por virada: a
## quantidade é a de vezes que a grelha precisa virar.
@export var spit_speed: PackedFloat32Array

@export_group("Apontar")
## Quanto o lugar apontado fica à vista e quanto esperar para apontar de novo.
@export var ping_seconds: float
@export var ping_every: float
## À frente de quem aponta com o controle.
@export var ping_distance: float
## O mais longe que dá para apontar.
@export var ping_reach: float


func speed_with(carried: int) -> float:
	return maxf(min_speed, walk_speed - speed_per_weight * carried)


## Velocidade para cima que alcança `height`.
func rise_for(height: float) -> float:
	return sqrt(2.0 * gravity * height)


## Velocidade de quem escorrega, para o lado baixo. Ângulo positivo desce em +x.
func slide_at(angle: float) -> float:
	var over: float = absf(angle) - slip_angle
	if over <= 0.0:
		return 0.0
	return signf(angle) * minf(slide_max, slide_base + slide_per_degree * over)
