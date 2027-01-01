class_name KanjiArt
extends RefCounted
## Brush-stroke kanji drawn from stroke data, so region title cards and telegraphs never depend
## on a Japanese font being installed. Each character is a list of strokes; each stroke is a
## polyline in a 0..1 box (x right, y down). Free of autoload names so tests can load it.
const STROKES: Dictionary={
	"竹":[[Vector2(.30,.05),Vector2(.12,.30)],[Vector2(.18,.22),Vector2(.45,.22)],[Vector2(.33,.22),Vector2(.33,.95)],
		[Vector2(.72,.05),Vector2(.55,.30)],[Vector2(.60,.22),Vector2(.93,.22)],[Vector2(.78,.22),Vector2(.78,.95),Vector2(.69,.87)]],
	"林":[[Vector2(.05,.30),Vector2(.42,.30)],[Vector2(.24,.05),Vector2(.24,.95)],[Vector2(.24,.33),Vector2(.06,.70)],[Vector2(.28,.42),Vector2(.40,.56)],
		[Vector2(.50,.30),Vector2(.95,.30)],[Vector2(.72,.05),Vector2(.72,.95)],[Vector2(.71,.33),Vector2(.50,.80)],[Vector2(.74,.35),Vector2(.97,.82)]],
	"山":[[Vector2(.50,.08),Vector2(.50,.86)],[Vector2(.15,.36),Vector2(.15,.86),Vector2(.85,.86)],[Vector2(.85,.36),Vector2(.85,.92)]],
	"寺":[[Vector2(.25,.20),Vector2(.75,.20)],[Vector2(.50,.05),Vector2(.50,.42)],[Vector2(.12,.42),Vector2(.88,.42)],
		[Vector2(.10,.60),Vector2(.90,.60)],[Vector2(.65,.48),Vector2(.65,.97),Vector2(.55,.90)],[Vector2(.30,.70),Vector2(.40,.81)]],
	"灯":[[Vector2(.08,.30),Vector2(.13,.45)],[Vector2(.36,.25),Vector2(.30,.42)],[Vector2(.22,.10),Vector2(.22,.55),Vector2(.06,.92)],[Vector2(.23,.60),Vector2(.40,.90)],
		[Vector2(.50,.20),Vector2(.95,.20)],[Vector2(.74,.20),Vector2(.74,.95),Vector2(.64,.88)]],
	"沼":[[Vector2(.08,.12),Vector2(.16,.22)],[Vector2(.05,.40),Vector2(.14,.50)],[Vector2(.06,.92),Vector2(.18,.62)],
		[Vector2(.40,.12),Vector2(.90,.12),Vector2(.88,.45),Vector2(.80,.40)],[Vector2(.60,.12),Vector2(.42,.48)],
		[Vector2(.45,.55),Vector2(.45,.95)],[Vector2(.45,.55),Vector2(.88,.55),Vector2(.88,.95)],[Vector2(.45,.92),Vector2(.88,.92)]],
	"雪":[[Vector2(.15,.08),Vector2(.85,.08)],[Vector2(.12,.20),Vector2(.12,.45)],[Vector2(.12,.20),Vector2(.88,.20),Vector2(.88,.45)],[Vector2(.50,.08),Vector2(.50,.45)],
		[Vector2(.25,.28),Vector2(.34,.33)],[Vector2(.25,.38),Vector2(.34,.43)],[Vector2(.62,.28),Vector2(.72,.33)],[Vector2(.62,.38),Vector2(.72,.43)],
		[Vector2(.20,.56),Vector2(.82,.56),Vector2(.82,.95)],[Vector2(.25,.75),Vector2(.82,.75)],[Vector2(.18,.95),Vector2(.82,.95)]],
	"峠":[[Vector2(.18,.15),Vector2(.18,.80)],[Vector2(.04,.40),Vector2(.04,.80),Vector2(.32,.80)],[Vector2(.32,.40),Vector2(.32,.86)],
		[Vector2(.66,.05),Vector2(.66,.45)],[Vector2(.66,.25),Vector2(.86,.25)],[Vector2(.45,.45),Vector2(.95,.45)],
		[Vector2(.45,.58),Vector2(.95,.58)],[Vector2(.68,.58),Vector2(.68,.98)],[Vector2(.72,.70),Vector2(.83,.81)]],
	"炎":[[Vector2(.30,.12),Vector2(.34,.22)],[Vector2(.70,.10),Vector2(.65,.22)],[Vector2(.50,.02),Vector2(.50,.28),Vector2(.25,.48)],[Vector2(.52,.30),Vector2(.76,.46)],
		[Vector2(.22,.62),Vector2(.28,.74)],[Vector2(.78,.60),Vector2(.72,.74)],[Vector2(.50,.50),Vector2(.50,.75),Vector2(.12,.98)],[Vector2(.52,.78),Vector2(.90,.98)]],
	"城":[[Vector2(.04,.40),Vector2(.32,.40)],[Vector2(.18,.15),Vector2(.18,.82)],[Vector2(.02,.88),Vector2(.34,.76)],
		[Vector2(.42,.30),Vector2(.95,.30)],[Vector2(.50,.30),Vector2(.50,.62),Vector2(.40,.92)],[Vector2(.50,.50),Vector2(.64,.50),Vector2(.62,.72),Vector2(.56,.68)],
		[Vector2(.66,.05),Vector2(.74,.55),Vector2(.96,.94),Vector2(.98,.80)],[Vector2(.80,.10),Vector2(.86,.18)],[Vector2(.92,.42),Vector2(.70,.80)]],
	"浪":[[Vector2(.08,.12),Vector2(.16,.22)],[Vector2(.05,.40),Vector2(.14,.50)],[Vector2(.06,.92),Vector2(.18,.62)],
		[Vector2(.60,.02),Vector2(.64,.10)],[Vector2(.38,.15),Vector2(.38,.58)],[Vector2(.38,.15),Vector2(.86,.15),Vector2(.86,.50)],[Vector2(.38,.33),Vector2(.86,.33)],[Vector2(.38,.50),Vector2(.86,.50)],
		[Vector2(.38,.58),Vector2(.38,.95),Vector2(.55,.85)],[Vector2(.55,.60),Vector2(.95,.98)],[Vector2(.86,.55),Vector2(.70,.68)]],
	"人":[[Vector2(.50,.05),Vector2(.45,.45),Vector2(.08,.95)],[Vector2(.50,.40),Vector2(.95,.95)]],
	"旅":[[Vector2(.22,.03),Vector2(.27,.13)],[Vector2(.04,.22),Vector2(.46,.22)],[Vector2(.20,.22),Vector2(.18,.60),Vector2(.05,.95)],[Vector2(.19,.45),Vector2(.40,.45),Vector2(.38,.86),Vector2(.28,.80)],
		[Vector2(.64,.04),Vector2(.50,.30)],[Vector2(.58,.18),Vector2(.95,.18)],[Vector2(.92,.32),Vector2(.56,.42)],[Vector2(.60,.42),Vector2(.60,.95),Vector2(.72,.86)],[Vector2(.76,.38),Vector2(.80,.66),Vector2(.97,.95)],[Vector2(.94,.50),Vector2(.80,.62)]],
	"鬼":[[Vector2(.46,.02),Vector2(.38,.14)],[Vector2(.20,.16),Vector2(.20,.56)],[Vector2(.20,.16),Vector2(.78,.16),Vector2(.78,.56)],[Vector2(.20,.36),Vector2(.78,.36)],[Vector2(.20,.56),Vector2(.78,.56)],[Vector2(.49,.16),Vector2(.49,.56)],
		[Vector2(.34,.58),Vector2(.28,.80),Vector2(.06,.96)],[Vector2(.52,.58),Vector2(.52,.92),Vector2(.94,.92),Vector2(.94,.80)],[Vector2(.74,.62),Vector2(.64,.78),Vector2(.82,.78)],[Vector2(.78,.70),Vector2(.86,.82)]],
	"影":[[Vector2(.10,.05),Vector2(.10,.32)],[Vector2(.10,.05),Vector2(.54,.05),Vector2(.54,.32)],[Vector2(.10,.18),Vector2(.54,.18)],[Vector2(.10,.32),Vector2(.54,.32)],[Vector2(.32,.35),Vector2(.32,.44)],[Vector2(.03,.45),Vector2(.61,.45)],
		[Vector2(.16,.54),Vector2(.16,.70)],[Vector2(.16,.54),Vector2(.49,.54),Vector2(.49,.70)],[Vector2(.16,.70),Vector2(.49,.70)],[Vector2(.33,.70),Vector2(.33,.96),Vector2(.24,.90)],[Vector2(.16,.78),Vector2(.05,.92)],[Vector2(.47,.78),Vector2(.58,.90)],
		[Vector2(.92,.05),Vector2(.68,.28)],[Vector2(.95,.33),Vector2(.68,.58)],[Vector2(.98,.62),Vector2(.64,.95)]],
	"喝":[[Vector2(.04,.30),Vector2(.04,.70)],[Vector2(.04,.30),Vector2(.31,.30),Vector2(.31,.70)],[Vector2(.04,.64),Vector2(.31,.64)],
		[Vector2(.50,.03),Vector2(.50,.40)],[Vector2(.50,.03),Vector2(.88,.03),Vector2(.88,.40)],[Vector2(.50,.21),Vector2(.88,.21)],[Vector2(.50,.39),Vector2(.88,.39)],
		[Vector2(.58,.42),Vector2(.52,.55),Vector2(.40,.68)],[Vector2(.52,.54),Vector2(.95,.54),Vector2(.93,.90),Vector2(.80,.97)],[Vector2(.68,.60),Vector2(.62,.72),Vector2(.52,.80)],[Vector2(.66,.68),Vector2(.78,.78)],
		[Vector2(.45,.72),Vector2(.45,.90),Vector2(.78,.90)]],
	"斬":[[Vector2(.04,.12),Vector2(.46,.12)],[Vector2(.08,.25),Vector2(.08,.62)],[Vector2(.08,.25),Vector2(.42,.25),Vector2(.42,.62)],[Vector2(.08,.43),Vector2(.42,.43)],[Vector2(.08,.62),Vector2(.42,.62)],
		[Vector2(.02,.78),Vector2(.48,.78)],[Vector2(.25,.02),Vector2(.25,.98)],
		[Vector2(.92,.08),Vector2(.60,.25)],[Vector2(.60,.25),Vector2(.60,.60),Vector2(.52,.95)],[Vector2(.60,.45),Vector2(.98,.45)],[Vector2(.82,.45),Vector2(.82,.98)]]}

