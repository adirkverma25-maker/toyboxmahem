extends Node
## GitHub desktop builds only. Trust the release API over TLS and pin the exact asset.
const REPO := "adirkverma25-maker/toyboxmahem"
const API := "https://api.github.com/repos/" + REPO + "/releases/latest"
const RELEASES := "https://github.com/" + REPO + "/releases/latest"
const AUTO := "launcher.check_on_start"
const WINDOWS := "ToyboxMayhem-Setup.exe"
const MAC := "ToyboxMayhem-mac.zip"
signal changed
var installed := str(ProjectSettings.get_setting("application/config/version"))
var asset := WINDOWS if OS.get_name() == "Windows" else MAC
var status := "idle"
var message := "Check GitHub for a newer release."
var candidate := {}
var request: HTTPRequest
var path := ""
var automatic := true
var auto_download := false

static func supported() -> bool:
	return OS.has_feature("template") and not OS.has_feature("epic") and OS.get_name() in ["Windows","macOS"]

# Numeric release tags include versions like 2.0.0-beta.16.21. A final beats its own beta.
static func version(tag: String) -> Array:
	var halves := tag.trim_prefix("v").split("-beta.")
	if halves.size() > 2 or halves[0].split(".").size() != 3: return []
	var result := []
	for i in halves.size():
		if i == 1: result.append(0)
		for part in halves[i].split("."):
			if part.is_empty() or part.length() > 9 or not part.is_valid_int() or str(int(part)) != part or int(part) < 0: return []
			result.append(int(part))
	if halves.size() == 1: result.append(1)
	return result

static func newer(tag: String, current: String) -> bool:
	var a := version(tag)
	var b := version(current)
	if a.is_empty() or b.is_empty(): return false
	for i in mini(a.size(),b.size()):
		if a[i] != b[i]: return a[i] > b[i]
	return a.size() > b.size()

static func select_asset(data: Dictionary, name_: String) -> Dictionary:
	var tag := str(data.get("tag_name",""))
	if version(tag).is_empty() or data.get("draft",false) or not data.get("assets") is Array: return {}
	var url := "https://github.com/" + REPO + "/releases/download/" + tag + "/" + name_
	for a in data.assets:
		if not a is Dictionary or a.get("name") != name_ or a.get("browser_download_url") != url: continue
		var digest := str(a.get("digest",""))
		var size := int(a.get("size",0))
		if not digest.begins_with("sha256:") or digest.length()!=71 or not digest.substr(7).is_valid_hex_number(): continue
		if size > 0 and size < 2147483648: return {"tag":tag,"url":url,"sha":digest.substr(7).to_lower(),"size":size}
	return {}

static func verified(file: String, info: Dictionary) -> bool:
	var stream := FileAccess.open(file,FileAccess.READ)
	if not stream or stream.get_length()!=info.size: return false
	stream.close()
	return FileAccess.get_sha256(file)==info.sha

func _ready() -> void:
	automatic = Store.get_str(AUTO,"yes") != "no"
	auto_download = Store.get_str(AUTO,"yes") == "download"
	request = HTTPRequest.new()
	request.use_threads = true
	add_child(request)
	request.request_completed.connect(completed)

func set_auto(enabled: bool, fetch := false) -> void:
	automatic = enabled
	auto_download = enabled and fetch
	Store.set_str(AUTO,"download" if auto_download else ("yes" if enabled else "no"))

func show_state(state: String, text: String) -> void:
	status=state
	message=text
	changed.emit()

func check() -> void:
	if status in ["checking","downloading"]: return
	candidate={}
	request.download_file=""
	request.body_size_limit=2097152
	request.timeout=15
	show_state("checking","Checking GitHub for updates…")
	if request.request(API,["Accept: application/vnd.github+json","User-Agent: ToyboxMayhem"]) != OK:
		show_state("error","Could not connect. You can keep playing offline.")

func download() -> void:
	if status!="available": return
	var folder := OS.get_user_data_dir().path_join("updates")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		show_state("error","Could not create the update folder.")
		return
	path=folder.path_join(asset+".part")
	request.download_file=path
	request.body_size_limit=candidate.size
	request.timeout=900
	request.accept_gzip=false
	show_state("downloading","Downloading %s…" % candidate.tag)
	if request.request(candidate.url,["User-Agent: ToyboxMayhem"])!=OK:
		show_state("available","Could not start the download. Try again.")

func completed(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray) -> void:
	var ok := result==HTTPRequest.RESULT_SUCCESS and code==200
	if status=="checking":
		var data = JSON.parse_string(body.get_string_from_utf8()) if ok else null
		if not data is Dictionary or version(str(data.get("tag_name",""))).is_empty() or version(installed).is_empty():
			show_state("error","Update check failed. You can keep playing and try again later.")
		elif not newer(data.tag_name,installed):
			show_state("current","You’re up to date.")
		else:
			candidate=select_asset(data,asset)
			if candidate.is_empty():
				show_state("error","No verified download is available for this platform yet.")
			else:
				path=OS.get_user_data_dir().path_join("updates").path_join(asset)
				if FileAccess.file_exists(path) and verified(path,candidate):
					ready_to_install()
				else:
					show_state("available","%s available  •  %.1f MB" % [candidate.tag,candidate.size/1048576.0])
					if auto_download: download()
	elif status=="downloading":
		if not ok or not verified(path,candidate):
			if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
			show_state("available","Download interrupted or verification failed. Please retry.")
			return
		var final := path.trim_suffix(".part")
		if DirAccess.rename_absolute(path,final)!=OK:
			show_state("available","Could not save the update. Close any open installer and retry.")
			return
		path=final
		ready_to_install()

func ready_to_install() -> void:
	show_state("ready","Verified %s. Setup will close the game. Your saves stay in place." % candidate.tag if asset==WINDOWS else "Verified %s. Open the zip and replace the app in Applications." % candidate.tag)

func install() -> void:
	if status!="ready" or not supported(): return
	if not verified(path,candidate):
		show_state("available","The downloaded file changed. Download it again.")
		return
	if asset==WINDOWS:
		if OS.create_process(path,["/NORESTART","/DIR="+OS.get_executable_path().get_base_dir()])<0:
			show_state("ready","Windows could not start Setup. Try again or open Releases.")
			return
	else:
		if OS.shell_open(path)!=OK:
			show_state("ready","Could not open the zip. Try again or open Releases.")
			return
	get_tree().quit()
