class_name StoryShot
extends Resource

## Uma página da história: um retrato parado, montado com as pessoas e os objetos do
## jogo sobre a fase sem ninguém. O texto fica em `ui/texts.csv`.

## O ponto da fase no meio do que a faixa de texto deixa livre.
@export var aim: Vector3
## Quem aparece, por `Balance.Who`: x, y, z e o giro em graus; 0 olha para +x.
@export var people: Dictionary[int, Vector4]
## A animação de cada um; quem não está aqui fica em `idle`.
@export var poses: Dictionary[int, StringName]
## Objetos, blocos e bandeirinhas só desta página.
@export var look: CityLook
