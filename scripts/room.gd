extends Node2D
## Builds one room of the ronin's road from RoninWorld data: terrain, hazards, platforms,
## enemies, interactables and the guardian encounter. Also answers what the floor is like
## (ice, wind) at a point, which the player reads every frame.
signal boss_started
signal boss_won
signal announcement(text: String)
signal impact(strength: float)
## A light camera shake with no rumble (an ogre's footfalls).
signal tremor(strength: float)
## An ambush closes the road, and opens it again once every wave has fallen.
signal ambush_began(id: String)
signal ambush_won(id: String)
## A named foe has seen the ronin; has let him go; has fallen, with a letter on him.
signal champion_met(champion: Node)
signal champion_left(champion: Node)
signal champion_fallen(who: String,at: Vector2)
const TERRAIN := preload("res://scripts/terrain.gd")
const WORLD_FX := preload("res://scripts/world_fx.gd")
const CRUMBLE:=preload("res://scripts/world/crumble_platform.gd")
const ENEMY_SPORE=preload("res://scripts/enemy_spore.gd")
const SAMURAI_ENEMY:=preload("res://scenes/enemy_samurai.tscn")
const CHAMPION:=preload("res://scenes/champion.tscn")
const OBJECT := preload("res://scenes/interactable.tscn")
const MOVING := preload("res://scenes/moving_platform.tscn")
const PROJECTILE := preload("res://scenes/projectile.tscn")
const BOSS_HAZARD:=preload("res://scripts/boss_hazard.gd")
const BOSS_ATTACK:=preload("res://scripts/bosses/boss_attack.gd")
const NIGHT_ATTACK:=preload("res://scripts/bosses/night_attack.gd")
const BRIDE_LANTERN:=preload("res://scripts/bosses/bride_lantern.gd")
const BOSS_ATTACK_KINDS: Array[String]=["kunai","shockwave","falling","spikes","wisp","blast","breath","smoke","fire","shout"]
## The five guardians and the five side-area mini-bosses, by the boss_id of their arenas.
const BOSS_SCENES: Dictionary={"kagemaru":preload("res://scenes/bosses/kagemaru.tscn"),"tetsu_oni":preload("res://scenes/bosses/tetsu_oni.tscn"),
	"chochin":preload("res://scenes/bosses/chochin.tscn"),"yukiko":preload("res://scenes/bosses/yukiko.tscn"),"kurogane":preload("res://scenes/bosses/kurogane.tscn"),
	"jorogumo":preload("res://scenes/bosses/jorogumo.tscn"),"karasu_tengu":preload("res://scenes/bosses/karasu_tengu.tscn"),"kappa":preload("res://scenes/bosses/kappa.tscn"),
	"kamaitachi":preload("res://scenes/bosses/kamaitachi.tscn"),"wanyudo":preload("res://scenes/bosses/wanyudo.tscn"),"kage":preload("res://scenes/bosses/kage.tscn")}
const LAKE:=preload("res://scripts/world/mirror_lake.gd")
const BREAKABLE:=preload("res://scripts/world/breakable_wall.gd")
const GATES:=preload("res://scripts/world/room_gates.gd")
const AMBIENT_LIFE:=preload("res://scripts/world/ambient_life.gd")
## Small plants at his feet, and the traces he leaves.
const UNDERGROWTH:=preload("res://scripts/world/undergrowth.gd")
const TRACES:=preload("res://scripts/world/traces.gd")
## How strongly the grass gives way under him: standing, and at a run.
const TREAD:=Vector2(.45,1.0)
const CAVE:=preload("res://scripts/world/hidden_cave.gd")
## The moving parts of the road (see RoadTrap), by the name a room's "traps" list uses.
const TRAPS: Dictionary={"log":preload("res://scripts/world/traps/swinging_log.gd"),"spring":preload("res://scripts/world/traps/spring.gd"),
	"dart":preload("res://scripts/world/traps/dart_mask.gd"),"bell":preload("res://scripts/world/traps/gate_bell.gd"),"gate":preload("res://scripts/world/traps/bell_gate.gd"),
	"jet":preload("res://scripts/world/traps/fire_jet.gd"),"lantern":preload("res://scripts/world/traps/drifting_lantern.gd"),"wisp":preload("res://scripts/world/traps/will_o_wisp.gd"),
	"icicle":preload("res://scripts/world/traps/icicle.gd"),"updraft":preload("res://scripts/world/traps/updraft.gd"),"rising_fire":preload("res://scripts/world/traps/rising_fire.gd"),
	"ambush":preload("res://scripts/world/traps/ambush.gd")}
