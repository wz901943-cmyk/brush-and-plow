extends SceneTree
const Rig=preload("res://scripts/heroine_rig.gd")
const M=preload("res://scripts/left_motion.gd")
const Sample=preload("res://scripts/sample.gd")
class Board extends Node2D:
	var t:=0.0
	var mode:="walk"
	var font:SystemFont
	var rigs:Array=[]
	func _ready()->void:
		font=SystemFont.new();font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Arial"])
	func label(at:Vector2,text:String,size:int=19)->void:draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("594536"))
	func _draw()->void:
		draw_rect(Rect2(0,0,1280,800),Color("f2ebdd"))
		label(Vector2(30,38),"V14-02 · 两套衣装 · "+{"walk":"空手行走 / 双臂交替","carry":"持壶行走 / 持壶臂克制","water":"站立浇水 / 新水壶","overview":"六类姿态对照"}[mode],24)
		label(Vector2(30,72),"155 世界单位/秒不变；72 是原角色站立高度。脸、头发和鞋取自认可原图；裤装仅技术示例。",17)
		if mode=="overview":
			for row in range(2):
				label(Vector2(32,144+row*320),"A 原短裙套装" if row==0 else "B 裤装示例",21)
				for col in range(3):
					label(Vector2(175+col*360,180+row*320),["站立","左向行走中","左向浇水中"][col],18)
			return
		label(Vector2(72,120),"A 原短裙套装",21);label(Vector2(700,120),"B 裤装示例",21)
		label(Vector2(30,153),"普通尺寸：镜头 1.10×，站立约 79 屏幕像素。不要用下方放大图代替实际可读性判断。",17)
		label(Vector2(30,383),"下方仅为相同动作的 3 倍检查：镜头 3.30×，不改变速度、步幅、时钟或服装比例。",17)
		for i in range(rigs.size()):
			var rig:Node2D=rigs[i]
			var z:float=rig.scale.x
			var origin:Vector2=rig.position
			var distance:float=M.SPEED*t if mode in ["walk","carry"] else 0.0
			draw_line(origin+Vector2(-200,4*z),origin+Vector2(200,4*z),Color("c6b69e"),1)
			for j in range(-25,26):
				var x:float=origin.x+(j*M.STRIDE/2.0+fposmod(distance,M.STRIDE/2.0))*z
				if absf(x-origin.x)<200:draw_line(Vector2(x,origin.y+7*z),Vector2(x-4*z,origin.y+9*z),Color("a99881"),1)
			if mode=="water":
				var tile:Vector2=origin+Vector2(-60,12)*z
				draw_rect(Rect2(tile-Vector2(14,9)*z,Vector2(28,18)*z),Color("8b7461") if t>=0.16+Sample.LANDING else Color("c2a688"))
				var nozzle:Vector2=rig.arm_pose().nozzle
				for point in Sample.droplets(nozzle,Vector2(-60,12),rig.action_age):
					draw_line(origin+point*z,origin+(point+Vector2(0,1.8))*z,Color("83b4bc"),0.8*z,true)
		label(Vector2(30,769),"接地技术试样：0.24秒一循环，当前步频偏急，自然步态未通过；GIF无声，小样沿用认可水声。",17)

func _initialize()->void:call_deferred("run")

func run()->void:
	var board=Board.new();root.add_child(board)
	for zoom in [1.1,3.3]:
		for outfit in [0,1]:
			var rig=Rig.new();rig.set_outfit(outfit)
			rig.position=Vector2(320+outfit*620,280 if zoom==1.1 else 710)
			rig.scale=Vector2.ONE*zoom;board.add_child(rig);board.rigs.append(rig)
	await process_frame
	for mode in ["walk","carry","water"]:
		board.mode=mode
		var count:int=60 if mode=="water" else 12
		for i in range(count+1):
			board.t=i*0.02;board.queue_redraw()
			for rig in board.rigs:
				rig.sample_pose(i/12.0,mode in ["walk","carry"])
				rig.carrying_can=mode!="walk"
				rig.action_age=board.t-0.16 if mode=="water" and board.t>=0.16 and board.t<1.06 else -1.0
				rig.queue_redraw()
			await process_frame;await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png("res://.local-data/evidence/%s-%02d.png"%[mode,i])!=OK:quit(1);return
	for rig in board.rigs:rig.queue_free()
	board.rigs=[];board.mode="overview";board.queue_redraw()
	for row in range(2):
		for col in range(3):
			var rig=Rig.new();rig.set_outfit(row);rig.position=Vector2(240+col*360,340+row*320);rig.scale=Vector2.ONE*2.2
			board.add_child(rig);rig.sample_pose(0.12,col==1);rig.carrying_can=col==2;rig.action_age=0.42 if col==2 else -1.0
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://preview-six-poses.png")
	board.queue_free();await process_frame
	var app=Sample.new();root.add_child(app);await process_frame
	app.set_physics_process(false)
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://preview-running-window.png")
	app.queue_free();await process_frame
	quit(0)
