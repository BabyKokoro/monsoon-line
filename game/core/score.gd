class_name Score
extends RefCounted
## Who brought down whom. The same book is kept in training and in matches; only a match has a target and a time limit.

const HELP: float = 35.0        # this much damage counts as an assist when someone else finishes it

var people: Array[Dictionary] = []
var target: int = 0             # kills a team needs to win; 0 in training
var limit: float = 0.0          # seconds a match lasts; 0 in training
var seconds: float = 0.0
var totals: Dictionary = {"ember": 0, "reef": 0}
var first: int = -1             # who had the first kill
var _harm: Dictionary = {}      # for each living person: who hurt them, and how much

func add(nickname: String, team: String, me: bool = false) -> int:
	people.append({"name": nickname, "team": team, "me": me, "kills": 0, "deaths": 0, "assists": 0, "heads": 0, "row": 0})
	return people.size() - 1

func harm(by: int, victim: int, amount: float) -> void:
	if by < 0 or by == victim:
		return
	var list: Dictionary = _harm.get_or_add(victim, {})
	list[by] = float(list.get(by, 0.0)) + amount

## by is the victim, or -1, when nobody else is to blame.
func down(by: int, victim: int, head: bool) -> void:
	people[victim]["deaths"] += 1
	people[victim]["row"] = 0   # kills since they last went down
	if by >= 0 and by != victim and people[by]["team"] != people[victim]["team"]:
		people[by]["kills"] += 1
		people[by]["row"] += 1
		if first < 0:
			first = by
		if head:
			people[by]["heads"] += 1
		totals[people[by]["team"]] += 1
	for other: int in _harm.get(victim, {}):
		if other != by and other != victim and people[other]["team"] != people[victim]["team"] and float(_harm[victim][other]) >= HELP:
			people[other]["assists"] += 1
	_harm.erase(victim)

## One team, the best first.
func side(team: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool: return p["team"] == team)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["kills"] != b["kills"]:
			return a["kills"] > b["kills"]
		return a["deaths"] < b["deaths"])
	return list

## Time that is left in a match, time that has passed in training.
func clock() -> String:
	var s: int = int(ceilf(maxf(0.0, limit - seconds))) if limit > 0.0 else int(seconds)
	return "%02d:%02d" % [s / 60, s % 60]

func is_over() -> bool:
	return (target > 0 and maxi(totals["ember"], totals["reef"]) >= target) or (limit > 0.0 and seconds >= limit)
