extends Node2D
## The card that opens when the ronin learns a skill: its icon, its name, the buttons that use it,
## and what it does. Play never stops for it, and the Skills page keeps it all for later.
const LIFE: float=7.0
const CARD:=Vector2(664,112)
var skill: String=""
var left: float=0.0
var age: float=0.0
var paper:=StyleBoxFlat.new()

func _ready() -> void:
	visible=false
	paper.bg_color=Color(.05,.06,.09,.95)
	paper.border_color=Color("e9bd80",.75)
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(6)

func show_skill(id: String) -> void:
	skill=id
	left=LIFE
	age=0.0
	visible=true
	queue_redraw()

func hide_card() -> void:
	left=0.0
	visible=false

func _process(delta: float) -> void:
	if not visible or get_tree().paused: return
	left-=delta
	age+=delta
	if left<=0: visible=false
	queue_redraw()

func _draw() -> void:
	var info: Dictionary=RoninSkills.info(skill)
	if info.is_empty(): return
	var font: Font=ThemeDB.fallback_font
	var opened: float=1.0-pow(1.0-clampf(age/.28,0.0,1.0),3.0)
	var alpha: float=minf(opened,minf(1.0,left*2.0))
	draw_set_transform(Vector2(0,-18.0*(1.0-opened)))
	modulate.a=alpha
	draw_style_box(paper,Rect2(Vector2.ZERO,CARD))
	# The icon lights up as he remembers.
	var gold:=Color("ffd98a")
	var glow: float=.5+.5*sin(age*4.0)
	draw_rect(Rect2(18,20,72,72),Color("12161f"))
	draw_rect(Rect2(19,21,70,70),Color(gold,.08+.07*glow))
	draw_rect(Rect2(18,20,72,72),Color(gold,.8),false,1.5)
	RoninSkills.draw_icon(self,skill,Vector2(54,56),44,gold.lerp(Color.WHITE,.35*glow))
	var from_stone: bool=RoninSkills.from_stone(skill)
	draw_string(font,Vector2(110,28),("AN OLD LESSON RETURNS" if from_stone else "A GUARDIAN'S GIFT")+"   "+str(info.word),HORIZONTAL_ALIGNMENT_LEFT,CARD.x-126,12,Color("8edbca"))
	var title: String=info.name
	draw_string(font,Vector2(110,60),title,HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("dee7e3"))
	KeyLine.draw(self,font,Vector2(110+font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+20,51),info.keys,16,Color("e9bd80"))
	draw_multiline_string(font,Vector2(110,82),info.text,HORIZONTAL_ALIGNMENT_LEFT,CARD.x-126,14,2,Color("9dafba").lightened(.15))
	draw_set_transform(Vector2.ZERO)
