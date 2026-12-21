extends Control

const NAMES = ["Julgamento", "Atordoar", "Consagração", "Cura"]
const EFFECTS = [
	"Atinge um inimigo à distância.",
	"Impede o alvo de se mover e atacar.",
	"Causa dano em área ao redor do paladino.",
	"Recupera a vida do paladino."
]
const COSTS = [15, 18, 24, 25]
const COLORS = [
	["ffcc40", "a3420d", "271020"],
	["89edff", "4855bc", "180e42"],
	["ffaf26", "be341c", "330c2a"],
	["8cffe7", "0b905f", "052743"],
]

# Local vector artwork, rasterized once and shared across character changes.
const ART = [
	"""<g fill="url(#light)">
	<path d="M46 37L16 0 38 35 0 19 34 43 0 47 35 48 12 80 42 53 51 80 47 48 80 71 52 43 80 31 52 37 63 0Z"/>
	</g><g fill="none" stroke-linecap="round">
	<path d="M9 58Q25 19 58 9M24 74Q53 68 72 33" stroke="#ffdc6b" stroke-width="2"/>
	<path d="M16 68Q40 56 73 24" stroke="#ffce52" stroke-opacity=".44" stroke-width="7"/>
	</g>
	<g transform="rotate(39 40 40)">
	<path d="M36 32H44V69L40 74 36 69Z" fill="#542112" stroke="#ffd963" stroke-width="2"/>
	<path d="M36 47L44 44M36 53L44 50M36 59L44 56M36 65L44 62" fill="none" stroke="#e69a31" stroke-width="2"/>
	<path d="M16 17L40 13 64 17 60 36 40 40 20 36Z" fill="url(#alloy)" stroke="#5a2808" stroke-width="3"/>
	<path d="M16 17L40 13 64 17 60 36 40 40 20 36Z" fill="none" stroke="#fffac6" stroke-width="1.8"/>
	<path d="M14 15L23 16 25 37 17 38ZM66 15L57 16 55 37 63 38Z" fill="url(#alloy)" stroke="#fff8af" stroke-width="2"/>
	<path d="M40 7L52 24 40 43 28 24Z" fill="#974318" stroke="#ffeb86" stroke-width="2"/>
	<path d="M40 12L43 21 49 24 43 27 40 38 37 27 31 24 37 21Z" fill="#ffffde"/>
	</g><path d="M23 9L25 16 31 18 25 20 23 28 21 20 15 18 21 16Z" fill="white"/>""",
	"""<path d="M15 0L32 29 24 29 40 48 3 29 16 30 0 12ZM80 0L61 24 68 23 50 46 80 27 73 26Z" fill="#76bcff" opacity=".72"/>
	<path d="M24 80L35 60 28 65 39 44 7 71 22 65 15 80ZM55 80L49 64 61 71 47 41 72 62 61 58 78 80Z" fill="#5968ee"/>
	<g fill="none" stroke-linecap="round">
	<path d="M8 41C13 29 63 25 70 39S47 64 19 56 27 34 46 39 44 49 33 47" stroke="#53caff" stroke-width="9" opacity=".5"/>
	<path d="M8 41C13 29 63 25 70 39S47 64 19 56 27 34 46 39 44 49 33 47" stroke="#d5fcff" stroke-width="3.4"/>
	<path d="M26 64Q36 69 50 63" stroke="#68cfff" stroke-width="2.5"/>
	</g><g fill="#fff7ae" stroke="#331948" stroke-width="1.8">
	<path d="M40 5L45 16 57 16 48 24 51 36 40 30 29 36 32 24 23 16 35 16Z"/>
	<path d="M14 20L17 28 25 30 18 35 19 43 12 39 4 42 7 34 2 28 10 28Z"/>
	<path d="M65 18L68 25 77 24 72 31 75 38 67 36 60 41 60 33 54 28 62 26Z"/>
	</g><path d="M40 13L43 19 49 19 44 23 46 29 40 25 34 29 36 23 31 19 37 19Z" fill="white"/>""",
	"""<path d="M2 52Q12 36 5 21 24 30 19 11 37 46 36 1 51 15 47 35 61 22 63 9 73 23 69 41L78 32 73 53Z" fill="url(#light)"/>
	<path d="M25 47L32 0H48L55 47Z" fill="#ffde6a" opacity=".5"/>
	<path d="M36 46L39 0H41L44 46Z" fill="#fff7a6" opacity=".88"/>
	<ellipse cx="40" cy="48" rx="35" ry="16" fill="#b12113" stroke="#ffc14d" stroke-width="4"/>
	<ellipse cx="40" cy="48" rx="28" ry="11" fill="#ff8316" stroke="#ffea88" stroke-width="1.6"/>
	<path d="M9 48L40 35 71 48 40 61Z" stroke="#fff4b4" stroke-width="1.8" fill="#ff941a"/>
	<path d="M40 23L46 42 65 48 46 52 40 70 34 52 15 48 34 42Z" fill="#fff89e" stroke="#ffb730" stroke-width="2"/>
	<path d="M40 31L42 46 54 48 42 50 40 62 38 50 26 48 38 46Z" fill="white"/>
	<path d="M9 24L11 32 17 34 11 35 9 45 7 35 1 34 7 32ZM67 18L69 31 76 33 69 34 67 43 65 34 59 33 65 31Z" fill="#fff7c2"/>""",
	"""<g fill="#44dfa0" stroke="#b9ffb0" stroke-width="1.4">
	<path d="M36 67Q9 61 5 27 16 40 27 41 26 51 36 67Z"/>
	<path d="M44 67Q71 61 75 27 64 40 53 41 54 51 44 67Z"/>
	</g>
	<path d="M9 45Q24 52 32 66 17 63 9 45ZM71 45Q56 52 48 66 63 63 71 45Z" fill="#ddff91"/>
	<path d="M40 4L51 22 68 32 52 45 40 65 28 45 12 32 29 22Z" stroke="#78ffed" stroke-width="1.5" fill="#37f4b5" opacity=".8"/>
	<path d="M33 12H47V26H61V40H47V55H33V40H19V26H33Z" fill="#f7ffe5" stroke="#078778" stroke-width="2.8"/>
	<path d="M40 12V55M19 33H61" stroke="#ffffff" stroke-width="4"/>
	<path d="M16 6L18 14 24 16 18 18 16 26 14 18 8 16 14 14ZM63 9L65 15 70 17 65 18 63 24 62 18 56 17 62 15ZM39 55L42 64 49 66 42 68 39 76 37 68 29 66 37 64Z" fill="#ffffdb"/>"""
]