## The arena's walkable span between its two gates.
const ARENA_LEFT: float=364.0
const ARENA_RIGHT: float=1700.0
## The arena gates: 250 px of lattice, and above it a seal of talismans that nobody can leap over.
## Gates and room borders reach this high, and give no hold to climb by (the "sealed" group).
const SKY: float=-1200.0
## Physics layer of the invisible floor only guardians stand on (over collapsed floor).
const BOSS_FLOOR_LAYER: int=1024
var id: String = RoninWorld.START_ROOM
var data: Dictionary
var room_size: Vector2 = Vector2(3000,900)
var objects: Array[Node2D] = []
var moving: Array[AnimatableBody2D] = []
var arena_gates: Array[Node] = []
var boss: Node2D
var encounter: bool = false
## The named foe of this room, until he has fallen (RoninQuests.CHAMPIONS).
var champion: Node2D
var fx: Node2D
## Exits, barriers and spikes as they are seen (see room_gates.gd).
var gates: Node2D
var palette: Dictionary
## Floor pieces a guardian can bring down (the keep summit).
var collapsible: Array[Node]=[]
## A guardian's wind (Yukiko's blizzard): push in px/s and seconds left.
var arena_wind: float=0.0
## Columns of rising air ([rectangle, px/s]), and the traps placed so far.
var updrafts: Array=[]
var traps: Array[Node2D]=[]
var arena_wind_left: float=0.0
## Clock of the breeze, and the shader that bends the grass with it.
var air_time: float=0.0
var grass:=ShaderMaterial.new()

