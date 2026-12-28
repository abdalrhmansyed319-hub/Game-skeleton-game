extends RefCounted
## Steady-state pressure in a pipe network. Node "S" is the supply (100). Each edge
## is [from, to, conductance, valve index or -1]; drains bleed a node to atmosphere.

var levels: Array = []      # conductance multiplier for each valve position
var edges: Array = []
var drains := {}
var positions: Array = []   # current position of every valve

func pressures(state: Array = positions) -> Dictionary:
	var p := {}
	for e in edges:
		p[e[0]] = 0.0
		p[e[1]] = 0.0
	p["S"] = 100.0
	for _i in 300:
		for node in p:
			if node == "S":
				continue
			var num := 0.0
			var den: float = drains.get(node, 0.0)
			for e in edges:
				var g: float = e[2] * (1.0 if e[3] < 0 else float(levels[state[e[3]]]))
				if e[0] == node:
					num += g * p[e[1]]
					den += g
				elif e[1] == node:
					num += g * p[e[0]]
					den += g
			p[node] = num / den if den > 0.0 else 0.0
	return p
