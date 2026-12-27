extends Node2D
## Short-lived decorative world effects: dust, sparks, rings, paper scraps and small notes.
## Nothing here owns collision, damage, movement or progress; a room frees it with itself.
const LIMIT: int=140
var bits: Array[Dictionary]=[]
var serial: int=0
## Dust is drawn here, behind the actors, so it never hides anyone's feet.
var ground: Node2D
var dust_colour:=Color(.88,.86,.79)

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
		if windy and bit.kind in ["dust","paper"]: bit.at.x+=room.air_at(bit.at)*.6*delta
		if bit.kind=="paper": bit.velocity=Vector2(bit.velocity.x*(1-minf(1,delta*1.6)),minf(55,bit.velocity.y+260*delta))
		elif bit.kind=="dust": bit.velocity*=1-minf(1,delta*4.5)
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
			ground.draw_circle((bit.at+apart*Vector2(1,.7)).round(),size,Color(dust_colour.lightened(.12 if k==1 else 0.0),.5*minf(1.0,fade*1.5)))

func _draw() -> void:
	for bit in bits:
		var fade: float=clampf(bit.life/bit.span,0,1)
		match bit.kind:
			"spark":
				draw_line(bit.at,bit.at-bit.velocity.normalized()*(5+7*fade),Color(bit.color,minf(1,fade*1.6)),2.2,true)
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
