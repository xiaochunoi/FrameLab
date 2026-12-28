extends SceneTree
## Godot --headless --path . --script res://tools/pack_motion_v2.gd -- S:/Temp/sheets.json
## JSON object (or array of objects). All paths are absolute or res:// paths.
## {"input":"S:/Temp/source.png","cols":4,"rows":2,"preview":"S:/Temp/index.png",
##  "report":"S:/Temp/bounds.json","strips":[{"output":"res://art/motion_v2/idle.png",
##  "preview":"S:/Temp/idle.png","height":224,
##  "frames":[0,1,{"i":2,"anchor":0.62,"height":221,"dx":1,"dy":0,"flip":false},3,2,1]}]}
## Omit strips to inspect. Omit frames for row-major order. A "box":[x,y,w,h] on a
## frame, or "boxes":{"2":[...]} on a sheet, overrides automatic extraction.
## Anchor is a fraction of the unflipped visible width, measured from the left.
## A positive dy lowers the feet. The packing pass never clips or stretches a pose.

const CELL := Vector2i(384,288)
const PIVOT := Vector2i(192,264)
const GRID := Color("47617a")
const GUIDE := Color("65e8cd")
const DIGITS := ["111101101101111","010110010010111","111001111100111",
	"111001111001111","101101111001001","111100111001111","111100111101111",
	"111001010010010","111101111101111","111101111001111"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var ok := not args.is_empty()
	if not ok: printerr("Expected a JSON configuration after --")
	for path in args:
		var config := JSON.new()
		if config.parse(FileAccess.get_file_as_string(path).trim_prefix("\uFEFF")) != OK:
			printerr(path, " line ",config.get_error_line(),": ",config.get_error_message())
			ok=false
			continue
		for job in (config.data if config.data is Array else [config.data]):
			if not job is Dictionary or not job.has_all(["input","cols","rows"]) or not pack(job):
				printerr("Failed to pack ",path)
				ok=false
	quit(0 if ok else 1)

func prepare(path:String) -> bool:
	var directory := ProjectSettings.globalize_path(path).get_base_dir()
	return path!="" and DirAccess.make_dir_recursive_absolute(directory)==OK

func save(im:Image,path:String) -> bool:
	if prepare(path) and im.save_png(path)==OK: return true
	printerr("Cannot write ",path)
	return false

func box_array(r:Rect2i) -> Array:
	return [r.position.x,r.position.y,r.size.x,r.size.y]

# Label the entire sheet, not N idealized rectangles. A tail can extend into an
# adjacent cell's bounding box even when the two silhouettes never touch.
func silhouettes(im:Image,cols:int,rows:int,threshold:int) -> Array:
	var w := im.get_width()
	var h := im.get_height()
	var pitch := w+2
	var src := im.get_data()
	var labels := PackedInt32Array()
	labels.resize(pitch*(h+2))
	var opaque := 0
	for y in h:
		var line := (y+1)*pitch+1
		var pixel := 4*y*w+3
		for x in w:
			if src[pixel]>=threshold:
				labels[line+x]=-1
				opaque+=1
			pixel+=4
	if opaque==0 or opaque>=0.99*w*h: return []
	var offsets := PackedInt32Array([-pitch-1,-pitch,-pitch+1,-1,1,pitch-1,pitch,pitch+1])
	var stack := PackedInt32Array()
	stack.resize(opaque)
	var parts := []
	var id := 0
	for start in labels.size():
		if labels[start]!=-1: continue
		id+=1
		var left := w
		var right := 0
		var top := h
		var bottom := 0
		var count := 0
		var n := 1
		stack[0]=start
		labels[start]=id
		while n>0:
			n-=1
			var p := stack[n]
			var x := p%pitch-1
			var y := p/pitch-1
			left=mini(left,x)
			top=mini(top,y)
			right=maxi(right,x+1)
			bottom=maxi(bottom,y+1)
			count+=1
			for offset in offsets:
				var next:int=p+offset
				if labels[next]==-1:
					stack[n]=next
					labels[next]=id
					n+=1
		if count>=8:
			parts.append({"ids":[id],"area":count,"box":Rect2i(left,top,right-left,bottom-top)})
	var total := rows*cols
	parts.sort_custom(func(a,b):return a.area>b.area)
	var cell := Vector2(float(w)/cols,float(h)/rows)
	if parts.size()<total or parts[total-1].area<cell.x*cell.y*0.022:
		printerr("Expected ",total," separate figures, found these component bounds:")
		for part in parts.slice(0,total): printerr(part.box)
		return []
	var bodies := parts.slice(0,total)
	bodies.sort_custom(func(a,b):return a.box.get_center().y<b.box.get_center().y)
	var ordered := []
	for row in rows:
		var line := bodies.slice(row*cols,(row+1)*cols)
		line.sort_custom(func(a,b):return a.box.get_center().x<b.box.get_center().x)
		ordered.append_array(line)
	# Attach detached accessory pixels only to the nearest actual body, not
	# every cell touched by their rectangle. Ignore isolated dust and noise.
	var radius := maxi(3,roundi(minf(cell.x,cell.y)*0.04))
	for fragment in parts.slice(total):
		if fragment.area<maxi(12,roundi(cell.x*cell.y*0.00018)): continue
		var near := -1
		var best := INF
		var region:Rect2i=fragment.box.grow(radius).intersection(Rect2i(0,0,w,h))
		var center:Vector2i=fragment.box.get_center()
		for k in total:
			if not region.intersects(ordered[k].box): continue
			for y in range(region.position.y,region.end.y):
				for x in range(region.position.x,region.end.x):
					if labels[(y+1)*pitch+x+1]!=ordered[k].ids[0]: continue
					var distance := center.distance_squared_to(Vector2i(x,y))
					if distance<best:
						best=distance
						near=k
		if near>=0:
			ordered[near].ids.append(fragment.ids[0])
			ordered[near].box=ordered[near].box.merge(fragment.box)
	var cuts := []
	for body in ordered:
		var area:Rect2i=body.box
		var sprite := im.get_region(area)
		var bits := sprite.get_data()
		for y in area.size.y:
			var line := (y+area.position.y+1)*pitch+area.position.x+1
			for x in area.size.x:
				if labels[line+x] not in body.ids:
					bits[4*(y*area.size.x+x)+3]=0
		sprite.set_data(area.size.x,area.size.y,false,Image.FORMAT_RGBA8,bits)
		cuts.append({"image":sprite,"box":area})
	return cuts

func custom_crop(im:Image,box:Array,threshold:int) -> Dictionary:
	if box.size()!=4: return {}
	var region := Rect2i(int(box[0]),int(box[1]),int(box[2]),int(box[3]))
	if not region.has_area() or not Rect2i(Vector2i.ZERO,im.get_size()).encloses(region): return {}
	var found := silhouettes(im.get_region(region),1,1,threshold)
	if found.is_empty(): return {}
	var r:Rect2i=found[0].box
	r.position+=region.position
	found[0].box=r
	return found[0]

func measure(cut:Dictionary) -> Dictionary:
	var im:Image=cut.image
	var w := im.get_width()
	var h := im.get_height()
	var feet := []
	var first := -1
	for x in w+1:
		var visible := false
		if x<w:
			for y in range(h-maxi(1,roundi(h*0.055)),h):
				if im.get_pixel(x,y).a>0.4:
					visible=true
					break
		if visible and first<0: first=x
		if not visible and first>=0:
			feet.append([first,x])
			first=-1
	var anchor := 0.5
	if not feet.is_empty(): anchor=float(feet.front()[0]+feet.back()[1])/(2*w)
	return {"bounds":box_array(cut.box),"anchor":snappedf(anchor,0.0001),"feet":feet}

func index_tag(view:Image,pos:Vector2i,index:int) -> void:
	var label := str(index)
	var size := Vector2i(12*label.length()+5,21)
	pos=pos.clamp(Vector2i.ZERO,view.get_size()-size)
	view.fill_rect(Rect2i(pos,size),Color("0d1e33"))
	for digit in label:
		var bits:String=DIGITS[int(digit)]
		for p in 15:
			if bits[p]=="1":
				view.fill_rect(Rect2i(pos+Vector2i(4+p%3*3,3+p/3*3),Vector2i(3,3)),GUIDE)
		pos.x+=12

func outline(view:Image,r:Rect2i) -> void:
	view.fill_rect(Rect2i(r.position,Vector2i(r.size.x,1)),GUIDE)
	view.fill_rect(Rect2i(r.position,Vector2i(1,r.size.y)),GUIDE)
	view.fill_rect(Rect2i(r.position.x,r.end.y-1,r.size.x,1),GUIDE)
	view.fill_rect(Rect2i(r.end.x-1,r.position.y,1,r.size.y),GUIDE)

func pack(job:Dictionary) -> bool:
	var cols := int(job.cols)
	var rows := int(job.rows)
	if cols<1 or rows<1: return false
	var threshold := clampi(int(job.get("threshold",80)),1,255)
	var im := Image.load_from_file(job.input)
	if not im or im.is_empty(): return false
	im.convert(Image.FORMAT_RGBA8)
	print("Sheet ",job.input," ",im.get_size())
	var boxes:Dictionary=job.get("boxes",{})
	var cuts := []
	if boxes.size()==rows*cols: cuts.resize(rows*cols)
	else: cuts=silhouettes(im,cols,rows,threshold)
	if cuts.is_empty():
		printerr("Check sheet alpha and grid. For touching figures supply a box per cell.")
		return false
	var report := {"input":job.input,"cols":cols,"rows":rows,"cells":[],"strips":[]}
	var preview:Image
	if job.has("preview"):
		preview=Image.create(im.get_width(),im.get_height(),false,Image.FORMAT_RGBA8)
		preview.fill(Color("1c2b41"))
		preview.blend_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i.ZERO)
	for i in cuts.size():
		if boxes.has(str(i)): cuts[i]=custom_crop(im,boxes[str(i)],threshold)
		if not cuts[i] or cuts[i].is_empty():
			printerr("Empty source cell ",i)
			return false
		var r:Rect2i=cuts[i].box
		var measurement := measure(cuts[i])
		measurement.i=i
		report.cells.append(measurement)
		print("  #",i," ",r," anchor ",measurement.anchor," soles ",measurement.feet)
		if preview:
			outline(preview,r)
			index_tag(preview,r.position,i)
	if preview and not save(preview,job.preview): return false
	var ok := true
	for strip in job.get("strips",[]):
		var placements := build(im,cuts,strip,threshold)
		if placements.is_empty():
			ok=false
			continue
		report.strips.append({"output":strip.get("output",""),"frames":placements})
	if job.has("report"):
		if not prepare(job.report): return false
		var file := FileAccess.open(job.report,FileAccess.WRITE)
		if not file: return false
		file.store_string(JSON.stringify(report,"\t"))
		file.close()
	return ok

