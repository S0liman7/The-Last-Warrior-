class_name BoxView
extends Node2D
## The boxes of the hit detection, drawn where they really are. It only looks: every physics frame it
## asks the room for its blades, its hurtboxes and its bodies.
##   red     his blade is out: whoever this box touches is struck
##   orange  an enemy's blade, and whatever he throws or calls down
##   blue    a body that can be struck
##   grey    the same body while nothing can strike it
##   white   the body that stands on the ground and stops at walls
const RED:=Color("ff3b30")
const ORANGE:=Color("ffa01e")
const BLUE:=Color("4aa8ff")
const GREY:=Color("a9b4bd")
const WHITE:=Color(1,1,1,.75)
## The colours of the three parts of a move.
const PARTS: Dictionary[String,Color]={"startup":Color("ffd257"),"active":Color("ff5a4e"),"recovery":Color("8fb6d8"),"":Color("f4eee0")}
## What belongs to an enemy, by its group.
const FOREIGN: Array[String]=["boss_dangers","enemy_dangers","projectiles"]
## A blade is out for a few hundredths of a second: its box stays visible this much longer (s). A box
## that moves leaves one trace every `trace_step` pixels.
@export var trace_time: float=0.3
@export var trace_step: float=14.0
## The bright walls of the hall are darkened this much while the boxes are shown.
@export_range(0.0,1.0) var shade: float=0.72
var lab: CombatLab
## What is drawn now: each entry holds a box, its colour, and whether it is filled.
var shown: Array[Dictionary]=[]
## Boxes of blades that were out a moment ago, with their age.
var traces: Array[Dictionary]=[]
var font: Font=ThemeDB.fallback_font

func _ready() -> void:
	# After everybody else: the boxes belong to the same frame as the bodies.
	process_physics_priority=101
	process_mode=Node.PROCESS_MODE_PAUSABLE
	z_index=200
	var dark:=ColorRect.new()
	dark.color=Color(.02,.03,.05,shade)
	dark.position=Vector2(-1000,-1000)
	dark.size=Vector2(4000,3000)
	dark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Behind everything that stands in the room.
	dark.z_as_relative=false
	dark.z_index=-50
	add_child(dark)

func _physics_process(delta: float) -> void:
	for trace in traces: trace.age+=delta
	traces=traces.filter(func(trace: Dictionary) -> bool: return trace.age<trace_time)
	shown.clear()
	if is_instance_valid(lab.game.room) and not lab.game.busy: _look(lab.game.room)
	queue_redraw()

func _look(room: Node) -> void:
	for body: Node in room.find_children("*","CharacterBody2D",true,false): _add(body,WHITE,false)
	for area: Node in room.find_children("*","Area2D",true,false):
		if area is DeliveryHurtbox: _add(area,BLUE if can_be_struck(area) else GREY,true)
		elif area is Hitbox and area.active: _blade(area.box(),RED)
		elif area is DeliveryStrike and area.enabled: _blade(area.box(),ORANGE)
	# Shockwaves, and what an enemy throws or calls down, strike by themselves. (Parried, it is on the ronin's side.)
	for thing: Node in room.get_children():
		if not thing.has_method("danger_box") or not thing.danger_box().has_area(): continue
		var his: bool=not FOREIGN.any(func(group: String) -> bool: return thing.is_in_group(group)) or thing.get("deflected")==true
		_blade(thing.danger_box(),RED if his else ORANGE)

## Whether a blow would land on this body now.
static func can_be_struck(area: DeliveryHurtbox) -> bool:
	var actor: Node=area.get_parent()
	if area.collision_layer==0 or not area.monitorable: return false
	if area.health!=null and (area.health.dead or area.health.immune_left>0.0): return false
	if actor.has_method("getting_up") and actor.getting_up(): return false
	return not (actor.has_method("is_invulnerable") and actor.is_invulnerable())

func _blade(box: Rect2,colour: Color) -> void:
	shown.append({"box":box,"colour":colour,"full":true,"blade":true})
	for trace in traces:
		if trace.box.size==box.size and trace.box.position.distance_to(box.position)<trace_step:
			trace.age=0.0
			return
	traces.append({"box":box,"colour":colour,"age":0.0})

## Every collision shape of a body or an area, as the box around it.
func _add(owner_node: Node,colour: Color,full: bool) -> void:
	for child in owner_node.get_children():
		if not child is CollisionShape2D or child.shape==null: continue
		var box: Rect2=child.shape.get_rect()
		shown.append({"box":Rect2(child.global_position+box.position,box.size),"colour":colour,"full":full,"blade":false})

func _draw() -> void:
	for trace in traces:
		var left: float=1.0-trace.age/trace_time
		draw_rect(trace.box,Color(trace.colour,.6*left),false,1.0)
	for entry in shown:
		if entry.full: draw_rect(entry.box,Color(entry.colour,.3 if entry.blade else .16))
		draw_rect(entry.box,entry.colour,false,2.0 if entry.blade else 1.0)
	_name_his_move()

## Over his head: what he is doing, in the colour of the part that is running.
func _name_his_move() -> void:
	var p=lab.game.player
	if not is_instance_valid(p) or p.fsm==null or p.fsm.current==null or lab.game.busy: return
	var text: String=CombatLab.move_name(p)
	var at: Vector2=p.global_position+Vector2(-80,-84)
	draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_CENTER,160,15,5,Color(0,0,0,.85))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_CENTER,160,15,PARTS[p.fsm.current.part()])
