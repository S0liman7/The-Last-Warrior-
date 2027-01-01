extends NightYokai
## Nurarihyon, the lord of the night parade. He walks into other people's houses at dusk, sits down,
## drinks their tea, and everybody believes that he is the master. There is a blade in his walking
## stick; he strolls past the ronin and stands behind him; he waves, and his parade runs through; he
## hangs a ring of lanterns around a place; and he borrows the arts of the other nine. In his second
## phase he puts down the cup and cuts through the whole square, in the third he borrows two arts at
## once.
@export var step_speed: float=820.0
@export var ranks: int=3
@export var rank_speed: float=370.0
@export var rank_gap: float=.92
@export var ring_lanterns: int=8
@export var ring_reach: float=170.0
@export var ring_warning: float=.8
## Seconds between two rings.
@export var ring_gap: float=.7
@export var lantern_speed: float=520.0
## Behind the ronin's back, this far away (px).
@export var behind: float=74.0
@export var long_cut: float=720.0
@export var bolt_beat: float=.3
## What he borrows, in the order in which he meets their owners.
const LOANS: Array[String]=["okon","raitaro","omukade","umibozu","iwao","mochizuki","gashadokuro"]
const LOAN_WORDS: Dictionary={"okon":"He borrows the tails of the fox. Stand between them.","raitaro":"He borrows the thunder. Keep moving!","omukade":"He borrows the hundred legs. Over them, or through!",
	"umibozu":"He borrows the sea. Dash through the wave!","iwao":"He borrows the rocks of the quarry. Off the marks!","mochizuki":"He borrows the moon. Out of its light!","gashadokuro":"He borrows the hands of the dead. Stand between them."}
var loan: int=0
var loans: Array[String]=[]
var sent: int=0
var from_side: float=1.0

func _init() -> void:
	phase_thresholds=[.66,.33]
	timing={"cane":Vector3(.45,.42,.8),"stroll":Vector3(.42,.4,0.0),"tap":Vector3(.45,.4,.9),"parade":Vector3(.6,1.0,.9),"lanterns":Vector3(.5,1.05,.9),"borrow":Vector3(.55,1.1,.9),"long_cut":Vector3(.8,.5,1.0)}

func moves() -> Dictionary: return {
	"cane":{"words":"His thumb is on the handle of his stick. That is no stick! Parry.","sound":"iaido","tags":["close","reach","counter"],"parry":true,"blade":true},
	"stroll":{"words":"He walks past you, as if this were his house.","sound":"smoke","tags":["reach","opener"]},
	"tap":{"words":"He stands behind you!","sound":"iaido","tags":["close"],"parry":true,"blade":true},
	"parade":{"words":"He waves, and the parade comes through. Jump over every row!","sound":"parade_bell","tags":["area","ranged"]},
	"lanterns":{"words":"Lanterns hang around you. Leave the middle!","sound":"fox_fire","tags":["ranged","area"]},
	"borrow":{"words":LOAN_WORDS[loans[0]] if not loans.is_empty() else "He borrows an art from somebody in his parade.","sound":"kanji_slash","tags":["ranged"]},
	"long_cut":{"words":"He puts down his cup. One cut, as wide as the square: jump!","sound":"iaido","tags":["area","finisher"],"heavy":true,"parry":true}}

func attacks() -> Array:
	match phase:
		0: return ["cane","borrow","parade","stroll","tap","lanterns","borrow"]
		1: return ["stroll","tap","borrow","long_cut","cane","parade","lanterns","borrow"]
		_: return ["borrow","cane","stroll","tap","lanterns","long_cut","parade","borrow"]

func chains() -> Dictionary: return {"stroll":"tap"}

func rows() -> int: return ranks+mini(1,phase)

## He waves his parade on until the last row has set out, and holds up his hand until the last ring of
## lanterns has flown: his opening begins when nothing comes any more.
func attack_time(name: String) -> float:
	match name:
		"parade": return .4+(rows()-1)*rank_gap
		"lanterns": return ring_warning+(rings()-1)*ring_gap+.25
	return super(name)

func rings() -> int: return 2 if phase>=2 else 1

func on_phase(index: int) -> void: tempo=.92 if index==1 else .84

func phase_message(index: int) -> String:
	return "\"Well,\" says the lord of the parade, \"then I shall stand up.\"" if index>=2 else profile.phase_message

func step_idle(delta: float) -> void: keep_distance(140.0,300.0,120.0,delta)

func begin_telegraph(name: String) -> void:
	sent=0
	match name:
		"borrow":
			loans.clear()
			for k in (2 if phase>=2 else 1):
				loans.append(LOANS[loan%LOANS.size()])
				loan+=1
			attack_announced.emit(LOAN_WORDS[loans[0]])
		"tap":
			var x: float=player.position.x-player.facing*behind
			if x<arena_left or x>arena_right: x=player.position.x+player.facing*behind
			position=Vector2(clampf(x,arena_left,arena_right),floor_y)
			come_back()
			_face_player()

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)

