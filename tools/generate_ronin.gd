extends SceneTree
## Original pixel art for "The Old Ronin" and his three unlockable looks, drawn from a small puppet
## rig. Each look is a CharacterIdentity (res://identity/ronin*.tres): its six key colours
## (kimono, hair, navy, crimson, skin, steel) and outline give every colour used here, shades
## included, so a look is a palette swap plus a few art options (beard, eye colour).
## Pass 1 writes one PNG strip per animation and look (the Old Ronin to res://art/ronin/, the
## others to the folder of their frames_path):
##   godot --headless --path . --script res://tools/generate_ronin.gd
## (add  -- --only=attack_1,attack_1_run  to draw just those).
## Then run an import (godot --headless --path . --editor --import) and pass 2, which builds
## each look's SpriteFrames resource, with three notes for the game stored as metadata: where the
## scarf is tied in every frame ("scarf"), how far a gait cycle travels ("strides"), and where both
## feet are in the cuts made from a stand ("feet"):
##   godot --headless --path . --script res://tools/generate_ronin.gd -- --frames
## Add --look=ronin_dawn after the "--" to draw or build only one of them.
## Final art can replace the PNGs directly, keeping the frame size and counts in art/ronin/README.md.
const Canvas:=preload("res://tools/pixel_canvas.gd")
const FRAME:=Vector2i(128,96)
## The feet sit at this pixel inside every frame.
const ORIGIN:=Vector2(64,91)
var LOOKS: Array[String]=["ronin","ronin_young","ronin_shadow","ronin_dawn"]
## name, frame count, frames per second, loops. A name ending in _sheathed without a pose of its
## own takes the pose of the plain name with the blade put away. The walk, the run and everything
## in the air are not played at their speed here: the game picks those frames from the ground
## covered or the speed of the fall (scripts/ronin_visual.gd).
const ANIMATIONS: Array=[
	["idle",12,8.0,true],["idle_sheathed",12,7.5,true],["habit_sheathed",18,10.0,false],["sheathe",12,20.0,false],
	["walk",12,24.0,true],["run",16,36.0,true],["run_start",3,30.0,false],["turn",4,26.0,false],["stop",6,24.0,false],
	["edge",8,11.0,true],["edge_back",8,11.0,true],
	["jump",5,12.0,false],["fall",6,14.0,true],["land",5,28.0,false],["land_hard",10,21.0,false],
	["dash",5,30.0,false],["wall_slide",4,10.0,true],
	["attack_1",10,36.0,false],["attack_2",10,36.0,false],["attack_3",12,32.0,false],["attack_air",9,32.0,false],
	# The first two cuts on the run: grids of 10 moments of the cut by 16 steps of the stride.
	["attack_1_run",160,36.0,false],["attack_2_run",160,36.0,false],["draw_cut_run",160,36.0,false],
	["heavy_charge",6,12.0,true],["heavy_attack",12,28.0,false],
	["parry",7,20.0,false],["hurt",5,20.0,false],["death",13,16.0,false],
	# The skills. The game picks the frames of the falling cut and the slam from what he is doing.
	["rising_cut",10,30.0,false],["falling_cut",10,18.0,false],["slam",12,20.0,false],
	["throw",7,28.0,false],["throw_air",7,28.0,false],["heal",8,7.0,true],["glide",6,9.0,true],
	# The first cut drawn straight from the scabbard, and movement with the blade put away.
	["draw_cut",10,36.0,false],
	["throw_sheathed",7,28.0,false],["throw_air_sheathed",7,28.0,false],["glide_sheathed",6,9.0,true],
	["walk_sheathed",12,24.0,true],["run_sheathed",16,36.0,true],["run_start_sheathed",3,30.0,false],
	["turn_sheathed",4,26.0,false],["stop_sheathed",6,24.0,false],
	["edge_sheathed",8,11.0,true],["edge_back_sheathed",8,11.0,true],
	["jump_sheathed",5,12.0,false],["fall_sheathed",6,14.0,true],
	["land_sheathed",5,28.0,false],["land_hard_sheathed",10,21.0,false],["roll_sheathed",9,26.0,false],
	["dash_sheathed",5,30.0,false],["wall_slide_sheathed",4,10.0,true]]
## Each gait: how far the planted foot reaches in front and behind (px), and the share of the
## cycle it stays planted. While planted it moves back exactly as fast as the ground, so it never
## slides: one full cycle covers 2 * reach / stance pixels of ground.
const RUN: Dictionary={"reach":14.5,"stance":.27}
const WALK: Dictionary={"reach":13.5,"stance":.58}
## The cuts made on the run are sheets, not strips: a row for every moment of the cut, and in it a
## column for every step of the stride. The game chooses both (frame = row * RUN_STEPS + column).
const RUN_STEPS: int=16
const ON_THE_RUN: Array[String]=["attack_1_run","attack_2_run","draw_cut_run"]
## The cuts made from a stand, whose footwork is noted for the game.
const FOOTWORK: Array[String]=["attack_1","attack_2","attack_3","draw_cut"]
## Every colour of the look being drawn, derived from its key colours by colours_for().
var C: Dictionary={}
## Art options of the look being drawn.
var beard: bool=true

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--look="): LOOKS=[arg.trim_prefix("--look=")]
	(_build_frames if OS.get_cmdline_user_args().has("--frames") else _draw_all).call_deferred()

## A key colour made darker or lighter (value) and more or less saturated, keeping its hue.
func shade(c: Color,value: float,saturation: float=1.0) -> Color:
	return Color.from_hsv(c.h,clampf(c.s*saturation,0,1),clampf(c.v*value,0,1),c.a)

## The full colour set of a look, from its six key colours and outline.
func colours_for(look) -> Dictionary:
	var key: Dictionary={}
	for index in look.palette_names.size(): key[String(look.palette_names[index])]=look.palette[index]
	var outline: Color=look.outline
	var kimono: Color=key.kimono
	var hair: Color=key.hair
	var navy: Color=key.navy
	var crimson: Color=key.crimson
	var skin: Color=key.skin
	var steel: Color=key.steel
	return {"outline":outline,
		"kimono":kimono,"kimono_shade":shade(kimono,.82),"kimono_deep":shade(kimono,.62),
		"hair":hair,"hair_shade":shade(hair,.8,1.2),"hair_deep":shade(hair,.6,1.3),
		"navy":navy,"navy_shade":shade(navy,.67),"navy_light":shade(navy,1.4),
		"red":crimson,"red_dark":shade(crimson,.63),"red_light":shade(crimson,1.32,.9),
		"skin":skin,"skin_shade":shade(skin,.8,1.1),
		"brown":shade(skin,.49,1.4),"brown_dark":shade(skin,.32,1.4),
		"steel":steel,"steel_dark":shade(steel,.68),"edge":steel.lerp(Color.WHITE,.85),
		"lacquer":shade(outline,1.5).lerp(navy,.15),"lacquer_light":shade(outline,2.6).lerp(navy,.2),
		"gold":shade(steel,.52),"tabi":shade(kimono,.97),
		"scarf":look.signature,"scarf_dark":shade(look.signature,.66),
		"eye":look.art_options.get("eye",outline)}

func _look(id: String):
	var look=load("res://identity/%s.tres" % id)
	if look==null: push_error("Missing identity: "+id+" (run tools/generate_identities.gd)")
	return look

func _folder(look) -> String:
	return String(look.frames_path).get_base_dir()+"/"

## Frames side by side in a file: all of them in a strip, one stride in a sheet of a running cut.
func _columns(name: String,count: int) -> int:
	return RUN_STEPS if ON_THE_RUN.has(name) else count

## Where frame i stands in its file (px).
func _cell(i: int,columns: int) -> Vector2i:
	return Vector2i(i%columns,i/columns)*FRAME

func _draw_all() -> void:
	var total: int=0
	var only: PackedStringArray=[]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only=arg.trim_prefix("--only=").split(",")
	for id in LOOKS:
		var look=_look(id)
		if look==null: continue
		C=colours_for(look)
		beard=bool(look.art_options.get("beard",true))
		var folder: String=_folder(look)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		for spec: Array in ANIMATIONS:
			var name: String=spec[0]
			var count: int=spec[1]
			if not only.is_empty() and not only.has(name): continue
			var columns: int=_columns(name,count)
			var strip:=Image.create(FRAME.x*columns,FRAME.y*(count/columns),false,Image.FORMAT_RGBA8)
			strip.fill(Color(0,0,0,0))
			for i in count:
				var canvas=Canvas.new(FRAME.x,FRAME.y)
				canvas.origin=ORIGIN
				var pose: Dictionary=pose_for(name,i,float(i)/count)
				draw_ronin(canvas,pose)
				if pose.has("smear"): canvas.behind(smear(pose))
				strip.blit_rect(canvas.img,Rect2i(Vector2i.ZERO,FRAME),_cell(i,columns))
				total+=1
			var error: int=strip.save_png(folder+"ronin_"+name+".png")
			if error!=OK: push_error("Could not save "+folder+name)
	print("RONIN: drew ",total," frames in ",ANIMATIONS.size() if only.is_empty() else only.size()," strips for ",LOOKS.size()," looks")
	quit()

func _build_frames() -> void:
	var built: int=0
	for id in LOOKS:
		var look=_look(id)
		if look==null: continue
		var folder: String=_folder(look)
		var frames:=SpriteFrames.new()
		frames.remove_animation("default")
		var knots: Dictionary={}
		var feet: Dictionary={}
		for spec: Array in ANIMATIONS:
			var name: String=spec[0]
			var columns: int=_columns(name,spec[1])
			var texture: Texture2D=load(folder+"ronin_"+name+".png")
			if texture==null:
				push_error("Import the PNG strips before building frames: "+folder+name)
				quit(1)
				return
			frames.add_animation(name)
			frames.set_animation_speed(name,spec[2])
			frames.set_animation_loop(name,spec[3])
			for i in int(spec[1]):
				var atlas:=AtlasTexture.new()
				atlas.atlas=texture
				atlas.region=Rect2(_cell(i,columns),FRAME)
				frames.add_frame(name,atlas)
			var ties:=PackedVector2Array()
			var soles:=PackedVector2Array()
			for i in int(spec[1]):
				var pose: Dictionary=pose_for(name,i,float(i)/int(spec[1]))
				ties.append(scarf_knot(pose))
				soles.append_array([pose.f_foot,pose.b_foot])
			knots[name]=ties
			if FOOTWORK.has(name): feet[name]=soles
		frames.set_meta("scarf",knots)
		frames.set_meta("feet",feet)
		frames.set_meta("strides",{"run":stride_length(RUN),"walk":stride_length(WALK)})
		var error: int=ResourceSaver.save(frames,look.frames_path)
		if error==OK: built+=1
		else: push_error("Could not save "+look.frames_path)
	print("RONIN: SpriteFrames saved for ",built," looks with ",ANIMATIONS.size()," animations each")
	quit(0 if built==LOOKS.size() else 1)

# --- Rig ------------------------------------------------------------------------------
## The pose every other pose starts from. Distances in px, angles in radians (+ leans forward).
##  twist: near shoulder forward (+) or back (-).  breath: the chest rises.  nod: the head moves.
##  *_pitch: the foot rolls onto its toes (+) or its heel (-).  *_hem: the trouser leg trails.
##  sway, lift: the hair and sleeves swing forward (+) and up (+).  beard: its tip moves.
##  saya: the scabbard swings.  out: the blade slides out of the scabbard.  free: the near hand
##  leaves the hilt even while the sword is sheathed.  roll: the whole body turns over (drop
##  keeps it on the ground, saya_length draws the scabbard in).
##  blade: how much of the blade is out of the scabbard (1 is all of it).
##  umbrella: how far the paper umbrella in his far hand is open (0 for none).  kunai: he holds one.
func base(over: Dictionary={}) -> Dictionary:
	var p: Dictionary={"crouch":0.0,"hip_x":0.0,"lean":.04,"f_foot":Vector2(6,0),"b_foot":Vector2(-6,0),
		"f_hand":Vector2(8,-25),"b_hand":Vector2(-1,-27),"f_bend":1.0,"b_bend":1.0,
		"f_pitch":0.0,"b_pitch":0.0,"f_hem":Vector2.ZERO,"b_hem":Vector2.ZERO,
		"twist":0.0,"breath":0.0,"nod":Vector2.ZERO,"beard":Vector2.ZERO,"saya":0.0,"out":0.0,"free":false,"roll":0.0,"drop":0.0,"saya_length":1.0,
		"sword":"hand","sword_angle":.78,"sword_layer":"front","two_hand":false,"blade":1.0,
		"sway":0.0,"lift":0.0,"blink":false,"ground_grip":Vector2.ZERO,"umbrella":0.0,"kunai":false}
	for key: String in over: p[key]=over[key]
	return p

func pose_for(name: String,i: int,t: float) -> Dictionary:
	if has_method("pose_"+name): return _blade_clear(call("pose_"+name,i,t),name)
	return _sheathed(call("pose_"+name.trim_suffix("_sheathed"),i,t))

## Animations with nothing under his feet.
const AIRBORNE: Array[String]=["jump","fall","attack_air","wall_slide","glide","throw_air"]
## Animations that plant the blade in the ground on purpose: the end of the Falling Cut, and the
## Healing Breath on one knee.
const PLANTED: Array[String]=["falling_cut","heal"]
## Length from the hand to the tip of the drawn blade.
const BLADE_REACH: float=37.5

## Keeps the tip of the blade out of the ground: on his feet he turns his wrist, so the blade lies
## along the ground instead of going through it. In the air the blade may hang below his feet, but
## it is drawn shorter where it would be cut off by the edge of the frame.
func _blade_clear(p: Dictionary,name: String) -> Dictionary:
	if p.sword!="hand" or p.blade<1.0 or name in PLANTED or sin(p.sword_angle)<=0.0: return p
	var hand: float=p.f_hand.y
	if name in AIRBORNE:
		if hand+BLADE_REACH*sin(p.sword_angle)>3.0: p.blade=clampf(((3.0-hand)/sin(p.sword_angle)-3.5)/34.0,.4,1.0)
		return p
	var limit: float=clampf((.6-hand)/BLADE_REACH,0.0,1.0)
	if sin(p.sword_angle)>limit: p.sword_angle=asin(limit) if cos(p.sword_angle)>=0.0 else PI-asin(limit)
	return p

func ik(root: Vector2,target: Vector2,l1: float,l2: float,bend: float) -> Vector2:
	var d: Vector2=target-root
	var dist: float=clampf(d.length(),absf(l1-l2)+.05,l1+l2-.05)
	var a: float=acos(clampf((l1*l1+dist*dist-l2*l2)/(2*l1*dist),-1,1))
	return root+Vector2.from_angle(d.angle()+bend*a)*l1

func hip_of(p: Dictionary) -> Vector2:
	return Vector2(p.hip_x,-26.0+p.crouch)

func at_hip(p: Dictionary,v: Vector2) -> Vector2:
	return hip_of(p)+v.rotated(p.lean)

## The ankle of a foot that rolls over its toes (pitch > 0) or its heel (pitch < 0).
func ankle_of(foot: Vector2,pitch: float) -> Vector2:
	var rolls_on:=Vector2(4.5,0) if pitch>0 else Vector2(-3,0)
	return foot+rolls_on+(Vector2(0,-2.6)-rolls_on).rotated(pitch)

