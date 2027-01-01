extends Node2D
## The frame around a guardian's health bar, in its colours and its own style (frame_style in its
## CharacterIdentity): smoke and kunai for Kagemaru, riveted iron for Tetsu-Oni, paper lanterns
## for Lady Chōchin, icicles for Yukiko, black lacquer and gold for Lord Kurogane (flames in his
## second phase, a demon's horns in his third), and a motif for each mini-boss: webs, feathers,
## waves, wind and burning wheels. Drawn in plain primitives, behind the bar itself.
## The health bar's rectangle on screen (Interface.boss_bar); the stagger meter sits under it.
var bar:=Rect2(380,609,520,10)
var style: String=""
var identity: CharacterIdentity
var phase: int=0
var signature:=Color("c09a82")
var band:=Color(.02,.02,.04)
var stroke:=Color("c09a82")
var vfx:=Color.WHITE
var time: float=0.0

func show_frame(look: CharacterIdentity) -> void:
	identity=look
	style=look.frame_style if look!=null else ""
	phase=0
	_colours()
	queue_redraw()

func set_phase(index: int) -> void:
	if index==phase: return
	phase=index
	_colours()

func _colours() -> void:
	if identity==null: return
	signature=identity.signature_for_phase(phase)
	band=identity.card_band
	stroke=identity.card_stroke if phase==0 else signature
	vfx=identity.vfx

func _process(delta: float) -> void:
	if not visible: return
	time+=delta
	queue_redraw()

func plate() -> Rect2:
	return Rect2(bar.position.x-12,bar.position.y-9,bar.size.x+24,bar.size.y+28)

func _draw() -> void:
	if style.is_empty(): return
	var box: Rect2=plate()
	draw_rect(box,Color(band,.93))
	draw_rect(box,Color(stroke,.9),false,1.0)
	match style:
		"smoke": _smoke(box)
		"iron": _iron(box)
		"lantern": _lantern(box)
		"ice": _ice(box)
		"gold": _gold(box)
		"web": _web(box)
		"feather": _feather(box)
		"river": _river(box)
		"wind": _wind(box)
		"wheel": _wheel(box)
		"mirror": _mirror(box)
		_: NightFrame.paint(self,style,box)

# Kage: silver above and blood-red below, and a round mirror at each end; one of them looks back.
func _mirror(box: Rect2) -> void:
	draw_line(box.position+Vector2(4,-3),Vector2(box.end.x-4,box.position.y-3),Color(vfx,.85),1.0)
	draw_line(Vector2(box.position.x+4,box.end.y+3),box.end+Vector2(-4,3),Color(signature,.85),1.0)
	for index in 2:
		var middle: Vector2=_ends(box)[index]+Vector2(-9.0 if index==0 else 9.0,0)
		draw_circle(middle,13,Color("241c10"))
		draw_circle(middle,11.5,Color("8a7440"))
		draw_circle(middle,8.5,Color("06080f"))
		draw_arc(middle,6.5,PI*1.05,PI*1.5,8,Color(1,1,1,.35),1.5)
		if index==1:
			var open: float=1.0 if fposmod(time,4.0)>.18 else 0.0
			for x in [-3.0,2.0]: draw_rect(Rect2(middle+Vector2(x,-1),Vector2(2,2)),Color(signature.lightened(.2),open))

func _ends(box: Rect2) -> Array:
	var mid: float=box.position.y+box.size.y*.5
	return [Vector2(box.position.x,mid),Vector2(box.end.x,mid)]

# Kagemaru: a second purple line, kunai for end caps, smoke curling up from both ends.
func _smoke(box: Rect2) -> void:
	draw_rect(box.grow(-3),Color(signature,.55),false,1.0)
	for index in 2:
		var end: Vector2=_ends(box)[index]
		var out: float=-1.0 if index==0 else 1.0
		draw_colored_polygon(PackedVector2Array([end+Vector2(out*20,0),end+Vector2(out*6,-4),end+Vector2(out*1,0),end+Vector2(out*6,4)]),Color("d9dde3"))
		draw_arc(end+Vector2(-out*3,0),2.5,0,TAU,10,signature,1.0)
		for k in 5:
			var rise: float=fposmod(time*.6+k*.2,1.0)
			var at: Vector2=end+Vector2(out*(4+sin(k*1.7+time)*5),-6-rise*22)
			draw_circle(at,2.0+rise*4.0,Color(vfx.r,vfx.g,vfx.b,.5*(1.0-rise)))

