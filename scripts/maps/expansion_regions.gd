extends RefCounted
## Region layout in local coordinates relative to the existing forest spawn.
## The world builder must resolve terrain height and collision before spawning.
const REGIONS = [
	{"id":"amber_city","name":"Cidade de Âmbar","center":Vector2(-48,24),"radius":25.0,"level":1,"population":["knight","villager","farmer","miller"],"hostile":false},
	{"id":"forest","name":"Floresta dos Guardiões","center":Vector2(45,-35),"radius":32.0,"level":3,"population":["forest-ranger","scout","hooded-rogue"],"hostile":true},
	{"id":"highlands","name":"Montanhas de Ferro","center":Vector2(-75,-65),"radius":30.0,"level":6,"population":["orc","barbarian","orc-female"],"hostile":true},
	{"id":"mine","name":"Mina da Pedra Negra","center":Vector2(-55,-88),"radius":14.0,"level":8,"population":["skeleton-minion","skeleton-warrior","skeleton-mage"],"hostile":true},
	{"id":"ruins","name":"Ruínas da Lua","center":Vector2(70,55),"radius":23.0,"level":10,"population":["skeleton-rogue","imp","skeleton-mage"],"hostile":true}
]
const ROUTES = [
	[Vector2.ZERO,Vector2(-20,12),Vector2(-48,24)],
	[Vector2(-48,24),Vector2(-60,0),Vector2(-45,-18),Vector2(-72,-34),Vector2(-58,-49),Vector2(-75,-65),Vector2(-55,-88)],
	[Vector2.ZERO,Vector2(20,-12),Vector2(45,-35)],
	[Vector2.ZERO,Vector2(35,25),Vector2(70,55)]
]
const MINERALS = ["copper","tin","iron"]
static func encounter_points(region: Dictionary, count: int, seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var points := PackedVector2Array()
	var center: Vector2 = region["center"]
	var radius: float = region["radius"]
	for i in range(count):
		var angle := rng.randf_range(0.0,TAU)
		var distance := sqrt(rng.randf()) * radius * 0.85
		points.append(center + Vector2(cos(angle),sin(angle))*distance)
	return points
