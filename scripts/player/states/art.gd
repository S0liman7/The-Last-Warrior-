extends PlayerState
## A secret art (I, or L2 on a controller): one of the ten techniques the yokai of the night parade
## teach him. Their names and their teachers are in scripts/arts.gd. Here are all their numbers, and
## what his body does. Whatever an art leaves in the world (a wave, a blade, a hand of bone) is a small
## script of its own in scripts/arts, and goes on without him.
##
## Every art has three parts: a wind-up, the moment it happens, and a recovery he can cut short with a
## dash or a jump once half of it has passed.
const EFFECTS: Dictionary={
	"iron_kettle":preload("res://scripts/arts/iron_kettle.gd"),"fox_fire":preload("res://scripts/arts/fox_fire.gd"),
	"thunder_cut":preload("res://scripts/arts/thunder_cut.gd"),"chain_hook":preload("res://scripts/arts/chain_hook.gd"),
	"great_wave":preload("res://scripts/arts/great_wave.gd"),"returning_blade":preload("res://scripts/arts/returning_blade.gd"),
	"kiai":preload("res://scripts/arts/kiai.gd"),"full_moon":preload("res://scripts/arts/full_moon.gd"),
	"bone_hand":preload("res://scripts/arts/bone_hand.gd"),"night_parade":preload("res://scripts/arts/night_parade.gd")}
## These begin on the ground; pressed in a fall, they wait for the landing.
const ON_THE_GROUND: Array[String]=["great_wave","bone_hand","night_parade"]
@export_group("Every art")
## Ki it takes.
@export var costs: Dictionary[String,float]={"iron_kettle":45.0,"fox_fire":40.0,"thunder_cut":45.0,"chain_hook":20.0,"great_wave":40.0,
	"returning_blade":35.0,"kiai":35.0,"full_moon":35.0,"bone_hand":35.0,"night_parade":100.0}
## Seconds before it happens.
@export var wind_up: Dictionary[String,float]={"iron_kettle":0.0,"fox_fire":.22,"thunder_cut":.24,"chain_hook":.08,"great_wave":.2,
	"returning_blade":.1,"kiai":.18,"full_moon":.05,"bone_hand":.26,"night_parade":.5}
## Seconds until he stands ready again.
@export var recovery: Dictionary[String,float]={"iron_kettle":.1,"fox_fire":.16,"thunder_cut":.28,"chain_hook":.12,"great_wave":.28,
	"returning_blade":.18,"kiai":.26,"full_moon":.12,"bone_hand":.2,"night_parade":.5}
@export_group("One by one")
## `seconds` he is iron, how far the ring reaches, and how long he is `safe` after it.
@export var iron_kettle: Dictionary[String,float]={"seconds":.9,"radius":112.0,"damage":2.0,"stagger":25.0,"push":320.0,"safe":.5}
## A flame leaps at whoever comes within `sight`, one every `pause` seconds.
@export var fox_fire: Dictionary[String,float]={"flames":3.0,"seconds":8.0,"sight":150.0,"speed":520.0,"pause":.22,"damage":1.0,"stagger":8.0,"push":80.0}
@export var thunder_cut: Dictionary[String,float]={"reach":420.0,"width":46.0,"falls":.08,"damage":3.0,"stagger":24.0,"push":60.0}
## A light foe is `pull`ed (px/s) until it stands `close`; he himself is `haul`ed to a heavy one.
@export var chain_hook: Dictionary[String,float]={"reach":300.0,"speed":1250.0,"damage":1.0,"stagger":6.0,"hold":.55,"again":3.0,"pull":620.0,"haul":760.0,"close":50.0}
@export var great_wave: Dictionary[String,float]={"reach":380.0,"speed":600.0,"height":64.0,"damage":2.0,"stagger":15.0,"push":460.0,"lift":170.0}
@export var returning_blade: Dictionary[String,float]={"reach":260.0,"speed":820.0,"damage":1.0,"stagger":8.0,"back_damage":2.0,"back_stagger":10.0}
## Small foes stand still for `hold` seconds, but nobody twice within `again` seconds.
@export var kiai: Dictionary[String,float]={"radius":190.0,"hold":1.4,"again":7.0,"push":150.0,"stagger":25.0}
## Three cuts in `seconds`; `reach` to each side.
@export var full_moon: Dictionary[String,float]={"seconds":.42,"reach":78.0,"height":74.0,"damage":1.0,"stagger":7.0,"push":70.0}
@export var bone_hand: Dictionary[String,float]={"seconds":12.0,"wakes":.35,"width":52.0,"hold":2.2,"again":9.0,"damage":3.0,"stagger":25.0}
## `ranks` figures, `gap` px apart (more than a tenth of a second, or two of them count as one blow).
@export var night_parade: Dictionary[String,float]={"ranks":4.0,"gap":94.0,"speed":780.0,"reach":760.0,"damage":2.0,"stagger":14.0,"push":160.0,"lift":120.0}

