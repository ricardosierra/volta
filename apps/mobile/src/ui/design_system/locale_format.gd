class_name LocaleFormat
extends RefCounted

## Números no formato do idioma ativo: vírgula decimal e ponto de milhar em português.


static func percent(fraction: float, decimals: int = 0) -> String:
	return "%s %%" % decimal(fraction * 100.0, decimals) if _is_pt() else "%s%%" % decimal(fraction * 100.0, decimals)


static func decimal(value: float, decimals: int = 1) -> String:
	var text := ("%." + str(decimals) + "f") % value
	return text.replace(".", ",") if _is_pt() else text


static func integer(value: int) -> String:
	var digits := str(absi(value))
	var separator := "." if _is_pt() else ","
	var out := ""
	while digits.length() > 3:
		out = separator + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


static func duration(seconds: float) -> String:
	var whole := maxi(0, int(seconds))
	return "%d:%02d" % [whole / 60, whole % 60]


static func _is_pt() -> bool:
	return TranslationServer.get_locale().begins_with("pt")