# Tetsu-Oni: a thick iron rim, rivets, rust-red corner brackets and hex bolts at the ends.
func _iron(box: Rect2) -> void:
	draw_rect(box.grow(2),Color("4a4650"),false,3.0)
	var x: float=box.position.x+10
	while x<box.end.x-6:
		for y in [box.position.y+2,box.end.y-4]:
			draw_rect(Rect2(x,y,2,2),Color("a8a4b0"))
			draw_rect(Rect2(x+1,y+2,2,1),Color(0,0,0,.6))
		x+=28
	for corner in [box.position,Vector2(box.end.x,box.position.y),Vector2(box.position.x,box.end.y),box.end]:
		var sx: float=1.0 if corner.x<box.get_center().x else -1.0
		var sy: float=1.0 if corner.y<box.get_center().y else -1.0
		draw_line(corner,corner+Vector2(sx*12,0),signature,3.0)
		draw_line(corner,corner+Vector2(0,sy*9),signature,3.0)
	for end in _ends(box):
		var hexagon:=PackedVector2Array()
		for k in 6: hexagon.append(end+Vector2.from_angle(k*TAU/6.0)*7.0)
		draw_colored_polygon(hexagon,Color("5c5862"))
		draw_rect(Rect2(end-Vector2(1,1),Vector2(2,2)),Color("1a1618"))

# Lady Chōchin: thin pale-blue lines, paper lanterns hanging at both ends, ghost-fire on top.
func _lantern(box: Rect2) -> void:
	draw_rect(box.grow(-2),Color(vfx,.6),false,1.0)
	for index in 2:
		var end: Vector2=_ends(box)[index]
		var out: float=-1.0 if index==0 else 1.0
		var top: Vector2=end+Vector2(out*12,-18)
		draw_line(top,top+Vector2(0,8),Color("3a2a1a"),1.0)
		var body:=Rect2(top+Vector2(-7,8),Vector2(14,18))
		var flicker: float=.75+.25*sin(time*11.0+index*2.0)
		draw_circle(body.get_center(),16,Color(signature.r,signature.g,signature.b,.14*flicker))
		draw_rect(body,signature.darkened(.15))
		draw_rect(body.grow_individual(-3,0,-3,0),signature.lightened(.25*flicker))
		for y in [body.position.y,body.end.y-2]: draw_rect(Rect2(body.position.x,y,body.size.x,2),Color("2a1a14"))
	var x: float=box.position.x+20
	while x<box.end.x-20:
		var lick: float=fposmod(time*1.3+x*.013,1.0)
		draw_rect(Rect2(x,box.position.y-3-lick*6,2,2),Color(vfx,.8*(1.0-lick)))
		x+=46

# Yukiko: silver and ice-blue lines, icicles hanging under the plate, snow crystals at the ends.
func _ice(box: Rect2) -> void:
	draw_rect(box.grow(1),Color("9fb4c8"),false,1.0)
	draw_rect(box.grow(-2),Color(signature,.6),false,1.0)
	var x: float=box.position.x+8
	var index: int=0
	while x<box.end.x-8:
		var length: float=4.0+float((index*7)%9)
		draw_colored_polygon(PackedVector2Array([Vector2(x-2,box.end.y),Vector2(x+2,box.end.y),Vector2(x,box.end.y+length)]),Color(signature,.85))
		draw_line(Vector2(x-1,box.end.y),Vector2(x-1,box.end.y+length*.6),Color(1,1,1,.7),1.0)
		x+=14
		index+=1
	for end in _ends(box):
		for k in 3:
			var direction:=Vector2.from_angle(k*PI/3.0+time*.4)
			draw_line(end-direction*7,end+direction*7,Color.WHITE,1.0)
		draw_rect(Rect2(end-Vector2(1,1),Vector2(2,2)),signature)

# Lord Kurogane: black lacquer and a gold double rim with horn-shaped corner pieces. Phase 2 sets
# the rim burning; phase 3 turns it demon red, with horns at both ends and a red glow.
func _gold(box: Rect2) -> void:
	if phase>=2: draw_rect(box.grow(3),Color(signature,.18+.1*sin(time*6.0)),false,4.0)
	draw_rect(box.grow(-3),Color(signature,.7),false,1.0)
	for index in 2:
		var end: Vector2=_ends(box)[index]
		var out: float=-1.0 if index==0 else 1.0
		draw_colored_polygon(PackedVector2Array([end,end+Vector2(out*14,-12),end+Vector2(out*8,-2)]),signature)
		draw_colored_polygon(PackedVector2Array([end,end+Vector2(out*14,12),end+Vector2(out*8,2)]),signature.darkened(.25))
		if phase>=2:
			draw_colored_polygon(PackedVector2Array([end+Vector2(out*2,-6),end+Vector2(out*10,-24),end+Vector2(out*6,-6)]),Color("e9e1cf"))
	if phase>=1:
		var x: float=box.position.x+6
		while x<box.end.x-6:
			var height: float=4.0+absf(sin(time*9.0+x*.21))*6.0
			draw_colored_polygon(PackedVector2Array([Vector2(x-3,box.position.y),Vector2(x+3,box.position.y),Vector2(x,box.position.y-height)]),Color(signature.lightened(.15),.85))
			x+=10