func begin_attack(name: String) -> void:
	match name:
		"cane":
			_face_player()
			velocity.x=facing*step_speed
			melee(Vector2(48,-38),Vector2(104,54))
		"tap": melee(Vector2(44,-38),Vector2(92,56))
		"stroll": velocity.x=facing*170.0
		"parade":
			from_side=-1.0 if player.position.x>(arena_left+arena_right)*.5 else 1.0
			for k in rows():
				# In the later phases every second row comes from the other side.
				var side: float=from_side*(-1.0 if phase>=1 and k%2 else 1.0)
				emit_hazard({"kind":"rank","style":"parade","at":Vector2(1690.0 if side>0.0 else 350.0,floor_y),"warning":.4+k*rank_gap,"duration":4.0,"size":Vector2(66,46),"velocity":Vector2(-side*rank_speed,0)})
		"lanterns":
			for ring in rings():
				var centre: Vector2=player.position+Vector2(0,-24)
				for k in ring_lanterns:
					# An open fan over his head and to both sides (none of them comes out of the ground).
					emit_hazard({"kind":"foxfire","style":"lantern","centre":centre,"at":centre,"angle":PI+PI*k/(ring_lanterns-1.0),"reach":ring_reach,"turning":0.0,"warning":ring_warning+ring*ring_gap,"duration":.62,"size":Vector2(24,24),"speed":lantern_speed})
		"borrow": for name_of in loans: _lend(name_of)
		"long_cut":
			shake(6.0)
			strike.enable(Vector2(0,-26),Vector2(long_cut*2.0,34),Vector2(facing,0))
			var effects=fx()
			if effects!=null: effects.slash(position+Vector2(-long_cut,-26),position+Vector2(long_cut,-26),signature(),.35)

func step_attack(delta: float) -> void:
	match action:
		"cane":
			if clock>.16:
				strike.disable()
				velocity.x=move_toward(velocity.x,0,5200*delta)
		"tap": if clock>.14: strike.disable()
		"long_cut": if clock>.12: strike.disable()
		"stroll": pass
		"borrow":
			velocity.x=move_toward(velocity.x,0,2400*delta)
			if loans.has("raitaro") and sent<3 and clock>=sent*bolt_beat:
				sent+=1
				Sound.play("drum",-9,.9+.1*sent)
				emit_hazard({"kind":"bolt","style":"thunder","at":on_floor_at(player.position.x),"warning":.6,"duration":.16,"size":Vector2(52,360)})
		_: velocity.x=move_toward(velocity.x,0,2400*delta)

## The arts of the others, a little smaller than in their owners' hands.
func _lend(owner_id: String) -> void:
	var x: float=player.position.x
	match owner_id:
		"okon": for k in 5: if has_room(x+(k-2)*96.0): emit_hazard({"kind":"hand","style":"tail","at":on_floor_at(x+(k-2)*96.0),"warning":.62+k*.09,"duration":.4,"size":Vector2(40,92)})
		"omukade": for side in [-1,1]: emit_hazard({"kind":"rank","style":"coil","at":Vector2(x+side*205.0,floor_y),"warning":.55,"duration":.76,"size":Vector2(34,58),"velocity":Vector2(-side*255.0,0)})
		"umibozu": emit_hazard({"kind":"wave","style":"sea","at":Vector2(position.x+facing*60,floor_y),"warning":.3,"duration":4.0,"size":Vector2(60,80),"velocity":Vector2(facing*360.0,0)})
		"iwao": for k in 2: emit_hazard({"kind":"lob","style":"boulder","at":position+Vector2(facing*14,-110),"to":on_floor_at(x+(player.velocity.x*.3 if k else 0.0)),"warning":k*.32,"duration":.8,"size":Vector2(44,44),"splash":100.0,"splash_height":48.0,"solid":true})
		"mochizuki": for k in 5: if has_room(x+(k-2)*140.0): emit_hazard({"kind":"bolt","style":"moon","at":on_floor_at(x+(k-2)*140.0),"warning":.62+.12*absi(k-2),"duration":.22,"size":Vector2(62,460)})
		"gashadokuro":
			for k in 6:
				var there: float=x+(1.0 if k%2 else -1.0)*(2.5-k/2)*106.0
				if has_room(there): emit_hazard({"kind":"hand","style":"bone","at":on_floor_at(there),"warning":.5+k*.12,"duration":.42,"size":Vector2(50,100)})

func end_attack(name: String) -> void:
	if name=="stroll" and state=="attack": go_away()
