extends RefCounted
static func t(id: String, values: Dictionary={}, language: String="zh") -> String:
	var zh := {"hud.term":"节气","hud.term.pending":"待接入","hud.menu":"样板说明 / 暂停","hud.inventory":"样板说明","hud.day":"第{day}天"}
	var en := {"hud.term":"Solar term","hud.term.pending":"Pending","hud.menu":"Help / Pause","hud.inventory":"Sample help","hud.day":"Day {day}"}
	var text := String((en if language=="en" else zh).get(id,id))
	for key in values: text=text.replace("{"+String(key)+"}",str(values[key]))
	return text
static func item(id: StringName, language: String="zh") -> String:
	var names := {"v09_hoe":["锄头","Hoe"],"v09_can":["水壶","Can"],"":["",""]}
	return String(names.get(String(id),["",""])[1 if language=="en" else 0])

