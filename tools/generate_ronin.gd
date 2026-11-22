extends SceneTree
## Original pixel art for "The Old Ronin" and his two unlockable looks, drawn from a small puppet
## rig. Each look is a CharacterIdentity (res://identity/ronin*.tres): its six key colours
## (kimono, hair, navy, crimson, skin, steel) and outline give every colour used here, shades
## included, so a look is a palette swap plus a few art options (beard, eye colour).
## Pass 1 writes one PNG strip per animation and look (the Old Ronin to res://art/ronin/, the
## others to the folder of their frames_path):
##   godot --headless --path . --script res://tools/generate_ronin.gd
## Then run an import (godot --headless --path . --editor --import) and pass 2, which builds
## each look's SpriteFrames resource:
##   godot --headless --path . --script res://tools/generate_ronin.gd -- --frames
## Final art can replace the PNGs directly, keeping the frame size and counts in art/ronin/README.md.
const Canvas:=preload("res://tools/pixel_canvas.gd")
const FRAME:=Vector2i(128,96)
## The feet sit at this pixel inside every frame.
const ORIGIN:=Vector2(64,91)
const LOOKS: Array[String]=["ronin","ronin_young","ronin_shadow"]
## name, frame count, frames per second, loops
const ANIMATIONS: Array=[
	["idle",6,8.0,true],["idle_sheathed",6,7.0,true],["sheathe",6,12.0,false],
	["run",8,14.0,true],["jump",3,12.0,false],["fall",2,10.0,true],["land",3,18.0,false],
	["dash",3,18.0,false],["wall_slide",2,8.0,true],
	["attack_1",5,20.0,false],["attack_2",5,20.0,false],["attack_3",6,18.0,false],
	["heavy_charge",3,10.0,true],["heavy_attack",7,22.0,false],
	["parry",4,18.0,false],["hurt",2,12.0,false],["death",7,9.0,false],
	# The first cut drawn straight from the scabbard, and movement with the blade put away.
	["draw_cut",5,20.0,false],
	["run_sheathed",8,14.0,true],["jump_sheathed",3,12.0,false],["fall_sheathed",2,10.0,true],
	["land_sheathed",3,18.0,false],["dash_sheathed",3,18.0,false],["wall_slide_sheathed",2,8.0,true]]
## Every colour of the look being drawn, derived from its key colours by colours_for().
var C: Dictionary={}
## Art options of the look being drawn.
var beard: bool=true

func _initialize() -> void:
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
		"eye":look.art_options.get("eye",outline)}

func _look(id: String):
	var look=load("res://identity/%s.tres" % id)
	if look==null: push_error("Missing identity: "+id+" (run tools/generate_identities.gd)")
	return look

func _folder(look) -> String:
	return String(look.frames_path).get_base_dir()+"/"

func _draw_all() -> void:
	var total: int=0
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
			var strip:=Image.create(FRAME.x*count,FRAME.y,false,Image.FORMAT_RGBA8)
			strip.fill(Color(0,0,0,0))
			for i in count:
				var canvas=Canvas.new(FRAME.x,FRAME.y)
				canvas.origin=ORIGIN
				draw_ronin(canvas,call("pose_"+name,i,float(i)/count))
				strip.blit_rect(canvas.img,Rect2i(Vector2i.ZERO,FRAME),Vector2i(i*FRAME.x,0))
				total+=1
			var error: int=strip.save_png(folder+"ronin_"+name+".png")
			if error!=OK: push_error("Could not save "+folder+name)
	print("RONIN: drew ",total," frames in ",ANIMATIONS.size()," strips for ",LOOKS.size()," looks")
	quit()

func _build_frames() -> void:
	var built: int=0
	for id in LOOKS:
		var look=_look(id)
		if look==null: continue
		var folder: String=_folder(look)
		var frames:=SpriteFrames.new()
		frames.remove_animation("default")
		for spec: Array in ANIMATIONS:
			var name: String=spec[0]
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
				atlas.region=Rect2(i*FRAME.x,0,FRAME.x,FRAME.y)
				frames.add_frame(name,atlas)
		var error: int=ResourceSaver.save(frames,look.frames_path)
		if error==OK: built+=1
		else: push_error("Could not save "+look.frames_path)
	print("RONIN: SpriteFrames saved for ",built," looks with ",ANIMATIONS.size()," animations each")
	quit(0 if built==LOOKS.size() else 1)

