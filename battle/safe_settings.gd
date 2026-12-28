extends RefCounted

# Optimistic revisions also detect external saves made in the same second.
# The directory lock serializes the revision check, backup and rename.
var observed=""
var revision=""
var conflict=false
var restored=false

func stamp(path):
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""

func observe(path):
	observed=path
	revision=stamp(path)
	restored=false
	conflict=false

func changed(path):
	return observed==path and stamp(path)!=revision

func commit(path,content,validate=Callable()):
	conflict=false
	var lock=ProjectSettings.globalize_path(path+".lock")
	if DirAccess.make_dir_absolute(lock)!=OK:
		# Recover an abandoned lock after a crash. Writes are only a few KB.
		if Time.get_unix_time_from_system()-FileAccess.get_modified_time(lock)<60: return false
		if DirAccess.remove_absolute(lock)!=OK or DirAccess.make_dir_absolute(lock)!=OK: return false
	var ok=write_locked(path,content,validate)
	DirAccess.remove_absolute(lock)
	return ok

func write_locked(path,content,validate):
	conflict=changed(path)
	if conflict: return false
	var target=ProjectSettings.globalize_path(path)
	var tmp=target+".tmp"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f: return false
	f.store_string(content)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok or FileAccess.get_file_as_string(tmp)!=content: return false
	if validate.is_valid() and not validate.call(tmp): return false
	if not FileAccess.file_exists(path+".bak") or (FileAccess.file_exists(path) and not restored):
		var backup_source=target if FileAccess.file_exists(path) and not restored else tmp
		if DirAccess.copy_absolute(backup_source,target+".bak.tmp")!=OK: return false
		if DirAccess.rename_absolute(target+".bak.tmp",target+".bak")!=OK: return false
	if DirAccess.rename_absolute(tmp,target)!=OK: return false
	if FileAccess.get_file_as_string(path)!=content: return false
	observe(path)
	return true