static var icons: Array[Texture2D] = []
var buttons: Array[Button] = []

static func _render_icon(i: int) -> Texture2D:
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 80 80" width="80" height="80">
	<defs>
	<radialGradient id="sky"><stop stop-color="#%s"/><stop offset=".54" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></radialGradient>
	<radialGradient id="light"><stop stop-color="#fffac5"/><stop offset="1" stop-color="#ffb232" stop-opacity=".14"/></radialGradient>
	<linearGradient id="alloy" x2="0" y2="1"><stop stop-color="#fffdd5"/><stop offset=".46" stop-color="#f7bc3f"/><stop offset=".51" stop-color="#8a3815"/><stop offset="1" stop-color="#ffc243"/></linearGradient>
	</defs>
	<rect width="80" height="80" rx="6" fill="url(#sky)"/>
	<g fill="#fff9bb" opacity=".8"><circle cx="12" cy="11" r="1.5"/><circle cx="70" cy="50" r="1.3"/><circle cx="24" cy="65" r="1"/><circle cx="56" cy="12" r="1.7"/><circle cx="12" cy="54" r="1"/></g>
	%s</svg>""" % [COLORS[i][0], COLORS[i][1], COLORS[i][2], ART[i]]
	var image := Image.new()
	var err := image.load_svg_from_string(svg, 3.0)
	if err != OK:
		push_error("Erro ao desenhar " + NAMES[i])
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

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

func setup(cast: Callable, skill_names: Array = NAMES, cast_times: Array = []) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -162
	offset_top = -106
	offset_right = 162
	offset_bottom = -16
	if icons.is_empty():
		for i in range(4):
			icons.append(_render_icon(i))
	for i in range(4):
		var slot := SpellButton.new()
		slot.name = skill_names[i]
		slot.art = icons[i]
		slot.hotkey = str(i+1)
		slot.tooltip_text = "%d  ·  %s   —   %d de mana\n%s" % [i+1, skill_names[i], COSTS[i], EFFECTS[i] if skill_names == NAMES else "Habilidade de classe"]
		if cast_times.size()>i and cast_times[i]>0:
			slot.tooltip_text += "\nPreparação: %.1f s" % cast_times[i]
		else:
			slot.tooltip_text += "\nInstantânea"
		slot.size = Vector2(72,72)
		slot.position = Vector2(9 + 78*i, 9)
		slot.pressed.connect(cast.bind(i))
		add_child(slot)
		buttons.append(slot)

func refresh(cd: Array, mp: float) -> void:
	for i in range(buttons.size()):
		buttons[i].update_state(cd[i], mp < COSTS[i])

func _draw() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("0a1021ef")
	panel.border_color = Color("9e7849")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(10)
	panel.shadow_color = Color("05071088")
	panel.shadow_size = 5
	draw_style_box(panel, Rect2(Vector2.ZERO, size))
