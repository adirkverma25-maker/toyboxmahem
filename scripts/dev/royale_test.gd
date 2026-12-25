extends RefCounted

static func run(g,shots:String):
	Menus.resume_mode="royale"
	g.menus.open_after_load()
	var br=g.royale
	var a:Actor=g.player.actor
	var bad:=0
	for id in br.GUNS:
		if not Cfg.WEAPONS.has(id): bad+=1
	for id in br.TOOLS:
		if not Cfg.GADGETS.has(id): bad+=1
	for id in br.POWERS:
		if not Cfg.ABILITIES.has(id): bad+=1
	for toy in g.actors:
		if not toy.abilities.is_empty() or toy.gadget!="" or toy.weapons[1]!=null: bad+=1
	if g.actors.size()!=20 or br.crates.size()!=90: bad+=1
	for i in br.starts.size():
		for j in i:
			if br.starts[i].distance_to(br.starts[j])<15: bad+=1
	print("[royale] seats ",g.actors.size()," crates ",br.crates.size()," start failures ",bad)
	var c:Dictionary=br.crates[0]
	a.teleport(c.p)
	if not br.interact(a) or c.kind<0 or c.taken: bad+=1
	if not br.interact(a) or not c.taken: bad+=1
	for pair in [[0,"atm"],[0,"ranger"],[0,"plasti9"],[1,"cloak"],[1,"dash"],[2,"turret"],[2,"fragGrenade"]]:
		c=br.crates.pop_back()
		c.item=pair[1]
		c.kind=pair[0]
		br.take(a,c)
	if a.weapons.size()!=2 or a.weapons[0].id!="plasti9" or a.weapons[1].id!="ranger" or a.abilities!=["dash"] or a.gadgets!=["fragGrenade",""]: bad+=1
	g.player.switch_to(1,g.time)
	if a.weapon().id!="ranger": bad+=1
	print("[royale] inventory failures ",bad)
	while g.match_.phase=="countdown": await g.get_tree().process_frame
	if shots!="":
		for i in 3: await g.get_tree().process_frame
		g._shot(shots+"/royale.png")
		g.get_tree().quit(bad)
		return
	for i in 50: await g.get_tree().process_frame
	print("[royale] opened ",br.opened)
	g.combat._eliminate(a,null,"storm",false)
	for i in 45: await g.get_tree().process_frame
	if not g.player.spectating or a.alive or a.respawn_at>=0 or not g.match_.places.has(a): bad+=1
	br.elapsed=216.
	for i in 200:
		await g.get_tree().process_frame
		if g.match_.phase=="ended": break
	if g.match_.phase!="ended" or br.remaining!=1 or not g.match_.winner or not g.match_.winner.alive: bad+=1
	if g.match_.places.size()!=20: bad+=1
	print("[royale] winner ",g.match_.winner," places ",g.match_.places.size()," failures ",bad)
	if "--full-round" in OS.get_cmdline_user_args():
		await g.get_tree().create_timer(2.).timeout
		g.menus.cb.play_again.call()
		br=g.royale
		if br.opened or br.remaining!=20 or g.match_.places.size(): bad+=1
		var last:=-1
		for i in 6000:
			await g.get_tree().process_frame
			if br.stage!=last:
				last=br.stage
				print("[royale] stage ",last+1," alive ",br.remaining," opened ",br.opened)
			if g.match_.phase=="ended": break
		if br.remaining!=1 or br.opened==0 or not g.match_.winner or not g.match_.winner.alive: bad+=1
		print("[royale] full match seconds ",br.elapsed," survivors ",br.remaining," failures ",bad)
	g.get_tree().quit(bad)
