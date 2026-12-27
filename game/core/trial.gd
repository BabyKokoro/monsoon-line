class_name Trial
extends RefCounted
## The trial version is the workshop: it has tools and unlocked things that never reach the real game.
## It is a separate export with the feature "trial". Started from the editor or by the tests, the game is a trial too.

static var forced: int = -1   # tests set 0 to see what the real game shows

static func on() -> bool:
	if forced >= 0:
		return forced == 1
	return OS.has_feature("trial") or OS.has_feature("editor")
