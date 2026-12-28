extends SceneTree
# Use --write-movie .local/comparison.avi --fixed-fps 60 and the default Godot audio mixer.
var arena
var t=0
func _initialize():
	call_deferred("setup")

func setup():
	var lab=load("res://main.tscn").instantiate()
	root.add_child(lab)
	lab.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1280,768)
	lab.start_fight()
	arena=lab.arena
	arena.set_physics_process(false)
	arena.sound.style=0

func _physics_process(_delta):
	if not arena: return false
	var offset=t%100
	if offset==0:
		arena.activate("reset")
		arena.activate("audio"+str(t/100))
	if offset in [7,49]: arena.activate("punch")
	arena.step()
	arena.refresh()
	t+=1
	return t>=300