# --- Rig ------------------------------------------------------------------------------
func base(over: Dictionary={}) -> Dictionary:
	var p: Dictionary={"crouch":0.0,"hip_x":0.0,"lean":.04,"f_foot":Vector2(6,0),"b_foot":Vector2(-6,0),
		"f_hand":Vector2(8,-25),"b_hand":Vector2(-1,-27),"f_bend":1.0,"b_bend":1.0,
		"sword":"hand","sword_angle":.78,"sword_layer":"front","two_hand":false,
		"sway":0.0,"lift":0.0,"blink":false,"ground_grip":Vector2.ZERO}
	for key: String in over: p[key]=over[key]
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

func rig(p: Dictionary) -> Dictionary:
	var hip: Vector2=hip_of(p)
	var lean: float=p.lean
	var r: Dictionary={"hip":hip,"lean":lean}
	r.chest=hip+Vector2(0,-16).rotated(lean)
	r.head=hip+Vector2(1.5,-25).rotated(lean)
	r.f_hip=hip+Vector2(1.5,0)
	r.b_hip=hip+Vector2(-1.5,0)
	r.f_ft=p.f_foot
	r.b_ft=p.b_foot
	r.f_kn=ik(r.f_hip,r.f_ft+Vector2(0,-2),12.5,12.5,-1)
	r.b_kn=ik(r.b_hip,r.b_ft+Vector2(0,-2),12.5,12.5,-1)
	r.f_sh=r.chest+Vector2(2,1.5).rotated(lean)
	r.b_sh=r.chest+Vector2(-2,1.5).rotated(lean)
	r.f_ha=p.f_hand
	r.b_ha=p.b_hand
	if p.two_hand: r.b_ha=p.f_hand-Vector2.from_angle(p.sword_angle)*4.5
	r.f_el=ik(r.f_sh,r.f_ha,8.5,8.5,p.f_bend)
	r.b_el=ik(r.b_sh,r.b_ha,8.5,8.5,p.b_bend)
	return r

# --- Drawing ----------------------------------------------------------------------------
func draw_ronin(c,p: Dictionary) -> void:
	var r: Dictionary=rig(p)
	hair_tail(c,r.head,p)
	arm(c,r.b_sh,r.b_el,r.b_ha,true,p)
	if not p.two_hand: c.disc(r.b_ha,2.0,C.skin_shade)
	leg(c,r.b_hip,r.b_kn,r.b_ft,true)
	scabbard(c,p)
	if p.sword=="hand" and p.sword_layer=="behind": sword(c,r.f_ha,p.sword_angle)
	hakama(c,r)
	leg(c,r.f_hip,r.f_kn,r.f_ft,false)
	torso(c,r)
	head(c,r.head,p)
	if p.sword=="sheathed": sheathed_hilt(c,p)
	arm(c,r.f_sh,r.f_el,r.f_ha,false,p)
	if p.sword=="hand" and p.sword_layer=="front": sword(c,r.f_ha,p.sword_angle)
	if p.sword=="ground": sword(c,p.ground_grip,p.sword_angle)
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
	c.poly([el+Vector2(-1.5,0),mid+Vector2(1,0),mid+Vector2(1.5+swing,4.5),el+Vector2(-1.8+swing,5.5)],fill)
	c.line(el+Vector2(-1.5,5),mid+Vector2(1.2+swing,4.2),C.kimono_deep if back else C.kimono_shade)

