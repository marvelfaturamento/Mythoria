extends Control
const Skills := preload("res://scripts/combat/class_skills.gd")
var buttons: Array[Button] = []
var costs: Array[int] = []
static var icons: Dictionary = {}
# Distinct illustrated glyphs for all starting abilities.
const GLYPHS := {
	"axe":"M40 10L65 14 69 32 55 40 42 31 21 67 12 62 34 28 26 17Z",
	"spin":"M18 28Q40 5 63 22L71 12 73 36 49 35 59 29Q40 19 29 37M62 49Q40 72 17 55L9 65 7 41 31 42 21 48Q40 58 51 40",
	"charge":"M8 34H37V20L69 40 37 61V47H8ZM10 16H36V23H10ZM10 57H31V64H10Z",
	"rage":"M13 20L29 24 40 7 51 24 67 20 59 51 40 70 21 51ZM24 35L35 40 28 45ZM56 35L45 40 52 45Z",
	"sun":"M40 5L46 24 63 12 58 30 77 40 57 47 66 66 47 58 40 76 33 58 14 66 23 47 3 40 22 30 17 12 34 24ZM40 26L54 40 40 54 26 40Z",
	"hammer":"M13 13L19 6 54 16 61 26 54 39 38 34 22 70 12 66 28 30 11 25Z",
	"rune":"M40 6L73 40 40 74 7 40ZM40 19L19 40 40 61 61 40ZM35 27H45V53H35Z",
	"cross":"M32 9H48V30H69V46H48V69H32V46H11V30H32Z",
	"flame":"M43 5Q48 22 36 34Q28 27 26 19Q9 39 15 53Q20 73 40 73Q67 70 65 48Q63 32 53 23Q54 40 46 45Q40 28 43 5Z",
	"ice":"M40 4L46 28 64 13 59 34 76 40 59 46 64 67 46 52 40 76 34 52 16 67 21 46 4 40 21 34 16 13 34 28Z",
	"bolt":"M43 5L13 45H36L28 76 68 31H45L58 5Z",
	"portal":"M40 6Q70 6 70 40T40 74Q10 74 10 40T40 6ZM40 17Q22 17 22 40T40 63Q58 63 58 40T40 17Z",
	"arrow":"M9 65L56 18H40L69 7 58 37V22L15 71Z",
	"volley":"M7 54L37 10 38 28 16 61ZM29 65L59 21 60 39 38 72ZM45 54L72 9 73 28 53 61Z",
	"trap":"M8 28L19 8 27 30 40 11 53 30 61 8 72 28 63 63H17ZM22 39L30 52 40 38 50 52 58 39Z",
	"explosive":"M40 4L47 24 62 12 61 32 77 40 57 48 62 68 45 57 40 77 33 57 14 68 21 49 3 40 20 31 17 12 33 24Z",
	"dagger":"M14 67L22 42 29 49 61 8 71 9 63 26 36 56 45 63 18 73Z",
	"sap":"M9 53L15 35 28 30 49 17 59 27 35 43 42 55 31 65 17 67ZM63 7L67 16 76 17 69 24 71 33 63 28 55 33 57 24 50 17 59 16Z",
	"poison":"M26 7H54V16H48V27L66 52Q68 70 40 72Q12 70 14 52L32 27V16H26ZM28 47L40 37 52 47 40 61Z",
	"eye":"M4 40Q22 13 40 17Q58 13 76 40Q58 67 40 63Q22 67 4 40ZM40 27A13 13 0 1 0 40 53A13 13 0 1 0 40 27Z",
	"star":"M40 5L48 30 73 40 48 48 40 75 32 48 7 40 32 30Z",
	"heart":"M40 70L12 42Q0 17 22 13Q34 12 40 24Q46 12 58 13Q80 17 68 42Z",
	"shield":"M40 6L67 15V37Q63 61 40 74Q17 61 13 37V15ZM35 22H45V34H57V44H45V56H35V44H23V34H35Z",
	"nova":"M40 3L43 22 55 10 53 29 71 19 61 36 76 40 61 44 71 61 53 51 55 70 43 58 40 77 37 58 25 70 27 51 9 61 19 44 4 40 19 36 9 19 27 29 25 10 37 22Z",
	"skull":"M40 6Q66 6 66 35L56 47V68H24V47L14 35Q14 6 40 6ZM25 24L34 23 34 36 24 37ZM46 23L55 24 56 37 46 36ZM35 43L40 35 45 43Z",
	"drain":"M16 58Q9 28 43 20L35 9 64 16 55 44 48 32Q28 37 28 58ZM40 66L53 48 67 66Z",
	"fear":"M40 6Q69 7 69 43L59 37 58 69 40 57 22 69 21 37 11 43Q11 7 40 6ZM25 24L35 31 25 37ZM55 24L45 31 55 37ZM33 46Q40 31 47 46V52H33Z",
	"curse":"M10 9L30 30 40 7 50 30 70 9 62 40 73 69 50 55 40 74 30 55 7 69 18 40Z",
	"roots":"M36 7H44L45 37 63 23 68 32 49 48 67 65 60 73 40 57 20 73 13 65 31 48 12 32 17 23 35 37Z",
	"leaf":"M8 65Q12 12 72 8Q69 61 16 70ZM20 60L59 23 53 35 33 54Z",
	"sprout":"M36 70V42Q8 40 8 13Q33 14 40 34Q47 14 72 13Q72 40 44 42V70H55V75H25V70Z",
	"spirit":"M40 5Q66 9 64 35Q60 49 70 62L45 56 40 75 35 56 10 62Q20 49 16 35Q14 9 40 5ZM26 29H35V39H26ZM45 29H54V39H45Z"
}
static func _render_icon(key: String, color: String) -> Texture2D:
	var id := key+color
	if icons.has(id): return icons[id]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80" viewBox="0 0 80 80"><defs><radialGradient id="b"><stop stop-color="#%s"/><stop offset="1" stop-color="#111522"/></radialGradient><linearGradient id="g" x2="0" y2="1"><stop stop-color="#fff9e8"/><stop offset="1" stop-color="#%s"/></linearGradient></defs><rect width="80" height="80" rx="6" fill="url(#b)"/><circle cx="40" cy="40" r="32" fill="none" stroke="#%s" stroke-width="1" opacity=".6"/><path d="%s" fill="url(#g)" fill-rule="evenodd" stroke="#151923" stroke-width="1.4" stroke-linejoin="round"/></svg>'%[color,color,color,GLYPHS.get(key,GLYPHS.star)]
	var image := Image.new()
	if image.load_svg_from_string(svg,2.0)!=OK: return null
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	icons[id]=texture
	return texture

