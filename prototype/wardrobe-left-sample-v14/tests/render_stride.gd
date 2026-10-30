extends SceneTree
const Rig=preload("res://scripts/heroine_rig.gd")
const Motion=preload("res://scripts/left_motion.gd")
class Board extends Node2D:
	var time:=0.0
	func _draw()->void:
		draw_rect(Rect2(0,0,1280,640),Color("f2ebdd"))
		var font=ThemeDB.fallback_font
		draw_string(font,Vector2(35,45),"V14 / FIRST STANCE-SWING CHECK / source pixels + articulated legs",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("594536"))
		draw_string(font,Vector2(40,90),"72 world units / camera 1.10 = 79.2 screen px",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("735d4b"))
		draw_string(font,Vector2(620,90),"3x inspection / SAME speed and animation",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("735d4b"))
		for spec in [[Vector2(270,340),1.1],[Vector2(860,525),3.3]]:
			var origin:Vector2=spec[0]
			var zoom:float=spec[1]
			draw_line(Vector2(origin.x-230,origin.y+4*zoom),Vector2(origin.x+230,origin.y+4*zoom),Color("c9baa4"),1)
			for j in range(-10,11):
				var x:float=origin.x+(j*Motion.STRIDE/2.0+fposmod(Motion.SPEED*time,Motion.STRIDE/2.0))*zoom
				if absf(x-origin.x)<230:draw_line(Vector2(x,origin.y+7*zoom),Vector2(x-4*zoom,origin.y+9*zoom),Color("a99881"),1)
		draw_string(font,Vector2(40,598),"Ground scrolls at 155 world units/s. Green = stance, rose = swing. Preliminary rig only.",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("735d4b"))

func _initialize()->void:call_deferred("run")

func run()->void:
	var board=Board.new()
	root.add_child(board)
	var rigs:Array=[]
	for spec in [[Vector2(270,340),1.1],[Vector2(860,525),3.3]]:
		var rig=Rig.new()
		rig.position=spec[0]
		rig.scale=Vector2.ONE*spec[1]
		rig.debug_feet=true
		board.add_child(rig)
		rigs.append(rig)
	await process_frame
	for i in range(13):
		board.time=i*0.02
		board.queue_redraw()
		for rig in rigs:rig.sample_pose(i/12.0,true)
		await process_frame
		await RenderingServer.frame_post_draw
		var err:int=root.get_texture().get_image().save_png("res://.local-data/evidence/stride-%02d.png"%i)
		if err!=OK:quit(1);return
	quit(0)
