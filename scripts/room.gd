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
const TERRAIN := preload("res://scripts/terrain.gd")
const WORLD_FX := preload("res://scripts/world_fx.gd")
const CRUMBLE:=preload("res://scripts/world/crumble_platform.gd")
const ENEMY_SPORE=preload("res://scripts/enemy_spore.gd")
const SAMURAI_ENEMY:=preload("res://scenes/enemy_samurai.tscn")
const OBJECT := preload("res://scenes/interactable.tscn")
const MOVING := preload("res://scenes/moving_platform.tscn")
const PROJECTILE := preload("res://scenes/projectile.tscn")
const BOSS_HAZARD:=preload("res://scripts/boss_hazard.gd")
const BOSS_ATTACK:=preload("res://scripts/bosses/boss_attack.gd")
const BRIDE_LANTERN:=preload("res://scripts/bosses/bride_lantern.gd")
const BOSS_ATTACK_KINDS: Array[String]=["kunai","shockwave","falling","spikes","wisp","blast","breath","smoke","fire"]
## The five guardians and the five side-area mini-bosses, by the boss_id of their arenas.
const BOSS_SCENES: Dictionary={"kagemaru":preload("res://scenes/bosses/kagemaru.tscn"),"tetsu_oni":preload("res://scenes/bosses/tetsu_oni.tscn"),
	"chochin":preload("res://scenes/bosses/chochin.tscn"),"yukiko":preload("res://scenes/bosses/yukiko.tscn"),"kurogane":preload("res://scenes/bosses/kurogane.tscn"),
	"jorogumo":preload("res://scenes/bosses/jorogumo.tscn"),"karasu_tengu":preload("res://scenes/bosses/karasu_tengu.tscn"),"kappa":preload("res://scenes/bosses/kappa.tscn"),
	"kamaitachi":preload("res://scenes/bosses/kamaitachi.tscn"),"wanyudo":preload("res://scenes/bosses/wanyudo.tscn")}
const BREAKABLE:=preload("res://scripts/world/breakable_wall.gd")
const AMBIENT_LIFE:=preload("res://scripts/world/ambient_life.gd")
## The arena's walkable span between its two gates.
const ARENA_LEFT: float=364.0
const ARENA_RIGHT: float=1700.0
## The arena gates: 250 px of lattice, and above it a seal of talismans that nobody can leap over.
const GATE_TOP: float=390.0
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
var fx: Node2D
var palette: Dictionary
## Floor pieces a guardian can bring down (the keep summit).
var collapsible: Array[Node]=[]
## A guardian's wind (Yukiko's blizzard): push in px/s and seconds left.
var arena_wind: float=0.0
var arena_wind_left: float=0.0
## Clock of the breeze, and the shader that bends the grass with it.
var air_time: float=0.0
var grass:=ShaderMaterial.new()

func build(room_id: String) -> void:
	id = room_id
	data = RoninWorld.all_rooms()[id]
	room_size = data.size
	palette = RoninWorld.region(data.region)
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
	add_child(details)
	var icy: Array=data.get("ice",[])
	for index in data.platforms.size():
		var rect: Rect2 = data.platforms[index]
		var terrain := StaticBody2D.new()
		terrain.set_script(TERRAIN)
		terrain.position = rect.position
		terrain.dimensions = rect.size
		terrain.region = data.region
		terrain.decoration_seed = index*7919+id.hash()
		terrain.interior = data.get("view","open")=="interior"
		terrain.grass_material = grass
		terrain.icy =icy.any(func(ice: Rect2) -> bool: return absf(ice.position.y-rect.position.y)<4 and ice.position.x<rect.end.x and ice.end.x>rect.position.x)
		terrain.ice_spans = icy.filter(func(ice: Rect2) -> bool: return absf(ice.position.y-rect.position.y)<4 and ice.position.x<rect.end.x and ice.end.x>rect.position.x)
		add_child(terrain)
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
	if BOSS_SCENES.has(boss_id) and not Progress.flags.has(boss_id+"_defeated"):
		boss = BOSS_SCENES[boss_id].instantiate()
		boss.position = Vector2(1120,640-boss.profile.hover)
		boss.projectile_requested.connect(spawn_projectile)
		boss.hazard_requested.connect(spawn_boss_hazard)
		boss.attack_announced.connect(func(text: String) -> void: announcement.emit(text))
		boss.defeated.connect(_on_boss_defeated)
		add_child(boss)
		# The far gate is locked from the start; the near one closes when the duel begins.
		arena_gates.append(_sealed(1700))
	# Back and forward boundaries exist beyond the transition strips.
	for x in [-45.0,room_size.x+15]: _wall(Rect2(x,SKY,30,room_size.y+300-SKY)).add_to_group("sealed")
	queue_redraw()

func _spawn_object(spec: Array) -> Node2D:
	var object = OBJECT.instantiate()
	object.kind = spec[0]
	object.position = spec[1]
	object.id = spec[2]
	objects.append(object)
	add_child(object)
	return object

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

func spawn_enemy(kind: String,at: Vector2) -> Node:
	var enemy=SAMURAI_ENEMY.instantiate()
	enemy.profile=load("res://enemies/"+kind+".tres")
	enemy.position = at
	enemy.projectile_requested.connect(spawn_projectile)
	enemy.hazard_requested.connect(spawn_enemy_hazard)
	enemy.shot_requested.connect(spawn_shot)
	add_child(enemy)
	return enemy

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
			queue_redraw()

