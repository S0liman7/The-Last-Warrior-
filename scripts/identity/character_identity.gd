class_name CharacterIdentity
extends Resource
## How one character looks and fights on screen. One resource per character in res://identity/:
## the Old Ronin, his unlockable looks, the five guardians, the five mini-bosses, the one behind the
## mirror and the ten of the night parade.
## Every value is an exported variable, so a look can be retuned in the Inspector without code.
##
## Shared rules every identity follows: pixel art with a 1 px dark outline, a palette of 4-6 key
## colours (shades are derived from them), light from the top-left, and one signature colour that
## marks the character's slash trails, hit sparks and health bar.
@export var id: String=""
@export var display_name: String=""

@export_group("Palette")
## The 4-6 key colours the character is drawn from. Shades and highlights are derived from these.
@export var palette: PackedColorArray=PackedColorArray()
## Names of the palette entries, in the same order. A figure script with a colour member of the
## same name in capitals (SUIT, SASH...) takes that colour.
@export var palette_names: PackedStringArray=PackedStringArray()
## The 1 px outline around every sprite or figure.
@export var outline: Color=Color("0d0b10")

@export_group("Combat colours")
## The character's own colour: slash trails, hit sparks and the health bar.
@export var signature: Color=Color("d8283c")
## Slash arcs and blade trails.
@export var slash: Color=Color("e0313f")
## Sparks thrown where its blows land.
@export var spark: Color=Color("ff8a94")
## Its signature effect: smoke, dust, snow, ghost-fire, flames.
@export var vfx: Color=Color("ffffff")
## Tint of the afterimages left by its fast moves.
@export var afterimage: Color=Color(.62,.8,1.0)
## The glowing edge of the dissolve when it falls.
@export var dissolve_edge: Color=Color("ffd2a0")
## Later phases may change the signature (Lord Kurogane: gold, then flames, then demon red).
@export var phase_signatures: PackedColorArray=PackedColorArray()

@export_group("Health bar and name card")
## The frame drawn around its health bar (ui/health_frame.gd draws each style).
@export_enum("ronin","smoke","iron","lantern","ice","gold","web","feather","river","wind","wheel","mirror",
	"kettle","fox","thunder","centipede","tide","inn","stone","moon","bones","parade") var frame_style: String="ronin"
## The ink band behind the name card.
@export var card_band: Color=Color(.02,.02,.04)
## The name itself.
@export var card_name: Color=Color("f4ead8")
## The brush stroke under the name and the band's edge lines.
@export var card_stroke: Color=Color(.78,.14,.12)
## The epithet under the name.
@export var card_title: Color=Color("f2ce91")

@export_group("Personality")
## The pose held while the name card is shown.
@export var intro_pose: String=""
## The taunt played when one of its blows lands on the ronin, or when he falls.
@export var taunt: String=""
@export var taunt_seconds: float=1.1
## Short description of how it fights, for the docs and the gallery.
@export_multiline var fighting_style: String=""

@export_group("Skin")
## Sprite frames of this look (the Old Ronin and his skins).
@export_file("*.tres") var frames_path: String=""
## Art options read by tools/generate_ronin.gd, e.g. {"beard": false, "eye": Color(...)}.
@export var art_options: Dictionary={}
## How a locked skin is earned, shown in the pause menu.
@export var unlock_hint: String=""

## A palette colour by name, or the fallback when the identity has none of that name.
func colour(name: String,fallback: Color=Color.MAGENTA) -> Color:
	var index: int=palette_names.find(name)
	return palette[index] if index>=0 and index<palette.size() else fallback

## The signature for a phase index (0 = first phase).
func signature_for_phase(phase: int) -> Color:
	if phase_signatures.is_empty(): return signature
	return phase_signatures[clampi(phase,0,phase_signatures.size()-1)]

## The identity saved as res://identity/<id>.tres, or null.
static func find(identity_id: String) -> CharacterIdentity:
	var path: String="res://identity/%s.tres" % identity_id
	return load(path) as CharacterIdentity if ResourceLoader.exists(path) else null