func leg(c,hip: Vector2,knee: Vector2,foot: Vector2,back: bool) -> void:
	var fill: Color=C.navy_shade if back else C.navy
	var ankle: Vector2=foot+Vector2(0,-2.6)
	# Wide hakama: a broad thigh, then a flared trouser leg with a flat hem above the sandal.
	c.stroke(hip,knee,5.6,5.6,fill)
	c.band(knee,ankle,5.6,6.4,fill)
	c.disc(knee,5.6,fill)
	if not back:
		c.line(knee+Vector2(2.5,-1),ankle+Vector2(3.5,-.5),C.navy_light)
		c.line(knee+Vector2(-1,1),ankle+Vector2(-1,0),C.navy_shade)
	c.stroke(foot+Vector2(-1.5,-2),foot+Vector2(2,-2),1.1,1.1,C.tabi)
	c.poly([foot+Vector2(-3,-1.5),foot+Vector2(4.5,-1.5),foot+Vector2(5.5,0),foot+Vector2(-3.5,0)],C.brown_dark if back else C.brown)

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
	var mouth: Vector2=hip+Vector2(4,-3.5).rotated(p.lean)
	var end: Vector2=hip+Vector2(-18,4.5).rotated(p.lean*.35)
	c.stroke(mouth,end,1.9,1.5,C.lacquer)
	c.line(mouth+Vector2(0,-1),end+Vector2(.5,-1),C.lacquer_light)
	c.stroke(at_hip(p,Vector2(1,-3)),hip+Vector2(-2,1.5).rotated(p.lean*.35),.7,.7,C.red)

func sheathed_hilt(c,p: Dictionary) -> void:
	var guard: Vector2=at_hip(p,Vector2(6.5,-4.6))
	var pommel: Vector2=at_hip(p,Vector2(15.5,-8.4))
	hilt(c,guard,pommel)
	c.disc(guard,2.0,C.gold)
	c.dot(guard,C.lacquer)

func hilt(c,guard: Vector2,pommel: Vector2) -> void:
	# Crimson silk wrap in a diamond rhythm, with a dark iron cap.
	c.stroke(guard,pommel,1.6,1.6,C.red_dark)
	for k in 5:
		c.disc(guard.lerp(pommel,(k+.6)/5.6),.85,C.red_light if k%2==0 else C.red)
	c.disc(pommel,1.3,C.lacquer)

func sword(c,grip: Vector2,angle: float) -> void:
	var dir:=Vector2.from_angle(angle)
	var side: Vector2=dir.orthogonal()
	var guard: Vector2=grip+dir*3.5
	var tip: Vector2=guard+dir*34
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

func torso(c,r: Dictionary) -> void:
	var hip: Vector2=r.hip
	var lean: float=r.lean
	var body: Array=[]
	for v: Vector2 in [Vector2(-6.5,-3),Vector2(6.5,-3),Vector2(7.5,-12),Vector2(6,-17.5),Vector2(-6,-17.5),Vector2(-7.5,-12)]:
		body.append(hip+v.rotated(lean))
	c.poly(body,C.kimono)
	var shade: Array=[]
	for v: Vector2 in [Vector2(-6.5,-3),Vector2(-1.5,-3),Vector2(-1.5,-17),Vector2(-6,-17.5),Vector2(-7.5,-12)]:
		shade.append(hip+v.rotated(lean))
	c.poly(shade,C.kimono_shade)
	# Crossed collar of the kimono, with a dark inner collar along the neck.
	c.stroke(hip+Vector2(1.5,-17.5).rotated(lean),hip+Vector2(5.5,-8).rotated(lean),.9,.9,C.navy)
	c.line(hip+Vector2(3,-17).rotated(lean),hip+Vector2(6.5,-9).rotated(lean),C.kimono_shade)
	c.line(hip+Vector2(-3,-6).rotated(lean),hip+Vector2(-4.5,-14).rotated(lean),C.kimono_deep)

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
	var tip: Vector2=h+Vector2(3.6+p.sway*.35,13.5)
	c.poly([h+Vector2(1,1.4),h+Vector2(5.7,1.8),h+Vector2(6.8,4.6),h+Vector2(5.6,9),tip,h+Vector2(1.4,11.4),h+Vector2(-.6,7),h+Vector2(-.9,3)],C.hair_deep)
	c.poly([h+Vector2(1.3,1.8),h+Vector2(5.4,2.1),h+Vector2(6.2,4.6),h+Vector2(5,8.6),tip+Vector2(-.4,-1),h+Vector2(1.6,10.6),h+Vector2(0,6.8),h+Vector2(-.3,3)],C.hair)
	c.line(h+Vector2(1.5,4),h+Vector2(3,11),C.hair_shade)
	c.stroke(h+Vector2(5.6,1.2),h+Vector2(7.4,4.4),.9,.55,C.hair_shade)