## The kanji pair used on each region's title card, by region index.
const REGION_KANJI: Array[String]=["竹林","山寺","灯沼","雪峠","炎城"]

static func has(character: String) -> bool:
	return STROKES.has(character)

## Draws one character into a square of side `size` whose top-left is `at`.
## `reveal` from 0 to 1 draws the strokes in order, the last one partly, like a brush at work.
static func draw_char(canvas: CanvasItem,character: String,at: Vector2,size: float,color: Color,width: float,reveal: float=1.0) -> void:
	var strokes: Array=STROKES.get(character,[])
	if strokes.is_empty(): return
	var shown: float=clampf(reveal,0.0,1.0)*strokes.size()
	for index in strokes.size():
		var portion: float=clampf(shown-index,0.0,1.0)
		if portion<=0.0: break
		var points: Array=strokes[index]
		var path:=PackedVector2Array()
		for p: Vector2 in points: path.append(at+p*size)
		_brush(canvas,path,portion,color,width)

## Draws a string of characters left to right, each in its own square with a small gap.
static func draw_text(canvas: CanvasItem,text: String,at: Vector2,size: float,color: Color,width: float,reveal: float=1.0) -> void:
	var count: int=text.length()
	for index in count:
		var local: float=clampf(reveal*count-index,0.0,1.0)
		draw_char(canvas,text[index],at+Vector2(index*size*1.12,0),size,color,width,local)

static func _brush(canvas: CanvasItem,path: PackedVector2Array,portion: float,color: Color,width: float) -> void:
	# Total length, then walk it up to `portion`; the brush is thicker at the start of a stroke.
	var total: float=0.0
	for i in range(1,path.size()): total+=path[i-1].distance_to(path[i])
	var budget: float=total*portion
	var travelled: float=0.0
	for i in range(1,path.size()):
		var a: Vector2=path[i-1]
		var b: Vector2=path[i]
		var segment: float=a.distance_to(b)
		if segment<=0.0: continue
		var end: Vector2=b if travelled+segment<=budget else a.lerp(b,(budget-travelled)/segment)
		var start_w: float=width*lerpf(1.25,.8,travelled/maxf(total,.001))
		canvas.draw_line(a,end,color,start_w)
		canvas.draw_circle(a,start_w*.5,color)
		canvas.draw_circle(end,start_w*.42,color)
		travelled+=segment
		if travelled>=budget: break