# Jorogumo: webs in the upper corners and a spider on a thread at the right end.
func _web(box: Rect2) -> void:
	var silk: Color=Color(vfx,.75)
	for corner in [box.position,Vector2(box.end.x,box.position.y)]:
		var sx: float=1.0 if corner.x<box.get_center().x else -1.0
		for k in 4:
			var spoke:=Vector2.from_angle(k*PI/6.0)*Vector2(sx,1)
			draw_line(corner,corner+spoke*26,silk,1.0)
		for radius in [9.0,17.0]:
			draw_arc(corner,radius,0.0 if sx>0 else PI*.5,PI*.5 if sx>0 else PI,6,silk,1.0)
	var hang: Vector2=Vector2(box.end.x+8,box.position.y)
	var drop: float=10.0+sin(time*2.0)*3.0
	draw_line(hang,hang+Vector2(0,drop),silk,1.0)
	draw_circle(hang+Vector2(0,drop+3),3.0,signature)
	for k in 4:
		var leg:=Vector2.from_angle(-.6+k*.4)*6.0
		draw_line(hang+Vector2(0,drop+3),hang+Vector2(0,drop+3)+leg,signature.darkened(.4),1.0)
		draw_line(hang+Vector2(0,drop+3),hang+Vector2(0,drop+3)+Vector2(-leg.x,leg.y),signature.darkened(.4),1.0)

# Karasu Tengu: black feathers fanned out at both ends.
func _feather(box: Rect2) -> void:
	for index in 2:
		var end: Vector2=_ends(box)[index]
		var out: float=-1.0 if index==0 else 1.0
		for k in 3:
			var angle: float=(-.5+k*.5)+sin(time*3.0+k)*.05
			var direction:=Vector2(out,0).rotated(angle*out)
			var tip: Vector2=end+direction*22
			var side: Vector2=direction.orthogonal()*3.5
			draw_colored_polygon(PackedVector2Array([end,end+direction*8+side,tip,end+direction*8-side]),vfx.lightened(.1))
			draw_line(end,tip,Color(signature,.8),1.0)

# Kappa: wave crests running along the bottom edge, water drops at the ends.
func _river(box: Rect2) -> void:
	var x: float=box.position.x+4
	var index: int=0
	while x<box.end.x-12:
		var bob: float=sin(time*3.0+index*.8)*1.5
		draw_arc(Vector2(x+6,box.end.y+2+bob),6.0,PI,TAU,8,Color(signature,.85),2.0)
		x+=16
		index+=1
	for end in _ends(box):
		var fall: float=fposmod(time*1.2,1.0)
		draw_circle(end+Vector2(0,-4+fall*14),2.5,Color(vfx,1.0-fall))

# Kamaitachi: wind spirals and sickle blades at both ends.
func _wind(box: Rect2) -> void:
	for index in 2:
		var end: Vector2=_ends(box)[index]
		var out: float=-1.0 if index==0 else 1.0
		var spin: float=time*5.0*out
		for k in 3:
			draw_arc(end+Vector2(out*8,0),4.0+k*4.0,spin+k,spin+k+2.2,8,Color(vfx,.8-k*.2),1.0)
		draw_colored_polygon(PackedVector2Array([end+Vector2(out*2,-10),end+Vector2(out*22,-2),end+Vector2(out*8,-6)]),Color(signature.lightened(.3)))
	var x: float=box.position.x+30
	while x<box.end.x-30:
		var drift: float=fposmod(time*90.0+x,box.size.x)
		draw_line(Vector2(box.position.x+drift,box.position.y-4),Vector2(box.position.x+drift+10,box.position.y-4),Color(vfx,.45),1.0)
		x+=130

# Wanyūdō: burning wheels turning at both ends, flames licking up from them.
func _wheel(box: Rect2) -> void:
	for index in 2:
		var end: Vector2=_ends(box)[index]+Vector2((-1.0 if index==0 else 1.0)*8,0)
		draw_circle(end,10.0,Color("2e2a30"))
		draw_arc(end,10.0,0,TAU,16,Color("6e4a2e"),2.0)
		for k in 6:
			var spoke:=Vector2.from_angle(time*4.0+k*TAU/6.0)
			draw_line(end,end+spoke*9,Color("4a2e1e"),1.0)
		for k in 4:
			var lick: float=fposmod(time*2.4+k*.25,1.0)
			draw_rect(Rect2(end+Vector2(-6+k*4,-10-lick*12),Vector2(3,3)),Color(signature.lightened(lick*.4),1.0-lick))
