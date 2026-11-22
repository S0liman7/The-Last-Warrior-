class_name StateMachine
extends Node
## Node-per-state machine. Each child is a PlayerState; exactly one is current. States ask for
## transitions with change(); the owner calls physics_update() once per physics frame.
signal changed(from: String,to: String)
var current: PlayerState
var state_name: String=""
var states: Dictionary={}

func setup(player: Node) -> void:
	for child in get_children():
		if child is PlayerState:
			states[String(child.name)]=child
			child.player=player
			child.machine=self

func change(name: String,data: Dictionary={}) -> void:
	var next: PlayerState=states.get(name)
	if next==null:
		push_error("Unknown player state: "+name)
		return
	var previous: String=state_name
	if current!=null: current.exit()
	current=next
	state_name=name
	current.elapsed=0.0
	current.enter(previous,data)
	changed.emit(previous,name)

func physics_update(delta: float) -> void:
	if current!=null:
		current.elapsed+=delta
		current.physics_update(delta)

func is_in(name: String) -> bool:
	return state_name==name

func get_state(name: String) -> PlayerState:
	return states.get(name)