func _shift(h: Vector2,points: Array) -> Array:
	var out: Array=[]
	for v: Vector2 in points: out.append(h+v)
	return out

# --- Poses: one function per animation, called with (frame index, fraction) -----------------
func pose_idle(i: int,t: float) -> Dictionary:
	var bob: float=(1-cos(t*TAU))*.5
	return base({"crouch":bob,"f_hand":Vector2(8,-25+bob),"b_hand":Vector2(-1,-27+bob),"sway":sin(t*TAU)*1.3,"sword_angle":.78+sin(t*TAU)*.03,"blink":i==4})

func pose_idle_sheathed(i: int,t: float) -> Dictionary:
	var bob: float=(1-cos(t*TAU))*.5
	var p: Dictionary=base({"sword":"sheathed","lean":0.0,"crouch":bob,"sway":sin(t*TAU)*1.2,"blink":i==2})
	p.f_hand=at_hip(p,Vector2(11,-6.5))
	p.b_hand=at_hip(p,Vector2(4,-3))
	return p

func pose_sheathe(i: int,_t: float) -> Dictionary:
	match i:
		0: return base()
		1: return base({"f_hand":Vector2(12,-35),"sword_angle":3.0,"b_hand":Vector2(3,-30),"lean":0.0})
		2: return base({"f_hand":Vector2(10,-33),"sword_angle":3.06,"sword_layer":"behind","b_hand":Vector2(3,-29),"lean":0.0})
		3: return base({"f_hand":Vector2(8,-32),"sword_angle":3.1,"sword_layer":"behind","b_hand":Vector2(3,-29),"lean":0.0})
		4:
			var p: Dictionary=base({"sword":"sheathed","lean":0.0})
			p.f_hand=at_hip(p,Vector2(11,-6.5))
			p.b_hand=at_hip(p,Vector2(4,-3))
			return p
	return pose_idle_sheathed(0,0.0)

func pose_run(_i: int,t: float) -> Dictionary:
	var ph: float=t*TAU
	return base({"lean":.2,"crouch":1.2+absf(sin(ph))*1.6,
		"f_foot":Vector2(10*sin(ph),-maxf(0,cos(ph))*6.5),"b_foot":Vector2(10*sin(ph+PI),-maxf(0,cos(ph+PI))*6.5),
		"f_hand":Vector2(-5+2*sin(ph+PI),-25),"sword_angle":2.55,"b_hand":Vector2(6+3*sin(ph),-31),"b_bend":-1.0,
		"sway":-2.2+sin(ph*2)*.6,"lift":-.5})

func pose_jump(i: int,_t: float) -> Dictionary:
	match i:
		0: return base({"crouch":-1.0,"lean":.1,"f_foot":Vector2(5,-1),"b_foot":Vector2(-7,-3),"f_hand":Vector2(4,-35),"sword_angle":-2.4,"b_hand":Vector2(-5,-31),"lift":-1.0,"sway":-1.0})
		1: return base({"crouch":-1.5,"f_foot":Vector2(6,-9),"b_foot":Vector2(-5,-6),"f_hand":Vector2(1,-39),"sword_angle":-2.5,"b_hand":Vector2(-6,-32),"lift":-1.5})
	return base({"crouch":-1.5,"f_foot":Vector2(4,-10),"b_foot":Vector2(-7,-8),"f_hand":Vector2(3,-38),"sword_angle":-2.25,"b_hand":Vector2(-7,-33)})

func pose_fall(i: int,_t: float) -> Dictionary:
	return base({"f_foot":Vector2(5,-2.0+i),"b_foot":Vector2(-6,-1),"f_hand":Vector2(10,-33),"sword_angle":.45,"b_hand":Vector2(-8,-35),"b_bend":-1.0,"lift":2.0+i,"sway":-.5})

func pose_land(i: int,_t: float) -> Dictionary:
	var crouch: float=[6.0,3.0,1.0][i]
	return base({"crouch":crouch,"lean":[.16,.1,.05][i],"f_foot":Vector2(7,0),"b_foot":Vector2(-7,0),"f_hand":Vector2(10,-23+crouch*.5),"sword_angle":.9,"b_hand":Vector2(-2,-24+crouch*.5),"sway":1.0})