func build(room_id: String) -> void:
	id = room_id
	data = RoninWorld.room(id)
	room_size = data.size
	var beyond: bool=data.get("view","open")=="mirror"
	palette = RoninWorld.palette_of(data.region,data.get("view","open"))
	grass.shader=preload("res://art/grass.gdshader")
	# Decorative dust, sparks and notes live and die with their room.
	fx = Node2D.new()
	fx.set_script(WORLD_FX)
	add_child(fx)
	var details:=Node2D.new()
	details.set_script(preload("res://scripts/world_details.gd"))
	details.data=data
	details.seed_value=id.hash()
	details.z_index=-2
	# At night a cool light lies over everything that was built for the day.
	var tint: Color=palette.get("tint",Color.WHITE)
	details.modulate=tint
	add_child(details)
	gates = Node2D.new()
	gates.name = "Gates"
	gates.set_script(GATES)
	gates.data = data
	gates.modulate = tint
	add_child(gates)
	var growth:=Node2D.new()
	growth.name="Undergrowth"
	growth.set_script(UNDERGROWTH)
	growth.data=data
	growth.seed_value=id.hash()
	growth.modulate=tint
	add_child(growth)
	var icy: Array=data.get("ice",[])
	for index in data.platforms.size():
		var rect: Rect2 = data.platforms[index]
		var terrain := StaticBody2D.new()
		terrain.set_script(TERRAIN)
		terrain.position = rect.position
		terrain.dimensions = rect.size
		terrain.region = data.region
		terrain.decoration_seed = index*7919+id.hash()
		terrain.interior = data.get("view","open") in ["interior","quiet_inn"]
		terrain.modulate = tint
		terrain.ledge = data.get("ledges",[]).has(rect)
		terrain.inner = data.get("inner",[]).has(rect)
		terrain.glass = beyond
		terrain.grass_material = grass
		terrain.neighbours = data.platforms+data.get("caves",[])
		terrain.icy =icy.any(func(ice: Rect2) -> bool: return absf(ice.position.y-rect.position.y)<4 and ice.position.x<rect.end.x and ice.end.x>rect.position.x)
		terrain.ice_spans = icy.filter(func(ice: Rect2) -> bool: return absf(ice.position.y-rect.position.y)<4 and ice.position.x<rect.end.x and ice.end.x>rect.position.x)
		add_child(terrain)
	var traces:=Node2D.new()
	traces.name="Traces"
	traces.set_script(TRACES)
	traces.data=data
	traces.modulate=tint
	add_child(traces)
	if beyond:
		var lake:=Node2D.new()
		lake.name="Lake"
		lake.set_script(LAKE)
		lake.width=room_size.x
		add_child(lake)
	for rect: Rect2 in data.get("caves",[]):
		# Behind this piece of cliff there is a cave.
		var cave:=Node2D.new()
		cave.set_script(CAVE)
		cave.position=rect.position
		cave.dimensions=rect.size
		cave.region=data.region
		add_child(cave)
	for rect: Rect2 in data.get("crumble",[]):
		var floor_piece:=StaticBody2D.new()
		floor_piece.set_script(CRUMBLE)
		floor_piece.position=rect.position
		floor_piece.dimensions=rect.size
		floor_piece.region=data.region
		add_child(floor_piece)
	for rect: Rect2 in data.get("collapse",[]):
		# Solid until a guardian breaks it; the guardian itself walks on an invisible floor.
		var floor_piece:=StaticBody2D.new()
		floor_piece.set_script(CRUMBLE)
		floor_piece.position=rect.position
		floor_piece.dimensions=rect.size
		floor_piece.region=data.region
		floor_piece.manual=true
		add_child(floor_piece)
		collapsible.append(floor_piece)
		var boss_floor:=_wall(rect)
		boss_floor.collision_layer=BOSS_FLOOR_LAYER
	for spec in data.get("moving",[]):
		var lift = MOVING.instantiate()
		lift.position = spec[0]
		lift.destination = spec[1]
		lift.dimensions = spec[2]
		lift.travel_seconds = spec[3]
		lift.needs_power = spec[4]
		if spec.size()>5: lift.style=spec[5]
		moving.append(lift)
		add_child(lift)
	for rect: Rect2 in data.get("boss_floor",[]):
		# Lets a guardian cross water the ronin would fall into.
		var boss_floor:=_wall(rect)
		boss_floor.collision_layer=BOSS_FLOOR_LAYER
	for spec in data.enemies:
		spawn_enemy(spec[0],spec[1])
	var post: Array=data.get("champion",[])
	if post.size()>1 and not Progress.flags.has("bounty_"+str(post[0])): spawn_champion(post[0],post[1])
	for spec in data.get("traps",[]): place_trap(spec[0],spec[1],spec[2] if spec.size()>2 else {})
	for spec in data.get("walls",[]):
		# Cracked walls closing an alcove; a broken one stays broken.
		if not Progress.flags.has("wall_"+str(spec[1])): _breakable(spec[0],spec[1],spec[2],true)
	for spec in data.objects:
		var door: Array=RoninWorld.DOORS.get(spec[2],[]) if spec[0]=="door" else []
		if door.size()>4 and not Progress.flags.has("wall_"+str(door[4])):
			# A hidden passage: a cover (rotten fence, hollow ice) stands over it until broken.
			var cover=_breakable(Rect2(spec[1]+Vector2(-48,-124),Vector2(96,124)),str(door[4]),"bamboo" if data.region==0 else "ice",false)
			cover.broken.connect(func(_id: String) -> void: _spawn_object(spec))
			continue
		_spawn_object(spec)
	var life:=Node2D.new()
	life.set_script(AMBIENT_LIFE)
	life.data=data
	life.seed_value=id.hash()
	add_child(life)
	for rect in data.spikes:
		var hazard := Area2D.new()
		hazard.collision_layer = 128
		hazard.collision_mask = 2
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collision.position = rect.get_center()
		collision.shape = shape
		hazard.add_child(collision)
		hazard.body_entered.connect(func(body: Node2D) -> void:
			if body.has_method("hazard_return"): body.call_deferred("hazard_return"))
		add_child(hazard)
	var boss_id: String=data.get("boss_id","")
	if has_guardian(boss_id) and not Progress.flags.has(boss_id+"_defeated"):
		place_guardian(boss_id,1120)
		boss.defeated.connect(_on_boss_defeated)
		# The far gate is locked from the start; the near one closes when the duel begins.
		arena_gates.append(_sealed(1700))
	# Back and forward boundaries exist beyond the transition strips.
	for x in [-45.0,room_size.x+15]: _wall(Rect2(x,SKY,30,room_size.y+300-SKY)).add_to_group("sealed")
	if data.get("dark",false):
		for item in data.get("decor",[]):
			if item[0]=="lantern_post": _light(self,item[1]+Vector2(0,-84),1.3)
		# (Once the ronin is here as well, with his own faint glow.)
		set_darkness.call_deferred(true)
	gates.queue_redraw()

