extends SceneTree
## What the processor does in the first seconds after START: for each tenth of a second the longest and the usual step, and what it was spent on.
## Without a picture. A browser needs about 2.5 times as long for the same script, the laptop of the owner another two times.
## Usage: sh tools/dev/measure/run.sh start . /tmp/start.txt 0.3 legend      WAIT=pictures behind the menu before START (default 60)
var s: Practice
func _initialize() -> void: go()

func timed(what: Callable) -> float:
	var from: int = Time.get_ticks_usec()
	what.call()
	return (Time.get_ticks_usec() - from) / 1000.0

func go() -> void:
	seed(int(OS.get_environment("SEED")))
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	var wait: int = int(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 60
	for i: int in 2: await process_frame
	s.set_process(false)
	s.player.remote = true
	var known_at_start: int = s.squad.ground._opens.size()
	for i: int in wait:
		await physics_frame
		s._process(1.0 / 60.0)
	s.squad.level = OS.get_environment("LEVEL")
	s.start(); s.rules.line_up(); s.respawn()
	var rows: Array = []
	var learning: Array[float] = []
	for f: int in int(float(OS.get_environment("MUCH")) * 3600.0):
		await physics_frame
		var g: BotMap = s.squad.ground
		if g._opens.size() < g.size() and g.has_method("learn"):
			var t: float = timed(g.learn)
			learning.append(t)
		rows.append([timed(func() -> void: s._process(1.0 / 60.0)), learning[-1] if learning.size() > rows.size() else 0.0])
	print("SHOT places known after loading %d, after %d pictures in the menu all but %d" % [known_at_start, wait, s.squad.ground.size() - s.squad.ground._opens.size()])
	learning.sort()
	if not learning.is_empty():
		print("SHOT learn(): %d pictures, %.2f ms usually, %.2f at most, %.0f ms in all" % [learning.size(), learning[learning.size() / 2], learning[-1], learning.reduce(func(a: float, b: float) -> float: return a + b, 0.0)])
	for from: int in range(0, rows.size(), 60):
		var part: Array = rows.slice(from, from + 60).map(func(r: Array) -> float: return r[0] + r[1])
		part.sort()
		print("SHOT second %2d: usual %.2f ms, 95%% %.2f, longest %.2f" % [from / 60, part[part.size() / 2], part[int(part.size() * 0.95)], part[-1]])
	quit()
