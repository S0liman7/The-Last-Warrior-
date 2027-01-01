extends Node2D
## Short-lived decorative world effects: dust, sparks, rings, ink, paper scraps and small notes.
## Nothing here owns collision, damage, movement or progress; a room frees it with itself.
const LIMIT: int=140
const INK:=Color("16121d")
var bits: Array[Dictionary]=[]
var serial: int=0
## Dust is drawn here, behind the actors, so it never hides anyone's feet.
var ground: Node2D
var dust_colour:=Color(.88,.86,.79)
## A small white disc. Round bits are copies of it: many copies of one picture reach the graphics
## card together, while every draw_circle goes alone.
var disc: ImageTexture

func _ready() -> void:
	z_index=4
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	ground=Node2D.new()
	ground.name="Dust"
	ground.z_index=-2
	add_child(ground)
	ground.draw.connect(_draw_dust)
	# Dust takes a little of the region's air: green mist, evening light, snow, embers.
	var room=get_parent()
	if room!=null and room.get("palette") is Dictionary and room.palette.has("fog"): dust_colour=dust_colour.lerp(room.palette.fog,.4)
	var image:=Image.create(16,16,false,Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16: image.set_pixel(x,y,Color(1,1,1,1.0 if Vector2(x-7.5,y-7.5).length()<=8.0 else 0.0))
	disc=ImageTexture.create_from_image(image)

func _draw_disc(canvas: Node2D,at: Vector2,radius: float,color: Color) -> void:
	canvas.draw_texture_rect(disc,Rect2(at-Vector2(radius,radius),Vector2(radius,radius)*2.0),false,color)

func _chance() -> float:
	# Deterministic scatter keeps recorded showcases and QA runs repeatable.
	serial+=1
	return fposmod(sin(serial*12.9898)*43758.5453,1.0)

func _add(bit: Dictionary) -> void:
	bit.span=bit.life
	bits.append(bit)
	while bits.size()>LIMIT: bits.pop_front()

func dust(at: Vector2,direction: float=0,amount: int=5,strength: float=1) -> void:
	for index in amount:
		var side: float=(_chance()*2-1) if direction==0 else -direction*(.35+_chance()*.65)
		_add({"kind":"dust","at":at+Vector2(side*10,-3),"velocity":Vector2(side*(42+_chance()*50)*strength,-(12+_chance()*28)*strength),"life":.26+_chance()*.24,"radius":3.2+_chance()*2.6,"turn":_chance()*TAU})

func burst(at: Vector2,color: Color,amount: int=8,speed: float=130) -> void:
	for index in amount:
		var angle: float=TAU*(float(index)+_chance()*.7)/amount
		_add({"kind":"spark","at":at,"velocity":Vector2.from_angle(angle)*speed*(.55+_chance()*.6),"life":.2+_chance()*.16,"color":color})

func ring(at: Vector2,color: Color,radius: float=46,seconds: float=.42) -> void:
	_add({"kind":"ring","at":at,"velocity":Vector2.ZERO,"life":seconds,"color":color,"radius":radius})

func paper(at: Vector2,amount: int=3) -> void:
	for index in amount:
		_add({"kind":"paper","at":at,"velocity":Vector2((_chance()*2-1)*70,-(70+_chance()*60)),"life":.75+_chance()*.35,"spin":(_chance()*2-1)*7,"radius":.6+_chance()*.35})

## Leaves, petals or bits of a cut plant: they fly up, then sail down from side to side.
func leaf(at: Vector2,color: Color,amount: int=1,push: float=0.0) -> void:
	for index in amount:
		_add({"kind":"leaf","at":at+Vector2((_chance()*2.0-1.0)*12.0,-_chance()*12.0),"velocity":Vector2((_chance()*2.0-1.0)*60.0+push*(.5+_chance()),-(70.0+_chance()*100.0)),
			"life":1.1+_chance()*.9,"color":color.lightened(_chance()*.25).darkened(_chance()*.2),"turn":_chance()*TAU})

## Warm breath in the cold.
func breath(at: Vector2,way: float) -> void:
	for index in 3: _add({"kind":"breath","at":at+Vector2(way*index*3.0,_chance()*3.0-1.5),"velocity":Vector2(way*(15.0+index*9.0),-5.0-_chance()*6.0),"life":.8+index*.18,"radius":1.8+index*.9})

## Ink from a wound: drops that fly the way the blade went, fall, and leave blots on the floor.
func ink(at: Vector2,way: Vector2,amount: int=9,speed: float=260.0) -> void:
	var down:=PhysicsRayQueryParameters2D.create(at,at+Vector2(0,240),1)
	var ground_hit: Dictionary=get_world_2d().direct_space_state.intersect_ray(down)
	var floor_y: float=ground_hit.position.y if not ground_hit.is_empty() else INF
	for index in amount:
		var velocity: Vector2=way.rotated((_chance()*2.0-1.0)*.8)*speed*(.3+_chance()*.9)+Vector2(0,-70)
		_add({"kind":"ink","at":at,"velocity":velocity,"life":.55+_chance()*.45,"radius":1.5+_chance()*2.0,"floor":floor_y,"color":INK})

## Something cut in two: the halves spin apart and fall.
func halves(at: Vector2,along: Vector2,color: Color,length: float=13.0) -> void:
	for side in [-1.0,1.0]:
		_add({"kind":"half","at":at+along*side*length*.4,"velocity":Vector2(along.x*side*70.0,-130.0-70.0*_chance()),"life":.7,"color":color,"turn":along.angle(),"spin":side*(9.0+6.0*_chance()),"radius":length*.5})

func note(at: Vector2,text: String,color: Color=Color("f3d9a4")) -> void:
	_add({"kind":"note","at":at,"velocity":Vector2(0,-26),"life":1.25,"color":color,"text":text})

## A long blade-light across the screen (a guardian's sweeping cut).
func slash(from: Vector2,to: Vector2,color: Color,seconds: float=.4) -> void:
	_add({"kind":"slash","at":from,"to":to,"velocity":Vector2.ZERO,"life":seconds,"color":color})

## A guardian's swing: a thin crescent in its slash colour, sweeping down in front of it.
func crescent(at: Vector2,facing: int,radius: float,color: Color,seconds: float=.2) -> void:
	_add({"kind":"crescent","at":at,"velocity":Vector2.ZERO,"life":seconds,"color":color,"radius":radius,"facing":facing})

## A spirit flame that rises from a fallen guardian (or a stone) and flies into the ronin, wherever
## he has gone meanwhile if `follow` is given.
func orb(from: Vector2,to: Vector2,color: Color,seconds: float=1.4,follow: Node2D=null) -> void:
	_add({"kind":"orb","at":from,"from":from,"to":to,"velocity":Vector2.ZERO,"life":seconds,"color":color,"follow":weakref(follow) if follow!=null else null})

func clear() -> void:
	bits.clear()
	queue_redraw()
	if is_instance_valid(ground): ground.queue_redraw()

func _process(delta: float) -> void:
	if bits.is_empty(): return
	var room=get_parent()
	var windy: bool=room!=null and room.has_method("air_at")
	for bit in bits:
		bit.life-=delta
		bit.at+=bit.velocity*delta
		# Dust and paper scraps drift off with the wind.
		if windy and bit.kind in ["dust","paper","leaf","breath"]: bit.at.x+=room.air_at(bit.at)*.6*delta
		if bit.kind=="paper": bit.velocity=Vector2(bit.velocity.x*(1-minf(1,delta*1.6)),minf(55,bit.velocity.y+260*delta))
		elif bit.kind in ["dust","breath"]: bit.velocity*=1-minf(1,delta*(4.5 if bit.kind=="dust" else 1.4))
		elif bit.kind=="leaf":
			bit.turn+=delta*5.0
			bit.velocity=Vector2(bit.velocity.x*(1-minf(1,delta*2.2)),minf(42.0,bit.velocity.y+230.0*delta))
			bit.at.x+=sin(bit.turn)*26.0*delta
		elif bit.kind=="half":
			bit.velocity.y+=900.0*delta
			bit.turn+=bit.spin*delta
		elif bit.kind=="ink":
			bit.velocity.y+=1000.0*delta
			if bit.at.y>=bit.floor:
				bit.at.y=bit.floor
				bit.velocity=Vector2.ZERO
		elif bit.kind=="spark": bit.velocity=Vector2(bit.velocity.x*(1-minf(1,delta*3)),bit.velocity.y*(1-minf(1,delta*3))+220*delta)
		elif bit.kind=="orb":
			# Rises first, then curves down into the ronin.
			var progress: float=1.0-clampf(bit.life/bit.span,0,1)
			var ronin=bit.follow.get_ref() if bit.follow!=null else null
			if ronin!=null: bit.to=ronin.position+Vector2(0,-30)
			var lift: Vector2=(bit.from+bit.to)*.5+Vector2(0,-160)
			var a: Vector2=bit.from.lerp(lift,progress)
			var b: Vector2=lift.lerp(bit.to,progress)
			bit.at=a.lerp(b,smoothstep(0,1,progress))
	bits=bits.filter(func(item: Dictionary) -> bool: return item.life>0)
	queue_redraw()
	ground.queue_redraw()

## A puff of dust: three small clumps that roll apart, thin out and shrink.
func _draw_dust() -> void:
	for bit in bits:
		if bit.kind!="dust": continue
		var fade: float=clampf(bit.life/bit.span,0,1)
		for k in 3:
			var apart: Vector2=Vector2.from_angle(bit.turn+k*2.1)*bit.radius*(1.25-fade*.7)
			var size: float=bit.radius*(.5+.5*fade)*(1.0-k*.2)
			_draw_disc(ground,(bit.at+apart*Vector2(1,.7)).round(),size,Color(dust_colour.lightened(.12 if k==1 else 0.0),.5*minf(1.0,fade*1.5)))

func _draw() -> void:
	for bit in bits:
		var fade: float=clampf(bit.life/bit.span,0,1)
		match bit.kind:
			"spark":
				draw_line(bit.at,bit.at-bit.velocity.normalized()*(5+7*fade),Color(bit.color,minf(1,fade*1.6)),2.2,true)
			"ink":
				var wet:=Color(bit.color,minf(1.0,fade*2.5))
				if bit.velocity==Vector2.ZERO: draw_rect(Rect2((bit.at-Vector2(bit.radius*1.8,1)).round(),Vector2(bit.radius*3.6,2)),wet)
				else: draw_line(bit.at-bit.velocity*.022,bit.at,wet,bit.radius)
			"half":
				var reach: Vector2=Vector2.from_angle(bit.turn)*bit.radius
				draw_line(bit.at-reach,bit.at+reach,Color(bit.color,minf(1,fade*3)),2.0)
			"ring":
				draw_arc(bit.at,bit.radius*(1-fade*fade),0,TAU,32,Color(bit.color,fade*.8),2.5,true)
			"slash":
				var grow: float=clampf((1-fade)*4,0,1)
				var end: Vector2=bit.at.lerp(bit.to,grow)
				draw_line(bit.at,end,Color(bit.color,fade*.5),16)
				draw_line(bit.at,end,Color(1,.95,.85,fade),4)
			"crescent":
				# Sweeps from high behind to low in front over the first half, then fades.
				var age: float=1.0-fade
				var sweep: float=clampf(age*2.4,0.0,1.0)
				var start: float=-1.25
				var finish: float=lerpf(start,1.0,sweep)
				var alpha: float=minf(1.0,fade*1.8)
				var a: float=start if bit.facing>0 else PI-finish
				var b: float=finish if bit.facing>0 else PI-start
				draw_arc(bit.at,bit.radius,a,b,16,Color(bit.color,alpha),2.5)
				draw_arc(bit.at,bit.radius-3,a+.12,b-.12,14,Color(1,1,1,alpha*.55),1.0)
			"orb":
				draw_circle(bit.at,16,Color(bit.color,.18))
				draw_circle(bit.at,8,Color(bit.color,.8))
				draw_circle(bit.at,4,Color(1,1,.9,1))
			"paper":
				draw_set_transform(bit.at,bit.spin*bit.life,Vector2.ONE*bit.radius)
				draw_rect(Rect2(-7,-5,14,10),Color(.95,.87,.70,minf(1,fade*2)))
				draw_polyline(PackedVector2Array([Vector2(-7,-5),Vector2(0,1),Vector2(7,-5)]),Color(.62,.47,.37,minf(1,fade*2)),1,true)
				draw_set_transform(Vector2.ZERO)
			"note":
				var font: Font=ThemeDB.fallback_font
				var width: float=font.get_string_size(bit.text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
				var alpha: float=minf(1,fade*3)
				draw_string(font,bit.at+Vector2(-width/2+1,1.5),bit.text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0,0,0,.7*alpha))
				draw_string(font,bit.at+Vector2(-width/2,0),bit.text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(bit.color,alpha))
		if bit.kind=="leaf":
			var flat: bool=sin(bit.turn*1.3)>0.0
			draw_rect(Rect2(bit.at.round(),Vector2(4,2) if flat else Vector2(2,4)),Color(bit.color,minf(1.0,fade*3.0)))
		elif bit.kind=="breath": _draw_disc(self,bit.at.round(),bit.radius*(2.6-fade*1.6),Color(1,1,1,.34*fade))
	# The round heads of the flying drops of ink, all at once.
	for bit in bits:
		if bit.kind=="ink" and bit.velocity!=Vector2.ZERO: _draw_disc(self,bit.at,bit.radius,Color(bit.color,minf(1.0,bit.life/bit.span*2.5)))