func _spawn_object(spec: Array) -> Node2D:
	var object = OBJECT.instantiate()
	object.kind = spec[0]
	object.position = spec[1]
	object.id = spec[2]
	object.land = SceneryArt.land_of(data)
	objects.append(object)
	add_child(object)
	if data.get("dark",false) and spec[0] in ["checkpoint","seal","door","sign"]: _light(object,Vector2(0,-46),1.5 if spec[0]!="sign" else .9)
	return object

func place_trap(kind: String,at: Vector2,options: Dictionary={}) -> Node2D:
	var trap: RoadTrap=TRAPS[kind].new()
	trap.kind=kind
	trap.position=at
	trap.options=options
	trap.region=int(data.region)
	trap.land=SceneryArt.land_of(data)
	trap.room=self
	traps.append(trap)
	add_child(trap)
	if data.get("dark",false) and kind in ["lantern","wisp"]: _light(trap,Vector2.ZERO,1.7 if kind=="lantern" else .9,Color(1,.72,.38) if kind=="lantern" else Color(.5,.95,1))
	return trap

## In a dark room whatever burns gives real light.
func _light(on: Node2D,at: Vector2,size: float,colour: Color=Color(1,.78,.46)) -> void:
	if glow_picture==null: glow_picture=BRIDE_LANTERN._glow_texture()
	var light:=PointLight2D.new()
	light.name="Glow"
	light.texture=glow_picture
	light.texture_scale=size
	light.color=colour
	light.energy=1.15
	light.position=at
	on.add_child(light)

## A bell of this name has rung: its gates open for a while.
func open_gates(gate: String,seconds: float) -> void:
	for trap in traps:
		if trap.kind=="gate" and str(trap.opt("gate","a"))==gate: trap.open(seconds)

## Closes the road with a wall nobody can climb (an ambush).
func seal_road(rect: Rect2) -> StaticBody2D:
	var wall:=_wall(rect)
	wall.add_to_group("sealed")
	return wall

func _breakable(rect: Rect2,wall_id: String,style: String,solid: bool) -> Node:
	var wall:=StaticBody2D.new()
	wall.set_script(BREAKABLE)
	wall.id=wall_id
	wall.position=rect.position
	wall.dimensions=rect.size
	wall.style=style
	wall.solid=solid
	add_child(wall)
	return wall

# (The ten of the night parade are only loaded behind their own gates.)
const PARADE_SCENE: String="res://scenes/bosses/%s.tscn"
static func has_guardian(id: String) -> bool:
	return BOSS_SCENES.has(id) or RoninArts.YOKAI.has(id) and ResourceLoader.exists(PARADE_SCENE % id)

