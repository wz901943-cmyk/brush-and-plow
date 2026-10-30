extends TextureRect
## Original UI illustrations. Not official/universal traditional solar-term symbols.
const TEXTURES := {
	&"beginning_of_spring": preload("res://assets/solar-terms/beginning_of_spring.svg"),
	&"rain_water": preload("res://assets/solar-terms/rain_water.svg"),
	&"awakening_of_insects": preload("res://assets/solar-terms/awakening_of_insects.svg"),
	&"spring_equinox": preload("res://assets/solar-terms/spring_equinox.svg"),
	&"clear_and_bright": preload("res://assets/solar-terms/clear_and_bright.svg"),
	&"grain_rain": preload("res://assets/solar-terms/grain_rain.svg"),
	&"beginning_of_summer": preload("res://assets/solar-terms/beginning_of_summer.svg"),
	&"grain_buds": preload("res://assets/solar-terms/grain_buds.svg"),
	&"grain_in_ear": preload("res://assets/solar-terms/grain_in_ear.svg"),
	&"summer_solstice": preload("res://assets/solar-terms/summer_solstice.svg"),
	&"minor_heat": preload("res://assets/solar-terms/minor_heat.svg"),
	&"major_heat": preload("res://assets/solar-terms/major_heat.svg"),
	&"beginning_of_autumn": preload("res://assets/solar-terms/beginning_of_autumn.svg"),
	&"end_of_heat": preload("res://assets/solar-terms/end_of_heat.svg"),
	&"white_dew": preload("res://assets/solar-terms/white_dew.svg"),
	&"autumn_equinox": preload("res://assets/solar-terms/autumn_equinox.svg"),
	&"cold_dew": preload("res://assets/solar-terms/cold_dew.svg"),
	&"frost_descent": preload("res://assets/solar-terms/frost_descent.svg"),
	&"beginning_of_winter": preload("res://assets/solar-terms/beginning_of_winter.svg"),
	&"minor_snow": preload("res://assets/solar-terms/minor_snow.svg"),
	&"major_snow": preload("res://assets/solar-terms/major_snow.svg"),
	&"winter_solstice": preload("res://assets/solar-terms/winter_solstice.svg"),
	&"minor_cold": preload("res://assets/solar-terms/minor_cold.svg"),
	&"major_cold": preload("res://assets/solar-terms/major_cold.svg"),
}
var term_id: StringName=&""
func _init() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
func set_term(id: StringName) -> void:
	if term_id==id: return
	term_id=id
	texture=TEXTURES.get(id)
	visible=texture!=null