# Match the established art pipeline. Premultiply before resampling so the
# hidden RGB of transparent pixels cannot darken the hair or wash out boots.
func resize_pose(source:Image,h:int,nearest:bool) -> Image:
	var im:Image=source.duplicate()
	var w := maxi(1,roundi(float(im.get_width())*h/im.get_height()))
	if w>CELL.x or h>=CELL.y or h<=0: return null
	im.premultiply_alpha()
	im.resize(w,h,Image.INTERPOLATE_NEAREST if nearest else Image.INTERPOLATE_LANCZOS)
	for y in h:
		for x in w:
			var c := im.get_pixel(x,y)
			if c.a<0.42: c=Color.TRANSPARENT
			else: c=Color(c.r/c.a,c.g/c.a,c.b/c.a,1.0)
			im.set_pixel(x,y,c)
	var used := im.get_used_rect()
	if not used.has_area(): return null
	return im.get_region(used)

func build(im:Image,cuts:Array,strip:Dictionary,threshold:int) -> Array:
	var frames:Array=strip.get("frames",range(cuts.size()))
	if frames.is_empty() or frames.size()>42: return []
	var atlas := Image.create(CELL.x*frames.size(),CELL.y,false,Image.FORMAT_RGBA8)
	var cols := mini(4,frames.size())
	var view:Image
	if strip.has("preview"):
		view=Image.create(CELL.x*cols,CELL.y*ceili(float(frames.size())/cols),false,Image.FORMAT_RGBA8)
		view.fill(Color("1c2b41"))
	var placements := []
	for j in frames.size():
		var f:Dictionary=frames[j] if frames[j] is Dictionary else {"i":frames[j]}
		var i := int(f.get("i",-1))
		if i<0 or i>=cuts.size():
			printerr("Invalid source index ",i)
			return []
		var cut:Dictionary=custom_crop(im,f.box,threshold) if f.has("box") else cuts[i]
		if cut.is_empty(): return []
		var h := roundi(f.get("height",strip.get("height",224)))
		var pose := resize_pose(cut.image,h,strip.get("nearest",false))
		if not pose:
			printerr("Pose ",i," cannot fit at height ",h)
			return []
		var anchor := float(f.get("anchor",strip.get("anchor",measure(cut).anchor)))
		if f.get("flip",strip.get("flip",false)):
			pose.flip_x()
			anchor=1.0-anchor
		var shift := Vector2i(roundi(f.get("dx",strip.get("dx",0))),roundi(f.get("dy",strip.get("dy",0))))
		var origin := PIVOT+shift-Vector2i(roundi(pose.get_width()*anchor),pose.get_height())
		var placed := Rect2i(origin,pose.get_size())
		if not Rect2i(Vector2i.ZERO,CELL).grow(-1).encloses(placed):
			printerr("Frame ",j," from #",i," outside cell ",placed,". Adjust anchor, dx/dy or height.")
			return []
		var source := Rect2i(Vector2i.ZERO,pose.get_size())
		atlas.blit_rect(pose,source,origin+Vector2i(j*CELL.x,0))
		placements.append({"i":i,"source":box_array(cut.box),"placed":box_array(placed)})
		if view:
			var off := Vector2i(j%cols,j/cols)*CELL
			view.fill_rect(Rect2i(off.x+PIVOT.x,off.y,1,CELL.y),GRID)
			view.fill_rect(Rect2i(off.x,off.y+PIVOT.y,CELL.x,1),GUIDE)
			view.blend_rect(pose,source,off+origin)
			index_tag(view,off+Vector2i(5,5),i)
	if view and not save(view,strip.preview): return []
	if strip.has("output"):
		if not save(atlas,strip.output): return []
		print("Packed ",strip.output," ",atlas.get_size())
	return placements