func pose_dash(i: int,_t: float) -> Dictionary:
	return base({"lean":.5,"crouch":5.0-i,"f_foot":Vector2(11,-1),"b_foot":Vector2(-13,-2),"f_hand":Vector2(-4,-28),"sword_angle":3.0,"b_hand":Vector2(7,-32),"b_bend":-1.0,"sway":-3.5,"lift":-1.0})

func pose_wall_slide(i: int,_t: float) -> Dictionary:
	# Back to a wall on the left; the code flips the sprite to face away from the wall.
	return base({"lean":-.12,"f_foot":Vector2(4,-3),"b_foot":Vector2(-6,-1),"b_hand":Vector2(-10,-37),"f_hand":Vector2(9,-28),"sword_angle":.6,"lift":1.0+i*.6,"sway":-.5+i})

func _strike(keys: Array,i: int) -> Dictionary:
	var k: Dictionary=keys[i]
	var p: Dictionary=base({"b_hand":Vector2(-4,-30)})
	for key: String in k: p[key]=k[key]
	if k.has("hand"): p.f_hand=k.hand
	if k.has("angle"): p.sword_angle=k.angle
	return p

func pose_attack_1(i: int,_t: float) -> Dictionary:
	return _strike([
		{"hand":Vector2(-1,-41),"angle":-2.55,"crouch":1.0,"lean":-.04,"f_foot":Vector2(8,0),"b_foot":Vector2(-8,0)},
		{"hand":Vector2(8,-38),"angle":-.75,"crouch":2.0,"lean":.08,"f_foot":Vector2(9,0),"b_foot":Vector2(-8,0)},
		{"hand":Vector2(15,-32),"angle":.12,"crouch":3.0,"lean":.18,"f_foot":Vector2(10,0),"b_foot":Vector2(-8,0),"sway":-1.5},
		{"hand":Vector2(14,-27),"angle":.85,"crouch":3.0,"lean":.2,"f_foot":Vector2(10,0),"b_foot":Vector2(-8,0)},
		{"hand":Vector2(10,-26),"angle":.85,"crouch":2.0,"lean":.1,"f_foot":Vector2(8,0),"b_foot":Vector2(-7,0)}],i)

func pose_attack_2(i: int,_t: float) -> Dictionary:
	return _strike([
		{"hand":Vector2(-3,-24),"angle":2.35,"crouch":3.0,"lean":.12,"f_foot":Vector2(8,0),"b_foot":Vector2(-8,0)},
		{"hand":Vector2(8,-26),"angle":.75,"crouch":3.0,"lean":.15,"f_foot":Vector2(9,0),"b_foot":Vector2(-8,0)},
		{"hand":Vector2(14,-35),"angle":-.45,"crouch":1.0,"lean":.05,"f_foot":Vector2(10,0),"b_foot":Vector2(-7,0),"sway":-1.0},
		{"hand":Vector2(11,-43),"angle":-1.25,"crouch":0.0,"lean":-.05,"f_foot":Vector2(9,0),"b_foot":Vector2(-7,0)},
		{"hand":Vector2(8,-40),"angle":-1.5,"crouch":0.0,"lean":0.0,"f_foot":Vector2(8,0),"b_foot":Vector2(-7,0)}],i)

func pose_attack_3(i: int,_t: float) -> Dictionary:
	return _strike([
		{"hand":Vector2(1,-49),"angle":-1.95,"two_hand":true,"lean":-.08,"f_foot":Vector2(7,0),"b_foot":Vector2(-8,0)},
		{"hand":Vector2(6,-51),"angle":-1.35,"two_hand":true,"lean":0.0,"f_foot":Vector2(8,0),"b_foot":Vector2(-8,0)},
		{"hand":Vector2(15,-41),"angle":-.25,"two_hand":true,"crouch":2.0,"lean":.2,"f_foot":Vector2(12,0),"b_foot":Vector2(-10,0),"sway":-2.0},
		{"hand":Vector2(16,-31),"angle":.7,"two_hand":true,"crouch":4.0,"lean":.3,"f_foot":Vector2(13,0),"b_foot":Vector2(-10,0)},
		{"hand":Vector2(15,-25),"angle":1.05,"two_hand":true,"crouch":5.0,"lean":.32,"f_foot":Vector2(13,0),"b_foot":Vector2(-10,0)},
		{"hand":Vector2(11,-26),"angle":.95,"crouch":3.0,"lean":.15,"f_foot":Vector2(10,0),"b_foot":Vector2(-8,0)}],i)