func rig(p: Dictionary) -> Dictionary:
	var hip: Vector2=hip_of(p)
	var lean: float=p.lean
	var breath:=Vector2(0,-p.breath)
	var r: Dictionary={"hip":hip,"lean":lean}
	r.chest=hip+Vector2(0,-16).rotated(lean)+breath
	r.head=hip+Vector2(1.5,-25).rotated(lean)+breath*.8+p.nod
	r.f_hip=hip+Vector2(1.5,0)
	r.b_hip=hip+Vector2(-1.5,0)
	r.f_ft=p.f_foot
	r.b_ft=p.b_foot
	r.f_an=ankle_of(p.f_foot,p.f_pitch)
	r.b_an=ankle_of(p.b_foot,p.b_pitch)
	r.f_kn=ik(r.f_hip,r.f_an,12.5,12.5,-1)
	r.b_kn=ik(r.b_hip,r.b_an,12.5,12.5,-1)
	if p.roll==0.0:
		# A knee comes down on the ground, never into it.
		r.f_kn.y=minf(r.f_kn.y,-5.4)
		r.b_kn.y=minf(r.b_kn.y,-5.4)
	r.f_sh=r.chest+Vector2(2+p.twist,1.5).rotated(lean)
	r.b_sh=r.chest+Vector2(-2-p.twist*.8,1.5).rotated(lean)
	r.f_ha=p.f_hand
	r.b_ha=p.b_hand
	if p.two_hand: r.b_ha=p.f_hand-Vector2.from_angle(p.sword_angle)*4.5
	r.f_el=ik(r.f_sh,r.f_ha,8.5,8.5,p.f_bend)
	r.b_el=ik(r.b_sh,r.b_ha,8.5,8.5,p.b_bend)
	return r

## The middle of the body, which a roll turns around.
func roll_centre(p: Dictionary) -> Vector2:
	return hip_of(p)+Vector2(3,-9)

## Where the scarf is tied, at the back of the neck (the game hangs its cloth from here).
func scarf_knot(p: Dictionary) -> Vector2:
	var at: Vector2=hip_of(p)+Vector2(-4.5,-18.5).rotated(p.lean)+Vector2(0,-p.breath)
	if p.roll!=0.0: at=roll_centre(p)+(at-roll_centre(p)).rotated(p.roll)
	return at+Vector2(0,p.drop)

func stride_length(gait: Dictionary) -> float:
	return 2.0*gait.reach/gait.stance

# --- Drawing ----------------------------------------------------------------------------
func draw_ronin(c,p: Dictionary) -> void:
	var r: Dictionary=rig(p)
	c.origin.y+=p.drop
	if p.roll!=0.0:
		c.turn=p.roll
		c.pivot=roll_centre(p)
	if p.umbrella>0.0: umbrella(c,r.b_ha,p)
	hair_tail(c,r.head,p)
	arm(c,r.b_sh,r.b_el,r.b_ha,true,p)
	if not p.two_hand: c.disc(r.b_ha,2.0,C.skin_shade)
	if p.kunai: kunai(c,r.b_ha)
	leg(c,r.b_hip,r.b_kn,r.b_an,r.b_ft,p.b_pitch,p.b_hem,true)
	scabbard(c,p)
	if p.sword=="hand" and p.sword_layer=="behind": sword(c,r.f_ha,p.sword_angle,p.blade)
	hakama(c,r)
	leg(c,r.f_hip,r.f_kn,r.f_an,r.f_ft,p.f_pitch,p.f_hem,false)
	torso(c,r,p)
	scarf(c,r,p)
	head(c,r.head,p)
	if p.sword=="sheathed": sheathed_hilt(c,p)
	arm(c,r.f_sh,r.f_el,r.f_ha,false,p)
	if p.sword=="hand" and p.sword_layer=="front": sword(c,r.f_ha,p.sword_angle,p.blade)
	if p.sword=="ground": sword(c,p.ground_grip,p.sword_angle,1.0)
	c.disc(r.f_ha,2.1,C.skin)
	c.dot(r.f_ha+Vector2(-1,1),C.skin_shade)
	if p.two_hand: c.disc(r.b_ha,2.0,C.skin)
	c.outline(C.outline)

func hair_tail(c,h: Vector2,p: Dictionary) -> void:
	# Long silver hair falling from the topknot down the back.
	var tip: Vector2=h+Vector2(-9+p.sway,4-p.lift)
	c.stroke(h+Vector2(-3,-7),tip,2.7,1.1,C.hair_shade)
	c.stroke(h+Vector2(-3,-7),tip+Vector2(1,-1.5),1.9,.7,C.hair)
	c.line(h+Vector2(-4,-4),tip+Vector2(.5,-.5),C.hair_deep)

## The lantern bride's paper umbrella, held up in the far hand: a ribbed dome with a pale ring, and
## a small lantern hanging from its rim.
func umbrella(c,grip: Vector2,p: Dictionary) -> void:
	var tilt: float=p.sway*.03
	var top: Vector2=grip+Vector2(0,-29).rotated(tilt)
	c.stroke(grip+Vector2(0,5).rotated(tilt),top,.9,.9,C.brown)
	var half: float=lerpf(8.0,28.0,p.umbrella)
	var deep: float=lerpf(22.0,17.0,p.umbrella)
	# The dome from rim to rim, then its scalloped lower edge.
	var dome: Array=[]
	var ring: Array=[]
	const RIBS: int=8
	for k in RIBS*2+1:
		var a: float=PI+PI*k/(RIBS*2.0)
		dome.append(top+Vector2(cos(a)*half,deep+sin(a)*deep).rotated(tilt))
	for k in range(RIBS-1,0,-1):
		var x: float=lerpf(-half,half,float(k)/RIBS)
		dome.append(top+Vector2(x,deep+(1.6 if k%2==0 else -1.4)).rotated(tilt))
	c.poly(dome,C.scarf)
	for k in RIBS*2+1:
		var a: float=PI+PI*k/(RIBS*2.0)
		ring.append(top+Vector2(cos(a)*half*.72,deep+sin(a)*deep*.72+.5).rotated(tilt))
	for k in ring.size()-1: c.stroke(ring[k],ring[k+1],1.5,1.5,C.kimono)
	# Ribs run from the tip to the rim; the side away from the light is darker.
	for k in range(1,RIBS):
		var x: float=lerpf(-half,half,float(k)/RIBS)
		c.line(top+Vector2(0,1).rotated(tilt),top+Vector2(x,deep-1.0-absf(x)*.02).rotated(tilt),C.scarf_dark)
	c.stroke(top+Vector2(0,-1).rotated(tilt),top+Vector2(0,1.5).rotated(tilt),1.3,1.6,C.lacquer)
	if p.umbrella<.95: return
	var hook: Vector2=top+Vector2(half-3.0,deep).rotated(tilt)
	var swing: Vector2=Vector2(p.sway*.5,7.5)
	c.line(hook,hook+swing*.5,C.lacquer)
	c.disc(hook+swing,2.9,Color("ffcf6b"))
	c.disc(hook+swing+Vector2(-.4,-.3),1.5,Color("fff3c4"))
	c.line(hook+swing+Vector2(-1.5,-3),hook+swing+Vector2(1.5,-3),C.lacquer)

## A throwing blade held in the far hand, point forward.
func kunai(c,at: Vector2) -> void:
	c.stroke(at+Vector2(1,-.5),at+Vector2(4,-1.5),.7,.7,C.brown_dark)
	c.poly([at+Vector2(4,-3),at+Vector2(11,-2.6),at+Vector2(4,.2)],C.steel)

func arm(c,sh: Vector2,el: Vector2,ha: Vector2,back: bool,p: Dictionary) -> void:
	var fill: Color=C.kimono_shade if back else C.kimono
	if not back:
		# A dark edge keeps the near sleeve readable against the white kimono.
		c.stroke(sh,el,4.1,3.6,C.outline)
		c.stroke(el,ha,3.6,2.9,C.outline)
	c.stroke(sh,el,3.1,2.6,fill)
	c.stroke(el,ha,2.6,2.0,fill)
	# Wide kimono sleeve hanging under the forearm, always toward the ground.
	var mid: Vector2=el.lerp(ha,.45)
	var swing: float=p.sway*.6
	# Falling, the sleeve fills with air and rises.
	var hang: float=1.0-clampf(p.lift/7.0,-.15,1.1)
	c.poly([el+Vector2(-1.5,0),mid+Vector2(1,0),mid+Vector2(1.5+swing,4.5*hang),el+Vector2(-1.8+swing,5.5*hang)],fill)
	c.line(el+Vector2(-1.5,5*hang),mid+Vector2(1.2+swing,4.2*hang),C.kimono_deep if back else C.kimono_shade)

func leg(c,hip: Vector2,knee: Vector2,ankle: Vector2,foot: Vector2,pitch: float,hem: Vector2,back: bool) -> void:
	var fill: Color=C.navy_shade if back else C.navy
	# Wide hakama: a broad thigh, then a flared trouser leg with a flat hem above the sandal. The
	# hem trails behind a moving foot; a level shin lets the cloth hang closer to it.
	var level: float=absf((ankle-knee).normalized().x)
	hem+=Vector2(0,level*.9)
	c.stroke(hip,knee,5.6,lerpf(5.6,5.0,level),fill)
	c.band(knee,ankle+hem,lerpf(5.6,5.0,level),lerpf(6.4,4.7,level),fill)
	c.disc(knee,lerpf(5.6,5.0,level),fill)
	if not back:
		c.line(knee+Vector2(2.5,-1),ankle+hem+Vector2(3.5,-.5),C.navy_light)
		c.line(knee+Vector2(-1,1),ankle+hem+Vector2(-1,0),C.navy_shade)
	# The sandal rolls over its toes or its heel with the foot.
	var rolls_on:=Vector2(4.5,0) if pitch>0 else Vector2(-3,0)
	var sole: Array=[]
	for v: Vector2 in [Vector2(-3,-1.5),Vector2(4.5,-1.5),Vector2(5.5,0),Vector2(-3.5,0)]: sole.append(foot+rolls_on+(v-rolls_on).rotated(pitch))
	var sock: Array=[]
	for v: Vector2 in [Vector2(-1.5,-2),Vector2(2,-2)]: sock.append(foot+rolls_on+(v-rolls_on).rotated(pitch))
	c.stroke(sock[0],sock[1],1.1,1.1,C.tabi)
	c.poly(sole,C.brown_dark if back else C.brown)

func hakama(c,r: Dictionary) -> void:
	var hip: Vector2=r.hip
	var lean: float=r.lean
	# Pleated upper hakama joining both thighs, with the waist band and a dark red cord.
	c.poly([hip+Vector2(-7,-4).rotated(lean),hip+Vector2(7,-4).rotated(lean),hip+Vector2(8.5,4),hip+Vector2(-8.5,4)],C.navy)
	for x in [-4.0,-.5,3.0]:
		c.line(hip+Vector2(x,-2).rotated(lean),hip+Vector2(x*1.15,4),C.navy_shade)
	c.stroke(hip+Vector2(-7,-3.6).rotated(lean),hip+Vector2(7,-3.6).rotated(lean),1.5,1.5,C.navy_shade)
	c.disc(hip+Vector2(6.5,-3.4).rotated(lean),1.3,C.red)

func scabbard(c,p: Dictionary) -> void:
	# Black lacquered saya worn at the far hip; its end shows behind the back. It turns less
	# than the torso, so a fallen courier's scabbard rests along the ground.
	var hip: Vector2=hip_of(p)
	var hang: float=p.lean*.35+p.saya
	var mouth: Vector2=hip+Vector2(4,-3.5).rotated(p.lean)
	var end: Vector2=hip+Vector2(-18,4.5).rotated(hang)*float(p.saya_length)
	c.stroke(mouth,end,1.9,1.5,C.lacquer)
	c.line(mouth+Vector2(0,-1),end+Vector2(.5,-1),C.lacquer_light)
	c.stroke(at_hip(p,Vector2(1,-3)),hip+Vector2(-2,1.5).rotated(hang),.7,.7,C.red)

func sheathed_hilt(c,p: Dictionary) -> void:
	var slide: Vector2=Vector2(9,-3.8).normalized()*p.out
	var guard: Vector2=at_hip(p,Vector2(6.5,-4.6)+slide)
	var pommel: Vector2=at_hip(p,Vector2(15.5,-8.4)+slide)
	if p.out>0: c.stroke(at_hip(p,Vector2(5,-4)),guard,1.0,1.0,C.edge)
	hilt(c,guard,pommel)
	c.disc(guard,2.0,C.gold)
	c.dot(guard,C.lacquer)

func hilt(c,guard: Vector2,pommel: Vector2) -> void:
	# Crimson silk wrap in a diamond rhythm, with a dark iron cap.
	c.stroke(guard,pommel,1.6,1.6,C.red_dark)
	for k in 5:
		c.disc(guard.lerp(pommel,(k+.6)/5.6),.85,C.red_light if k%2==0 else C.red)
	c.disc(pommel,1.3,C.lacquer)

func sword(c,grip: Vector2,angle: float,drawn: float) -> void:
	var dir:=Vector2.from_angle(angle)
	var side: Vector2=dir.orthogonal()
	var guard: Vector2=grip+dir*3.5
	var tip: Vector2=guard+dir*34*drawn
	# A katana curves gently toward its spine; sample the curve in short segments.
	var points: Array[Vector2]=[]
	for i in 11:
		var u: float=i/10.0
		points.append(guard.lerp(tip,u)+side*(1.6*u*u))
	for i in 10:
		c.stroke(points[i],points[i+1],1.15,.9 if i<9 else .5,C.steel)
	for i in 9:
		c.line(points[i]+side*.9,points[i+1]+side*.9,C.steel_dark)
		c.line(points[i]-side*.6,points[i+1]-side*.6,C.edge)
	hilt(c,guard-dir*1.2,grip-dir*6.5)
	c.disc(guard,2.3,C.gold)
	c.dot(guard,C.lacquer)

func torso(c,r: Dictionary,p: Dictionary) -> void:
	var hip: Vector2=r.hip
	var lean: float=r.lean
	# The chest rises with the breath and turns with the shoulders.
	var up: float=p.breath
	var turn: float=p.twist*.55
	var body: Array=[]
	for v: Vector2 in [Vector2(-6.5,-3),Vector2(6.5,-3),Vector2(7.5+turn+up*.4,-12-up*.6),Vector2(6+turn,-17.5-up),Vector2(-6+turn,-17.5-up),Vector2(-7.5+turn,-12-up*.6)]:
		body.append(hip+v.rotated(lean))
	c.poly(body,C.kimono)
	var shade_shape: Array=[]
	for v: Vector2 in [Vector2(-6.5,-3),Vector2(-1.5,-3),Vector2(-1.5+turn,-17-up),Vector2(-6+turn,-17.5-up),Vector2(-7.5+turn,-12-up*.6)]:
		shade_shape.append(hip+v.rotated(lean))
	c.poly(shade_shape,C.kimono_shade)
	# Crossed collar of the kimono, with a dark inner collar along the neck.
	c.stroke(hip+Vector2(1.5+turn,-17.5-up).rotated(lean),hip+Vector2(5.5+turn*.6,-8).rotated(lean),.9,.9,C.navy)
	c.line(hip+Vector2(3+turn,-17-up).rotated(lean),hip+Vector2(6.5+turn*.6,-9).rotated(lean),C.kimono_shade)
	c.line(hip+Vector2(-3,-6).rotated(lean),hip+Vector2(-4.5+turn,-14-up).rotated(lean),C.kimono_deep)

