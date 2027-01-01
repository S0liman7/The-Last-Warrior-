extends Node2D
## One picture of the story in its mount of old paper, with the little that moves in it: embers,
## petals, birds, the light of a lamp. The pictures are painted by tools/generate_story_art.gd (one dot
## is two pixels). Shown by the page before the journey, the ending (cutscene.gd) and the last page.
const ART: Dictionary={"night_before":preload("res://art/story/night_before.png"),"ember":preload("res://art/story/ember.png"),
	"letter":preload("res://art/story/letter.png"),"remember":preload("res://art/story/remember.png"),
	"dawn":preload("res://art/story/dawn.png"),"home":preload("res://art/story/home.png")}
const DEMON:=preload("res://art/story/demon.png")
const PETALS:=preload("res://art/story/petals.png")
const SEAL:=preload("res://art/story/seal.png")
const DOT: float=2.0
## The petal strip: how large one is (dots), and how many steps its fall has.
const PETAL: int=6
const PETAL_STEPS: int=6
## Old paper around the picture, and the line of ink between them (px).
const MOUNT: float=14.0
const INK_LINE: float=4.0
const PAPER:=Color("e9dcc0")
const INK:=Color("1d1612")
## How fast a picture appears (per second).
@export var appear: float=2.5
## The demon's fire goes out: from when to when, and how far its face rises meanwhile (s, px).
@export var demon_from: float=.8
@export var demon_until: float=7.0
@export var demon_rise: float=26.0
## Which picture, and where its upper left corner lies on the screen.
var id: String="night_before"
var corner:=Vector2.ZERO
var age: float=0.0

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	age+=delta
	queue_redraw()

## Turns to another picture, which appears anew.
func turn_to(next: String) -> void:
	id=next if ART.has(next) else "dawn"
	age=0.0
	queue_redraw()

func size() -> Vector2:
	return ART[id].get_size()*DOT

## Where a dot of the painting lies on the screen.
func spot(x: float,y: float) -> Vector2:
	return corner+(Vector2(x,y)*DOT).round()

func _draw() -> void:
	var fade: float=clampf(age*appear,0.0,1.0)
	var frame:=Rect2(corner,size())
	draw_rect(frame.grow(MOUNT),Color(PAPER,fade))
	draw_rect(frame.grow(INK_LINE),Color(INK,fade))
	draw_texture_rect(ART[id],frame,false,Color(1,1,1,fade))
	match id:
		"night_before": _night(fade)
		"ember": _ember(fade)
		"letter": _letter(fade)
		"remember": _petals(16,fade)
		"dawn": _dawn(fade)
		"home": _petals(12,fade)
	# The seal of whoever painted it.
	draw_texture_rect(SEAL,Rect2(frame.end-(SEAL.get_size()+Vector2(5,5))*DOT,SEAL.get_size()*DOT),false,Color(1,1,1,.92*fade))

## The lamp breathes, the castle behind the window burns, a moth cannot leave the light.
func _night(fade: float) -> void:
	var breath: float=.5+.5*sin(age*2.3)*sin(age*1.1+.6)
	SceneryArt.glow(self,spot(132,68),150.0+6.0*breath,Color(1,.78,.42,(.13+.05*breath)*fade))
	SceneryArt.glow(self,spot(223,54),44.0,Color(1,.36,.12,(.24+.12*sin(age*5.0)*sin(age*3.3))*fade))
	var moth: Vector2=spot(132+sin(age*1.9)*15.0+sin(age*5.3)*3.0,62+cos(age*2.6)*12.0)
	var open: float=2.0 if sin(age*26.0)>0.0 else 4.0
	draw_rect(Rect2(moth-Vector2(open,0),Vector2(open*2.0,2)),Color(.96,.88,.70,.85*fade))

