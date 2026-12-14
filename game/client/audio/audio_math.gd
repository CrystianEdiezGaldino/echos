class_name AudioMath
extends RefCounted
## Contas puras de áudio: compasso por BPM e volume linear -> dB.

const BEATS_PER_BAR := 4
const SILENCE_DB := -80.0
const MIN_AUDIBLE := 0.0001
const BOUNDARY_EPSILON := 0.0005  # segundos


## Duração de um compasso. BPM inválido devolve 0.
static func bar_seconds(bpm: float, beats_per_bar: int = BEATS_PER_BAR) -> float:
	if bpm <= 0.0:
		return 0.0
	return 60.0 / bpm * float(beats_per_bar)


## Segundos até o próximo limite de compasso. Exatamente em cima do limite devolve 0.
static func seconds_to_next_bar(position: float, bpm: float) -> float:
	var bar := bar_seconds(bpm)
	if bar <= 0.0:
		return 0.0
	var rest := fposmod(position, bar)
	if rest < BOUNDARY_EPSILON or bar - rest < BOUNDARY_EPSILON:
		return 0.0
	return bar - rest


## Instante (mesma escala de `position`) do próximo limite de compasso.
static func next_bar_time(position: float, bpm: float) -> float:
	return position + seconds_to_next_bar(position, bpm)


## Índice do compasso (0 = primeiro) dentro do loop.
static func bar_index(position: float, bpm: float) -> int:
	var bar := bar_seconds(bpm)
	if bar <= 0.0:
		return 0
	return int(floorf(position / bar))


## Volume 0..1 das opções vira dB. Zero (ou menos) é silêncio total.
static func volume_to_db(volume: float) -> float:
	var v := clampf(volume, 0.0, 1.0)
	if v < MIN_AUDIBLE:
		return SILENCE_DB
	return linear_to_db(v)