var art: String=""
var released: bool=false
var free_since: float=-1.0
var effect: ArtEffect

func needs_ground(id: String) -> bool: return ON_THE_GROUND.has(id)

## False while the last one is still on its way (there is only one short sword to throw).
func ready_for(id: String) -> bool:
	for thing in player.get_tree().get_nodes_in_group("secret_arts"):
		if thing.art==id and thing.busy(): return false
	return true

func enter(_previous: String,data: Dictionary) -> void:
	var p=player
	art=str(data.get("art",""))
	released=false
	free_since=-1.0
	effect=null
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.katana.deactivate()
	p.velocity.x*=.25
	_pose()
	if wind_up[art]<=0.0: _release()

func physics_update(delta: float) -> void:
	var p=player
	if not released:
		_stand(delta)
		_pose()
		if elapsed>=wind_up[art]: _release()
		return
	if is_instance_valid(effect) and effect.holds():
		_held(delta)
		return
	if free_since<0.0:
		free_since=elapsed
		if art=="chain_hook" and p.velocity.length()>500.0: p.velocity=Vector2(p.facing*150.0,-170.0)
	_stand(delta)
	var rest: float=elapsed-free_since
	if rest>=recovery[art]*.5:
		if p.wants_dash(true):
			machine.change("Dash")
			return
		if p.can_ground_jump():
			machine.change("Jump")
			return
	if rest>=recovery[art]: settle()

func _stand(delta: float) -> void:
	var p=player
	if p.is_on_floor(): p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
	else: p.run(delta,.6,false)
	p.fall(delta)

## The art still holds him: iron cannot walk, a whirl carries him on, a chain pulls him through the air.
func _held(delta: float) -> void:
	var p=player
	match art:
		"full_moon":
			p.run(delta,.75,false)
			if p.is_on_floor(): p.fall(delta)
			else: p.velocity.y=move_toward(minf(p.velocity.y,60.0),40.0,900.0*delta)
			# He turns on his heel with the blade.
			p.facing=effect.facing*(1 if int(effect.age/.07)%2==0 else -1)
		"chain_hook" when effect.phase=="haul":
			p.velocity=effect.haul_speed()
			if absf(p.velocity.x)>0.0 and p.is_on_wall(): effect.phase="back"
		_: _stand(delta)

## The moment it happens. Only now it takes his Ki: a blow that stops him before costs him nothing.
func _release() -> void:
	var p=player
	released=true
	p.pay(art)
	effect=EFFECTS[art].new()
	effect.art=art
	effect.n=get(art)
	effect.ronin=p
	effect.facing=p.facing
	effect.position=p.position
	p.get_parent().add_child(effect)
	_pose()

## The Iron Kettle (see Player.rings_off): whether this blow rings off him.
func rings_off(hit: HitData) -> bool:
	if art!="iron_kettle" or hit.pierce or not is_instance_valid(effect) or not effect.iron(): return false
	player.invulnerable_left=maxf(player.invulnerable_left,iron_kettle.safe)
	effect.ring_out()
	return true

# --- What his body shows --------------------------------------------------------------------------
## The strips he already has, held still where an art needs it: the blade straight up, a sign made
## with one hand, the knee on the ground.
func _pose() -> void:
	var p=player
	var grounded: bool=p.is_on_floor()
	var share: float=clampf(elapsed/maxf(.01,wind_up[art]),0.0,1.0)
	match art:
		"thunder_cut","night_parade":
			if grounded: _hold(&"parry",(1 if share<.4 else 2) if not released else 3)
			else: _hold(&"slam",mini(2,int(share*3.0)))
		"fox_fire": _hold(&"throw" if grounded else &"throw_air",mini(3,int(share*4.0)))
		"great_wave":
			if released: p.visual.play_anim(&"attack_3",true); p.visual.frame=3
			else: _hold(&"attack_3",mini(2,int(share*3.0)))
		"iron_kettle","bone_hand": _hold(&"heal",0)
		"chain_hook","returning_blade":
			if elapsed<=0.0: p.visual.play_anim(&"throw" if grounded else &"throw_air",true)
		"kiai": _hold(&"heavy_attack",0 if not released else 5)
		"full_moon":
			if released: p.visual.play_anim(&"attack_2",true)

func _hold(strip: StringName,frame: int) -> void:
	if player.visual.logical!=strip: player.visual.play_anim(strip,true)
	player.visual.pause()
	player.visual.frame=frame

func exit() -> void:
	if is_instance_valid(effect) and art=="full_moon": player.facing=effect.facing
	player.visual.play()

func part() -> String:
	if not released: return "startup"
	return "active" if is_instance_valid(effect) and effect.holds() else "recovery"