class SpellButton extends Button:
	var art: Texture2D
	var hotkey: String
	var remaining := 0.0
	var duration := 0.0
	var low_mana := false
	var frame := StyleBoxFlat.new()
	var badge := StyleBoxFlat.new()

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		frame.set_border_width_all(2)
		frame.set_corner_radius_all(6)
		frame.bg_color = Color("14111a")
		badge.bg_color = Color("101320f5")
		badge.set_border_width_all(1)
		badge.border_color = Color("cca45d")
		badge.set_corner_radius_all(4)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func update_state(time: float, no_mana: bool) -> void:
		if remaining == time and low_mana == no_mana:
			return
		if time > remaining:
			duration = time
		remaining = maxf(time, 0.0)
		low_mana = no_mana
		disabled = remaining > 0.0 or low_mana
		queue_redraw()

	func _draw() -> void:
		var lit := is_hovered() and not disabled
		frame.border_color = Color("fff3b4") if lit else Color("ba955b")
		frame.shadow_color = Color("ffc049aa") if lit else Color("08050aaa")
		frame.shadow_size = 6 if lit else 2
		var box := Rect2(Vector2.ZERO, size)
		draw_style_box(frame, box)
		var inner := box.grow(-4 if not button_pressed else -6)
		var tone := Color("6684c2") if low_mana else Color.WHITE
		if lit:
			tone *= 1.25
		draw_texture_rect(art, inner, false, tone)
		var font := get_theme_font("font")
		if remaining > 0.0:
			draw_rect(inner, Color("030812aa"))
			var stop := -PI / 2.0
			var arc := TAU * remaining / maxf(duration, 0.01)
			draw_arc(size / 2.0, 27, stop - arc, stop, 44, Color("ffdb89"), 2.4, true)
			var label := "%.1f" % remaining if remaining < 1.0 else str(ceili(remaining))
			draw_string_outline(font, Vector2(0,45), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, 5, Color("101220"))
			draw_string(font, Vector2(0,45), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color.WHITE)
		draw_style_box(badge, Rect2(0, 49, 21, 23))
		draw_string(font, Vector2(0,66), hotkey, HORIZONTAL_ALIGNMENT_CENTER, 21, 16, Color("fff0be"))

func setup(cast: Callable, skills: Array, resource_name := "mana") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -162
	offset_top = -106
	offset_right = 162
	offset_bottom = -16
	for i in range(skills.size()):
		var skill: Array = skills[i]
		var slot := SpellButton.new()
		slot.name = skill[Skills.NAME]
		slot.art = _render_icon(skill[Skills.ICON],skill[Skills.COLOR])
		slot.hotkey = str(i+1)
		costs.append(int(skill[Skills.MANA]))
		slot.tooltip_text = "%d · %s — %d %s\n%s\nAlcance: %.1f m · Recarga: %.1f s"%[i+1,skill[Skills.NAME],skill[Skills.MANA],resource_name,skill[Skills.DESCRIPTION],skill[Skills.RANGE],skill[Skills.COOLDOWN]]
		slot.tooltip_text += "\nPreparação: %.1f s"%skill[Skills.CAST] if skill[Skills.CAST]>0 else "\nInstantânea"
		slot.size = Vector2(72,72)
		slot.position = Vector2(9 + 78*i,9)
		slot.pressed.connect(cast.bind(i))
		add_child(slot)
		buttons.append(slot)

func refresh(cd: Array, mp: float) -> void:
	for i in range(buttons.size()):
		buttons[i].update_state(cd[i],mp<costs[i])

func _draw() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("0a1021ef")
	panel.border_color = Color("9e7849")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(10)
	panel.shadow_color = Color("05071088")
	panel.shadow_size = 5
	draw_style_box(panel, Rect2(Vector2.ZERO, size))
