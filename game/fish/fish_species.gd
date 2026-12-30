extends RefCounted
## The fish in the prototype, and how each one fights. Edit the numbers here to change them.

enum Move { SWIM, RUN, LEAP, SULK, WEEDS }

## Lures, in the order the left face button cycles through them.
const LURES := ["Feather fly", "Silver spinner", "Fat grub"]

## strength: pull on the line. A run above about 0.9 can snap a tightened line.
## toughness: how long it lasts. depth: metres down where it feeds. lure: which one it loves.
## moves: how often it picks each trick.
const ALL := [
	{name = "Perch", weight = Vector2(0.3, 1.2), strength = 0.55, toughness = 0.7, depth = 0.4, lure = 0,
		color = Color("5d8a3c"), moves = {Move.RUN: 3, Move.LEAP: 1, Move.WEEDS: 2}},
	{name = "Pike", weight = Vector2(2.0, 7.0), strength = 1.02, toughness = 1.2, depth = 1.0, lure = 1,
		color = Color("4c7a5a"), moves = {Move.RUN: 4, Move.LEAP: 4, Move.WEEDS: 1}},
	{name = "Catfish", weight = Vector2(5.0, 18.0), strength = 1.1, toughness = 1.35, depth = 2.2, lure = 2,
		color = Color("5b5148"), moves = {Move.RUN: 3, Move.SULK: 3, Move.WEEDS: 2}},
]


## 0 for the smallest of its kind, 1 for the biggest.
static func bigness(species: Dictionary, weight: float) -> float:
	return inverse_lerp(species.weight.x, species.weight.y, weight)