## The scarf's wrap around the neck. Its loose ends are not drawn here: the game hangs them as
## moving cloth (scripts/player/scarf.gd).
func scarf(c,r: Dictionary,p: Dictionary) -> void:
	var lean: float=r.lean
	var up:=Vector2(0,-p.breath)
	var back: Vector2=r.hip+Vector2(-4.3,-18.4).rotated(lean)+up
	var front: Vector2=r.hip+Vector2(4.6,-17.2).rotated(lean)+up
	c.stroke(back,front,2.3,2.5,C.scarf)
	c.line(back+Vector2(-1,1.6),front+Vector2(0,1.8),C.scarf_dark)
	c.disc(back+Vector2(-.6,0),1.9,C.scarf_dark)

## The blade's path since the frame before, as a fading blur behind the figure.
func smear(p: Dictionary):
	var blur=Canvas.new(FRAME.x,FRAME.y)
	blur.origin=ORIGIN
	var from: Dictionary=p.smear
	const STEPS: int=9
	for k in STEPS:
		var a: float=float(k)/STEPS
		var b: float=float(k+1)/STEPS
		var alpha: float=[.1,.1,.16,.16,.24,.24,.34,.34,.46][k]
		var edge_a: Array=_blade_edge(from,p,a)
		var edge_b: Array=_blade_edge(from,p,b)
		blur.poly([edge_a[0],edge_a[1],edge_b[1],edge_b[0]],Color(C.edge.r,C.edge.g,C.edge.b,alpha))
	return blur

## Inner and outer end of the blur at a point (0..1) between two blade positions.
func _blade_edge(from: Dictionary,p: Dictionary,t: float) -> Array:
	var hand: Vector2=from.hand.lerp(p.f_hand,t)
	var dir:=Vector2.from_angle(lerpf(from.angle,p.sword_angle,t))
	return [hand+dir*lerpf(30.0,10.0,t),hand+dir*38.5]

func head(c,h: Vector2,p: Dictionary) -> void:
	# Skull and swept-back silver hair.
	c.disc(h+Vector2(-.5,-1),6.3,C.hair_shade)
	c.disc(h+Vector2(0,-1.6),5.6,C.hair)
	# Weathered face in profile, looking right.
	c.poly(_shift(h,[Vector2(-.5,-4.2),Vector2(3.5,-4.8),Vector2(5.2,-2.8),Vector2(5.5,-1),Vector2(7,.3),Vector2(5.4,1.5),Vector2(5.2,3.2),Vector2(3,5.6),Vector2(-.5,5.2)]),C.skin)
	c.line(h+Vector2(4.2,-1.2),h+Vector2(4.8,2.8),C.skin_shade)
	c.disc(h+Vector2(-.3,.6),1.5,C.skin_shade)
	# Receding silver hairline and the topknot, tied with a red cord.
	c.poly(_shift(h,[Vector2(-6.5,.5),Vector2(-6,-4),Vector2(-3,-6.9),Vector2(1.5,-7.1),Vector2(4.6,-5.3),Vector2(3.6,-4.3),Vector2(.4,-4.9),Vector2(-1.6,-2.8),Vector2(-1.9,1.6),Vector2(-4,3.4)]),C.hair)
	c.line(h+Vector2(-5,-3),h+Vector2(-2.5,1.5),C.hair_shade)
	c.disc(h+Vector2(-1.6,-8.5),2.5,C.hair_shade)
	c.disc(h+Vector2(-1.2,-8.9),1.8,C.hair)
	c.stroke(h+Vector2(-3.4,-7.1),h+Vector2(-.2,-7.1),.8,.8,C.red)
	# Eye under a heavy brow (red for the Shadow Ronin).
	if p.blink: c.line(h+Vector2(2.6,-1.4),h+Vector2(4,-1.4),C.outline)
	else:
		c.dot(h+Vector2(3.4,-1.6),C.eye)
		c.dot(h+Vector2(3.4,-.6),C.eye)
	c.stroke(h+Vector2(2,-3),h+Vector2(5.2,-2.5),.85,.6,C.hair)
	if not beard: return
	# Full white beard over the chest, with a moustache; its tip follows the sway.
	var tip: Vector2=h+Vector2(3.6+p.sway*.35,13.5)+p.beard
	c.poly([h+Vector2(1,1.4),h+Vector2(5.7,1.8),h+Vector2(6.8,4.6),h+Vector2(5.6,9),tip,h+Vector2(1.4,11.4),h+Vector2(-.6,7),h+Vector2(-.9,3)],C.hair_deep)
	c.poly([h+Vector2(1.3,1.8),h+Vector2(5.4,2.1),h+Vector2(6.2,4.6),h+Vector2(5,8.6),tip+Vector2(-.4,-1),h+Vector2(1.6,10.6),h+Vector2(0,6.8),h+Vector2(-.3,3)],C.hair)
	c.line(h+Vector2(1.5,4),h+Vector2(3,11),C.hair_shade)
	c.stroke(h+Vector2(5.6,1.2),h+Vector2(7.4,4.4),.9,.55,C.hair_shade)

func _shift(h: Vector2,points: Array) -> Array:
	var out: Array=[]
	for v: Vector2 in points: out.append(h+v)
	return out

# --- Poses: one function per animation, called with (frame index, fraction) -----------------
## A pose between key poses. `keys` is [[moment, pose], ...]; numbers and points are blended with
## a soft start and end, and anything else (which hand holds what) comes from the nearer key.
func between(keys: Array,moment: float) -> Dictionary:
	var k: int=0
	while k<keys.size()-2 and moment>=keys[k+1][0]: k+=1
	var t: float=clampf((moment-keys[k][0])/maxf(keys[k+1][0]-keys[k][0],.0001),0,1)
	t=t*t*(3.0-2.0*t)
	var from: Dictionary=base(keys[k][1])
	var to: Dictionary=base(keys[k+1][1])
	var p: Dictionary={}
	for key: String in from:
		var a=from[key]
		var b=to.get(key,a)
		if a is float: p[key]=lerpf(a,b,t)
		elif a is Vector2: p[key]=a.lerp(b,t)
		else: p[key]=a if t<.5 else b
	return p

## One leg through a gait cycle; 0 is the heel touching down in front. Planted, the foot moves
## back with the ground and rolls from heel to toe. Then it kicks up behind, passes under the hip
## and reaches forward again. `kick` is how high it swings (1 for a run, less for a walk).
func stride(u: float,gait: Dictionary,kick: float) -> Dictionary:
	u=fposmod(u,1.0)
	var reach: float=gait.reach
	var stance: float=gait.stance
	if u<stance:
		var s: float=u/stance
		return {"foot":Vector2(lerpf(reach,-reach,s),0),"pitch":lerpf(-.3,0.0,smoothstep(0.0,.25,s))+.8*smoothstep(.55,1.0,s),"hem":Vector2(-.8,0)}
	var w: float=(u-stance)/(1.0-stance)
	# Moment, x, y, pitch.
	var path: Array=[[0.0,-reach,0.0,.8],[.16,-reach-3.5*kick,-4.0*kick-.6,.8+.35*kick],[.36,-reach*.85,-11.0*kick-1.2,.7+.5*kick],
		[.57,0.0,-11.5*kick-1.6,.3+.5*kick],[.78,reach*.85,-8.5*kick-1.0,.05],[.92,reach+2.5*kick,-3.5*kick-.5,-.25],[1.0,reach,0.0,-.3]]
	var k: int=0
	while k<path.size()-2 and w>=path[k+1][0]: k+=1
	var f: float=clampf((w-path[k][0])/(path[k+1][0]-path[k][0]),0,1)
	var out: Array[float]=[]
	for c in [1,2,3]: out.append(cubic_interpolate(path[k][c],path[k+1][c],path[maxi(k-1,0)][c],path[mini(k+2,path.size()-1)][c],f))
	return {"foot":Vector2(out[0],minf(out[1],0.0)),"pitch":out[2],"hem":Vector2(-2.6*kick-.4,-.6*kick)}

func _legs(p: Dictionary,t: float,gait: Dictionary,kick: float) -> Dictionary:
	var near: Dictionary=stride(t,gait,kick)
	var far: Dictionary=stride(t+.5,gait,kick)
	p.f_foot=near.foot; p.f_pitch=near.pitch; p.f_hem=near.hem
	p.b_foot=far.foot; p.b_pitch=far.pitch; p.b_hem=far.hem
	return p

# Standing -------------------------------------------------------------------------------------
func pose_idle(i: int,t: float) -> Dictionary:
	# He breathes with the chest; hair, sleeves and the tip of the blade follow a moment late.
	var breath: float=(1-cos(t*TAU))*.5
	return base({"crouch":1.4-breath*.6,"breath":breath*1.1,"lean":.05,"f_foot":Vector2(8,0),"b_foot":Vector2(-7,0),"twist":.6,
		"f_hand":Vector2(9,-24.6-breath*.7),"b_hand":Vector2(-3,-26.6-breath*.6),"sword_angle":.78+sin(t*TAU-1.0)*.035,
		"sway":sin(t*TAU-.7)*1.4,"lift":sin(t*TAU-1.4)*.6,"beard":Vector2(sin(t*TAU-1.0)*.8,0),"blink":i==8})

func pose_idle_sheathed(i: int,t: float) -> Dictionary:
	var breath: float=(1-cos(t*TAU))*.5
	var p: Dictionary=base({"sword":"sheathed","lean":.01,"crouch":.9-breath*.5,"breath":breath*1.1,"f_foot":Vector2(7,0),"b_foot":Vector2(-6,0),
		"sway":sin(t*TAU-.7)*1.3,"lift":sin(t*TAU-1.4)*.5,"beard":Vector2(sin(t*TAU-1.0)*.7,0),"saya":sin(t*TAU)*.015,"blink":i==8})
	p.f_hand=at_hip(p,Vector2(11,-6.5))
	p.b_hand=at_hip(p,Vector2(4,-3))+Vector2(0,-breath*.4)
	return p

func pose_habit_sheathed(i: int,_t: float) -> Dictionary:
	# An old habit while he waits: the thumb eases the blade a finger's width out, he listens, and
	# it clicks home again.
	var out: float=[0,0,.6,2.4,4.4,5.0,5.0,5.0,5.0,4.8,4.4,1.6,0,0,0,0,0,0][i]
	var listen: float=[0,.2,.5,.8,1,1,1,1,1,1,1,.8,.5,.3,.2,.1,0,0][i]
	var click: float=[0,0,0,0,0,0,0,0,0,0,0,.4,1,.6,.3,.1,0,0][i]
	var p: Dictionary=base({"sword":"sheathed","lean":.01+listen*.03,"crouch":.9+listen*.7+click*.8,"breath":(1.0-listen)*.5+(1.1 if i in [14,15,16] else 0.0)*.7,
		"f_foot":Vector2(7,0),"b_foot":Vector2(-6,0),"nod":Vector2(.4,.7)*listen,"out":out,"blink":i in [6,7,8,9],
		"sway":sin(i*.6)*.9-click*1.0,"lift":sin(i*.6+1.0)*.4,"beard":Vector2(sin(i*.6-.6)*.6-click*.6,0),"twist":listen*.8,"saya":click*.05})
	p.f_hand=at_hip(p,Vector2(11,-6.5)+Vector2(9,-3.8).normalized()*out*.8)
	p.b_hand=at_hip(p,Vector2(4.4,-3.2))
	return p

func pose_sheathe(i: int,_t: float) -> Dictionary:
	# The blade swings up and over, its back finds the mouth of the scabbard, and it slides home.
	var rest: Dictionary=pose_idle_sheathed(0,0.0)
	if i==11: return rest
	if i==10:
		rest.out=3.0
		rest.f_hand=at_hip(rest,Vector2(13.5,-7.6))
		return rest
	return between([
		[0.0,pose_idle(0,0.0)],
		[2.0,{"f_hand":Vector2(14,-36),"sword_angle":-.7,"b_hand":Vector2(-1,-28),"lean":.02,"crouch":.6,"sway":-1.0,"twist":1.0}],
		[4.0,{"f_hand":Vector2(12,-39),"sword_angle":-2.5,"b_hand":Vector2(4,-29),"lean":-.02,"crouch":.8,"sway":-1.4,"twist":-.6}],
		[5.0,{"f_hand":Vector2(14,-35),"sword_angle":-3.05,"b_hand":Vector2(4,-29.5),"lean":-.01,"crouch":1.0,"sway":-.6,"twist":-1.2}],
		[6.0,{"f_hand":Vector2(17,-34.5),"sword_angle":-3.42,"sword_layer":"behind","b_hand":Vector2(4,-29.5),"lean":0.0,"crouch":1.1,"twist":-.6,"blade":.78}],
		[9.9,{"f_hand":Vector2(13.5,-32.5),"sword_angle":-3.42,"sword_layer":"behind","b_hand":Vector2(4,-29),"lean":.01,"crouch":1.0,"blade":.16}]],float(i))

func pose_edge(_i: int,t: float) -> Dictionary:
	# Toes over a drop in front of him: he leans back and circles his arms for balance.
	var a: float=t*TAU
	return base({"lean":-.15+.05*sin(a),"crouch":2.4+.6*cos(a),"hip_x":-2.2+.6*sin(a),"f_foot":Vector2(4.5,0),"b_foot":Vector2(-10,0),"f_pitch":.4+.12*sin(a),
		"f_hand":Vector2(15.0+1.2*cos(a),-39.0+4.0*sin(a)),"b_hand":Vector2(-14.0+1.2*cos(a+2.4),-39.0+4.0*sin(a+2.4)),"b_bend":-1.0,"free":true,"sword_angle":.12+.12*sin(a+.6),
		"nod":Vector2(1.6,1.2),"twist":1.0*sin(a),"sway":1.6*sin(a-.8),"lift":.8+.8*sin(a-1.2),"beard":Vector2(1.4+.8*sin(a-1.0),0)})

func pose_edge_back(_i: int,t: float) -> Dictionary:
	# His heels over a drop behind him: he throws his weight forward.
	var a: float=t*TAU
	return base({"lean":.24+.05*sin(a),"crouch":3.0+.6*cos(a),"hip_x":2.6+.6*sin(a),"f_foot":Vector2(12,0),"b_foot":Vector2(-4,0),"b_pitch":-.4-.12*sin(a),
		"f_hand":Vector2(17.0+1.0*cos(a),-31.0+4.0*sin(a)),"b_hand":Vector2(13.0+1.2*cos(a+2.4),-37.0+4.0*sin(a+2.4)),"free":true,"sword_angle":.35+.12*sin(a+.6),
		"nod":Vector2(-.6,.4),"twist":1.0*sin(a),"sway":-1.0+1.4*sin(a-.8),"lift":.6+.8*sin(a-1.2),"beard":Vector2(.6*sin(a-1.0),0)})

