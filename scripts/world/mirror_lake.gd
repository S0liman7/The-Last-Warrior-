extends Node2D
## The black lake behind the mirror: water without a wind, still as glass and firm enough to walk
## on. It shows the moon, and it shows the two who stand on it, each of them as the other. Only when
## the shadow has stepped back to where it belongs does the ronin see himself.
const LEVEL: float=640.0
const SHADOW: String="res://art/ronin/shadow/ronin_frames.tres"
const BACKDROP:=preload("res://scripts/background.gd")
## The feet of a figure inside its frame (see art/ronin/README.md): the frame hangs this far up.
const CORNER:=Vector2(-64,-91)
const FRAME:=Vector2(128,96)
## A figure in the water is drawn in slices this high, each a little beside the last.
const SLICE: float=6.0
var width: float=1900.0
var age: float=0.0
## Rings on the water: [x, age, strength].
var rings: Array=[]
## For everybody on the water: where he last left a ring, and whether he stood on it.
var steps: Dictionary={}
var batch:=DrawBatch.new(self)

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

## Who is mirrored: [body, sprite, the frames the water shows instead].
func figures() -> Array:
	var list: Array=[]
	var ronin=get_tree().get_first_node_in_group("player")
	if not is_instance_valid(ronin) or ronin.get("visual")==null: return list
	var kage=get_parent().boss
	var apart: bool=is_instance_valid(kage) and not kage.health.dead
	list.append([ronin,ronin.visual,load(SHADOW) if apart else ronin.visual.sprite_frames])
	if is_instance_valid(kage) and kage.state!="defeated": list.append([kage,kage.get_node("Visual").sprite,ronin.visual.sprite_frames])
	return list

func _process(delta: float) -> void:
	age+=delta
	for ring in rings: ring[1]+=delta
	rings=rings.filter(func(ring: Array) -> bool: return ring[1]<1.7)
	for figure in figures():
		var body: Node2D=figure[0]
		var on: bool=body.is_on_floor()
		var step: Array=steps.get(body,[body.position.x,on])
		if on and not step[1]: splash(body.position.x,1.5)
		elif on and absf(body.position.x-float(step[0]))>38.0: splash(body.position.x,.6)
		else:
			step[1]=on
			steps[body]=step
			continue
		steps[body]=[body.position.x,on]
	queue_redraw()

func splash(x: float,strength: float) -> void:
	rings.append([x,0.0,strength])
	if rings.size()>18: rings.pop_front()

func _draw() -> void:
	var deep:=Color("05070f")
	batch.rect(Rect2(-60,LEVEL,width+120,320),deep)
	# The sky in the water: lightest along the edge.
	for k in 7: batch.rect(Rect2(-60,LEVEL+2+k*8,width+120,8),Color(.36,.42,.62,.17-.024*k))
	_moonlight()
	batch.draw(get_canvas_item())
	for figure in figures(): _mirrored(figure[0],figure[1],figure[2])
	draw_set_transform(Vector2.ZERO)
	for ring: Array in rings:
		var part: float=float(ring[1])/1.7
		var wide: float=(12.0+90.0*part)*float(ring[2])
		var light: float=.42*(1.0-part)
		# Rings seen from the side: flat, and only in front of the line he walks on.
		var line:=PackedVector2Array()
		for k in 21: line.append(Vector2(float(ring[0])+cos(PI*k/20.0)*wide,LEVEL+3+sin(PI*k/20.0)*wide*.16))
		draw_polyline(line,Color(.8,.87,1,light),1.5)
	draw_rect(Rect2(-60,LEVEL,width+120,2),Color(.78,.85,1,.62))
	draw_rect(Rect2(-60,LEVEL+2,width+120,1),Color(.05,.06,.12,.8))

## The moon in the water: strips of light that never quite stand still.
func _moonlight() -> void:
	var camera: Camera2D=get_viewport().get_camera_2d()
	if camera==null: return
	var middle: Vector2=camera.get_screen_center_position()
	var x: float=middle.x-640.0+BACKDROP.mirror_moon(middle.x)
	for k in 26:
		var y: float=LEVEL+6+k*9
		var half: float=(118.0-k*2.4)*(.72+.28*sin(age*1.1+k*1.9))
		var shift: float=sin(age*.8+k*2.3)*(3.0+k*.7)
		batch.rect(Rect2(round(x+shift-half),y,half*2.0,3),Color(.86,.9,1,.3-.009*k))
		if k%3==0: batch.rect(Rect2(round(x+shift-half*.5),y+4,half,2),Color(1,1,1,.2-.006*k))

## Somebody's figure upside down under the edge, in the frames the water has for him.
func _mirrored(body: Node2D,sprite: AnimatedSprite2D,frames: SpriteFrames) -> void:
	var strip: StringName=sprite.animation
	if frames==null or not frames.has_animation(strip): return
	var picture: Texture2D=frames.get_frame_texture(strip,mini(sprite.frame,frames.get_frame_count(strip)-1))
	if picture==null: return
	var above: float=LEVEL-(body.position.y+sprite.position.y)
	draw_set_transform(Vector2(body.position.x+sprite.position.x,LEVEL+4+above),0.0,Vector2(-1.0 if sprite.flip_h else 1.0,-1.0))
	var faint: float=.62*sprite.modulate.a*body.modulate.a*clampf(1.0-above/260.0,.25,1.0)
	for k in int(FRAME.y/SLICE):
		var y: float=k*SLICE
		# The further from the edge, the less the water holds still.
		var depth: float=(FRAME.y-y)/FRAME.y
		var sway: float=round(sin(age*2.1+y*.16)*2.4*depth)
		draw_texture_rect_region(picture,Rect2(CORNER+Vector2(sway,y),Vector2(FRAME.x,SLICE)),Rect2(0,y,FRAME.x,SLICE),Color(.72,.8,1,faint*(1.0-.45*depth)))
