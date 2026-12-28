extends SceneTree

func _initialize():
	var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_line("Godot Engine "+Engine.get_version_info().string)
	f.store_line(Engine.get_license_text())
	for item in Engine.get_copyright_info():
		f.store_line("\n"+item.name)
		for part in item.parts:
			for credit in part.copyright: f.store_line("Copyright "+credit)
			f.store_line(part.license)
	var licenses=Engine.get_license_info()
	for key in licenses: f.store_line("\n"+key+"\n"+licenses[key])
	f.close()
	quit()