# Moving on the ground -----------------------------------------------------------------------------
func pose_walk(_i: int,t: float) -> Dictionary:
	# Highest as he passes over the planted foot, lowest with both feet down.
	var fall: float=cos(2.0*TAU*t)
	var swing: float=cos(TAU*t)
	return _legs(base({"lean":.1,"crouch":1.7+.9*fall,"twist":-1.5*swing,"breath":.4,
		"f_hand":Vector2(8.0-3.5*swing,-25.0),"sword_angle":.95+.05*sin(2.0*TAU*t),"b_hand":Vector2(-1.0+7.0*swing,-26.5-1.5*absf(swing)),
		"sway":-1.0+.7*sin(2.0*TAU*t-.6),"lift":.5+.5*sin(2.0*TAU*t-1.4),"beard":Vector2(-.5+.6*sin(2.0*TAU*t-1.0),0),"saya":.03*sin(2.0*TAU*t-.8)}),t,WALK,.32)

func pose_run(_i: int,t: float) -> Dictionary:
	# Lowest in the middle of each step, highest between steps with both feet off the ground. The
	# shoulders turn against the hips, and hair, beard, sleeves and scabbard lag behind the bounce.
	var drive: float=cos(2.0*TAU*(t-RUN.stance*.5))
	var swing: float=cos(TAU*(t-.03))
	var late: float=cos(2.0*TAU*(t-RUN.stance*.5)-1.5)
	return _legs(base({"lean":.25-.035*drive,"crouch":2.1+1.8*drive,"hip_x":.4*drive,"twist":-2.4*swing,
		"f_hand":Vector2(-6.0+2.0*swing,-24.0+.8*drive),"sword_angle":2.66+.07*late,"b_hand":Vector2(3.5+9.0*swing,-30.5-3.0*swing+.6*drive),
		"nod":Vector2(0,-.5*drive),"sway":-3.4-.6*late,"lift":2.6+1.7*late,"beard":Vector2(-2.0+.5*late,-.8+.7*late),"saya":.07*late}),t,RUN,1.0)

func pose_run_start(i: int,_t: float) -> Dictionary:
	# The push-off: his weight drops, the back leg drives, the front knee comes through.
	match i:
		0: return base({"lean":.24,"crouch":4.0,"hip_x":1.0,"f_foot":Vector2(5,-2),"f_pitch":.3,"b_foot":Vector2(-9,0),"b_pitch":.45,"f_hand":Vector2(4,-25),"sword_angle":1.7,"b_hand":Vector2(9,-34),"twist":-1.4,"sway":-.8,"lift":.4,"beard":Vector2(-.6,0)})
		1: return base({"lean":.42,"crouch":3.2,"hip_x":2.0,"f_foot":Vector2(10,-8),"f_pitch":.2,"b_foot":Vector2(-14,0),"b_pitch":.9,"f_hand":Vector2(-3,-24),"sword_angle":2.35,"b_hand":Vector2(-7,-28),"twist":1.8,"sway":-3.0,"lift":1.2,"beard":Vector2(-1.8,-.4),"b_hem":Vector2(-1,0)})
	return base({"lean":.36,"crouch":1.6,"hip_x":1.6,"f_foot":Vector2(16.5,-4),"f_pitch":-.2,"b_foot":Vector2(-17,-3),"b_pitch":1.1,"f_hand":Vector2(-6,-24),"sword_angle":2.7,"b_hand":Vector2(-4,-29),"twist":2.2,"sway":-4.0,"lift":2.2,"beard":Vector2(-2.4,-.8),"b_hem":Vector2(-2,0),"f_hem":Vector2(-2,0)})

func pose_turn(i: int,_t: float) -> Dictionary:
	# He has already turned his head and shoulders; his feet still slide the old way (behind him)
	# until the back leg stops him and drives him off again.
	match i:
		0: return base({"lean":-.02,"crouch":5.6,"hip_x":-2.5,"f_foot":Vector2(7,0),"f_pitch":-.15,"b_foot":Vector2(-16,0),"b_pitch":.15,"f_hand":Vector2(11,-29),"sword_angle":1.2,"b_hand":Vector2(-10,-33),"b_bend":-1.0,"twist":-2.8,"sway":-3.6,"lift":1.6,"beard":Vector2(-2.6,-.4),"f_hem":Vector2(-2.6,0),"b_hem":Vector2(-2.6,0),"saya":-.12})
		1: return base({"lean":.2,"crouch":6.4,"hip_x":-1.5,"f_foot":Vector2(6,0),"b_foot":Vector2(-16,0),"b_pitch":.4,"f_hand":Vector2(7,-26),"sword_angle":1.6,"b_hand":Vector2(-4,-29),"twist":-1.6,"sway":-2.6,"lift":.6,"beard":Vector2(-1.8,0),"f_hem":Vector2(-1.6,0),"b_hem":Vector2(-1.8,0),"saya":-.06})
		2: return base({"lean":.38,"crouch":5.0,"hip_x":.6,"f_foot":Vector2(9,-5),"f_pitch":.2,"b_foot":Vector2(-15.5,0),"b_pitch":.75,"f_hand":Vector2(1,-24),"sword_angle":2.1,"b_hand":Vector2(9,-33),"twist":-1.0,"sway":-2.2,"lift":.8,"beard":Vector2(-1.4,0),"saya":.04})
	return base({"lean":.4,"crouch":2.6,"hip_x":1.8,"f_foot":Vector2(16,-5),"f_pitch":-.1,"b_foot":Vector2(-16.5,-1),"b_pitch":1.0,"f_hand":Vector2(-4,-24),"sword_angle":2.5,"b_hand":Vector2(-4,-29),"twist":1.8,"sway":-3.4,"lift":1.8,"beard":Vector2(-2.0,-.4),"b_hem":Vector2(-1.6,0),"saya":.05})

func pose_stop(i: int,_t: float) -> Dictionary:
	# He digs his front heel in and leans back; everything loose swings on past him.
	match i:
		0: return base({"lean":.02,"crouch":3.6,"hip_x":-1.0,"f_foot":Vector2(15,0),"f_pitch":-.4,"b_foot":Vector2(-7,-1),"b_pitch":.6,"f_hand":Vector2(6,-24),"sword_angle":1.7,"b_hand":Vector2(10,-32),"twist":-1.8,"sway":-1.0,"lift":1.4,"beard":Vector2(0,0),"saya":-.08})
		1: return base({"lean":-.14,"crouch":5.0,"hip_x":-2.0,"f_foot":Vector2(15,0),"f_pitch":-.2,"b_foot":Vector2(-7,0),"b_pitch":.3,"f_hand":Vector2(11,-25),"sword_angle":1.1,"b_hand":Vector2(11,-33),"twist":.6,"sway":2.6,"lift":1.6,"beard":Vector2(2.6,-.4),"f_hem":Vector2(2.2,0),"b_hem":Vector2(2.0,0),"saya":-.12})
		2: return base({"lean":-.12,"crouch":4.4,"hip_x":-1.6,"f_foot":Vector2(13.5,0),"b_foot":Vector2(-7,0),"f_hand":Vector2(12,-26),"sword_angle":.9,"b_hand":Vector2(7,-30),"twist":1.4,"sway":3.2,"lift":.8,"beard":Vector2(2.8,0),"f_hem":Vector2(1.4,0),"b_hem":Vector2(1.4,0),"saya":-.04})
		3: return base({"lean":-.04,"crouch":3.0,"hip_x":-.8,"f_foot":Vector2(11,0),"b_foot":Vector2(-7,0),"f_hand":Vector2(11,-25.5),"sword_angle":.8,"b_hand":Vector2(1,-27),"twist":.9,"sway":1.6,"lift":-.2,"beard":Vector2(1.2,0),"saya":.05})
		4: return base({"lean":.03,"crouch":2.2,"f_foot":Vector2(9,0),"b_foot":Vector2(-6.5,0),"f_hand":Vector2(9.5,-24.8),"sword_angle":.74,"b_hand":Vector2(-2,-26.5),"twist":.7,"sway":-.8,"lift":-.4,"beard":Vector2(-.6,0),"saya":.02})
	return base({"lean":.04,"crouch":1.6,"f_foot":Vector2(7.5,0),"b_foot":Vector2(-6.5,0),"f_hand":Vector2(9,-24.6),"sword_angle":.78,"b_hand":Vector2(-3,-26.6),"twist":.6,"sway":-1.0,"beard":Vector2(-.4,0)})

# In the air -------------------------------------------------------------------------------------
func pose_jump(i: int,_t: float) -> Dictionary:
	# From the launch (0) to the slow top of the jump (4); the game picks the frame by speed.
	match i:
		0: return base({"crouch":-1.6,"lean":.16,"f_foot":Vector2(7,-9),"f_pitch":.35,"b_foot":Vector2(-8,1),"b_pitch":1.05,"f_hand":Vector2(3,-34),"sword_angle":2.5,"b_hand":Vector2(9,-45),"b_bend":-1.0,"twist":-1.8,"lift":-2.6,"sway":-1.8,"beard":Vector2(-1.0,1.2),"b_hem":Vector2(-.6,1.4),"f_hem":Vector2(-.6,1.0)})
		1: return base({"crouch":-1.8,"lean":.12,"f_foot":Vector2(7.5,-11),"f_pitch":.4,"b_foot":Vector2(-9,-2),"b_pitch":1.0,"f_hand":Vector2(2,-36),"sword_angle":2.7,"b_hand":Vector2(8,-45),"b_bend":-1.0,"twist":-1.4,"lift":-2.4,"sway":-1.6,"beard":Vector2(-.8,1.0),"b_hem":Vector2(-.4,1.4),"f_hem":Vector2(-.4,1.0)})
		2: return base({"crouch":-1.6,"lean":.1,"f_foot":Vector2(8,-13),"f_pitch":.4,"b_foot":Vector2(-7,-6),"b_pitch":.9,"f_hand":Vector2(1,-37),"sword_angle":2.9,"b_hand":Vector2(4,-41),"b_bend":-1.0,"twist":-.8,"lift":-1.4,"sway":-1.4,"beard":Vector2(-.6,.6),"b_hem":Vector2(0,1.0)})
		3: return base({"crouch":-1.2,"lean":.09,"f_foot":Vector2(8,-14),"f_pitch":.35,"b_foot":Vector2(-4,-11),"b_pitch":.8,"f_hand":Vector2(2,-37),"sword_angle":-3.2,"b_hand":Vector2(-6,-36),"b_bend":-1.0,"lift":-.2,"sway":-1.0,"beard":Vector2(-.4,.2)})
	return base({"crouch":-1.0,"lean":.06,"f_foot":Vector2(8.5,-12.5),"f_pitch":.3,"b_foot":Vector2(-5,-10),"b_pitch":.7,"f_hand":Vector2(4,-37),"sword_angle":-3.0,"b_hand":Vector2(-11,-37),"b_bend":-1.0,"twist":.6,"lift":.8,"sway":-.6,"beard":Vector2(0,-.2)})

func pose_fall(i: int,_t: float) -> Dictionary:
	# From the top of the jump (0) to a fast fall (3-5, a flutter that loops).
	match i:
		0: return base({"crouch":-1.0,"lean":.04,"f_foot":Vector2(8.5,-10),"f_pitch":.3,"b_foot":Vector2(-6.5,-7.5),"b_pitch":.6,"f_hand":Vector2(7,-36),"sword_angle":-.55,"b_hand":Vector2(-12,-39),"b_bend":-1.0,"twist":.8,"lift":2.0,"sway":-.4,"beard":Vector2(.2,-.6)})
		1: return base({"crouch":-.8,"lean":.02,"f_foot":Vector2(7.5,-5),"f_pitch":.4,"b_foot":Vector2(-7.5,-2.4),"b_pitch":.7,"f_hand":Vector2(10,-35),"sword_angle":.05,"b_hand":Vector2(-13,-42),"b_bend":-1.0,"twist":1.0,"lift":4.4,"sway":-.6,"beard":Vector2(.6,-1.6),"f_hem":Vector2(0,-1),"b_hem":Vector2(0,-1)})
		2: return base({"crouch":-1.4,"lean":0.0,"f_foot":Vector2(6,-2),"f_pitch":.5,"b_foot":Vector2(-7,.4),"b_pitch":.8,"f_hand":Vector2(12,-35),"sword_angle":.3,"b_hand":Vector2(-13,-44),"b_bend":-1.0,"twist":1.0,"lift":6.6,"sway":-.2,"beard":Vector2(1.2,-2.8),"f_hem":Vector2(.4,-2),"b_hem":Vector2(-.4,-2)})
	var a: float=(i-3)*TAU/3.0
	return base({"crouch":-1.2,"lean":-.02,"f_foot":Vector2(6,-1.4+.5*sin(a)),"f_pitch":.45,"b_foot":Vector2(-7,.6),"b_pitch":.75,"f_hand":Vector2(13,-36+.8*sin(a)),"sword_angle":.22+.05*sin(a),"b_hand":Vector2(-13,-45+.9*sin(a+2.0)),"b_bend":-1.0,"twist":1.0,
		"lift":8.2+1.2*sin(a),"sway":1.6*sin(a+1.2),"beard":Vector2(1.6+.9*sin(a),-3.8+.6*cos(a)),"f_hem":Vector2(.8*sin(a),-2.6),"b_hem":Vector2(.8*sin(a+2.0),-2.6),"saya":.08*sin(a)})

func pose_land(i: int,_t: float) -> Dictionary:
	# A short drop: the knees take it, the arms and hair come down after.
	var crouch: float=[6.4,6.8,4.8,2.8,1.6][i]
	return base({"crouch":crouch,"lean":[.12,.2,.16,.1,.06][i],"f_foot":Vector2(8.5,0),"b_foot":Vector2(-8,0),"b_pitch":[.5,.3,.1,0.0,0.0][i],"f_hand":Vector2([13,11,10,9.5,9][i],-23.0+crouch*.55-[7,1,0,0,0][i]),"sword_angle":[.3,.8,.95,.86,.8][i],"b_hand":Vector2([-12,-9,-5,-4,-3][i],[-33,-22,-23,-25,-26.4][i]),"b_bend":[-1.0,-1.0,1.0,1.0,1.0][i],
		"nod":Vector2(0,[.6,1.0,.5,0.0,0.0][i]),"lift":[6.0,1.0,-1.6,-.8,0.0][i],"sway":[.4,-.6,-.8,.4,.2][i],"beard":Vector2([1.0,.4,-.4,-.2,0.0][i],[-2.0,.4,.6,.2,0.0][i])})

