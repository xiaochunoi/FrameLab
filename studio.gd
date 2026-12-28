extends RefCounted
const Idle=preload("res://idle_study.gd")
const Library=preload("res://study_menu.gd")
var book=preload("res://battle/move_book.gd").new()
var move_view=preload("res://move_study.gd").new(book)
# Final gameplay picks, indexed by the original A–D sheet IDs.
const CURRENT={"idle":1,"turn":2,"crouch":2,"rise":2,
	"run":1,"brake":2,"dash":1,"retreat":2,"pivot":2,
	"jump_up":1,"jump_fwd":1,"jump_back":1,"fall":1,"land":1}
var idle=Idle.new()
const Pose=preload("res://pose_data.gd")
const Motion=preload("res://motion_data.gd")
const Air=preload("res://air_data.gd")
const AirStudy=preload("res://air_study.gd")
var poses={"turn":Idle.new("turn"),"crouch":Idle.new("crouch"),"rise":Idle.new("rise")}
var air_launch=0

func _init():
	idle.pick=CURRENT.idle
	for id in Air.IDS: poses[id]=AirStudy.new(id)
	for id in Motion.IDS: poses[id]=Idle.new(id)
	for id in poses: poses[id].pick=CURRENT[id]

func choice(id): return CURRENT[id]

func sheet_page():
	if page=="moves": return move_view
	return idle if page=="idle" else poses[page]

var walk=preload("res://walk_study.gd").new()
var menu=Library.new()
var page=""
var scenery
const applied=CURRENT.idle

func load_choice():
	book.load_choice()
	walk.load_art()
	idle.load_art()

func prepare(u):
	idle.load_art()
	for id in Pose.IDS: poses[id].load_art()
	if scenery: return
	var view=SubViewport.new()
	view.size=Vector2i(960,540)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	u.add_child(view)
	var backdrop=preload("res://battle/scenery.gd").new()
	backdrop.scale=Vector2(2,2)
	view.add_child(backdrop)
	scenery=view.get_texture()

func open(u,id):
	var practice=(page in Motion.IDS or page in Air.IDS) and id=="tab_live"
	var air_practice=page in Air.IDS and id=="tab_live"
	walk.release_keys()
	if u.arena and u.arena.active:
		if u.arena.links.active: u.arena.links.leave(u.arena)
		u.arena.close()
	u.buttons.clear()
	u.dragging=false
	u.detail=""
	u.hovered=""
	u.mouse_default_cursor_shape=Control.CURSOR_ARROW
	u.queue_redraw()
	if id in ["menu","idle","walk","moves"] or poses.has(id):
		prepare(u)
		u.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		page=id
		if id=="moves":
			move_view.select(u,book.selected)
			return
		if poses.has(id):
			poses[id].load_art()
			if id in Air.IDS:
				for key in Air.IDS: poses[key].load_art()
				if Air.IDS.find(id)<3: air_launch=Air.IDS.find(id)
				poses[id].launch=air_launch
				menu.cursor=Library.AIR[Air.IDS.find(id)]
			elif id in Motion.IDS: menu.cursor=Library.MOVEMENT[Motion.IDS.find(id)]
			else: menu.cursor=Library.POSTURE[Pose.IDS.find(id)]
			u.get_window().title="潮汐对决 · "+poses[id].title
			return
		if id=="idle": menu.cursor=0
		if id=="walk":
			menu.cursor=20
			walk.load_art()
		u.get_window().title="潮汐对决 · "+{"menu":"动作研究总菜单","idle":"战斗待机","walk":"前进与后退"}[id]
		return
	page=""
	u.get_window().title="潮汐对决 · 序列帧研究室"
	u.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if id=="editor": return
	var g=u.arena
	if g:
		g.layout=""
		g.panel="settings"
		g.touring=false
		g.repeat=false
		g.push.enabled=false
		g.pinned=true
		g.behavior=0
		g.armor=false
		g.spacing=1
		g.speed=3
		g.acc=0.0
	u.start_fight()
	g=u.arena
	g.training=id=="trial"
	if g.training:
		u.get_window().title="潮汐对决 · 试招"
		return
	g.links.wide_start=practice
	g.links.air_start=air_practice
	if id=="fight": return
	if id=="recovery_grid":
		g.activate("row3")
		g.activate("recoil4")
	if id in ["compare","trio","effects","recovery_grid","recoil_grid","push_distance","push_speed"]:
		g.activate("rate2")
	g.activate(id)
	if id=="tab_force": g.activate("repeat")

func update(u,dt):
	if page=="menu":
		if menu.advance(dt): u.queue_redraw()
	elif page=="walk":
		if walk.advance(dt): u.queue_redraw()
	elif sheet_page().advance(dt): u.queue_redraw()

func paint(u):
	if page=="menu": menu.draw(u,self)
	elif page=="walk": walk.draw(u,self)
	else: sheet_page().draw(u,self)

func keyboard(u,e):
	if page=="walk" and e is InputEventKey and e.keycode in [KEY_A,KEY_D]:
		if not e.echo: walk.hold(e.keycode,e.pressed)
		u.queue_redraw()
		return
	if not e is InputEventKey or not e.pressed: return
	if e.echo and not e.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_N]: return
	if page=="menu": menu.keyboard(u,self,e.keycode)
	elif page=="walk": walk.keyboard(u,self,e.keycode)
	else: sheet_page().keyboard(u,self,e.keycode)
	u.queue_redraw()

func click(u,id):
	if id=="menu": open(u,id)
	elif page=="menu": menu.click(u,self,id)
	elif page in ["idle","moves"] or poses.has(page): sheet_page().command(u,self,id)
	elif page=="walk": walk.command(u,self,id)
	u.queue_redraw()