## The guardian of this room. Whatever it throws, calls down or says goes through the room.
func place_guardian(id: String,x: float) -> void:
	boss=BOSS_SCENES[id].instantiate() if BOSS_SCENES.has(id) else load(PARADE_SCENE % id).instantiate()
	boss.position=Vector2(x,640-boss.profile.hover)
	boss.projectile_requested.connect(spawn_projectile)
	boss.hazard_requested.connect(spawn_boss_hazard)
	boss.attack_announced.connect(func(text: String) -> void: announcement.emit(text))
	add_child(boss)

func spawn_enemy(kind: String,at: Vector2) -> Node:
	var enemy=SAMURAI_ENEMY.instantiate()
	enemy.profile=load("res://enemies/"+kind+".tres")
	return place_enemy(enemy,at)

func place_enemy(enemy: Node,at: Vector2) -> Node:
	enemy.position = at
	enemy.projectile_requested.connect(spawn_projectile)
	enemy.hazard_requested.connect(spawn_enemy_hazard)
	enemy.shot_requested.connect(spawn_shot)
	add_child(enemy)
	return enemy

## One of the five thieves, at his post.
func spawn_champion(who: String,at: Vector2) -> Node:
	champion=CHAMPION.instantiate()
	champion.prepare(who)
	champion.met.connect(func(foe: Node) -> void:
		Sound.music("boss")
		champion_met.emit(foe))
	champion.let_go.connect(func(foe: Node) -> void:
		Sound.music(palette.music)
		champion_left.emit(foe))
	champion.beaten.connect(func(foe: Node) -> void:
		Progress.set_flag("bounty_"+foe.who)
		Sound.music(palette.music)
		champion_fallen.emit(foe.who,foe.position))
	return place_enemy(champion,at)

## An arena gate: a wall from the floor to the sky that cannot be climbed.
func _sealed(x: float) -> StaticBody2D:
	var gate:=_wall(Rect2(x,SKY,24,640-SKY))
	gate.add_to_group("sealed")
	return gate