func pose_land_hard(i: int,_t: float) -> Dictionary:
	# A long drop: down on one knee with a hand on the ground, then he pushes himself up.
	var p: Dictionary=between([
		[0.0,{"crouch":9.0,"lean":.18,"f_foot":Vector2(10,0),"b_foot":Vector2(-10,0),"b_pitch":.7,"f_hand":Vector2(14,-24),"sword_angle":.35,"b_hand":Vector2(9,-17),"lift":7.0,"nod":Vector2(0,1),"beard":Vector2(1,-2.4),"free":false}],
		[1.0,{"crouch":14.0,"lean":.5,"hip_x":-2.0,"f_foot":Vector2(10,0),"b_foot":Vector2(-13,-1),"b_pitch":1.0,"f_hand":Vector2(12,-15),"sword_angle":.35,"b_hand":Vector2(15,-3),"lift":1.0,"nod":Vector2(-.5,2),"sway":-1.0,"beard":Vector2(0,.6)}],
		[3.4,{"crouch":14.0,"lean":.52,"hip_x":-2.0,"f_foot":Vector2(10,0),"b_foot":Vector2(-13,-1),"b_pitch":1.0,"f_hand":Vector2(12,-15),"sword_angle":.38,"b_hand":Vector2(15,-3),"lift":-1.4,"nod":Vector2(-.5,2),"sway":.6,"blink":true}],
		[6.0,{"crouch":8.0,"lean":.3,"hip_x":-.8,"f_foot":Vector2(10,0),"b_foot":Vector2(-10,0),"b_pitch":.6,"f_hand":Vector2(11,-20),"sword_angle":.7,"b_hand":Vector2(10,-20),"lift":-.8,"sway":-.8}],
		[9.0,{"crouch":1.8,"lean":.06,"f_foot":Vector2(8,0),"b_foot":Vector2(-7,0),"f_hand":Vector2(9,-24.4),"sword_angle":.8,"b_hand":Vector2(-3,-26.4),"twist":.6}]],float(i))
	return p

func pose_roll_sheathed(i: int,_t: float) -> Dictionary:
	# A long drop on the move: he tucks one shoulder and rolls through it back onto his feet.
	var turned: float=[.35,1.1,2.0,3.0,4.0,4.9,5.65,TAU,TAU][i]
	var tuck: float=[.55,.9,1,1,1,1,.9,.6,.2][i]
	var p: Dictionary=base({"sword":"sheathed","crouch":lerpf(3.0,15.0,tuck),"lean":lerpf(.3,1.05,tuck),"hip_x":lerpf(0.0,-5.0,tuck),"roll":fposmod(turned,TAU),
		"f_foot":Vector2(lerpf(10.0,6.0,tuck),lerpf(0.0,-2.0,tuck)),"b_foot":Vector2(lerpf(-10.0,-3.0,tuck),lerpf(0.0,-1.0,tuck)),"b_pitch":lerpf(.8,.2,tuck),"f_pitch":0.0,
		"drop":[-1.0,1.0,2.0,9.0,7.0,3.0,0.0,0.0,0.0][i],"saya_length":lerpf(1.0,.5,tuck),
		"nod":Vector2(-6.5,3.5)*tuck,"sway":lerpf(-2.0,1.5,tuck),"lift":lerpf(2.0,-1.0,tuck),"beard":Vector2(-2.6,-3.4)*tuck,"saya":-.2*tuck,"blink":tuck>.95})
	p.f_hand=at_hip(p,Vector2(11,-6.5))
	p.b_hand=Vector2(lerpf(12.0,9.0,tuck),lerpf(-26.0,-9.0,tuck))
	return p

func pose_dash(i: int,_t: float) -> Dictionary:
	# A coiled crouch, held for the instant the dash freezes, then one long, flat stride.
	match i:
		0: return base({"lean":.36,"crouch":8.0,"hip_x":-3.0,"f_foot":Vector2(8,0),"b_foot":Vector2(-13,0),"b_pitch":.7,"f_hand":Vector2(-2,-23),"sword_angle":2.7,"b_hand":Vector2(9,-28),"twist":-2.0,"sway":1.0,"lift":1.0,"beard":Vector2(.8,-.4)})
		4: return base({"lean":.34,"crouch":5.4,"hip_x":0.0,"f_foot":Vector2(16,0),"f_pitch":-.3,"b_foot":Vector2(-13,0),"b_pitch":.8,"f_hand":Vector2(-3,-24),"sword_angle":2.8,"b_hand":Vector2(-4,-28),"twist":1.0,"sway":-3.4,"lift":1.4,"beard":Vector2(-1.8,-.4)})
	var a: float=i*2.1
	return base({"lean":.64+.02*sin(a),"crouch":5.6,"hip_x":3.0,"f_foot":Vector2(20,-3.6),"f_pitch":-.1,"b_foot":Vector2(-17.5,-4.0),"b_pitch":1.2,"f_hand":Vector2(-1,-25),"sword_angle":3.02+.03*sin(a),"b_hand":Vector2(-9,-24),"b_bend":-1.0,"twist":2.0,
		"nod":Vector2(-1.0,-1.0),"sway":-6.0+.8*sin(a),"lift":3.4+.8*cos(a),"beard":Vector2(-4.0,-3.0+.6*sin(a)),"f_hem":Vector2(-4.0,-.6),"b_hem":Vector2(-3.4,-1.0),"saya":.1*sin(a)})

func pose_wall_slide(_i: int,t: float) -> Dictionary:
	# Back to a wall on the left; the code flips the sprite to face away from the wall. One foot and
	# one hand drag against it, and the air rushing past lifts his hair and sleeves.
	var a: float=t*TAU
	return base({"lean":-.1,"crouch":2.4+.4*sin(a),"hip_x":-1.6,"f_foot":Vector2(4,-3.0+.4*sin(a)),"f_pitch":.45,"b_foot":Vector2(-8,-6),"b_pitch":-.75,"b_hand":Vector2(-12,-39+.5*sin(a)),"b_bend":-1.0,"f_hand":Vector2(9,-28),"sword_angle":.6,
		"nod":Vector2(.8,.6),"lift":4.6+1.4*sin(a),"sway":1.0+1.0*sin(a+1.0),"beard":Vector2(1.0+.8*sin(a+.6),-2.2+.6*sin(a)),"f_hem":Vector2(.6*sin(a),-1.6),"b_hem":Vector2(.6*sin(a),-1.4)})

# With the blade -----------------------------------------------------------------------------------
## A cut from its frames. "hand" and "angle" place the sword; "smear" blurs the blade's path from
## the frame before. The whole body works: the hips lead, the shoulders turn, the rear heel lifts.
func _strike(keys: Array,i: int) -> Dictionary:
	var p: Dictionary=base({"b_hand":Vector2(-5,-30)})
	var k: Dictionary=keys[i]
	for key: String in k:
		if key not in ["hand","angle","smear"]: p[key]=k[key]
	p.f_hand=k.hand
	p.sword_angle=k.angle
	if k.get("smear",false): p.smear={"hand":keys[i-1].hand,"angle":keys[i-1].angle}
	return p

## How far the lunge of a cut has carried his body when frame i shows (px), exactly as the Attack
## state moves him: `braking` is how hard it stops him afterwards (px/s²).
func _travel(cut: KatanaCut,i: int,fps: float,braking: float) -> float:
	var at: float=0.0
	var speed: float=0.0
	for tick in range(1,int((i+.5)/fps*60.0)+1):
		var now: float=tick/60.0
		if now>=cut.anticipation and now<cut.anticipation+cut.lunge_time: speed=cut.lunge_speed
		else: speed=move_toward(speed,0.0,braking/60.0)
		at+=speed/60.0
	return at

## The steps of a cut made from a stand, a list for each foot with an entry for every frame (the last
## one stays). A number is a spot on the ground, measured from where he will stand in the end: that
## foot is planted and slips back under him as the lunge carries him on, so it never slides. A point
## is a foot in the air, measured from his body.
func _footwork(p: Dictionary,cut: String,i: int,fps: float,braking: float,front: Array,back: Array) -> Dictionary:
	var data: KatanaCut=load("res://data/katana/%s.tres" % cut)
	var ahead: float=_travel(data,999,fps,braking)-_travel(data,i,fps,braking)
	for foot: Array in [["f_foot",front],["b_foot",back]]:
		var step=foot[1][mini(i,foot[1].size()-1)]
		p[foot[0]]=step if step is Vector2 else Vector2(step+ahead,0)
	return p

func pose_attack_1(i: int,_t: float) -> Dictionary:
	# He steps into the cut: the front foot lands with the blow, the rear one is drawn up after it.
	return _footwork(_attack_1(i),"cut_1",i,36.0,2300.0,
		[-15.0,Vector2(12,-3),Vector2(14,-4),Vector2(16.5,-2.5),8.6],
		[-30.0,-30.0,-30.0,-30.0,Vector2(-15.5,-3),Vector2(-11,-2.5),-7.4])

func _attack_1(i: int) -> Dictionary:
	return _strike([
		{"hand":Vector2(-3,-42),"angle":-2.75,"crouch":2.2,"lean":-.1,"hip_x":-1.6,"twist":-2.6,"f_foot":Vector2(6,0),"f_pitch":.25,"b_foot":Vector2(-9,0),"sway":-.6,"b_hand":Vector2(6,-34)},
		{"hand":Vector2(1,-46),"angle":-2.2,"crouch":1.4,"lean":-.02,"hip_x":.4,"twist":-1.8,"f_foot":Vector2(10,-2),"f_pitch":-.2,"b_foot":Vector2(-9,0),"b_pitch":.2,"sway":-1.0,"b_hand":Vector2(4,-34)},
		{"hand":Vector2(12,-41),"angle":-.8,"smear":true,"crouch":3.0,"lean":.12,"hip_x":2.4,"twist":1.0,"f_foot":Vector2(14,0),"f_pitch":-.2,"b_foot":Vector2(-10,0),"b_pitch":.45,"sway":-2.4,"lift":1.0,"b_hand":Vector2(-6,-32),"beard":Vector2(-1.4,0)},
		{"hand":Vector2(19,-32),"angle":.1,"smear":true,"crouch":4.4,"lean":.24,"hip_x":3.6,"twist":2.8,"f_foot":Vector2(14,0),"b_foot":Vector2(-10,0),"b_pitch":.7,"sway":-3.0,"lift":1.6,"b_hand":Vector2(-8,-29),"beard":Vector2(-2.0,-.4)},
		{"hand":Vector2(18,-25),"angle":.78,"smear":true,"crouch":4.8,"lean":.28,"hip_x":3.8,"twist":3.0,"f_foot":Vector2(14,0),"b_foot":Vector2(-10,0),"b_pitch":.75,"sway":-1.6,"lift":.6,"b_hand":Vector2(-8,-27),"beard":Vector2(-.6,0)},
		{"hand":Vector2(15,-22.5),"angle":1.08,"crouch":4.6,"lean":.27,"hip_x":3.4,"twist":2.8,"f_foot":Vector2(14,0),"b_foot":Vector2(-10,0),"b_pitch":.6,"sway":1.2,"b_hand":Vector2(-7,-27),"beard":Vector2(1.0,0)},
		{"hand":Vector2(14.5,-22.8),"angle":1.05,"crouch":4.0,"lean":.23,"hip_x":2.6,"twist":2.2,"f_foot":Vector2(13.5,0),"b_foot":Vector2(-9.5,0),"b_pitch":.4,"sway":1.8,"b_hand":Vector2(-6,-27),"beard":Vector2(1.2,0)},
		{"hand":Vector2(13,-23.4),"angle":.96,"crouch":3.2,"lean":.17,"hip_x":1.6,"twist":1.6,"f_foot":Vector2(12,0),"b_foot":Vector2(-9,0),"b_pitch":.2,"sway":1.0,"b_hand":Vector2(-5,-27),"beard":Vector2(.6,0)},
		{"hand":Vector2(11,-24),"angle":.86,"crouch":2.4,"lean":.11,"hip_x":.8,"twist":1.0,"f_foot":Vector2(10,0),"b_foot":Vector2(-8,0),"sway":-.2,"b_hand":Vector2(-4,-26.8)},
		{"hand":Vector2(9.6,-24.4),"angle":.8,"crouch":1.8,"lean":.07,"twist":.7,"f_foot":Vector2(8.6,0),"b_foot":Vector2(-7.4,0),"sway":-.8,"b_hand":Vector2(-3.4,-26.6)}],i)

func pose_attack_2(i: int,_t: float) -> Dictionary:
	return _footwork(_attack_2(i),"cut_2",i,36.0,2300.0,
		[-15.4,Vector2(12.5,-2.5),Vector2(14.5,-4),Vector2(16,-2.5),8.6],
		[-33.4,-33.4,-33.4,-33.4,Vector2(-15.5,-3),Vector2(-11,-2.5),-7.4])

func _attack_2(i: int) -> Dictionary:
	return _strike([
		{"hand":Vector2(-4,-23),"angle":2.55,"crouch":5.0,"lean":.2,"hip_x":-1.4,"twist":-2.6,"f_foot":Vector2(10,0),"b_foot":Vector2(-9,0),"sway":.8,"b_hand":Vector2(6,-28)},
		{"hand":Vector2(-1,-22),"angle":2.1,"crouch":5.6,"lean":.22,"hip_x":.4,"twist":-1.8,"f_foot":Vector2(11,0),"b_foot":Vector2(-9,0),"b_pitch":.3,"sway":.2,"b_hand":Vector2(4,-28)},
		{"hand":Vector2(12,-24),"angle":.75,"smear":true,"crouch":4.4,"lean":.18,"hip_x":2.4,"twist":.6,"f_foot":Vector2(13,0),"b_foot":Vector2(-9,0),"b_pitch":.6,"sway":-1.6,"b_hand":Vector2(-5,-28),"beard":Vector2(-1.0,0)},
		{"hand":Vector2(18,-35),"angle":-.4,"smear":true,"crouch":2.0,"lean":.06,"hip_x":3.0,"twist":2.4,"f_foot":Vector2(13,0),"b_foot":Vector2(-9,0),"b_pitch":.7,"sway":-2.4,"lift":-1.0,"b_hand":Vector2(-8,-28),"beard":Vector2(-1.6,.6)},
		{"hand":Vector2(14,-46),"angle":-1.2,"smear":true,"crouch":0.0,"lean":-.06,"hip_x":2.4,"twist":2.6,"f_foot":Vector2(13,0),"b_foot":Vector2(-9,0),"b_pitch":.75,"sway":-1.6,"lift":-1.4,"b_hand":Vector2(-9,-29),"beard":Vector2(-1.0,1.0)},
		{"hand":Vector2(10,-49),"angle":-1.62,"crouch":-.4,"lean":-.1,"hip_x":1.6,"twist":2.2,"f_foot":Vector2(12.6,0),"b_foot":Vector2(-9,0),"b_pitch":.6,"sway":.6,"lift":-.4,"b_hand":Vector2(-9,-30),"beard":Vector2(.4,.6)},
		{"hand":Vector2(10,-48),"angle":-1.56,"crouch":.2,"lean":-.07,"hip_x":1.2,"twist":1.8,"f_foot":Vector2(12,0),"b_foot":Vector2(-9,0),"b_pitch":.4,"sway":1.6,"lift":.4,"b_hand":Vector2(-8,-29),"beard":Vector2(1.0,0)},
		{"hand":Vector2(11.5,-43),"angle":-1.1,"crouch":.9,"lean":-.02,"hip_x":.8,"twist":1.4,"f_foot":Vector2(11,0),"b_foot":Vector2(-8.6,0),"b_pitch":.2,"sway":1.2,"b_hand":Vector2(-6,-28),"beard":Vector2(.6,0)},
		{"hand":Vector2(12,-34),"angle":-.2,"crouch":1.4,"lean":.03,"hip_x":.4,"twist":1.0,"f_foot":Vector2(9.6,0),"b_foot":Vector2(-8,0),"sway":.2,"b_hand":Vector2(-5,-27)},
		{"hand":Vector2(10.4,-27.5),"angle":.5,"crouch":1.6,"lean":.05,"twist":.7,"f_foot":Vector2(8.6,0),"b_foot":Vector2(-7.4,0),"sway":-.6,"b_hand":Vector2(-3.6,-26.6)}],i)

