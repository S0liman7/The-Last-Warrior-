extends "res://tests/boss_input_test.gd"
## No single technique may win a fight by itself. These bots know only one each, and never look at what the
## guardian does. Real input, normal health and damage, always the same dice.
## - "above": it jumps onto the guardian and stays above it, one Falling Cut after another. In version 2.5
##   that beat nearly every guardian; since they shout whoever dances on their head off (version 2.6), it has
##   to lose.
## - "through": three cuts and a dash through the guardian, again and again. Until stage 4 of the combat upgrade
##   that won 37 of 42 fights against these seven; now it may win half of them at most.
## (One of the two alone: BOT_ONLY=above or BOT_ONLY=through.)
const DUELS: Array=[["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"],["spider_nest","jorogumo"]]
const FIGHTS: int=2
## It may be lucky once.
const LUCK: int=1
## Those who used to fall to the dash, and how often it may still win.
const RUN_THROUGH: Array=[["tetsu_arena","tetsu_oni"],["fox_shrine","okon"],["weasel_den","kamaitachi"],["wheel_yard","wanyudo"],["black_shallows","umibozu"],["quiet_inn","oroku"],["mirror_hall","kage"]]
const HALF: int=7
var way: String="above"
## The last cut of the ground combo he has made.
var cuts: int=0

func run() -> void:
	OS.set_environment("BOT_SAMPLE",str(FIGHTS))
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(170,600))
	for trick: Array in [["above","the Falling Cut alone",DUELS,LUCK],["through","the dash through them",RUN_THROUGH,HALF]]:
		if not OS.get_environment("BOT_ONLY") in ["",trick[0]]: continue
		way=trick[0]
		heard.clear()
		var won: int=0
		var shouts: int=0
		var all: int=trick[2].size()*FIGHTS
		for pair in trick[2]:
			await battle(pair[0],pair[1])
			won+=sample_wins
			shouts+=int(heard.get(pair[1],0))
			print("ONE TRICK: ",pair[1]," lost ",sample_wins," of ",FIGHTS," fights and shouted ",heard.get(pair[1],0)," times")
		if won>trick[3]:
			errors+=1
			push_error("ONE TRICK FAIL: %s wins %d of %d fights" % [trick[1],won,all])
		if shouts<all:
			errors+=1
			push_error("ONE TRICK FAIL: the guardians hardly ever shout (%d times)" % shouts)
		print("ONE TRICK: ",trick[1]," wins ",won," of ",all," fights")
	release()
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("ONE TRICK: ",errors," failures")
	quit(0 if errors==0 else 1)

## How often each guardian has shouted.
var heard: Dictionary={}
var counted: int=0

func step(b,identity: String,tick: int) -> void:
	var p=game.player
	if tick==0:
		counted=0
		cuts=0
	if b.shouts>counted:
		heard[identity]=int(heard.get(identity,0))+b.shouts-counted
		counted=b.shouts
	if way=="through":
		_through(b,tick)
		return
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

## Three cuts and the dash through him, again and again.
func _through(b,tick: int) -> void:
	var p=game.player
	var s: String=p.fsm.state_name
	if s in ["Cut1","Cut2","Cut3"]: cuts=int(s.right(1))
	if s=="Dash": cuts=0
	var dx: float=b.position.x+b.velocity.x*.08-p.position.x
	move(signf(dx) if absf(dx)>46.0 or signf(dx)!=p.facing else 0.0)
	var beat: bool=tick%6<3
	var go: bool=cuts==3 or s=="Dash"
	hold("dash",go and absf(dx)<120.0 and signf(dx)==p.facing and beat)
	hold("attack",absf(dx)<78.0 and beat and not go)
