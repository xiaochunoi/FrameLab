extends RefCounted

# PCK paths stay virtual. Decode PNGs on workers and only create GPU textures
# on the main thread. A requested image is handed off once to its owner.
static var pending={}
static var missing=[]

class Decode:
	var image=Image.new()
	var task=-1
	func read(path):
		if not FileAccess.file_exists(path) or image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
			image=null

static func warm(path):
	if pending.has(path): return
	var job=Decode.new()
	pending[path]=job
	job.task=WorkerThreadPool.add_task(job.read.bind(path))

static func read(path,fallback=Vector2i.ZERO):
	var job=pending.get(path)
	if job:
		WorkerThreadPool.wait_for_task_completion(job.task)
		pending.erase(path)
	else:
		job=Decode.new()
		job.read(path)
	if job.image and (fallback==Vector2i.ZERO or job.image.get_size()==fallback): return job.image
	if path not in missing:
		missing.append(path)
		push_warning("图像缺失或尺寸不符，请重新解压游戏文件 "+path)
	if fallback==Vector2i.ZERO: return null
	return Image.create_empty(fallback.x,fallback.y,false,Image.FORMAT_RGBA8)

static func finish():
	for job in pending.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
	pending.clear()
