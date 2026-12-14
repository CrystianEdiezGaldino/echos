extends SceneTree
func _initialize():
	call_deferred("iniciar")
func iniciar():
	var cena = load("res://main.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	var pasta = cena._capture_path.get_base_dir()
	cena._capture_path = ""
	for i in 30: await process_frame
	for n in root.find_children("*","CanvasLayer",true,false): n.hide()
	var cam = Camera3D.new()
	cena.add_child(cam)
	cam.make_current()
	cam.fov=49
	var ilha
	for filho in cena.get_children():
		if filho.has_method("_terreno") and filho.has_method("_estado"):
			ilha=filho
			ilha.show()
			ilha.legenda.hide()
	for dados in [[Vector3(85,34,39),Vector3(80,0,0),"Enseada"],[Vector3(70,6,0),Vector3(80,5.45,-17),"Farol"],[Vector3(62,2.4,12),Vector3(60,1,8),"Vestigio"],[Vector3(68,2.4,-8),Vector3(66,1,-12),"Caderno"],[Vector3(96,2.7,1),Vector3(99,1,-3),"Lanterna"]]:
		cam.position=dados[0]
		cam.look_at(dados[1])
		if dados[2]=="Farol": ilha._estado(15)
		for i in 14: await process_frame
		await RenderingServer.frame_post_draw
		print(dados[2],root.get_texture().get_image().save_png(pasta+"/"+dados[2]+".png"))
	ilha.hide()
	cena._presenter.get_parent().hide()
	var arena = cena._arena_visual
	arena.show()
	cam.position=Vector3(5,10,38)
	cam.look_at(Vector3(0,0,30))
	var agua=arena.get_node("AguaDaArena")
	agua._on_boss_state_changed("cervo_da_mare","",30,50,2)
	agua._alvo=1.0
	agua.avancar(2.0)
	for efeito in ["Mare","Aviso"]:
		if efeito=="Aviso":
			root.get_node("EventBus").danger_warning.emit("previa","cervo_anel",{"shape":"ring","center":Vector3(0,0,30),"inner_radius":2.4,"outer_radius":4.9},1.5)
		for i in 14: await process_frame
		await RenderingServer.frame_post_draw
		print(efeito,root.get_texture().get_image().save_png(pasta+"/"+efeito+".png"))
	quit()
