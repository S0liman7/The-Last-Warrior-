class_name LifeArt
extends RefCounted
## The pictures of the small life (painted by tools/generate_life_art.gd) and which frame shows what.
## Every animal looks to the right in its picture and stands on the last row but one of its cell.
const PICTURES: Dictionary={"sparrow":preload("res://art/life/sparrow.png"),"crow":preload("res://art/life/crow.png"),"frog":preload("res://art/life/frog.png"),
	"hare":preload("res://art/life/hare.png"),"deer":preload("res://art/life/deer.png"),"tanuki":preload("res://art/life/tanuki.png"),"cat":preload("res://art/life/cat.png"),
	"monkey":preload("res://art/life/monkey.png"),"heron":preload("res://art/life/heron.png"),"koi":preload("res://art/life/koi.png"),"fox":preload("res://art/life/fox.png"),
	"rat":preload("res://art/life/rat.png"),"dragonfly":preload("res://art/life/dragonfly.png"),"butterfly":preload("res://art/life/butterfly.png"),"moth":preload("res://art/life/butterfly.png"),
	"crane":preload("res://art/life/crane.png"),"far_bird":preload("res://art/life/far_bird.png"),"foxfire":preload("res://art/life/foxfire.png")}
## How many frames each strip holds.
const FRAMES: Dictionary={"sparrow":6,"crow":6,"frog":3,"hare":4,"deer":5,"tanuki":4,"cat":5,"monkey":5,"heron":6,"koi":2,"fox":4,"rat":3,"dragonfly":2,
	"butterfly":3,"moth":3,"crane":3,"far_bird":3,"foxfire":3}
## What an animal does while nothing frightens it: [frame, how many seconds of `every` it takes,
## every how many seconds]. The first one whose time it is wins; otherwise frame 0.
const HABITS: Dictionary={"sparrow":[[2,.35,1.9],[1,.8,4.7]],"crow":[[1,.7,7.3],[2,.5,3.9]],"frog":[[1,.8,3.6]],"hare":[[1,1.4,4.4]],"deer":[[1,6.5,9.0]],
	"tanuki":[[1,1.2,4.8]],"cat":[[1,1.3,2.6]],"monkey":[[1,1.6,5.2],[2,1.4,3.7]],"heron":[[1,1.1,6.8]],"fox":[[1,1.5,5.4]],"rat":[]}
## The frame in which an animal has noticed him.
const ALERT: Dictionary={"deer":2,"tanuki":1,"cat":2,"monkey":2,"fox":0,"rat":0,"heron":2}
## The first frame of the run or of the flight, and how many there are.
const MOVING: Dictionary={"sparrow":[4,2],"crow":[3,3],"heron":[3,3],"deer":[3,2],"tanuki":[2,2],"cat":[3,2],"monkey":[3,2],"fox":[2,2],"rat":[1,2]}

static func cell(kind: String) -> Vector2:
	var picture: Texture2D=PICTURES[kind]
	return Vector2(picture.get_width()/float(FRAMES[kind]),picture.get_height())

## The frame of an animal at rest at this time (each has its own `phase`).
static func habit(kind: String,time: float) -> int:
	for deed: Array in HABITS.get(kind,[]):
		if fposmod(time,deed[2])<deed[1]: return deed[0]
	return 0

## The frame of a run or a flight, `beat` strokes in; wings go up, level, down, level.
static func moving(kind: String,beat: float) -> int:
	var strip: Array=MOVING[kind]
	if strip[1]==2: return strip[0]+int(beat*2.0)%2
	return strip[0]+[0,1,2,1][int(beat*4.0)%4]

## Paints one frame with its feet at `at`.
static func draw(canvas: CanvasItem,kind: String,frame: int,at: Vector2,facing: float=1.0,colour: Color=Color.WHITE) -> void:
	var size: Vector2=cell(kind)
	var corner: Vector2=(at-Vector2(floorf(size.x*.5),size.y-1.0)).round()
	canvas.draw_texture_rect_region(PICTURES[kind],Rect2(corner,Vector2(size.x*(1.0 if facing>=0 else -1.0),size.y)),Rect2(Vector2(frame*size.x,0),size),colour)
