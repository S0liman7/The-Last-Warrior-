extends "res://tests/boss_input_test.gd"
## No single technique may win a fight by itself. This bot knows only one: it jumps onto the guardian
## and stays above it, one Falling Cut after another, without ever looking at what it does. In version
## 2.5 that beat nearly every guardian; since they shout whoever dances on their head off (version 2.6),
## it has to lose. Real input, normal health and damage, always the same dice.
const DUELS: Array=[["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"],["spider_nest","jorogumo"]]
const FIGHTS: int=2
## It may be lucky once.
const LUCK: int=1

func run() -> void:
	OS.set_environment("BOT_SAMPLE",str(FIGHTS))
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(170,600))
	var won: int=0
	var shouts: int=0
	for pair in DUELS:
		await battle(pair[0],pair[1])
		won+=sample_wins
		shouts+=int(heard.get(pair[1],0))
		print("ONE TRICK: ",pair[1]," lost ",sample_wins," of ",FIGHTS," fights and shouted ",heard.get(pair[1],0)," times")
	if won>LUCK:
		errors+=1
		push_error("ONE TRICK FAIL: the Falling Cut alone wins %d of %d fights" % [won,DUELS.size()*FIGHTS])
	if shouts<DUELS.size()*FIGHTS:
		errors+=1
		push_error("ONE TRICK FAIL: the guardians hardly ever shout (%d times)" % shouts)
	release()
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("ONE TRICK: the Falling Cut alone wins ",won," of ",DUELS.size()*FIGHTS," fights; ",errors," failures")
	quit(0 if errors==0 else 1)

## How often each guardian has shouted.
var heard: Dictionary={}
var counted: int=0

func step(b,identity: String,tick: int) -> void:
	var p=game.player
	if tick==0: counted=0
	if b.shouts>counted:
		heard[identity]=int(heard.get(identity,0))+b.shouts-counted
		counted=b.shouts
	var dx: float=b.position.x+b.velocity.x*.12-p.position.x
	var above: bool=p.position.y<b.position.y-62.0
	move(signf(dx) if absf(dx)>10 else 0.0)
	hold("ui_down",p.fsm.state_name=="FallingCut")
	hold("attack",false)
	if p.is_on_floor():
		hold("jump",absf(dx)<150 and tick%20<17)
		return
	hold("jump",p.velocity.y<0 and not above)
	if above and absf(dx)<44 and p.velocity.y>-260 and p.fsm.state_name!="FallingCut":
		hold("ui_down",true)
		hold("attack",tick%4<2)
