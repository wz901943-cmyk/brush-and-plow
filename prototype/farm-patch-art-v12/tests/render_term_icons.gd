extends SceneTree
const Icon = preload("res://scripts/solar_term_icon.gd")
const Calendar = preload("res://scripts/calendar.gd")
const Txt = preload("res://scripts/texts.gd")
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	root.unfocusable=true
	var background := ColorRect.new();background.color=Color("faf6e9");background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_child(background)
	var font := SystemFont.new();font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC"])
	var title := Label.new();title.position=Vector2(50,24);title.size=Vector2(1180,45);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.text="二十四节气 · 项目自绘意象图标（候选）";title.add_theme_font_override("font",font);title.add_theme_font_size_override("font_size",26);title.add_theme_color_override("font_color",Color("694a39"));root.add_child(title)
	var grid := GridContainer.new();grid.columns=6;grid.position=Vector2(70,86);grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",8);root.add_child(grid)
	for id: StringName in Calendar.TERM_IDS:
		var cell := VBoxContainer.new();cell.custom_minimum_size=Vector2(180,145);cell.add_theme_constant_override("separation",8);grid.add_child(cell)
		var image := Icon.new();image.custom_minimum_size=Vector2(64,64);image.size_flags_horizontal=Control.SIZE_SHRINK_CENTER;image.set_term(id);cell.add_child(image)
		var label := Label.new();label.text=Txt.t("calendar.term."+String(id));label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_override("font",font);label.add_theme_font_size_override("font_size",18);label.add_theme_color_override("font_color",Color("694a39"));cell.add_child(label)
	var note := Label.new();note.position=Vector2(50,730);note.size=Vector2(1180,30);note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;note.text="仅作本游戏 UI 的季节意象，不代表统一传统或官方符号";note.add_theme_font_override("font",font);note.add_theme_font_size_override("font_size",16);note.add_theme_color_override("font_color",Color("8d7862"));root.add_child(note)
	for i in 8:await process_frame
	RenderingServer.force_draw();await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image();var path := OS.get_environment("BP_HUD_RENDER_OUTPUT");var result := image.save_png(path)
	print("TERM_ICON_SHEET=",JSON.stringify({"path":path,"size":[image.get_width(),image.get_height()],"error":result,"native_input":false}));quit(0 if result==OK else 3)