func _iai_stance(sway: float) -> Dictionary:
	var p: Dictionary=base({"sword":"sheathed","crouch":6.0,"lean":.28,"f_foot":Vector2(11,0),"b_foot":Vector2(-11,0),"sway":sway})
	p.f_hand=at_hip(p,Vector2(11,-6.5))
	p.b_hand=at_hip(p,Vector2(4.5,-3.5))
	return p

func pose_heavy_charge(i: int,_t: float) -> Dictionary:
	return _iai_stance((i-1)*.5)

func pose_heavy_attack(i: int,_t: float) -> Dictionary:
	match i:
		0: return _iai_stance(0.0)
		1:
			var p: Dictionary=_iai_stance(-1.0)
			p.sword="hand"
			p.f_hand=at_hip(p,Vector2(18,-8.5))
			p.sword_angle=-.15
			return p
		2: return base({"f_hand":Vector2(22,-33),"sword_angle":-.08,"crouch":4.0,"lean":.38,"f_foot":Vector2(15,0),"b_foot":Vector2(-12,0),"b_hand":Vector2(-6,-28),"sway":-2.5})
		3: return base({"f_hand":Vector2(20,-38),"sword_angle":-.7,"crouch":3.0,"lean":.3,"f_foot":Vector2(15,0),"b_foot":Vector2(-12,0),"b_hand":Vector2(-6,-29),"sway":-2.0})
		4: return base({"f_hand":Vector2(17,-41),"sword_angle":-1.1,"crouch":2.0,"lean":.2,"f_foot":Vector2(13,0),"b_foot":Vector2(-11,0),"b_hand":Vector2(-5,-29),"sway":-1.0})
		5: return base({"f_hand":Vector2(12,-31),"sword_angle":.3,"crouch":2.0,"lean":.12,"f_foot":Vector2(10,0),"b_foot":Vector2(-9,0)})
	return base()

func pose_parry(i: int,_t: float) -> Dictionary:
	match i:
		0: return base({"f_hand":Vector2(9,-37),"sword_angle":-1.32,"two_hand":true,"lean":-.06,"crouch":2.0,"f_foot":Vector2(7,0),"b_foot":Vector2(-8,0),"f_bend":-1.0})
		1: return base({"f_hand":Vector2(11,-38),"sword_angle":-1.25,"two_hand":true,"lean":-.02,"crouch":2.0,"f_foot":Vector2(8,0),"b_foot":Vector2(-8,0),"f_bend":-1.0})
		2: return base({"f_hand":Vector2(9,-38),"sword_angle":-1.75,"two_hand":true,"lean":-.16,"crouch":3.0,"f_foot":Vector2(7,0),"b_foot":Vector2(-9,0),"f_bend":-1.0,"sway":1.0})
	return base({"f_hand":Vector2(9,-29),"sword_angle":.5,"crouch":1.0})

func pose_hurt(i: int,_t: float) -> Dictionary:
	if i==0: return base({"lean":-.3,"crouch":2.0,"f_hand":Vector2(-1,-31),"sword_angle":2.2,"b_hand":Vector2(-9,-30),"sway":1.5,"blink":true,"lift":-1.0})
	return base({"lean":-.2,"crouch":1.0,"f_hand":Vector2(2,-29),"sword_angle":1.6,"b_hand":Vector2(-7,-29),"sway":1.0,"blink":true})