func _on_boss_defeated() -> void:
	Progress.set_flag(data.boss_id+"_defeated")
	clear_boss_dangers()
	set_arena_wind(0.0,0.0)
	for wall in arena_gates:
		wall.queue_free()
	arena_gates.clear()
	Sound.music(palette.music)
	boss_won.emit()
	queue_redraw()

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
	effect.set_script(BOSS_ATTACK if spec.get("kind","") in BOSS_ATTACK_KINDS else BOSS_HAZARD)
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
		var d: float = at.distance_to(object.position)
		if d < distance:
			distance = d
			nearest = object
	return nearest

func _draw() -> void:
	if data.is_empty():
		return
	var dark: Color=palette.dark
	var light: Color=palette.edge
	for rect in data.spikes:
		_draw_hazard_strip(rect)
	# Each exit is framed by a pair of weathered posts with a hanging paper charm, or by a torii.
	for side in [0,1]:
		var gate: Rect2=Scenery.exit_gate(data,side)
		if not gate.has_area() or Scenery.torii_in(data,gate): continue
		var x: float=gate.get_center().x
		var floor_y: float=gate.end.y
		draw_rect(Rect2(x-46,floor_y-128,10,128),dark)
		draw_rect(Rect2(x+36,floor_y-128,10,128),dark)
		draw_rect(Rect2(x-56,floor_y-136,112,10),Color(palette.trim,.9))
		draw_rect(Rect2(x-6,floor_y-126,12,26),Color(palette.edge,.75))
	for wall in arena_gates:
		var shape_node: CollisionShape2D=wall.get_child(0)
		var x: float=shape_node.position.x
		_draw_lattice(x-12,GATE_TOP,640)
		_draw_seal(x)

## Above the gate: a thread of light with paper talismans, fading into the sky.
func _draw_seal(x: float) -> void:
	for k in 13:
		var y: float=GATE_TOP-26-k*44
		var fade: float=1.0-k/13.0
		draw_line(Vector2(x,y+22),Vector2(x,y-22),Color(palette.accent,.34*fade),2.0)
		if k%2: continue
		draw_rect(Rect2(x-5,y-10,10,20),Color(.95,.91,.81,.75*fade))
		draw_rect(Rect2(x-3,y-6,6,3),Color(.72,.22,.17,.8*fade))
		draw_rect(Rect2(x-1,y-2,2,8),Color(.72,.22,.17,.8*fade))

func _draw_lattice(x: float,top: float,bottom: float) -> void:
	# A wooden arena gate bound with rope and paper talismans.
	var wood: Color=palette.trim.darkened(.25)
	draw_rect(Rect2(x-4,top-14,32,bottom-top+14),Color(palette.dark,.6))
	for offset in [0,10,20]:
		draw_rect(Rect2(x+offset-2,top,6,bottom-top),wood)
	for y in range(int(top)+20,int(bottom),46):
		draw_rect(Rect2(x-4,y,32,5),wood.darkened(.2))
	draw_rect(Rect2(x-8,top-16,40,8),palette.trim)
	for i in 3:
		draw_rect(Rect2(x+2+i*9,top+40+i*70,7,20),Color("f1e7cf"))
		draw_rect(Rect2(x+3+i*9,top+44+i*70,5,3),Color("b8392c"))

func _draw_hazard_strip(rect: Rect2) -> void:
	# Sharpened bamboo, iron spikes, thorny reeds, icicles or embers, by region.
	var top: float=rect.position.y-3
	match data.region:
		0:
			for x in range(int(rect.position.x),int(rect.end.x),12):
				draw_colored_polygon(PackedVector2Array([Vector2(x,rect.end.y),Vector2(x+5,top-6),Vector2(x+10,rect.end.y)]),palette.trim)
				draw_rect(Rect2(x+4,top+2,2,6),palette.edge)
		3:
			for x in range(int(rect.position.x),int(rect.end.x),10):
				draw_colored_polygon(PackedVector2Array([Vector2(x,rect.end.y),Vector2(x+5,top-8),Vector2(x+10,rect.end.y)]),Color("cfe9fb"))
		4:
			draw_rect(Rect2(rect.position.x,rect.position.y+4,rect.size.x,rect.size.y-4),Color("2a1210"))
			for x in range(int(rect.position.x),int(rect.end.x),14):
				var flick: float=sin(Time.get_ticks_msec()*.012+x)*3
				draw_colored_polygon(PackedVector2Array([Vector2(x,rect.end.y),Vector2(x+7,top-8+flick),Vector2(x+14,rect.end.y)]),Color("ff7a1f"))
				draw_colored_polygon(PackedVector2Array([Vector2(x+3,rect.end.y),Vector2(x+7,top+flick),Vector2(x+11,rect.end.y)]),Color("ffd27a"))
		_:
			for x in range(int(rect.position.x),int(rect.end.x),14):
				draw_colored_polygon(PackedVector2Array([Vector2(x,rect.end.y),Vector2(x+7,top-4),Vector2(x+14,rect.end.y)]),Color("8b8f99"))
