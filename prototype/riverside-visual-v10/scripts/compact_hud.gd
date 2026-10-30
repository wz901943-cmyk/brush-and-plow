extends Control
## Presentation only. Decorative Controls never block world input.
signal slot_selected(index: int)
signal inventory_requested
signal menu_requested
const Txt = preload("res://scripts/texts.gd")
const Slot = preload("res://scripts/hud_slot.gd")
const Params = preload("res://scripts/test_config.gd")
var card: Panel
var term_label: Label
var day_label: Label
var clock_label: Label
var area_label: Label
var term_caption: Label
var menu_button: Button
var inventory_button: Button
var tool_panel: Panel
var slot_row: HBoxContainer
var hotbar: Array[Button] = []
var caption: Panel
var caption_label: Label
var prompt: Panel
var prompt_key: Label
var prompt_label: Label
var prompt_key_box: Panel
var ui_font: Font
var language := "zh"
var selected_index := 0
var prompt_feet := Vector2.ZERO
var interactive: Array[Control] = []

func _paper(fill := Color("fff8e8"),border := Color("694a39"),width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=fill; s.border_color=border; s.set_border_width_all(width); s.set_corner_radius_all(10)
	return s

func _label(parent: Node,font_size: int,color := Color("694a39")) -> Label:
	var l := Label.new()
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font",ui_font)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func _panel(parent: Node,style: StyleBoxFlat) -> Panel:
	var p := Panel.new(); p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",style)
	p.draw.connect(func():
		if p.size.x<30 or p.size.y<20: return
		p.draw_polyline(PackedVector2Array([Vector2(12,3.5),Vector2(p.size.x*0.45,4.2),Vector2(p.size.x-13,3.3)]),Color("c6af8c"),0.8,true)
		p.draw_polyline(PackedVector2Array([Vector2(4,p.size.y-13),Vector2(3.3,p.size.y-8),Vector2(8,p.size.y-3.3),Vector2(18,p.size.y-3.8)]),Color("c6af8c"),0.8,true))
	p.resized.connect(p.queue_redraw)
	parent.add_child(p);return p

func _button(parent: Node,label: String) -> Button:
	var b := Button.new();b.text=label;b.focus_mode=Control.FOCUS_NONE
	b.mouse_filter=Control.MOUSE_FILTER_STOP;b.add_theme_font_override("font",ui_font)
	b.add_theme_font_size_override("font_size",14)
	b.add_theme_color_override("font_color",Color("694a39"))
	b.add_theme_stylebox_override("normal",_paper())
	b.add_theme_stylebox_override("hover",_paper(Color("f1eddb")))
	b.add_theme_stylebox_override("pressed",_paper(Color("dbe6d5"),Color("6b8c6b"),2))
	b.add_theme_stylebox_override("hover_pressed",_paper(Color("e3ebdd"),Color("6b8c6b"),2))
	parent.add_child(b);interactive.append(b);return b

func build(font: Font,locale: String) -> void:
	ui_font=font;language=locale;mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card=_panel(self,_paper())
	term_label=_label(card,26,Color("6b8c6b"));term_label.position=Vector2(15,8)
	term_caption=_label(card,14,Color("786e5e"));term_caption.position=Vector2(114,22)
	term_caption.size=Vector2(80,22);term_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	term_caption.text=Txt.t("hud.term",{},language)
	var leaf := Node2D.new();card.add_child(leaf);leaf.position=Vector2(143,24)
	leaf.draw.connect(func():
		leaf.draw_colored_polygon(PackedVector2Array([Vector2(0,6),Vector2(1,0),Vector2(8,1),Vector2(6,7)]),Color("bdcda1"))
		leaf.draw_polyline(PackedVector2Array([Vector2(-1,9),Vector2(5,2)]),Color("6b8c6b"),1.1,true))
	# No solar-term field exists in V09. Do not invent one from a day number.
	term_label.text=Txt.t("hud.term.pending",{},language)
	day_label=_label(card,20);day_label.position=Vector2(16,52)
	clock_label=_label(card,28);clock_label.position=Vector2(113,45);clock_label.size=Vector2(82,39);clock_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	area_label=_label(card,16,Color("786e5e"));area_label.position=Vector2(16,89)
	menu_button=_button(card,"Esc");menu_button.position=Vector2(140,86);menu_button.size=Vector2(54,24)
	menu_button.tooltip_text=Txt.t("hud.menu",{},language)
	menu_button.pressed.connect(func():menu_requested.emit())
	tool_panel=_panel(self,_paper(Color("eee6d3"),Color("88745b")))
	slot_row=HBoxContainer.new();slot_row.position=Vector2(10,8);slot_row.size=Vector2(264,58)
	slot_row.mouse_filter=Control.MOUSE_FILTER_IGNORE;slot_row.add_theme_constant_override("separation",8);tool_panel.add_child(slot_row)
	for i in Params.INVENTORY_SLOTS:
		var b: Button=Slot.new();b.custom_minimum_size=Vector2(60,58);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.toggle_mode=true;b.focus_mode=Control.FOCUS_NONE;b.mouse_filter=Control.MOUSE_FILTER_STOP
		b.add_theme_font_override("font",ui_font)
		b.add_theme_stylebox_override("normal",_paper(Color("faf6e8"),Color("b2a085")))
		b.add_theme_stylebox_override("hover",_paper(Color("f4edda"),Color("88745b")))
		b.add_theme_stylebox_override("pressed",_paper(Color("dbe6d5"),Color("6b8c6b"),2))
		b.add_theme_stylebox_override("hover_pressed",_paper(Color("e3ebdd"),Color("6b8c6b"),2))
		b.pressed.connect(func():slot_selected.emit(i))
		slot_row.add_child(b);hotbar.append(b);interactive.append(b)
	inventory_button=_button(self,"I")
	inventory_button.tooltip_text=Txt.t("hud.inventory",{},language)
	inventory_button.pressed.connect(func():inventory_requested.emit())
	caption=_panel(self,_paper());caption_label=_label(caption,17);caption_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt=_panel(self,_paper());prompt_key_box=_panel(prompt,_paper(Color("fffcf2")))
	prompt_key=_label(prompt_key_box,14);prompt_key.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt_label=_label(prompt,18);prompt_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	prompt.hide()
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if not is_instance_valid(card): return
	card.position=Vector2(size.x-234,18);card.size=Vector2(210,116)
	tool_panel.position=Vector2(size.x/2-142,size.y-82);tool_panel.size=Vector2(284,74)
	inventory_button.position=tool_panel.position+Vector2(294,20);inventory_button.size=Vector2(38,42)
	_layout_caption()
	_layout_prompt()

func _layout_caption() -> void:
	if not is_instance_valid(caption) or not caption.visible: return
	var w := clampf(ui_font.get_string_size(caption_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+20,78,210)
	caption.size=Vector2(w,27)
	caption.position=tool_panel.position+Vector2(10+selected_index*68+30-w/2,-33)
	caption_label.position=Vector2(4,1);caption_label.size=caption.size-Vector2(8,2)

func update_inventory(data: Dictionary) -> void:
	selected_index=int(data.selected)
	for i in hotbar.size():
		hotbar[i].set_item(i,data.slots[i],i==selected_index)
		hotbar[i].tooltip_text=Txt.item(StringName(data.slots[i].item_id),language)
	caption.visible=selected_index>=0 and selected_index<data.slots.size()
	caption_label.text=Txt.item(StringName(data.slots[selected_index].item_id),language) if caption.visible else ""
	_layout_caption()

func update_info(day: int,clock: String,area: String,paused: bool) -> void:
	day_label.text=Txt.t("hud.day",{"day":day},language);clock_label.text=clock
	area_label.text=area
	# A modal owns input while open; no underlying shortcut button remains live.
	visible=not paused

func set_context(key: String,message: String,feet: Vector2) -> void:
	prompt_key.text=key;prompt_label.text=message;prompt_feet=feet
	prompt.visible=not message.is_empty()
	_layout_prompt()

func _layout_prompt() -> void:
	if not is_instance_valid(prompt) or not prompt.visible: return
	var kw := 0.0 if prompt_key.text.is_empty() else maxf(24,ui_font.get_string_size(prompt_key.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+12)
	var tw := ui_font.get_string_size(prompt_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var w := clampf(tw+kw+38,180,minf(420,size.x-48))
	var available := maxf(80,w-kw-30)
	var lines := maxi(1,ceili(tw/available))
	var h := maxf(35,lines*(ui_font.get_height(18)+2)+10)
	prompt.size=Vector2(w,h)
	prompt_key_box.visible=kw>0;prompt_key_box.position=Vector2(10,6);prompt_key_box.size=Vector2(kw,23)
	prompt_key.size=Vector2(kw,23)
	prompt_label.position=Vector2(18+kw,5);prompt_label.size=Vector2(available,h-9)
	var y := prompt_feet.y+8
	if y+h>tool_panel.position.y-10: y=prompt_feet.y-h-80
	prompt.position=Vector2(clampf(prompt_feet.x-w/2,12,size.x-w-12),clampf(y,140,size.y-h-98))

func blocks_world(point: Vector2) -> bool:
	if not is_visible_in_tree(): return false
	for c in interactive:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(point): return true
	return false

func interactive_rects() -> Array:
	var result: Array=[]
	for c in interactive:
		if c.is_visible_in_tree(): result.append(c.get_global_rect())
	return result
