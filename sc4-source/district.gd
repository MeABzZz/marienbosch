# SPDX-License-Identifier: AGPL-3.0-or-later
# Original OpenCity starter economy; all numbers are fictional.
extends RefCounted
const PRICES := {"road": 40, "homes": 180, "shops": 230, "ferry": 480, "power": 420, "park": 100}
const DIRECTIONS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const MAP_FILE := "res://maps/commewijne.txt"
const SAVE_FILE := "user://opencity-district-v1.json"
var rows := PackedStringArray()
var placed := {}
var cash := 4400
var month := 0
var seed := 4207
var arrived := 0
var workers := 0
var net := 0

func _init() -> void:
	rows = FileAccess.get_file_as_string(MAP_FILE).strip_edges().split("\n")

func terrain(p: Vector2i) -> String:
	if p.y < 0 or p.y >= rows.size() or p.x < 0 or p.x >= rows[p.y].length():
		return "!"
	return rows[p.y][p.x]

func shoreline(p: Vector2i) -> bool:
	for dir in DIRECTIONS:
		if terrain(p + dir) == "~":
			return true
	return false

func build(kind: String, p: Vector2i) -> String:
	if not PRICES.has(kind):
		return "Select a tool first."
	if placed.has(p):
		return "That lot is already in use."
	if terrain(p) not in [".", ":", "T"]:
		return "Choose land, not open water."
	if kind == "ferry" and not shoreline(p):
		return "The ferry landing has to touch water."
	if cash < int(PRICES[kind]):
		return "Not enough in the treasury."
	cash -= int(PRICES[kind])
	placed[p] = {"kind": kind, "people": 0}
	return ""

func connections() -> Dictionary:
	var connected := {}
	var queue: Array[Vector2i] = []
	for p in placed:
		if placed[p].kind == "ferry":
			queue.append(p)
			connected[p] = true
	var i := 0
	while i < queue.size():
		for d in DIRECTIONS:
			var q: Vector2i = queue[i] + d
			if placed.has(q) and placed[q].kind == "road" and not connected.has(q):
				connected[q] = true
				queue.append(q)
		i += 1
	return connected

func on_route(p: Vector2i, connected: Dictionary) -> bool:
	for d in DIRECTIONS:
		if connected.has(p + d):
			return true
	return false

func power_available(connected: Dictionary) -> bool:
	for p in placed:
		if placed[p].kind == "power" and on_route(p, connected):
			return true
	return false

func status(p: Vector2i) -> String:
	if not placed.has(p):
		return "No lot here."
	var item: Dictionary = placed[p]
	if item.kind not in ["homes", "shops", "power"]:
		return "%s" % item.kind.capitalize()
	var routes := connections()
	if not on_route(p, routes):
		return "No route to a ferry landing."
	if item.kind != "power" and not power_available(routes):
		return "Connected, but waiting for power."
	return "%s: %d %s" % [item.kind.capitalize(), item.people, "residents" if item.kind == "homes" else "jobs"]

func advance() -> void:
	var connected := connections()
	var powered := power_available(connected)
	seed = (seed * 1664525 + 1013904223) & 0xffffffff
	var income := 0
	var upkeep := 0
	arrived = 0
	workers = 0
	for p in placed:
		var a: Dictionary = placed[p]
		var kind: String = a.kind
		upkeep += 18 if kind == "ferry" else (12 if kind == "power" else 2)
		if kind in ["homes", "shops"]:
			if powered and on_route(p, connected):
				a.people = mini(12, int(a.people) + 1 + (seed % 3))
			else:
				a.people = maxi(0, int(a.people)-1)
			if kind == "homes":
				arrived += int(a.people)
			else:
				workers += int(a.people)
			income += int(a.people) * (7 if kind == "homes" else 10)
	net = income-upkeep
	cash += net
	month += 1

func encode() -> Dictionary:
	var tiles := []
	for p in placed:
		tiles.append({"x":p.x, "y":p.y, "kind":placed[p].kind, "people":placed[p].people})
	return {"version":1,"cash":cash,"month":month,"seed":seed,"arrived":arrived,"workers":workers,"net":net,"tiles":tiles}

func decode(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1 or not data.get("tiles") is Array:
		return false
	var rebuilt := {}
	for a in data.tiles:
		if not a is Dictionary or not PRICES.has(a.get("kind","")):
			return false
		var p := Vector2i(int(a.get("x",-1)),int(a.get("y",-1)))
		if terrain(p) not in [".", ":", "T"] or rebuilt.has(p):
			return false
		rebuilt[p] = {"kind":a.kind,"people":clampi(int(a.get("people",0)),0,12)}
	placed = rebuilt
	cash = int(data.get("cash",4400))
	month = int(data.get("month",0))
	seed = int(data.get("seed",4207))
	arrived = int(data.get("arrived",0))
	workers = int(data.get("workers",0))
	net = int(data.get("net",0))
	return true

func save() -> bool:
	var f := FileAccess.open(SAVE_FILE,FileAccess.WRITE)
	return f != null and f.store_string(JSON.stringify(encode()))

func resume() -> bool:
	if not FileAccess.file_exists(SAVE_FILE):
		return false
	return decode(JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE)))
