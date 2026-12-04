class_name BreedChallengeSim
extends RefCounted
## One normalized axis: right on desktop, up on mobile. Fixed 60 Hz simulation.
enum State { READY, PLAYING, PAUSED, SUCCESS, FAILED, CANCELLED }
const STEP := 1.0/60.0
const HOLD_ACCEL := 2.1
const RELEASE_ACCEL := 1.65
const MAX_BAR_SPEED := .68
const BAR_LENGTHS := [.24,.28,.32,.36,.40]
const PROFILES := [
	[.15,.60,1.6,2.2,.08,.18,.25,0.0],
	[.22,.88,1.2,1.8,.10,.26,.20,0.0],
	[.30,1.20,.9,1.4,.15,.36,.15,.10],
	[.40,1.60,.65,1.1,.18,.46,.12,.20],
	[.50,2.00,.5,.9,.22,.56,.10,.30]]
var state := State.READY
var bar := .5
var bar_velocity := 0.0
var face := .5
var face_velocity := 0.0
var progress := .35
var bar_length: float
var target_grade: int
var elapsed := 0.0
var ready_left := .8
var inside := true
var warning := 0.0
var rng: Rng
var _accumulator := 0.0
var _target := .5
var _hold := 1.0
var _dash_left := 0.0
var _last_dash := -10.0
var _last_direction := 0
var _reversals := 0
var _rested := false
var _outside := 0.0

func _init(own_grade: int, other_grade: int, seed_value: String) -> void:
	bar_length = BAR_LENGTHS[clampi(own_grade,0,4)]
	target_grade = clampi(other_grade,0,4)
	rng = Rng.new(seed_value)

func advance(delta: float, held: bool) -> void:
	if state not in [State.READY,State.PLAYING]: return
	_accumulator += clampf(delta,0,.1)
	while _accumulator+1e-9 >= STEP:
		_accumulator -= STEP
		_tick(held)
		if state not in [State.READY,State.PLAYING]:
			_accumulator = 0
			break

func pause() -> void:
	if state in [State.READY,State.PLAYING]:
		state = State.PAUSED
		_accumulator = 0

func resume() -> void:
	if state == State.PAUSED:
		ready_left = .8
		state = State.READY

func cancel() -> void:
	if state not in [State.SUCCESS,State.FAILED]: state = State.CANCELLED

func _tick(held: bool) -> void:
	if state == State.READY:
		ready_left -= STEP
		if ready_left <= 0: state = State.PLAYING
		return
	elapsed += STEP
	bar_velocity = clampf(bar_velocity+(HOLD_ACCEL if held else -RELEASE_ACCEL)*STEP,-MAX_BAR_SPEED,MAX_BAR_SPEED)
	bar += bar_velocity*STEP
	if bar < bar_length/2 or bar > 1-bar_length/2:
		bar = clampf(bar,bar_length/2,1-bar_length/2)
		bar_velocity = 0
	_move_face()
	inside = absf(face-bar)<=bar_length/2
	if inside:
		_outside = 0
		progress += .12*STEP
	else:
		_outside += STEP
		if elapsed>.65 and _outside>.1: progress -= .08*STEP
	progress = clampf(progress,0,1)
	if progress >= 1: state = State.SUCCESS
	elif progress <= 0 or elapsed >= 30: state = State.FAILED

func _choose_target() -> void:
	var p: Array = PROFILES[target_grade]
	_hold = rng.range_f(p[2],p[3])
	if not _rested and rng.chance(p[6]):
		_rested = true
		_target = face
		face_velocity = 0
		_hold = rng.range_f(.25,.45)
		return
	_rested = false
	var direction := 1 if rng.chance(.5) else -1
	if face<.15: direction = 1
	elif face>.85: direction = -1
	elif _reversals>=2: direction = _last_direction
	_reversals = _reversals+1 if _last_direction!=0 and direction!=_last_direction else 0
	_last_direction = direction
	var distance := rng.range_f(p[4],p[5])
	if elapsed>1 and elapsed-_last_dash>=2 and rng.chance(p[7]):
		warning = .18
		_dash_left = .4
		_last_dash = elapsed
		distance = [.0,.0,.3,.4,.5][target_grade]
		face_velocity = 0
	_target = clampf(face+direction*distance,.05,.95)

func _move_face() -> void:
	if warning>0:
		warning = maxf(0,warning-STEP)
		return
	if _dash_left<=0:
		_hold -= STEP
		if _hold<=0:
			_choose_target()
			if warning>0: return
	var p: Array = PROFILES[target_grade]
	var speed: float = p[0]*(1.25 if _dash_left>0 else 1.0)
	var acceleration: float = p[1]*(1.5 if _dash_left>0 else 1.0)
	var desired := clampf((_target-face)*4,-speed,speed)
	face_velocity = move_toward(face_velocity,desired,acceleration*STEP)
	var previous := face
	face = clampf(face+face_velocity*STEP,.05,.95)
	if (_target-previous)*(_target-face)<=0:
		face = _target
		face_velocity = 0
	if face<=.05 or face>=.95: face_velocity = 0
	_dash_left = maxf(0,_dash_left-STEP)
