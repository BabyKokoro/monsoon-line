class_name Praise
extends RefCounted
## What the commentator has to say about the kills of one person. "In a row" means without going down in between, however long it takes.

## The rarest first: that one is spoken, the others are only written.
const RANK: Array[String] = ["monsoon", "unstoppable", "mass_kill", "piercing_shot", "chain_stopper", "chain_slugger", "chain_killer", "first_blood", "revenge", "long_shot", "last_round", "triple_kill", "chain_headshot", "double_kill", "headshot"]
const LONG: float = 34.0         # metres of a long shot
const STOPPER: int = 4           # kills in a row of somebody whose end is worth a word

var row: int = 0                 # kills in this life
var heads: int = 0               # the last kills that were all headshots
var blades: int = 0              # and all with the knife
var nemesis: int = -1            # who brought this person down last
var _opened: bool = false

## This person went down.
func over(by: int) -> void:
	row = 0
	heads = 0
	blades = 0
	if by >= 0:
		nemesis = by

## kills: everybody who fell at the same moment, as {victim, head, with, far, row: how many the victim had in a row, last: with the last round}.
## first: nobody had fallen before in this match. Returns the lines, the rarest first.
func judge(kills: Array[Dictionary], first: bool) -> Array[String]:
	var found: Dictionary = {}
	if kills.is_empty():
		return []
	var kind: String = Items.weapon(kills[0]["with"])["class"]
	for k: Dictionary in kills:
		var what: String = Items.weapon(k["with"])["class"]
		row += 1
		heads = heads + 1 if k["head"] else 0
		blades = blades + 1 if what == "Knife" else 0
		if k["head"]:
			found["headshot"] = true
		if heads >= 2:
			found["chain_headshot"] = true
		if blades >= 2:
			found["chain_slugger"] = true
		if row == 2:
			found["double_kill"] = true
		elif row == 3:
			found["triple_kill"] = true
		elif row == 7:
			found["unstoppable"] = true
		elif row == 10:
			found["monsoon"] = true
		elif row >= 4:
			found["chain_killer"] = true
		if int(k["row"]) >= STOPPER:
			found["chain_stopper"] = true
		if k["victim"] == nemesis:
			found["revenge"] = true
			nemesis = -1
		if k["last"]:
			found["last_round"] = true
		if float(k["far"]) >= LONG and what != "Grenade":
			found["long_shot"] = true
	if kills.size() > 1:
		if kind == "Grenade":
			found["mass_kill"] = true
		elif kind == "Sniper":
			found["piercing_shot"] = true
	if first and not _opened:
		_opened = true
		found["first_blood"] = true
	# The bigger word takes the place of the smaller one.
	if found.has("chain_headshot"):
		found.erase("headshot")
	if found.has("triple_kill"):
		found.erase("double_kill")
	var lines: Array[String] = []
	for line: String in RANK:
		if found.has(line):
			lines.append(line)
	# After the fourth, one more in a row is no longer the rarest thing about a kill.
	if row > 4 and lines.has("chain_killer") and lines.size() > 1:
		lines.erase("chain_killer")
		lines.append("chain_killer")
	return lines