func pose_attack_3(i: int,_t: float) -> Dictionary:
	# The heavy one: he leaps into it, stamps both feet down with the blow and stays planted there.
	# Then the rear foot is drawn up, and the front one back.
	return _footwork(_attack_3(i),"cut_3",i,32.0,12000.0,
		[Vector2(8,-2),Vector2(9.5,-5),Vector2(12.5,-6.5),Vector2(17,-5),Vector2(19.5,-2.5),18.0,18.0,18.0,18.0,18.0,Vector2(14,-2.5),9.0],
		[Vector2(-8,-1.5),Vector2(-8.5,-3),Vector2(-9.5,-4),Vector2(-12,-4),Vector2(-14,-2.5),-14.0,-14.0,-14.0,-14.0,Vector2(-11,-2.5),-7.6])

func _attack_3(i: int) -> Dictionary:
	return _strike([
		{"hand":Vector2(3,-46),"angle":-1.75,"two_hand":true,"crouch":1.0,"lean":-.05,"hip_x":-.6,"twist":-1.0,"f_foot":Vector2(7,0),"b_foot":Vector2(-8,0),"sway":-.6,"lift":-1.0},
		{"hand":Vector2(0,-51),"angle":-2.3,"two_hand":true,"crouch":-1.0,"lean":-.14,"hip_x":-1.6,"twist":-1.6,"f_foot":Vector2(7,-3),"f_pitch":.2,"b_foot":Vector2(-8,0),"b_pitch":.35,"sway":-1.0,"lift":-1.6,"beard":Vector2(0,1)},
		{"hand":Vector2(1,-52),"angle":-2.45,"two_hand":true,"crouch":-1.4,"lean":-.15,"hip_x":-1.0,"twist":-1.6,"f_foot":Vector2(11,-5),"f_pitch":-.2,"b_foot":Vector2(-8,0),"b_pitch":.6,"sway":-.6,"lift":-1.0,"beard":Vector2(.4,.6)},
		{"hand":Vector2(13,-48),"angle":-1.0,"smear":true,"two_hand":true,"crouch":2.0,"lean":.12,"hip_x":2.6,"twist":.6,"f_foot":Vector2(17,-1),"f_pitch":-.2,"b_foot":Vector2(-11,0),"b_pitch":.7,"sway":-2.6,"lift":1.6,"beard":Vector2(-1.8,-.6)},
		{"hand":Vector2(20,-34),"angle":.15,"smear":true,"two_hand":true,"crouch":5.6,"lean":.32,"hip_x":4.6,"twist":2.0,"f_foot":Vector2(18,0),"b_foot":Vector2(-13,0),"b_pitch":.9,"sway":-3.6,"lift":3.6,"beard":Vector2(-2.2,-1.6)},
		{"hand":Vector2(18,-21),"angle":.95,"smear":true,"two_hand":true,"crouch":8.0,"lean":.42,"hip_x":5.0,"twist":2.4,"f_foot":Vector2(18,0),"b_foot":Vector2(-14,0),"b_pitch":1.0,"sway":-2.4,"lift":4.4,"beard":Vector2(-1.0,-1.8)},
		{"hand":Vector2(16.5,-18.5),"angle":1.16,"two_hand":true,"crouch":8.8,"lean":.44,"hip_x":4.8,"twist":2.2,"f_foot":Vector2(18,0),"b_foot":Vector2(-14,0),"b_pitch":1.0,"nod":Vector2(0,.8),"sway":.6,"lift":1.0,"beard":Vector2(1.2,0)},
		{"hand":Vector2(16.5,-18.7),"angle":1.13,"two_hand":true,"crouch":8.4,"lean":.42,"hip_x":4.4,"twist":2.0,"f_foot":Vector2(18,0),"b_foot":Vector2(-14,0),"b_pitch":.9,"nod":Vector2(0,.6),"sway":1.8,"lift":-1.0,"beard":Vector2(1.6,.4)},
		{"hand":Vector2(16.5,-19.4),"angle":1.1,"two_hand":true,"crouch":7.4,"lean":.37,"hip_x":3.8,"twist":1.6,"f_foot":Vector2(17.4,0),"b_foot":Vector2(-13,0),"b_pitch":.7,"sway":1.4,"lift":-1.0,"beard":Vector2(1.0,.2)},
		{"hand":Vector2(15,-21),"angle":1.04,"two_hand":true,"crouch":5.6,"lean":.28,"hip_x":2.6,"twist":1.2,"f_foot":Vector2(15,0),"b_foot":Vector2(-11,0),"b_pitch":.45,"sway":.4,"lift":-.4},
		{"hand":Vector2(12.6,-22.8),"angle":.94,"crouch":3.6,"lean":.17,"hip_x":1.2,"twist":1.0,"f_foot":Vector2(12,0),"b_foot":Vector2(-9,0),"b_pitch":.2,"sway":-.6,"b_hand":Vector2(0,-25)},
		{"hand":Vector2(10,-24.2),"angle":.82,"crouch":2.0,"lean":.08,"twist":.7,"f_foot":Vector2(9,0),"b_foot":Vector2(-7.6,0),"sway":-.8,"b_hand":Vector2(-3,-26.4)}],i)

# The same cuts on the run --------------------------------------------------------------------------
## The last rows of each sheet. Running, the blade does not come to guard in front of him: it goes back
## to trail behind, where the run carries it. ("blade" below 1: on its way round it points toward us.)
const TRAILING: Dictionary={
	"attack_1":[
		{"hand":Vector2(12.5,-22.5),"angle":1.3,"blade":.74,"crouch":3.2,"lean":.16,"hip_x":1.6,"twist":1.2,"sway":.4,"b_hand":Vector2(-3,-28)},
		{"hand":Vector2(5,-21),"angle":1.9,"blade":.62,"crouch":2.6,"lean":.12,"hip_x":.8,"twist":-.2,"sway":-.4,"b_hand":Vector2(4,-31)},
		{"hand":Vector2(-2.5,-22.5),"angle":2.36,"blade":.84,"crouch":2.2,"lean":.1,"hip_x":.4,"twist":-1.2,"sway":-.8,"b_hand":Vector2(7,-33)}],
	"attack_2":[
		{"hand":Vector2(8,-47),"angle":-2.2,"crouch":1.4,"lean":-.02,"hip_x":.8,"twist":.8,"sway":1.0,"b_hand":Vector2(-4,-29)},
		{"hand":Vector2(1.5,-40),"angle":-2.85,"crouch":1.8,"lean":.04,"hip_x":.6,"twist":-.4,"sway":.2,"b_hand":Vector2(3,-31)},
		{"hand":Vector2(-3.5,-30),"angle":-3.32,"crouch":2.0,"lean":.08,"hip_x":.4,"twist":-1.2,"sway":-.6,"b_hand":Vector2(7,-33)}],
	"draw_cut":[
		{"hand":Vector2(8.5,-47),"angle":-2.2,"crouch":1.4,"lean":0.0,"hip_x":.8,"twist":.8,"sway":1.0,"b_hand":Vector2(-4,-29)},
		{"hand":Vector2(1.5,-40),"angle":-2.85,"crouch":1.8,"lean":.04,"hip_x":.6,"twist":-.4,"sway":.2,"b_hand":Vector2(3,-31)},
		{"hand":Vector2(-3.5,-30),"angle":-3.32,"crouch":2.0,"lean":.08,"hip_x":.4,"twist":-1.2,"sway":-.6,"b_hand":Vector2(7,-33)}]}

## Frame i of a cut on the run: the blade, the arms and the shoulders of the cut, carried by the legs,
## the bounce and the forward lean of the run.
func _on_the_run(cut: String,i: int) -> Dictionary:
	var row: int=i/RUN_STEPS
	var t: float=float(i%RUN_STEPS)/RUN_STEPS
	var last: Array=TRAILING[cut]
	var turning: int=10-last.size()
	var p: Dictionary=call("pose_"+cut,row,0.0) if row<turning else _strike(last,row-turning)
	var run: Dictionary=pose_run(0,t)
	var hip: Vector2=hip_of(p)
	var lean: float=p.lean
	p.hip_x=run.hip_x+p.hip_x*.4
	p.crouch=run.crouch+maxf(0.0,p.crouch-2.0)*.35
	p.lean=p.lean*.75+.16
	for hand: String in ["f_hand","b_hand"]: p[hand]=_carried(p[hand],hip,lean,p)
	if p.has("smear"): p.smear.hand=_carried(p.smear.hand,hip,lean,p)
	# Swinging round low, the blade never dips into the ground.
	if row>=turning and sin(p.sword_angle)>0.0: p.blade=clampf(((.4-p.f_hand.y)/sin(p.sword_angle)-3.5)/34.0,.3,p.blade)
	# The wind of the run in his hair and beard, on top of the swing.
	p.sway=p.sway*.6+run.sway*.8
	p.lift=p.lift*.5+run.lift
	p.beard=p.beard*.5+run.beard
	p.saya=run.saya
	return _legs(p,t,RUN,1.0)

## A hand after the hips and the lean have moved from `hip` and `lean` to those of p.
func _carried(at: Vector2,hip: Vector2,lean: float,p: Dictionary) -> Vector2:
	return hip_of(p)+(at-hip).rotated(p.lean-lean)

func pose_attack_1_run(i: int,_t: float) -> Dictionary: return _on_the_run("attack_1",i)
func pose_attack_2_run(i: int,_t: float) -> Dictionary: return _on_the_run("attack_2",i)
func pose_draw_cut_run(i: int,_t: float) -> Dictionary: return _on_the_run("draw_cut",i)

func pose_attack_air(i: int,_t: float) -> Dictionary:
	# The same blade with nothing under his feet: the legs tuck and trail behind the turn.
	return _strike([
		{"hand":Vector2(-1,-47),"angle":-2.5,"crouch":-1.0,"lean":-.08,"twist":-2.4,"f_foot":Vector2(9,-12),"f_pitch":.3,"b_foot":Vector2(-5,-9),"b_pitch":.8,"sway":-1.0,"b_hand":Vector2(8,-37)},
		{"hand":Vector2(12,-45),"angle":-1.1,"smear":true,"crouch":-.8,"lean":.1,"hip_x":1.0,"twist":.8,"f_foot":Vector2(9,-11),"f_pitch":.3,"b_foot":Vector2(-9,-8),"b_pitch":1.0,"sway":-2.4,"lift":1.4,"b_hand":Vector2(-8,-36),"beard":Vector2(-1.4,0)},
		{"hand":Vector2(19,-33),"angle":.1,"smear":true,"crouch":-.4,"lean":.24,"hip_x":1.6,"twist":2.8,"f_foot":Vector2(8,-9),"f_pitch":.3,"b_foot":Vector2(-12,-8),"b_pitch":1.2,"sway":-3.2,"lift":2.6,"b_hand":Vector2(-11,-35),"beard":Vector2(-2.0,-.6)},
		{"hand":Vector2(16,-23),"angle":1.1,"smear":true,"crouch":0.0,"lean":.32,"hip_x":1.6,"twist":3.0,"f_foot":Vector2(7,-8),"f_pitch":.35,"b_foot":Vector2(-13,-9),"b_pitch":1.3,"sway":-1.4,"lift":3.0,"b_hand":Vector2(-12,-36),"beard":Vector2(-.6,-1.0)},
		{"hand":Vector2(10,-19.5),"angle":1.65,"smear":true,"crouch":0.0,"lean":.32,"hip_x":1.2,"twist":2.6,"f_foot":Vector2(7,-8),"f_pitch":.35,"b_foot":Vector2(-13,-10),"b_pitch":1.3,"sway":.8,"lift":2.4,"b_hand":Vector2(-12,-37),"beard":Vector2(.8,-1.0)},
		{"hand":Vector2(9,-20),"angle":1.7,"crouch":-.2,"lean":.26,"hip_x":.8,"twist":2.2,"f_foot":Vector2(7.4,-8),"f_pitch":.35,"b_foot":Vector2(-11.6,-9),"b_pitch":1.2,"sway":1.4,"lift":2.0,"b_hand":Vector2(-12,-37),"beard":Vector2(1.2,-.8)},
		{"hand":Vector2(10,-22),"angle":1.45,"crouch":-.4,"lean":.18,"hip_x":.4,"twist":1.6,"f_foot":Vector2(7.6,-8),"f_pitch":.35,"b_foot":Vector2(-10,-8),"b_pitch":1.0,"sway":.8,"lift":2.0,"b_hand":Vector2(-12,-38),"beard":Vector2(.8,-.6)},
		{"hand":Vector2(11,-27),"angle":1.0,"crouch":-.6,"lean":.1,"twist":1.2,"f_foot":Vector2(8,-7.4),"f_pitch":.35,"b_foot":Vector2(-9,-7),"b_pitch":.8,"sway":0.0,"lift":2.4,"b_hand":Vector2(-12.5,-39),"beard":Vector2(.4,-.8)},
		{"hand":Vector2(10.5,-32),"angle":.5,"crouch":-.8,"lean":.05,"twist":1.0,"f_foot":Vector2(8,-7),"f_pitch":.35,"b_foot":Vector2(-8.4,-5.6),"b_pitch":.7,"sway":-.4,"lift":3.0,"b_hand":Vector2(-12.6,-40),"beard":Vector2(.4,-1.0)}],i)

func _iai_stance(sway: float) -> Dictionary:
	var p: Dictionary=base({"sword":"sheathed","crouch":6.6,"lean":.3,"hip_x":-1.0,"twist":-1.8,"f_foot":Vector2(12,0),"b_foot":Vector2(-12,0),"b_pitch":.35,"sway":sway})
	p.f_hand=at_hip(p,Vector2(11,-6.5))
	p.b_hand=at_hip(p,Vector2(4.5,-3.5))
	return p

func pose_heavy_charge(_i: int,t: float) -> Dictionary:
	# Coiled and still but for the breath, with the thumb already on the guard.
	var a: float=t*TAU
	var p: Dictionary=_iai_stance(.9*sin(a))
	p.crouch=6.8+.35*sin(a)
	p.breath=.4+.4*sin(a+.8)
	p.lift=1.4+1.0*sin(a+1.6)
	p.beard=Vector2(.6*sin(a-.4),-.5)
	p.out=1.4+.5*sin(a)
	p.f_hand=at_hip(p,Vector2(11.6,-6.8))
	p.b_hand=at_hip(p,Vector2(4.5,-3.5))
	return p

