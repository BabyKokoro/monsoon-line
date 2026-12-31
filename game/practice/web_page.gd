class_name WebPage
extends RefCounted
## The page in the browser around the game: full screen, the frame limit, and the numbers that the browser test reads. Does nothing outside a browser.

var scene: Practice
var _tested: int = -1           # 1 when the browser test is watching

func _init(practice: Practice) -> void:
	scene = practice

func _tell(what: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon." + what)

## Everything is loaded: the page takes its loading screen away.
func ready() -> void:
	_tell("ready()")

## The page has to know that somebody plays, also without full screen: then it keeps the browser's own shortcuts away from the game.
func play(full_screen: bool) -> void:
	_tell("play(%s)" % ("true" if full_screen else "false"))

func pause() -> void:
	_tell("pause()")

func wants(full_screen: bool, limit: int) -> void:
	_tell("wants(%s)" % ("true" if full_screen else "false"))
	_tell("limit&&window.monsoon.limit(%d)" % limit)
	if not OS.has_feature("web"):
		Engine.max_fps = limit

## Lets the browser test read the numbers. Used only when the address ends in ?test.
func report() -> void:
	if _tested < 0:
		_tested = 1 if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")) == "?test" else 0
	if _tested == 1:
		JavaScriptBridge.eval("window.game=" + JSON.stringify({"x": scene.player.position.x, "z": scene.player.position.z, "heading": scene.player.heading, "shots": scene.weapons.shots, "weapon": scene.weapons.current, "playing": scene.playing, "crouched": scene.player.want_crouch, "eye": scene.player.eye, "ammo": scene.weapons.ammo[scene.weapons.current], "reserve": scene.weapons.reserve[scene.weapons.current], "inventory": scene.inventory.visible, "health": scene.health, "carried": scene.weapons.carried, "guns": scene.drops.guns.size(), "y": scene.player.position.y, "stab": scene.weapons._stab, "offer": scene.hud.offer, "board": scene.hud.board.visible, "zoom": scene.hud.minimap.zoom, "main": Loadout.chosen["main"], "seconds": scene.score.seconds, "kills": scene.score.people[scene.me]["kills"], "away": scene.away, "fps": scene.hud.fps, "cam": [scene.camera.global_position.x, scene.camera.global_position.y, scene.camera.global_position.z]}))
		# The browser test asks for a step at a place seen from the camera, and listens to which ear gets it.
		var ask: String = str(JavaScriptBridge.eval("var p=window.probe||'';window.probe='';p"))
		if ask.contains(","):
			var at: PackedStringArray = ask.split(",")
			scene.sounds.at("step_stone", scene.camera.global_transform * Vector3(at[0].to_float(), 0.0, at[1].to_float()), 2.0, 5.5, 36.0)
