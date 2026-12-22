class_name PlayerPreferences
extends RefCounted

## Preferências próprias do VOLTA que o AppSettings compartilhado não conhece: esquema de
## controle e tema de cores. Mesma gravação (SaveManager), seção própria.

const SECTION: String = "Volta"
const SCHEME_SWIPE: String = "swipe"
const SCHEME_JOYSTICK: String = "joystick"
const SCHEME_RELATIVE: String = "relative"
const SCHEMES: Array[String] = [SCHEME_SWIPE, SCHEME_JOYSTICK, SCHEME_RELATIVE]
const THEMES: Array[String] = ["neon", "colorblind", "monochrome"]


static func control_scheme() -> String:
	var saved := str(SaveManager.get_setting("control_scheme", SCHEME_SWIPE, SECTION))
	return saved if SCHEMES.has(saved) else SCHEME_SWIPE


static func set_control_scheme(scheme: String) -> void:
	SaveManager.set_setting("control_scheme", scheme, SECTION)


static func theme_id() -> String:
	var saved := str(SaveManager.get_setting("theme", THEMES[0], SECTION))
	return saved if THEMES.has(saved) else THEMES[0]


static func set_theme_id(id: String) -> void:
	SaveManager.set_setting("theme", id, SECTION)
