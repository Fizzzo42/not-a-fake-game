class_name Spring
extends RefCounted
## Reusable damped-spring + iOS-style rubber-band helpers (all frame-rate independent).
##   var s := Spring.new(0.0, 9.0, 0.55)   # value, angular frequency (rad/s), damping ratio (<1 = bouncy overshoot)
##   s.target = 3.0; s.update(dt); use s.x
## Static helpers work on plain floats / Vector2 / Vector3 when you keep (x, v) yourself.

var x = 0.0
var v = 0.0
var target = 0.0
var freq := 9.0
var zeta := 0.55

func _init(start = 0.0, f := 9.0, z := 0.55) -> void:
	x = start
	target = start
	v = start * 0.0
	freq = f
	zeta = z

func update(dt: float):
	var r := step(x, v, target, freq, zeta, dt)
	x = r[0]
	v = r[1]
	return x

func kick(impulse) -> void:
	v += impulse

func snap(val) -> void:
	x = val
	target = val
	v = val * 0.0

func settled(eps := 0.001) -> bool:
	return absf(_len(x - target)) < eps and absf(_len(v)) < eps * 10.0

static func _len(a) -> float:
	if a is float or a is int:
		return float(a)
	return a.length()

## One damped-spring integration step (semi-implicit Euler, sub-stepped so stiff springs stay stable).
## Works for float, Vector2 and Vector3. Returns [x, v].
static func step(x, v, target, f: float, z: float, dt: float) -> Array:
	var n := maxi(1, int(ceil(dt * f / 0.35)))
	var h := dt / float(n)
	var k := f * f
	var c := 2.0 * z * f
	for i in n:
		var a = (target - x) * k - v * c
		v += a * h
		x += v * h
	return [x, v]

## iOS rubber band: how far content visibly moves when dragged `over` past the edge of a `dim`-sized view.
static func rubber(over: float, dim: float, c := 0.55) -> float:
	if over == 0.0:
		return 0.0
	var s := signf(over)
	var o := absf(over)
	return s * (1.0 - 1.0 / (o * c / dim + 1.0)) * dim

## Clamp `val` into [lo, hi] with rubber-band resistance outside the range.
static func rubber_clamp(val: float, lo: float, hi: float, dim: float, c := 0.55) -> float:
	if val < lo:
		return lo + rubber(val - lo, dim, c)
	if val > hi:
		return hi + rubber(val - hi, dim, c)
	return val

## Momentum decay like a UIScrollView flick (deceleration rate per second, ~0.998^1000ms for iOS "normal").
static func decay(v, dt: float, rate := 0.135):
	return v * pow(rate, dt)
