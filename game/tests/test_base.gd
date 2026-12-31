extends SceneTree
## What every test needs: a line for each thing that is checked, the way to wait, and the scene. Run one of the *_test.gd files, not this one.

var failed: int = 0
var scene: Practice

func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failed += 1

func frames(n: int) -> void:
	for i: int in n:
		await physics_frame

## The whole game, as it is after loading.
func open_scene() -> void:
	SoundBank.muted = true
	scene = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await frames(5)
	scene.player.remote = true
	scene.start()

func done() -> void:
	quit(1 if failed > 0 else 0)