func _wall(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.position = rect.get_center()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	return body

func exit_locked() -> bool:
	# The far exit of an arena stays shut while its guardian stands.
	return is_instance_valid(boss) and not boss.health.dead

var glow_picture: Texture2D
var darkness: CanvasModulate
var dark_light: PointLight2D

func set_darkness(enabled: bool) -> void:
	# The Bride's second phase: only lanterns (and a faint glow around the ronin) light the pier.
	if enabled and darkness==null:
		darkness=CanvasModulate.new()
		darkness.color=Color(.12,.12,.2)
		add_child(darkness)
		var player=get_tree().get_first_node_in_group("player")
		if is_instance_valid(player):
			dark_light=PointLight2D.new()
			dark_light.name="DarkLight"
			dark_light.texture=BRIDE_LANTERN._glow_texture()
			dark_light.texture_scale=1.7
			dark_light.energy=.95
			dark_light.color=Color(.85,.9,1.0)
			dark_light.position=Vector2(0,-30)
			player.add_child(dark_light)
	elif not enabled:
		if is_instance_valid(darkness): darkness.queue_free()
		darkness=null
		if is_instance_valid(dark_light): dark_light.queue_free()
		dark_light=null

func _exit_tree() -> void:
	# The glow is carried on the ronin; it must not follow him into the next room.
	set_darkness(false)

## Grip of the floor under a point: 1 is normal ground, less is ice.
func surface_grip(at: Vector2) -> float:
	for ice: Rect2 in data.get("ice",[]):
		if absf(at.y-ice.position.y)<6 and at.x>=ice.position.x and at.x<=ice.end.x: return .22
	return 1.0

## Horizontal wind push (px/s) at a point; zero outside the wind zones.
func wind_at(at: Vector2) -> float:
	var push: float=arena_wind if arena_wind_left>0 and at.x>ARENA_LEFT and at.x<ARENA_RIGHT else 0.0
	for zone in data.get("wind",[]):
		var rect: Rect2=zone[0]
		if rect.has_point(at): return float(zone[1])+push
	return push

## How fast the air rises at a point (px/s); only an open umbrella feels it.
func lift_at(at: Vector2) -> float:
	for column in updrafts:
		if column[0].has_point(at): return column[1]
	return 0.0

## The same wind for everything that is only drawn (banners, flags, reeds, grass, bamboo): the
## push above plus a light breeze whose gusts travel through the room. It never moves a body.
func air_at(at: Vector2) -> float:
	var gust: float=.5+.5*sin(air_time*.9+at.x*.004)*sin(air_time*.37+1.3)
	var breeze: float=-14.0-28.0*gust
	return wind_at(at)+(breeze*.3 if data.get("view","open")=="interior" else breeze)

## A guardian's wind across the arena for a while (0 seconds stops it).
func set_arena_wind(push: float,seconds: float) -> void:
	arena_wind=push
	arena_wind_left=seconds

## Brings down the breakable floor piece under (or nearest to) x for a while.
func collapse_under(x: float,seconds: float) -> void:
	var nearest: Node
	var best: float=INF
	for piece in collapsible:
		if not piece.is_solid(): continue
		var distance: float=absf(piece.position.x+piece.dimensions.x/2-x)
		if distance<best:
			best=distance
			nearest=piece
	if nearest!=null: nearest.collapse(seconds)

func restore_floor() -> void:
	for piece in collapsible: piece.restore()

func _process(delta: float) -> void:
	air_time+=delta
	# The grass bends with the air where the ronin is.
	var ronin=get_tree().get_first_node_in_group("player")
	grass.set_shader_parameter("clock",air_time)
	grass.set_shader_parameter("air",air_at(ronin.position if is_instance_valid(ronin) else Vector2.ZERO))
	if is_instance_valid(ronin): grass.set_shader_parameter("walker",Vector3(ronin.global_position.x,ronin.global_position.y,lerpf(TREAD.x,TREAD.y,minf(1.0,absf(ronin.velocity.x)/300.0))))

func _physics_process(delta: float) -> void:
	arena_wind_left=maxf(0.0,arena_wind_left-delta)
	if is_instance_valid(boss) and not encounter and not boss.health.dead:
		var player = get_tree().get_first_node_in_group("player")
		if is_instance_valid(player) and not player.locked and not player.health.dead and player.position.x > 470:
			encounter = true
			arena_gates.append(_sealed(340))
			# A fall during the duel must return the ronin inside the arena, never behind its gate.
			if player.safe_position.x<ARENA_LEFT+60: player.safe_position=Vector2(maxf(player.position.x,480.0),player.position.y)
			boss.awaken()
			boss_started.emit()
			Sound.play("gate_close",-6)
			gates.queue_redraw()

func _on_boss_defeated() -> void:
	Progress.set_flag(data.boss_id+"_defeated")
	clear_boss_dangers()
	set_arena_wind(0.0,0.0)
	for wall in arena_gates:
		wall.queue_free()
	arena_gates.clear()
	Sound.music(palette.get("after",palette.music))
	boss_won.emit()
	gates.queue_redraw()

func clear_boss_dangers() -> void:
	for child in get_children():
		if child.is_in_group("boss_dangers") or child.is_in_group("enemy_dangers"):
			child.cancel()
		elif child.is_in_group("projectiles"):
			child.set_physics_process(false)
			child.collision_layer=0
			child.set_deferred("monitoring",false)
			child.queue_free()

func spawn_boss_hazard(spec: Dictionary) -> void:
	if get_tree().get_nodes_in_group("boss_dangers").size()>=24: return
	var effect:=Area2D.new()
	# The guardians' attacks; the older marked hazards remain for generic kinds.
	var what: String=spec.get("kind","")
	effect.set_script(BOSS_ATTACK if what in BOSS_ATTACK_KINDS else NIGHT_ATTACK if what in NIGHT_ATTACK.NIGHT_KINDS else BOSS_HAZARD)
	effect.spec=spec
	effect.position=spec.at
	add_child(effect)

func spawn_enemy_hazard(spec: Dictionary) -> void:
	var dangers=get_tree().get_nodes_in_group("enemy_dangers")
	if dangers.size()>=3: return
	for danger in dangers:
		if not danger.cancelled and danger.emitter!=null and danger.emitter.get_ref()==spec.emitter.get_ref(): return
	var effect:=Area2D.new()
	effect.set_script(ENEMY_SPORE)
	effect.spec=spec
	effect.position=spec.at
	add_child(effect)

func abort_enemies() -> void:
	for actor in get_children():
		if not actor.is_in_group("enemies"): continue
		if actor.has_method("abort_encounter"): actor.abort_encounter()

func spawn_projectile(at: Vector2, motion: Vector2, wave: bool) -> void:
	spawn_shot({"at":at,"motion":motion,"style":"wave" if wave else "orb"})

func spawn_shot(spec: Dictionary) -> void:
	var shot = PROJECTILE.instantiate()
	shot.position = spec.at
	shot.motion = spec.motion
	shot.wave = spec.get("style","orb")=="wave"
	shot.style = spec.get("style","orb")
	add_child(shot)

func is_safe_floor(at: Vector2) -> bool:
	if at.x < 85 or at.x > room_size.x-85:
		return false
	if encounter and (at.x<ARENA_LEFT+40 or at.x>ARENA_RIGHT-40): return false
	for spikes in data.spikes:
		if at.distance_to(spikes.get_center()) < spikes.size.x/2+80:
			return false
	for rect in data.platforms:
		if absf(at.y-rect.position.y)<8 and at.x>rect.position.x+38 and at.x<rect.end.x-38:
			return true
	return false

func safe_spawn(at: Vector2) -> Vector2:
	for rect in data.platforms:
		if at.x>rect.position.x+18 and at.x<rect.end.x-18 and rect.position.y>=at.y-4 and rect.position.y<=at.y+65:
			return Vector2(at.x,rect.position.y-.5)
	return at

## True while a solid cracked wall stands between the ronin and a point (an alcove's charm).
func _walled_off(from: Vector2,to: Vector2) -> bool:
	for wall in get_children():
		if not wall.is_in_group("breakable_walls") or not wall.solid or wall.is_queued_for_deletion(): continue
		var x: float=wall.position.x+wall.dimensions.x*.5
		if x>minf(from.x,to.x) and x<maxf(from.x,to.x) and to.y>wall.position.y and to.y-30<wall.position.y+wall.dimensions.y: return true
	return false

func checkpoint_near(at: Vector2,reach: float=74) -> Node2D:
	# Shrines keep the ronin's place when he simply walks past them.
	for object in objects:
		if object.kind=="checkpoint" and absf(object.position.x-at.x)<reach and absf(object.position.y-at.y)<60: return object
	return null

## The stone he is passing, however high he jumps over it (its technique comes back to him).
func stone_near(at: Vector2,reach: float=36.0) -> Node2D:
	for object in objects:
		if object.kind=="stone" and absf(object.position.x-at.x)<reach: return object
	return null

func nearest_object(at: Vector2) -> Node2D:
	var nearest: Node2D
	var distance := 82.0
	for object in objects:
		# A stone needs no key: walking past it is enough.
		if object.kind=="stone": continue
		# During a duel, nothing beyond the arena gates can be read or used.
		if encounter and is_instance_valid(boss) and not boss.health.dead and (object.position.x<ARENA_LEFT or object.position.x>ARENA_RIGHT): continue
		if object.kind=="charm" and (Progress.flags.has(object.id) or _walled_off(at,object.position)): continue
		if object.kind=="collectible" and Progress.keepsakes.has(object.id):
			continue
		if object.is_hidden(): continue
		var d: float = at.distance_to(object.position)
		if d < distance:
			distance = d
			nearest = object
	return nearest