func pose_death(i: int,_t: float) -> Dictionary:
	match i:
		0: return pose_hurt(0,0.0)
		1: return base({"lean":-.12,"crouch":5.0,"f_foot":Vector2(9,0),"b_foot":Vector2(-9,0),"f_hand":Vector2(10,-24),"sword_angle":1.2,"b_hand":Vector2(-4,-24),"blink":true})
		2: return base({"crouch":11.0,"lean":.15,"f_foot":Vector2(9,0),"b_foot":Vector2(-14,-1),"f_hand":Vector2(11,-20),"sword_angle":1.5,"b_hand":Vector2(2,-20),"blink":true})
		3: return base({"crouch":12.0,"lean":.35,"f_foot":Vector2(9,0),"b_foot":Vector2(-14,-1),"f_hand":Vector2(11,-19),"sword_angle":1.55,"b_hand":Vector2(4,-18),"blink":true,"sway":1.0})
		4: return base({"crouch":14.0,"lean":.7,"f_foot":Vector2(8,0),"b_foot":Vector2(-14,-1),"f_hand":Vector2(14,-14),"sword_angle":1.3,"b_hand":Vector2(8,-12),"blink":true,"sway":2.0})
		5: return base({"crouch":18.0,"lean":1.15,"f_foot":Vector2(2,0),"b_foot":Vector2(-13,0),"f_hand":Vector2(20,-6),"b_hand":Vector2(14,-5),"sword":"ground","ground_grip":Vector2(26,-2),"sword_angle":.25,"blink":true,"sway":2.5,"lift":-2.0})
	return base({"crouch":21.0,"lean":1.42,"f_foot":Vector2(-4,0),"b_foot":Vector2(-13,0),"f_hand":Vector2(25,-3),"b_hand":Vector2(19,-2),"sword":"ground","ground_grip":Vector2(33,-2),"sword_angle":.05,"blink":true,"sway":3.0,"lift":-3.0})

# --- The sheathed stance ----------------------------------------------------------------------
## The same pose with the katana in its scabbard and the near hand resting on the hilt.
func _sheathed(p: Dictionary) -> Dictionary:
	p.sword="sheathed"
	p.two_hand=false
	p.f_hand=at_hip(p,Vector2(11,-6.5))
	p.f_bend=1.0
	return p

func pose_run_sheathed(i: int,t: float) -> Dictionary: return _sheathed(pose_run(i,t))
func pose_jump_sheathed(i: int,t: float) -> Dictionary: return _sheathed(pose_jump(i,t))
func pose_fall_sheathed(i: int,t: float) -> Dictionary: return _sheathed(pose_fall(i,t))
func pose_land_sheathed(i: int,t: float) -> Dictionary: return _sheathed(pose_land(i,t))
func pose_dash_sheathed(i: int,t: float) -> Dictionary: return _sheathed(pose_dash(i,t))
func pose_wall_slide_sheathed(i: int,t: float) -> Dictionary: return _sheathed(pose_wall_slide(i,t))

## The first cut from the scabbard: the hand on the hilt, the blade leaving the saya low and
## forward, then one rising cut. Same frame count and timing as attack_1.
func pose_draw_cut(i: int,_t: float) -> Dictionary:
	match i:
		0:
			var p: Dictionary=base({"sword":"sheathed","crouch":3.0,"lean":.12,"f_foot":Vector2(9,0),"b_foot":Vector2(-8,0)})
			p.f_hand=at_hip(p,Vector2(12,-6.5))
			p.b_hand=at_hip(p,Vector2(4.5,-3.5))
			return p
		1:
			var p: Dictionary=base({"crouch":3.0,"lean":.18,"f_foot":Vector2(10,0),"b_foot":Vector2(-8,0),"sway":-1.0,"sword_angle":.35})
			p.f_hand=at_hip(p,Vector2(17,-7.5))
			p.b_hand=at_hip(p,Vector2(5,-3))
			return p
		2: return base({"f_hand":Vector2(18,-27),"sword_angle":-.1,"crouch":2.0,"lean":.2,"f_foot":Vector2(11,0),"b_foot":Vector2(-8,0),"b_hand":Vector2(-5,-29),"sway":-1.8})
		3: return base({"f_hand":Vector2(15,-36),"sword_angle":-.85,"crouch":1.0,"lean":.1,"f_foot":Vector2(10,0),"b_foot":Vector2(-8,0),"b_hand":Vector2(-5,-30),"sway":-1.2})
	return base({"f_hand":Vector2(11,-38),"sword_angle":-1.3,"crouch":0.0,"lean":.02,"f_foot":Vector2(8,0),"b_foot":Vector2(-7,0),"b_hand":Vector2(-4,-30)})
