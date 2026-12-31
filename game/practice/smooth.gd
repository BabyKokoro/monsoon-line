class_name Smooth
extends RefCounted
## Keeps the picture smooth: a little less sharp when the laptop cannot keep up, and sharp again later.

var scene: Practice
var easy: int = 0              # 1: Ultra draws its edges with half the samples, because the laptop was too slow
var _tries: int = 0             # how often the full samples were tried again
var top: float = 1.0
var _slow: float = 0.0
var _quick: float = 0.0
## Milliseconds of work for one picture, as the page measures them: x the processor, y the graphics card (below zero: not known).
var work: Vector2 = Vector2(0.0, -1.0)
var _work_wait: float = 0.0

func _init(practice: Practice) -> void:
	scene = practice

func _ask_work(delta: float) -> void:
	_work_wait -= delta
	if _work_wait > 0.0 or not OS.has_feature("web"):
		return
	_work_wait = 0.5
	var two: PackedStringArray = str(JavaScriptBridge.eval("window.monsoon&&window.monsoon.work?window.monsoon.work():'0,-1'")).split(",")
	if two.size() == 2:
		work = Vector2(two[0].to_float(), two[1].to_float())
		scene.hud.work = work

## A smaller picture only helps when the graphics card is the slow one.
static func card_is_slow(w: Vector2, frame: float = 1.0 / 60.0) -> bool:
	return w.y > frame * 780.0 if w.y >= 0.0 else w.x < frame * 780.0

## Lowers the drawing resolution a little when the laptop cannot keep up, and raises it again later.
func tick(delta: float) -> void:
	if scene.player.remote or delta > 0.25:
		return
	_ask_work(delta)
	# With a frame limit there is more time for each picture, and a slower rate is what the player asked for.
	var frame: float = 1.0 / float(scene.menu.limit if scene.menu.limit > 0 and scene.menu.limit < 60 else 60)
	_slow = maxf(0.0, _slow + (delta if delta > frame * 1.2 else -delta * 0.5))
	_quick = _quick + delta if delta < frame * 1.05 or not card_is_slow(work, frame) else maxf(0.0, _quick - delta * 4.0)
	var view: Viewport = scene.get_viewport()
	if _slow > 1.2:
		_slow = 0.0
		if not card_is_slow(work, frame):
			PerfWalker.easy_from = 20.0   # the processor is the slow one: fewer leg movements far away
			return
		_quick = 0.0
		# Smoother edges go first. They cost a lot, and nobody misses them as much as a sharp picture.
		if scene.menu.quality == 3 and easy == 0:
			easy = 1
			view.msaa_3d = Viewport.MSAA_2X
		else:
			view.scaling_3d_scale = maxf(0.6, view.scaling_3d_scale - 0.1)
	elif _quick > 8.0 and (work.y < 0.0 or work.y < frame * 660.0):
		_quick = 0.0
		if view.scaling_3d_scale < top - 0.001:
			view.scaling_3d_scale = minf(top, view.scaling_3d_scale + 0.05)
		elif easy == 1 and _tries < 2:
			_tries += 1
			easy = 0
			view.msaa_3d = Viewport.MSAA_4X
