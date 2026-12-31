class_name Upgrades
extends RefCounted
## Everything a level-up can offer. Weapons and passives pair up into evolutions.

const MAX_WEAPONS := 5
const MAX_PASSIVES := 5
const MAX_CREW := 3
const TOP := 5

const DB := {
	chatter = {type = "weapon", name = "Chatterbox", desc = "Fast machine gun. Never shuts up.", up = "Faster and harder hitting.", evo = "Hailmother", evo_desc = "Three barrels, endless piercing lead.", need = "hotload"},
	scatter = {type = "weapon", name = "Door Knocker", desc = "Short-range blast that shoves raiders back.", up = "More pellets, more shove.", evo = "Eviction Notice", evo_desc = "Fires a full ring of pellets.", need = "barrels"},
	flame = {type = "weapon", name = "Belcher", desc = "Sprays burning sludge in a cone.", up = "Longer cone, hotter burn.", evo = "Sunspill", evo_desc = "Burning raiders explode into flames.", need = "coolant"},
	arc = {type = "weapon", name = "Arc Choir", desc = "Lightning that leaps between raiders.", up = "More jumps, more volts.", evo = "Storm Cantata", evo_desc = "Two bolts at once, huge chains.", need = "magnet"},
	harpoon = {type = "weapon", name = "Longtooth", desc = "Harpoon that skewers a whole line.", up = "Heavier, quicker spears.", evo = "Worldspike", evo_desc = "Spears detonate along their path.", need = "plow"},
	hornet = {type = "weapon", name = "Hornet Rack", desc = "Homing rockets with a wide blast.", up = "More rockets per volley.", evo = "Hive Mind", evo_desc = "Rockets burst into more rockets.", need = "lucky"},
	saws = {type = "weapon", name = "Sidewinders", desc = "Saw blades that circle the rig.", up = "Extra blade, faster spin.", evo = "Bone Carousel", evo_desc = "Two rings of blades, both ways.", need = "spikes"},
	mines = {type = "weapon", name = "Breadcrumbs", desc = "Drops mines for whoever is behind you.", up = "Bigger mines, dropped sooner.", evo = "Whole Bakery", evo_desc = "Mines spill in clusters of three.", need = "plates"},
	hotload = {type = "gear", name = "Hot Loads", desc = "+12% damage from everything.", up = "+12% damage."},
	coolant = {type = "gear", name = "Blue Coolant", desc = "Weapons fire 9% faster.", up = "9% faster fire rate."},
	barrels = {type = "gear", name = "Long Barrels", desc = "+12% range and blast size.", up = "+12% range and blast size."},
	plates = {type = "gear", name = "Scrap Plating", desc = "+25 max hull and +1 armor.", up = "+25 max hull and +1 armor."},
	spikes = {type = "gear", name = "Hedgehog Kit", desc = "Raiders who touch the rig get hurt.", up = "Sharper spikes."},
	plow = {type = "gear", name = "Wedge Plow", desc = "Rams hit 40% harder. Wrecks hurt less.", up = "Rams hit 40% harder."},
	magnet = {type = "gear", name = "Junk Magnet", desc = "Pulls in scrap from further away.", up = "Wider scrap pull."},
	wrench = {type = "gear", name = "Self-Welder", desc = "Slowly repairs the hull.", up = "Faster repairs."},
	lucky = {type = "gear", name = "Loaded Dice", desc = "+7% chance to hit for over double.", up = "+7% critical chance."},
	tuned = {type = "gear", name = "Tuned Engine", desc = "Sharper steering, quicker boost.", up = "Sharper steering, quicker boost."},
	moth = {type = "crew", name = "Moth", desc = "Hired sharpshooter. Hunts the toughest raider.", up = "Shoots harder and faster."},
	tick = {type = "crew", name = "Tick", desc = "Hired bomber. Throws far too many grenades.", up = "Bigger, quicker throws."},
	auntie = {type = "crew", name = "Auntie Gears", desc = "Hired mechanic. Repairs hull, zaps boarders.", up = "Better repairs, longer reach."},
	patch = {type = "patch", name = "Patch Job", desc = "Repair 40 hull right now.", up = "Repair 40 hull right now."},
}


static func offer(g, n := 3) -> Array[Dictionary]:
	var own: Dictionary = g.owned
	var count := {weapon = 0, gear = 0, crew = 0}
	for id in own:
		count[DB[id].type] += 1
	var cap := {weapon = MAX_WEAPONS, gear = MAX_PASSIVES, crew = MAX_CREW}
	var pool: Array[Dictionary] = []
	for id: String in DB:
		var d: Dictionary = DB[id]
		if d.type == "patch":
			continue
		var lvl: int = own.get(id, 0)
		if lvl == 0:
			if count[d.type] < cap[d.type]:
				pool.append({id = id, kind = "new", w = {weapon = 1.1, gear = 0.9, crew = 0.7}[d.type]})
		elif lvl < TOP:
			pool.append({id = id, kind = "up", w = 1.5})
		elif d.has("evo") and not g.evolved.has(id) and own.has(d.need):
			pool.append({id = id, kind = "evo", w = 30.0})
	var out: Array[Dictionary] = []
	while out.size() < n and not pool.is_empty():
		var sum := 0.0
		for o in pool:
			sum += o.w
		var r := randf() * sum
		var pick := pool.size() - 1
		for i in pool.size():
			r -= pool[i].w
			if r <= 0.0:
				pick = i
				break
		out.append(pool[pick])
		pool.remove_at(pick)
	while out.size() < n:
		out.append({id = "patch", kind = "new", w = 1.0})
		if out.size() >= 1 and pool.is_empty():
			break
	return out


static func stats(own: Dictionary) -> Dictionary:
	var l := func(id: String) -> int: return own.get(id, 0)
	return {
		dmg = 1.0 + 0.12 * l.call("hotload"),
		rate = 1.0 + 0.09 * l.call("coolant"),
		area = 1.0 + 0.12 * l.call("barrels"),
		max_hp = 100.0 + 25.0 * l.call("plates"),
		armor = 1.0 * l.call("plates"),
		spikes = 0.0 + 16.0 * l.call("spikes"),
		ram = 1.0 + 0.4 * l.call("plow"),
		plow = l.call("plow"),
		magnet = 8.5 + 4.0 * l.call("magnet"),
		regen = 0.45 * l.call("wrench"),
		crit = 0.04 + 0.07 * l.call("lucky"),
		tuned = l.call("tuned"),
	}
