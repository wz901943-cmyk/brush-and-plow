extends Control
## Presentation only. Decorative Controls never block world input.
signal slot_selected(index: int)
signal inventory_requested
signal menu_requested
const Txt = preload("res://scripts/texts.gd")
const Slot = preload("res://scripts/hud_slot.gd")
const Params = preload("res://scripts/test_config.gd")
const TermIcon = preload("res://scripts/solar_term_icon.gd")
var card: Panel
var term_label: Label
var day_label: Label
var clock_label: Label
var area_label: Label
var term_icon: TextureRect
var rendered_term_source := ""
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

func _paper(fill := Color("faf6e9"),border := Color("95856e"),width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=fill; s.border_color=border; s.set_border_width_all(width); s.set_corner_radius_all(6)
	return s

func _label(parent: Node,font_size: int,color := Color("574b3d")) -> Label:
	var l := Label.new()
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font",ui_font)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func _panel(parent: Node,style: StyleBoxFlat) -> Panel:
	var p := Panel.new(); p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",style);parent.add_child(p);return p

func _button(parent: Node,label: String) -> Button:
	var b := Button.new();b.text=label;b.focus_mode=Control.FOCUS_NONE
	b.mouse_filter=Control.MOUSE_FILTER_STOP;b.add_theme_font_override("font",ui_font)
	b.add_theme_font_size_override("font_size",14)
	b.add_theme_color_override("font_color",Color("574b3d"))
	b.add_theme_stylebox_override("normal",_paper())
	b.add_theme_stylebox_override("hover",_paper(Color("f1eddb")))
	b.add_theme_stylebox_override("pressed",_paper(Color("dbe6d5"),Color("4d6857"),2))
	b.add_theme_stylebox_override("hover_pressed",_paper(Color("e3ebdd"),Color("4d6857"),2))
	parent.add_child(b);interactive.append(b);return b

func build(font: Font,locale: String) -> void:
	ui_font=font;language=locale;mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card=_panel(self,_paper())
	term_label=_label(card,26,Color("4d6857"));term_label.position=Vector2(15,5);term_label.size=Vector2(134,43)
	term_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;term_label.add_theme_constant_override("line_spacing",-3)
	term_icon=TermIcon.new();term_icon.name="SolarTermIcon";term_icon.position=Vector2(156,5);term_icon.size=Vector2(42,42);card.add_child(term_icon)
	day_label=_label(card,18);day_label.position=Vector2(16,50);day_label.size=Vector2(94,26)
	clock_label=_label(card,26);clock_label.position=Vector2(113,43);clock_label.size=Vector2(82,37);clock_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	area_label=_label(card,14,Color("786e5e"));area_label.position=Vector2(16,81)
	menu_button=_button(card,"Esc");menu_button.position=Vector2(140,77);menu_button.size=Vector2(54,22)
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
		b.add_theme_stylebox_override("pressed",_paper(Color("dbe6d5"),Color("4d6857"),2))
		b.add_theme_stylebox_override("hover_pressed",_paper(Color("e3ebdd"),Color("4d6857"),2))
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
	card.position=Vector2(size.x-234,18);card.size=Vector2(210,104)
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

func _set_term_name(source: String) -> void:
	if rendered_term_source==source: return
	rendered_term_source=source
	var display := source
	var font_size := 26 if language=="zh" else 20
	if language=="en" and ui_font.get_string_size(source,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>134:
		font_size=16
		var words := source.split(" ",false)
		var best_width := INF
		for i in range(1,words.size()):
			var first := " ".join(words.slice(0,i));var second := " ".join(words.slice(i))
			var width := maxf(ui_font.get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x,ui_font.get_string_size(second,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)
			if width<best_width:best_width=width;display=first+"\n"+second
	term_label.text=display
	term_label.add_theme_font_size_override("font_size",font_size)

func update_info(date: Dictionary,clock: String,area: String,paused: bool) -> void:
	_set_term_name(Txt.t("calendar.term."+String(date.term_id),{},language))
	term_icon.set_term(StringName(date.term_id))
	day_label.text=Txt.t("calendar.year",{"year":date.year},language);clock_label.text=clock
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
