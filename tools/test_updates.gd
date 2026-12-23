extends Node
const Updates = preload("res://scripts/core/game_updates.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		print("FAIL ",label)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("/update-test/") or DisplayServer.get_name()!="headless":
		get_tree().quit(2)
		return
	var u := Updates.new()
	add_child(u)
	u.asset=Updates.WINDOWS
	u.installed="2.0.0-beta.16.9"
	check(Updates.newer("v2.0.0-beta.16.21",u.installed),"numeric beta")
	check(not Updates.newer("v2.0.0-beta.16.21","2.0.0"),"no downgrade")
	check(not Updates.newer("v"+u.installed,u.installed),"same build")
	check(Updates.newer("v2.0.0",u.installed),"graduate from beta")
	Store.set_str("save-sentinel","keep")
	u.set_auto(false)
	var payload := "trusted installer fixture"
	var tag := "v2.0.0-beta.16.21"
	var a := {"name":u.asset,"size":payload.length(),"digest":"sha256:"+payload.sha256_text(),
		"browser_download_url":"https://github.com/"+Updates.REPO+"/releases/download/"+tag+"/"+u.asset}
	var release := {"tag_name":tag,"assets":[a]}
	u.status="checking"
	u.completed(HTTPRequest.RESULT_SUCCESS,200,[],JSON.stringify(release).to_utf8_buffer())
	check(u.status=="available","update offered")
	check(Updates.select_asset(release,Updates.MAC).is_empty(),"wrong platform")
	a.browser_download_url="https://example.org/"+u.asset
	check(Updates.select_asset(release,u.asset).is_empty(),"reject substituted URL")
	for value in ["truncated",payload.to_upper(),payload]:
		u.path=OS.get_user_data_dir().path_join("fixture.part")
		var f:=FileAccess.open(u.path,FileAccess.WRITE)
		f.store_string(value)
		f.close()
		u.status="downloading"
		u.completed(HTTPRequest.RESULT_SUCCESS,200,[],PackedByteArray())
		check(u.status==("ready" if value==payload else "available"),"verify bytes "+value)
	u.status="checking"
	u.completed(HTTPRequest.RESULT_TIMEOUT,0,[],PackedByteArray())
	check(u.status=="error","offline fallback")
	if "--live" in OS.get_cmdline_user_args():
		if OS.has_environment("TEST_PROXY_HOST"):
			u.request.set_https_proxy(OS.get_environment("TEST_PROXY_HOST"),int(OS.get_environment("TEST_PROXY_PORT")))
			var cert := X509Certificate.new()
			if cert.load(OS.get_environment("TEST_PROXY_CA")) == OK: u.request.set_tls_options(TLSOptions.client(cert))
		u.request.request_completed.connect(func(result,code,_headers,body): print("[HTTP] ",result," ",code," ",body.size()))
		u.set_auto(true,true)
		u.check()
		while u.status in ["checking","downloading"] or (u.status=="available" and " MB" in u.message):
			await u.changed
			print("[updates] ",u.message)
		u.set_auto(false)
		check(u.status=="ready","live download")
	check(Store.get_str("save-sentinel")=="keep" and Store.get_str(Updates.AUTO)=="no","profile preserved")
	print("[updates] failures=",failures)
	get_tree().quit(failures)