func pose_heavy_attack(i: int,_t: float) -> Dictionary:
	if i==0: return _iai_stance(-.6)
	if i==1:
		var p: Dictionary=_iai_stance(-1.6)
		p.sword="hand"
		p.lean=.36
		p.hip_x=1.0
		p.twist=.4
		p.f_foot=Vector2(16,-1)
		p.b_pitch=.7
		p.f_hand=at_hip(p,Vector2(17,-8.5))
		p.sword_angle=-.05
		p.blade=.6
		return p
	return _strike([{},{"hand":Vector2(12,-27),"angle":.85},
		{"hand":Vector2(23,-31),"angle":.02,"smear":true,"crouch":8.0,"lean":.5,"hip_x":5.0,"twist":3.0,"f_foot":Vector2(21,0),"b_foot":Vector2(-17,0),"b_pitch":1.1,"nod":Vector2(-.6,-.6),"sway":-5.0,"lift":3.0,"b_hand":Vector2(-9,-24),"beard":Vector2(-3.4,-2.0)},
		{"hand":Vector2(23,-34),"angle":-.32,"smear":true,"crouch":8.0,"lean":.48,"hip_x":5.0,"twist":3.0,"f_foot":Vector2(21,0),"b_foot":Vector2(-17,0),"b_pitch":1.1,"nod":Vector2(-.6,-.6),"sway":-5.0,"lift":2.6,"b_hand":Vector2(-10,-25),"beard":Vector2(-3.0,-1.6)},
		{"hand":Vector2(22,-37),"angle":-.62,"smear":true,"crouch":7.8,"lean":.46,"hip_x":4.8,"twist":2.8,"f_foot":Vector2(21,0),"b_foot":Vector2(-17,0),"b_pitch":1.05,"nod":Vector2(-.4,-.4),"sway":-4.0,"lift":1.6,"b_hand":Vector2(-10,-26),"beard":Vector2(-2.0,-1.0)},
		{"hand":Vector2(21.5,-38),"angle":-.74,"crouch":7.6,"lean":.44,"hip_x":4.6,"twist":2.6,"f_foot":Vector2(21,0),"b_foot":Vector2(-16.5,0),"b_pitch":1.0,"sway":-1.0,"lift":0.0,"b_hand":Vector2(-10,-26),"beard":Vector2(.6,0)},
		{"hand":Vector2(21.5,-38),"angle":-.76,"crouch":7.4,"lean":.43,"hip_x":4.4,"twist":2.6,"f_foot":Vector2(21,0),"b_foot":Vector2(-16,0),"b_pitch":.95,"sway":1.6,"lift":-1.0,"b_hand":Vector2(-10,-26),"beard":Vector2(1.6,.2)},
		{"hand":Vector2(21,-37.6),"angle":-.72,"crouch":7.0,"lean":.4,"hip_x":4.0,"twist":2.2,"f_foot":Vector2(20,0),"b_foot":Vector2(-15,0),"b_pitch":.8,"sway":1.8,"lift":-1.0,"b_hand":Vector2(-9,-26),"beard":Vector2(1.4,.2)},
		{"hand":Vector2(18,-30),"angle":.3,"crouch":6.0,"lean":.32,"hip_x":3.0,"twist":2.0,"f_foot":Vector2(17,0),"b_foot":Vector2(-13,0),"b_pitch":.6,"sway":.6,"b_hand":Vector2(-8,-26)},
		{"hand":Vector2(15,-23),"angle":1.3,"smear":true,"crouch":4.8,"lean":.24,"hip_x":2.0,"twist":1.8,"f_foot":Vector2(14,0),"b_foot":Vector2(-11,0),"b_pitch":.4,"sway":-.8,"b_hand":Vector2(-6,-26)},
		{"hand":Vector2(12.4,-23.4),"angle":1.12,"crouch":3.4,"lean":.15,"hip_x":1.0,"twist":1.2,"f_foot":Vector2(11,0),"b_foot":Vector2(-9,0),"b_pitch":.15,"sway":-1.0,"b_hand":Vector2(-4.6,-26.4)},
		{"hand":Vector2(10,-24.2),"angle":.88,"crouch":2.0,"lean":.08,"twist":.8,"f_foot":Vector2(9,0),"b_foot":Vector2(-7.6,0),"sway":-.4,"b_hand":Vector2(-3.4,-26.6)}],i)

func pose_parry(i: int,_t: float) -> Dictionary:
	match i:
		0: return base({"f_hand":Vector2(10,-34),"sword_angle":-.7,"two_hand":true,"lean":.02,"crouch":2.6,"f_foot":Vector2(8,0),"b_foot":Vector2(-8,0),"twist":1.0,"sway":-1.0})
		1: return base({"f_hand":Vector2(11,-38),"sword_angle":-1.38,"two_hand":true,"lean":-.05,"crouch":3.0,"f_foot":Vector2(9,0),"b_foot":Vector2(-9,0),"f_bend":-1.0,"twist":-.6,"sway":-.4})
		2: return base({"f_hand":Vector2(11.5,-38),"sword_angle":-1.3,"two_hand":true,"lean":-.03,"crouch":3.0,"f_foot":Vector2(9,0),"b_foot":Vector2(-9,0),"f_bend":-1.0,"twist":-.4,"sway":.2})
		3: return base({"f_hand":Vector2(7.5,-39),"sword_angle":-1.9,"two_hand":true,"lean":-.2,"crouch":4.6,"hip_x":-2.0,"f_foot":Vector2(8,0),"f_pitch":-.3,"b_foot":Vector2(-11,0),"b_pitch":.2,"f_bend":-1.0,"twist":-1.8,"sway":2.0,"lift":1.0,"beard":Vector2(1.6,0)})
		4: return base({"f_hand":Vector2(9,-38.5),"sword_angle":-1.66,"two_hand":true,"lean":-.13,"crouch":4.2,"hip_x":-1.2,"f_foot":Vector2(8.6,0),"b_foot":Vector2(-10.6,0),"b_pitch":.1,"f_bend":-1.0,"twist":-1.0,"sway":1.2,"beard":Vector2(.8,0)})
		5: return base({"f_hand":Vector2(11,-33),"sword_angle":-.5,"lean":-.02,"crouch":2.8,"f_foot":Vector2(8.4,0),"b_foot":Vector2(-8.6,0),"twist":.4,"sway":-.4,"b_hand":Vector2(0,-28)})
	return base({"f_hand":Vector2(10,-27),"sword_angle":.4,"crouch":2.0,"f_foot":Vector2(8,0),"b_foot":Vector2(-7.4,0),"twist":.6,"sway":-.8,"b_hand":Vector2(-2.6,-26.8)})

func pose_hurt(i: int,_t: float) -> Dictionary:
	# The blow folds him: the head snaps back, the arms and hair are thrown forward.
	var weight: float=[1.0,.92,.7,.42,.16][i]
	return base({"lean":-.36*weight,"crouch":1.6+2.6*weight,"hip_x":-2.0*weight,"f_foot":Vector2(8.0+2.0*weight,-1.6*weight),"f_pitch":-.3*weight,"b_foot":Vector2(-8,0),"b_pitch":.3*weight,
		"f_hand":Vector2(lerpf(9.0,3.0,weight),lerpf(-25.0,-31.0,weight)),"sword_angle":lerpf(.78,2.1,weight),"b_hand":Vector2(lerpf(-3.0,6.0,weight),lerpf(-26.6,-37.0,weight)),"twist":-2.0*weight,
		"nod":Vector2(-2.2,.8)*weight,"sway":[3.4,2.6,1.0,-.6,-.8][i],"lift":[3.0,2.0,.4,-.4,0.0][i],"beard":Vector2([3.0,2.2,.8,-.2,-.2][i],-1.0*weight),"blink":i<4})

func pose_death(i: int,_t: float) -> Dictionary:
	# Struck, he sinks to his knees, bows over the blade, and falls.
	return between([
		[0.0,pose_hurt(0,0.0)],
		[1.6,{"lean":-.14,"crouch":5.0,"f_foot":Vector2(9,0),"b_foot":Vector2(-9,0),"b_pitch":.4,"f_hand":Vector2(10,-24),"sword_angle":1.2,"b_hand":Vector2(-4,-24),"blink":true,"nod":Vector2(-1,1)}],
		[4.0,{"crouch":11.6,"lean":.15,"f_foot":Vector2(9,0),"b_foot":Vector2(-14,-1),"b_pitch":1.0,"f_hand":Vector2(11,-20),"sword_angle":1.5,"b_hand":Vector2(2,-20),"blink":true,"lift":2.0,"nod":Vector2(0,1)}],
		[6.4,{"crouch":12.4,"lean":.4,"f_foot":Vector2(9,0),"b_foot":Vector2(-14,-1),"b_pitch":1.0,"f_hand":Vector2(11.4,-19),"sword_angle":1.54,"b_hand":Vector2(5,-17),"blink":true,"sway":1.0,"nod":Vector2(.4,1.6)}],
		[8.4,{"crouch":14.4,"lean":.74,"f_foot":Vector2(8,0),"b_foot":Vector2(-14,-1),"b_pitch":1.0,"f_hand":Vector2(14,-14),"sword_angle":1.3,"b_hand":Vector2(8,-11),"blink":true,"sway":2.0}],
		[10.2,{"crouch":18.0,"lean":1.18,"f_foot":Vector2(2,0),"b_foot":Vector2(-13,0),"b_pitch":.8,"f_hand":Vector2(20,-6),"b_hand":Vector2(14,-5),"sword":"ground","ground_grip":Vector2(26,-2),"sword_angle":.25,"blink":true,"sway":2.5,"lift":-2.0}],
		[12.0,{"crouch":21.0,"lean":1.42,"f_foot":Vector2(-4,0),"b_foot":Vector2(-13,0),"f_hand":Vector2(25,-3),"b_hand":Vector2(19,-2),"sword":"ground","ground_grip":Vector2(33,-2),"sword_angle":.05,"blink":true,"sway":3.0,"lift":-3.0}]],float(i))

# The skills --------------------------------------------------------------------------------------
func pose_rising_cut(i: int,_t: float) -> Dictionary:
	# Coiled low with the blade behind him, then the whole body goes up with one cut.
	return _strike([
		{"hand":Vector2(-6,-21),"angle":2.78,"crouch":8.0,"lean":.32,"hip_x":-1.0,"twist":-2.6,"f_foot":Vector2(9,0),"b_foot":Vector2(-9,0),"b_pitch":.4,"sway":1.0,"b_hand":Vector2(9,-26)},
		{"hand":Vector2(-3,-18),"angle":2.55,"crouch":8.6,"lean":.3,"hip_x":.6,"twist":-1.2,"f_foot":Vector2(9,0),"b_foot":Vector2(-9,0),"b_pitch":.6,"sway":.4,"b_hand":Vector2(6,-28)},
		{"hand":Vector2(17,-25),"angle":.42,"smear":true,"crouch":2.0,"lean":.16,"hip_x":2.0,"twist":1.4,"f_foot":Vector2(8,-7),"f_pitch":.3,"b_foot":Vector2(-9,-1),"b_pitch":.9,"sway":-1.6,"lift":-2.6,"b_hand":Vector2(-6,-27),"beard":Vector2(-1.0,1.4),"b_hem":Vector2(-.6,1.4)},
		{"hand":Vector2(19,-39),"angle":-.5,"smear":true,"crouch":-1.6,"lean":.02,"hip_x":2.4,"twist":2.8,"f_foot":Vector2(9,-14),"f_pitch":.4,"b_foot":Vector2(-7,-2),"b_pitch":1.05,"sway":-1.4,"lift":-3.6,"b_hand":Vector2(-9,-27),"beard":Vector2(-.6,2.0),"b_hem":Vector2(0,1.8),"f_hem":Vector2(-.4,1.0)},
		{"hand":Vector2(13,-51),"angle":-1.28,"smear":true,"crouch":-3.4,"lean":-.1,"hip_x":1.8,"twist":2.8,"f_foot":Vector2(9.5,-17),"f_pitch":.45,"b_foot":Vector2(-5,-3),"b_pitch":1.1,"f_bend":-1.0,"sway":-.6,"lift":-3.4,"b_hand":Vector2(-11,-28),"beard":Vector2(0,1.8),"b_hem":Vector2(0,1.8),"f_hem":Vector2(0,1.0)},
		{"hand":Vector2(7,-51.5),"angle":-1.92,"smear":true,"crouch":-3.6,"lean":-.14,"hip_x":1.2,"twist":2.2,"f_foot":Vector2(9.5,-17.5),"f_pitch":.45,"b_foot":Vector2(-4.5,-4),"b_pitch":1.1,"f_bend":-1.0,"sway":.4,"lift":-2.2,"b_hand":Vector2(-12,-30),"beard":Vector2(.4,1.2),"b_hem":Vector2(0,1.2)},
		{"hand":Vector2(6,-51.5),"angle":-2.04,"crouch":-3.2,"lean":-.13,"hip_x":1.0,"twist":1.8,"f_foot":Vector2(9.2,-16.5),"f_pitch":.4,"b_foot":Vector2(-4.8,-5),"b_pitch":1.0,"f_bend":-1.0,"sway":1.2,"lift":-1.0,"b_hand":Vector2(-12.4,-32),"beard":Vector2(.8,.6)},
		{"hand":Vector2(7,-51),"angle":-1.86,"crouch":-2.6,"lean":-.08,"hip_x":.6,"twist":1.4,"f_foot":Vector2(9,-15),"f_pitch":.35,"b_foot":Vector2(-5,-7),"b_pitch":.9,"f_bend":-1.0,"sway":1.0,"lift":.2,"b_hand":Vector2(-12.4,-34),"beard":Vector2(.6,0)},
		{"hand":Vector2(9,-48),"angle":-1.34,"crouch":-1.8,"lean":-.02,"hip_x":.2,"twist":1.0,"f_foot":Vector2(8.6,-13),"f_pitch":.3,"b_foot":Vector2(-5.4,-8.6),"b_pitch":.8,"sway":.2,"lift":1.0,"b_hand":Vector2(-12.2,-36),"beard":Vector2(.4,-.4)},
		{"hand":Vector2(8,-41),"angle":-.8,"crouch":-1.2,"lean":.03,"twist":.8,"f_foot":Vector2(8.5,-11),"f_pitch":.3,"b_foot":Vector2(-6,-8.4),"b_pitch":.7,"sway":-.4,"lift":1.6,"b_hand":Vector2(-12,-38),"beard":Vector2(.2,-.6)}],i)

