extends RefCounted
## Derived display date only. day remains the existing monotonic gameplay day.
const Params = preload("res://scripts/test_config.gd")
const TERM_IDS := [&"beginning_of_spring",&"rain_water",&"awakening_of_insects",&"spring_equinox",&"clear_and_bright",&"grain_rain",&"beginning_of_summer",&"grain_buds",&"grain_in_ear",&"summer_solstice",&"minor_heat",&"major_heat",&"beginning_of_autumn",&"end_of_heat",&"white_dew",&"autumn_equinox",&"cold_dew",&"frost_descent",&"beginning_of_winter",&"minor_snow",&"major_snow",&"winter_solstice",&"minor_cold",&"major_cold"]

static func date_for_day(total_day: int) -> Dictionary:
	if total_day<1: return {}
	var start_index: int=TERM_IDS.find(Params.CALENDAR_START_TERM)
	if start_index<0 or Params.CALENDAR_START_TERM_DAY<1 or Params.CALENDAR_START_TERM_DAY>Params.CALENDAR_DAYS_PER_TERM: return {}
	# Lichun (index 0) is the year boundary. Xiazhi starts 63 days into year 1.
	var absolute: int=start_index*Params.CALENDAR_DAYS_PER_TERM+Params.CALENDAR_START_TERM_DAY-1+total_day-1
	var day_in_year: int=absolute%Params.CALENDAR_DAYS_PER_YEAR
	var term_index: int=floori(float(day_in_year)/Params.CALENDAR_DAYS_PER_TERM)
	return {"year":1+floori(float(absolute)/Params.CALENDAR_DAYS_PER_YEAR),
		"term_id":TERM_IDS[term_index],"term_index":term_index,
		"term_day":day_in_year%Params.CALENDAR_DAYS_PER_TERM+1,
		"day_of_year":day_in_year+1,"elapsed_day":total_day}