## The keep burns, sparks rise, and the face of the demon thins out above the man it has left.
func _ember(fade: float) -> void:
	for fire: Array in [[262,60,.55],[338,92,.62],[286,92,.45],[252,124,.5],[372,140,.5],[24,142,.45],[100,144,.38],[214,144,.4]]:
		SceneryArt.glow(self,spot(fire[0],fire[1]-6),40.0,Color(1,.48,.16,(.24+.06*sin(age*5.0+fire[0]))*fade))
		SceneryArt.flame(self,spot(fire[0],fire[1]),fire[2],fire[0]*.13,age)
	var gone: float=smoothstep(demon_from,demon_until,age)
	var at: Vector2=spot(78,2)-Vector2(0,roundf(gone*demon_rise/DOT)*DOT)
	var cut: float=maxf(0.0,corner.y-at.y)/DOT
	draw_texture_rect_region(DEMON,Rect2(at+Vector2(0,cut*DOT),Vector2(DEMON.get_width(),DEMON.get_height()-cut)*DOT),Rect2(0,cut,DEMON.get_width(),DEMON.get_height()-cut),Color(1,1,1,lerpf(1.0,.10,gone)*fade))
	for k in 30:
		var rise: float=fposmod(age*(.10+.05*(k%3))+k*.137,1.0)
		var spark: Vector2=spot(fposmod(k*53.0+sin(age*.9+k)*8.0,376.0),196.0-rise*190.0)
		draw_rect(Rect2(spark,Vector2(2,2) if k%3 else Vector2(4,4)),Color(1,.62 if k%2 else .42,.20,(1.0-rise)*minf(1.0,rise*8.0)*fade))

## Light comes in from outside: dust hangs in it, and the last coals in the beams go out one by one.
func _letter(fade: float) -> void:
	SceneryArt.glow(self,spot(191,138),96.0,Color(1,.94,.74,(.16+.05*sin(age*1.6))*fade))
	for k in 18:
		var way: float=fposmod(age*.035+k*.131,1.0)
		var mote: Vector2=spot(112+fposmod(k*37.0+way*46.0,160.0),40+fposmod(k*23.0,96.0)+sin(age*.8+k)*4.0)
		draw_rect(Rect2(mote,Vector2(2,2)),Color(1,.95,.78,.5*sin(way*PI)*fade))
	for k in 9:
		var coal: Vector2=spot(104+k*7.0,26+k*2.1) if k<5 else spot(252+(k-5)*8.0,24+(k-5)*10.0)
		draw_rect(Rect2(coal,Vector2(2,2)),Color(1,.66,.26,maxf(0.0,sin(age*1.7+k*2.1))*.9*fade))

## Petals drift out of the crown of the tree and down to the left.
func _petals(count: int,fade: float) -> void:
	var wide: float=size().x/DOT
	var high: float=size().y/DOT
	for k in count:
		var fall: float=fposmod(age*(.055+.012*(k%4))+k*.173,1.0)
		var x: float=wide*(.98-.08*(k%5))-fall*wide*(.45+.05*(k%3))+sin(age*1.1+k*1.7)*6.0
		_petal(spot(x,high*(.10+.05*(k%4))+fall*high*.82),int(age*5.0+k*2.3),minf(1.0,sin(fall*PI)*3.0)*fade)

func _petal(at: Vector2,step: int,strength: float) -> void:
	draw_texture_rect_region(PETALS,Rect2(at.round(),Vector2.ONE*PETAL*DOT),Rect2(posmod(step,PETAL_STEPS)*PETAL,0,PETAL,PETAL),Color(1,1,1,strength))

## The sun grows warmer, the water glitters under it, and a flight of cranes crosses the sky.
func _dawn(fade: float) -> void:
	SceneryArt.glow(self,spot(262,104),150.0+10.0*minf(age,6.0),Color(1,.92,.66,minf(.30,.10+age*.03)*fade))
	for k in 16:
		var shine: float=sin(age*2.1+k*1.9)
		if shine<=0.0: continue
		var y: float=128.0+(k*7)%28
		var far: float=4.0+(y-126.0)*1.3
		draw_rect(Rect2(spot(262+sin(k*2.7)*far,y),Vector2(4+(k%3)*4,2)),Color(1,.93,.72,shine*.85*fade))
	for k in 5:
		var row: float=absf(k-2.0)
		var at: Vector2=spot(fposmod(60+age*7.0,430.0)-26.0-row*9.0,44+(k-2)*6.0+sin(age*.8+k)*1.5)
		if at.x<corner.x+8.0 or at.x>corner.x+size().x-20.0: continue
		_crane(at,sin(age*5.0+k*.9),Color("3a2a50",fade))

## A crane far away: a long neck, and wings that beat slowly.
func _crane(at: Vector2,beat: float,colour: Color) -> void:
	draw_rect(Rect2(at,Vector2(12,2)),colour)
	draw_rect(Rect2(at+Vector2(12,-2),Vector2(4,2)),colour)
	var lift: float=-2.0 if beat>.3 else 2.0 if beat<-.3 else 0.0
	draw_rect(Rect2(at+Vector2(4,lift),Vector2(6,2)),colour)
	if lift!=0.0: draw_rect(Rect2(at+Vector2(2,lift*2.0),Vector2(6,2)),colour)