func pose_falling_cut(i: int,_t: float) -> Dictionary:
	# 0-1 the hang: both hands turn the blade straight down. 2-5 the drop. 6-9 the landing.
	match i:
		0: return base({"f_hand":Vector2(9,-47),"sword_angle":-.2,"two_hand":true,"crouch":-3.0,"lean":.02,"f_foot":Vector2(8,-15),"f_pitch":.5,"b_foot":Vector2(-3,-13),"b_pitch":.9,"twist":.6,"sway":-.6,"lift":1.6,"beard":Vector2(0,-.4)})
		1: return base({"f_hand":Vector2(9,-45),"sword_angle":.95,"two_hand":true,"crouch":-3.4,"lean":.08,"f_foot":Vector2(7,-17),"f_pitch":.6,"b_foot":Vector2(-3,-15),"b_pitch":1.0,"twist":.8,"sway":-.2,"lift":3.0,"beard":Vector2(.4,-1.4),"smear":{"hand":Vector2(9,-47),"angle":-.2}})
		6: return base({"f_hand":Vector2(15,-31),"sword_angle":1.66,"two_hand":true,"crouch":12.0,"lean":.36,"hip_x":-1.0,"f_foot":Vector2(11,0),"b_foot":Vector2(-11,0),"b_pitch":.9,"nod":Vector2(0,1.4),"sway":-1.0,"lift":6.0,"beard":Vector2(.6,-2.6)})
		7: return base({"f_hand":Vector2(15,-30.6),"sword_angle":1.66,"two_hand":true,"crouch":12.6,"lean":.38,"hip_x":-1.0,"f_foot":Vector2(11,0),"b_foot":Vector2(-11,0),"b_pitch":.9,"nod":Vector2(0,1.6),"sway":.6,"lift":0.0,"beard":Vector2(.4,.4)})
		8: return base({"f_hand":Vector2(14,-32),"sword_angle":1.3,"two_hand":true,"crouch":8.0,"lean":.26,"hip_x":-.4,"f_foot":Vector2(10,0),"b_foot":Vector2(-10,0),"b_pitch":.5,"nod":Vector2(0,.8),"sway":.8,"lift":-1.0,"beard":Vector2(.4,.4)})
		9: return base({"f_hand":Vector2(11,-27),"sword_angle":.92,"crouch":4.0,"lean":.13,"f_foot":Vector2(9,0),"b_foot":Vector2(-8,0),"b_pitch":.2,"b_hand":Vector2(-2,-26),"twist":.6,"sway":-.4,"lift":-.4})
	var a: float=(i-2)*TAU/4.0
	return base({"f_hand":Vector2(7.5,-33.6),"sword_angle":1.57+.012*sin(a),"two_hand":true,"crouch":-2.6,"lean":.12,"hip_x":-.6,"f_foot":Vector2(8.5,-19+.5*sin(a)),"f_pitch":.75,"b_foot":Vector2(-6,-17+.5*sin(a+2.0)),"b_pitch":1.15,"twist":1.0,"nod":Vector2(.6,1.0),
		"sway":1.4*sin(a+1.2),"lift":10.0+1.4*sin(a),"beard":Vector2(1.2+.9*sin(a),-4.6+.6*cos(a)),"f_hem":Vector2(.8*sin(a),-3.0),"b_hem":Vector2(.8*sin(a+2.0),-3.0),"saya":.1*sin(a)})

func pose_slam(i: int,_t: float) -> Dictionary:
	# 0-2 the blade goes up over his head. 3-4 he drops with it. 5-11 it splits the ground.
	match i:
		0: return base({"f_hand":Vector2(9,-46),"sword_angle":-.9,"two_hand":true,"crouch":-2.0,"lean":.02,"f_foot":Vector2(8,-12),"f_pitch":.4,"b_foot":Vector2(-5,-9),"b_pitch":.8,"twist":-.2,"sway":-.6,"lift":.6})
		1: return base({"f_hand":Vector2(3,-54),"sword_angle":-1.9,"two_hand":true,"crouch":-3.2,"lean":-.08,"f_foot":Vector2(9,-15),"f_pitch":.4,"b_foot":Vector2(-5,-13),"b_pitch":1.0,"twist":-1.0,"sway":-.2,"lift":1.0,"smear":{"hand":Vector2(9,-46),"angle":-.9}})
		2: return base({"f_hand":Vector2(-2,-55),"sword_angle":-2.55,"two_hand":true,"crouch":-3.8,"lean":-.18,"f_foot":Vector2(10,-17),"f_pitch":.4,"b_foot":Vector2(-6,-15),"b_pitch":1.1,"twist":-1.6,"sway":.6,"lift":1.2,"beard":Vector2(.8,.4),"smear":{"hand":Vector2(3,-54),"angle":-1.9}})
		3,4:
			var a: float=(i-3)*PI
			return base({"f_hand":Vector2(1,-55),"sword_angle":-2.35+.03*cos(a),"two_hand":true,"crouch":-3.0,"lean":.1,"f_foot":Vector2(10,-16+.5*cos(a)),"f_pitch":.6,"b_foot":Vector2(-7,-15-.5*cos(a)),"b_pitch":1.2,"twist":-1.0,"nod":Vector2(.8,.8),
				"sway":1.2*cos(a),"lift":10.5+1.2*cos(a),"beard":Vector2(1.4+.6*cos(a),-4.8),"f_hem":Vector2(.8*cos(a),-3.0),"b_hem":Vector2(-.8*cos(a),-3.0),"saya":.1*cos(a)})
		5: return _strike([{},{},{},{},{"hand":Vector2(16,-44),"angle":-.7},{"hand":Vector2(19,-14),"angle":.36,"smear":true,"two_hand":true,"crouch":12.0,"lean":.56,"hip_x":3.0,"twist":2.2,"f_foot":Vector2(16,0),"b_foot":Vector2(-13,0),"b_pitch":1.0,"nod":Vector2(0,1.4),"sway":-2.0,"lift":8.0,"beard":Vector2(-1.0,-3.4)}],5)
	return between([
		[6.0,{"f_hand":Vector2(18,-11),"sword_angle":.3,"two_hand":true,"crouch":13.6,"lean":.62,"hip_x":3.0,"twist":2.2,"f_foot":Vector2(16,0),"b_foot":Vector2(-13,0),"b_pitch":1.0,"nod":Vector2(0,1.8),"sway":.8,"lift":1.0,"beard":Vector2(1.0,.4)}],
		[8.0,{"f_hand":Vector2(18,-12),"sword_angle":.32,"two_hand":true,"crouch":13.0,"lean":.58,"hip_x":2.8,"twist":2.0,"f_foot":Vector2(16,0),"b_foot":Vector2(-13,0),"b_pitch":.9,"nod":Vector2(0,1.6),"sway":1.4,"lift":-1.6,"beard":Vector2(1.4,.6)}],
		[10.0,{"f_hand":Vector2(15,-20),"sword_angle":.56,"two_hand":true,"crouch":7.0,"lean":.32,"hip_x":1.4,"twist":1.2,"f_foot":Vector2(13,0),"b_foot":Vector2(-10,0),"b_pitch":.5,"sway":.2,"lift":-.6}],
		[11.2,{"f_hand":Vector2(10,-24.4),"sword_angle":.8,"crouch":2.2,"lean":.09,"twist":.7,"f_foot":Vector2(9,0),"b_foot":Vector2(-7.6,0),"sway":-.8,"b_hand":Vector2(-3,-26.4)}]],float(i))

## The far arm whips a kunai forward; `air` puts his legs in a jump instead of on the ground.
func _throw(i: int,air: bool) -> Dictionary:
	var keys: Array=[
		{"b_hand":Vector2(-13,-41),"b_bend":-1.0,"twist":-1.6,"lean":-.06,"hip_x":-1.2,"kunai":true,"sway":-.4},
		{"b_hand":Vector2(-9,-49),"b_bend":-1.0,"twist":-2.4,"lean":-.1,"hip_x":-1.6,"kunai":true,"sway":-.6,"lift":-.4},
		{"b_hand":Vector2(23,-43),"twist":-3.2,"lean":.3,"hip_x":3.4,"sway":-2.6,"lift":1.4,"beard":Vector2(-1.4,0)},
		{"b_hand":Vector2(23.5,-37),"twist":-3.4,"lean":.34,"hip_x":3.8,"sway":-2.0,"lift":1.0,"beard":Vector2(-.8,0)},
		{"b_hand":Vector2(20,-30),"twist":-2.6,"lean":.28,"hip_x":3.0,"sway":.6,"beard":Vector2(.8,0)},
		{"b_hand":Vector2(10,-27),"twist":-1.0,"lean":.14,"hip_x":1.2,"sway":1.0,"beard":Vector2(.6,0)},
		{"b_hand":Vector2(2,-26.4),"twist":.2,"lean":.07,"hip_x":.4,"sway":-.4}]
	var p: Dictionary=base(keys[i])
	var weight: float=[.4,.6,1.0,1.0,.8,.5,.2][i]
	if air:
		p.crouch=-1.2
		p.f_foot=Vector2(8.5,-10.0)
		p.f_pitch=.3
		p.b_foot=Vector2(-7.0-3.0*weight,-7.5)
		p.b_pitch=.7+.3*weight
		p.lift+=1.8
	else:
		p.crouch=1.6+2.6*weight
		p.f_foot=Vector2(8.0+4.0*weight,0)
		p.b_foot=Vector2(-7.0-2.0*weight,0)
		p.b_pitch=.6*weight
	# The sword waits behind him, out of the way of the throw.
	p.f_hand=Vector2(-3.0-2.0*weight,-24.0)
	p.sword_angle=2.62
	return p

func pose_throw(i: int,_t: float) -> Dictionary: return _throw(i,false)
func pose_throw_air(i: int,_t: float) -> Dictionary: return _throw(i,true)

func pose_heal(_i: int,t: float) -> Dictionary:
	# Down on one knee with the blade planted before him and both hands on the hilt; he breathes.
	var breath: float=(1-cos(t*TAU))*.5
	return base({"f_hand":Vector2(16.5,-35.5-breath*.4),"sword_angle":1.6,"two_hand":true,"crouch":13.6-breath*.9,"lean":.2-breath*.03,"hip_x":-2.4,"f_foot":Vector2(9,0),"b_foot":Vector2(-13,-1),"b_pitch":1.0,
		"breath":breath*1.6,"nod":Vector2(1.4,2.6-breath*.6),"blink":true,"twist":.6,"sway":sin(t*TAU-.8)*1.0,"lift":-1.0+breath*1.6,"beard":Vector2(.4+sin(t*TAU-1.2)*.5,0)})

func pose_glide(_i: int,t: float) -> Dictionary:
	# He hangs from the paper umbrella and lets the air carry him, legs trailing.
	var a: float=t*TAU
	return base({"umbrella":1.0,"b_hand":Vector2(4,-57+.4*sin(a)),"b_bend":-1.0,"crouch":-3.4+.4*sin(a),"lean":.1+.03*sin(a-.6),"hip_x":-1.6,"f_foot":Vector2(4.5+.6*sin(a-.8),-3.5),"f_pitch":.6,"b_foot":Vector2(-7.5+.8*sin(a-1.2),-5.5),"b_pitch":1.0,
		"f_hand":Vector2(9.5,-27.5),"sword_angle":.92,"twist":-.8,"sway":1.2*sin(a-.5),"lift":4.4+.9*sin(a-1.0),"beard":Vector2(.6+.6*sin(a-.8),-1.6),"f_hem":Vector2(-.6+.6*sin(a),-1.4),"b_hem":Vector2(-.8+.6*sin(a-.6),-1.4),"saya":.05*sin(a)})

# --- The sheathed stance ----------------------------------------------------------------------
## The same pose with the katana in its scabbard and the near hand resting on the hilt, unless the
## pose needs that hand (balancing on a ledge).
func _sheathed(p: Dictionary) -> Dictionary:
	p.sword="sheathed"
	p.two_hand=false
	p.f_bend=1.0
	if not p.free: p.f_hand=at_hip(p,Vector2(11,-6.5))
	return p

## The first cut from the scabbard: the hand on the hilt, the blade leaving the saya low and
## forward, then one rising cut. Same frame count and timing as attack_1.
func pose_draw_cut(i: int,_t: float) -> Dictionary:
	return _footwork(_draw_cut(i),"cut_1",i,36.0,2300.0,
		[-12.0,Vector2(13,-2.5),Vector2(15,-4),Vector2(16.5,-2.5),8.6],
		[-31.0,-31.0,-31.0,-31.0,Vector2(-15.5,-3),Vector2(-11,-2.5),-7.4])

func _draw_cut(i: int) -> Dictionary:
	if i==0:
		var p: Dictionary=base({"sword":"sheathed","crouch":4.6,"lean":.16,"hip_x":-1.0,"twist":-2.2,"f_foot":Vector2(10,0),"b_foot":Vector2(-9,0),"b_pitch":.2,"sway":.4,"out":2.0})
		p.f_hand=at_hip(p,Vector2(12.6,-7.2))
		p.b_hand=at_hip(p,Vector2(4.5,-3.5))
		return p
	if i==1:
		var p: Dictionary=base({"crouch":4.8,"lean":.2,"hip_x":.8,"twist":-.8,"f_foot":Vector2(12,-1.4),"f_pitch":-.2,"b_foot":Vector2(-9,0),"b_pitch":.5,"sway":-1.0,"sword_angle":.4,"blade":.65})
		p.f_hand=at_hip(p,Vector2(16,-7.5))
		p.b_hand=at_hip(p,Vector2(5,-3))
		return p
	return _strike([{},{"hand":Vector2(12,-26),"angle":.95},
		{"hand":Vector2(21,-28),"angle":-.02,"smear":true,"crouch":4.4,"lean":.24,"hip_x":3.0,"twist":2.0,"f_foot":Vector2(15,0),"b_foot":Vector2(-10,0),"b_pitch":.7,"sway":-2.6,"lift":1.0,"b_hand":Vector2(-7,-27),"beard":Vector2(-1.6,0)},
		{"hand":Vector2(19,-39),"angle":-.75,"smear":true,"crouch":2.4,"lean":.1,"hip_x":3.2,"twist":3.0,"f_foot":Vector2(15,0),"b_foot":Vector2(-10,0),"b_pitch":.75,"sway":-2.6,"lift":-1.0,"b_hand":Vector2(-9,-28),"beard":Vector2(-1.6,.6)},
		{"hand":Vector2(14,-47),"angle":-1.4,"smear":true,"crouch":.8,"lean":-.02,"hip_x":2.6,"twist":2.8,"f_foot":Vector2(15,0),"b_foot":Vector2(-10,0),"b_pitch":.75,"sway":-1.4,"lift":-1.4,"b_hand":Vector2(-9,-29),"beard":Vector2(-.8,.8)},
		{"hand":Vector2(11,-49),"angle":-1.72,"crouch":.4,"lean":-.06,"hip_x":2.0,"twist":2.4,"f_foot":Vector2(14.4,0),"b_foot":Vector2(-10,0),"b_pitch":.6,"sway":.6,"lift":-.4,"b_hand":Vector2(-9,-30),"beard":Vector2(.4,.4)},
		{"hand":Vector2(11,-48),"angle":-1.66,"crouch":.8,"lean":-.04,"hip_x":1.6,"twist":2.0,"f_foot":Vector2(13.6,0),"b_foot":Vector2(-9.6,0),"b_pitch":.4,"sway":1.6,"lift":.4,"b_hand":Vector2(-8,-29),"beard":Vector2(1.0,0)},
		{"hand":Vector2(12,-43),"angle":-1.15,"crouch":1.2,"lean":0.0,"hip_x":1.0,"twist":1.5,"f_foot":Vector2(12,0),"b_foot":Vector2(-9,0),"b_pitch":.2,"sway":1.2,"b_hand":Vector2(-6,-28),"beard":Vector2(.6,0)},
		{"hand":Vector2(12,-34),"angle":-.2,"crouch":1.5,"lean":.03,"hip_x":.5,"twist":1.0,"f_foot":Vector2(10,0),"b_foot":Vector2(-8,0),"sway":.2,"b_hand":Vector2(-5,-27)},
		{"hand":Vector2(10.4,-27.5),"angle":.5,"crouch":1.6,"lean":.05,"twist":.7,"f_foot":Vector2(8.6,0),"b_foot":Vector2(-7.4,0),"sway":-.6,"b_hand":Vector2(-3.6,-26.6)}],i)
