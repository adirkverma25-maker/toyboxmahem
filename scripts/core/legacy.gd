class_name Legacy
## The Legacy game mode: the earliest Toybox Mayhem there is, the standalone web build from 17 October 2026,
## unmodified. It ships inside the game and opens in its own browser window.

const SRC := "res://assets/legacy/ToyboxMayhem-2026-10-17.html"
const DIR := "user://legacy"


## Copies the build out of the package and opens it. Returns false if it couldn't.
static func open() -> bool:
	var bytes := FileAccess.get_file_as_bytes(SRC)
	if bytes.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR + "/ToyboxMayhem-2026-10-17.html"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	var full := ProjectSettings.globalize_path(path)
	if OS.get_name() == "Windows":
		var url := "file:///" + full.replace("\\", "/").uri_encode().replace("%2F", "/").replace("%3A", ":")
		for root in [OS.get_environment("ProgramFiles(x86)"), OS.get_environment("ProgramFiles")]:
			var edge: String = root + "\\Microsoft\\Edge\\Application\\msedge.exe"
			if FileAccess.file_exists(edge):
				return OS.create_process(edge, ["--app=" + url, "--start-maximized"]) > 0
	return OS.shell_open(full) == OK
