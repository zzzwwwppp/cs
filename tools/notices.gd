extends SceneTree

# Generate the bundled notices from the same Godot version used for the build.
func _initialize() -> void:
	var f := FileAccess.open("res://../build/NOTICE.txt", FileAccess.WRITE)
	f.store_line("Port Shift  /  跃港行动\n\nGodot Engine "+Engine.get_version_info().string+"\n")
	f.store_line(Engine.get_license_text())
	f.store_line("\nThird-party components included with the engine\n")
	for component in Engine.get_copyright_info():
		f.store_line(component.name)
		for part in component.parts:
			for holder in part.copyright:
				f.store_line("    "+holder)
			f.store_line("    License: "+part.license)
		f.store_line("")
	var licenses := Engine.get_license_info()
	for key in licenses:
		f.store_line("\n"+key+"\n")
		f.store_line(licenses[key])
	f.close()
	quit()
