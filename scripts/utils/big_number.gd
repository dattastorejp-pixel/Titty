class_name BigNumber
extends RefCounted

## Mantissa-Exponent BigNumber engine for incremental scaling.
## Normalized invariant:
## - If zero: mantissa == 0.0 and exponent == 0
## - Otherwise: 1.0 <= abs(mantissa) < 10.0

const SUFFIXES: Array[String] = [
	"",   # 10^0
	"K",  # 10^3
	"M",  # 10^6
	"B",  # 10^9
	"T",  # 10^12
	"Qa", # 10^15
	"Qi", # 10^18
	"Sx", # 10^21
	"Sp", # 10^24
	"Oc", # 10^27
	"No", # 10^30
	"Dc"  # 10^33
]

const MAX_ADD_EXP_DIFF: int = 16

var mantissa: float = 0.0
var exponent: int = 0


func _init(p_mantissa: float = 0.0, p_exponent: int = 0) -> void:
	mantissa = p_mantissa
	exponent = p_exponent
	_normalize()


static func zero() -> BigNumber:
	return BigNumber.new(0.0, 0)


static func one() -> BigNumber:
	return BigNumber.new(1.0, 0)


static func from_float(value: float) -> BigNumber:
	if is_nan(value) or is_inf(value) or is_zero_approx(value):
		return BigNumber.zero()
	var sign_val: float = -1.0 if value < 0.0 else 1.0
	var abs_val: float = absf(value)
	var exp_val: int = int(floor(log(abs_val) / log(10.0)))
	var mant_val: float = abs_val / pow(10.0, float(exp_val))
	return BigNumber.new(sign_val * mant_val, exp_val)


static func from_int(value: int) -> BigNumber:
	return BigNumber.from_float(float(value))


static func from_parts(p_mantissa: float, p_exponent: int) -> BigNumber:
	return BigNumber.new(p_mantissa, p_exponent)


static func from_dict(data: Dictionary) -> BigNumber:
	var m: float = float(data.get("m", 0.0))
	var e: int = int(data.get("e", 0))
	return BigNumber.new(m, e)


static func from_string(text: String) -> BigNumber:
	var cleaned: String = text.strip_edges()
	if cleaned.is_empty():
		return BigNumber.zero()
	var lower: String = cleaned.to_lower()
	if "e" in lower:
		var parts: PackedStringArray = lower.split("e", false, 1)
		if parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_int():
			return BigNumber.new(parts[0].to_float(), parts[1].to_int())
	for idx in range(SUFFIXES.size() - 1, 0, -1):
		var suf: String = SUFFIXES[idx]
		if cleaned.ends_with(suf):
			var num_part: String = cleaned.substr(0, cleaned.length() - suf.length()).strip_edges()
			if num_part.is_valid_float():
				return BigNumber.new(num_part.to_float(), idx * 3)
	if cleaned.is_valid_float():
		return BigNumber.from_float(cleaned.to_float())
	return BigNumber.zero()


static func format_float(value: float, decimals: int = 2) -> String:
	return BigNumber.from_float(value).format(decimals)


static func format_dict(data: Dictionary, decimals: int = 2) -> String:
	return BigNumber.from_dict(data).format(decimals)


func duplicate_bn() -> BigNumber:
	return BigNumber.new(mantissa, exponent)


func to_dict() -> Dictionary:
	return {
		"m": mantissa,
		"e": exponent
	}


func is_zero() -> bool:
	return is_zero_approx(mantissa)


func is_negative() -> bool:
	return mantissa < 0.0


func abs_val() -> BigNumber:
	return BigNumber.new(absf(mantissa), exponent)


func negated() -> BigNumber:
	return BigNumber.new(-mantissa, exponent)


func _normalize() -> void:
	if is_nan(mantissa) or is_inf(mantissa) or is_zero_approx(mantissa):
		mantissa = 0.0
		exponent = 0
		return
	var sign_val: float = -1.0 if mantissa < 0.0 else 1.0
	var abs_m: float = absf(mantissa)
	if abs_m >= 10.0 or abs_m < 1.0:
		var shift: int = int(floor(log(abs_m) / log(10.0)))
		abs_m /= pow(10.0, float(shift))
		exponent += shift
	# Floating-point rounding guard (e.g. 9.999999999999 -> 10.0)
	if abs_m >= 10.0 - 1e-12:
		abs_m /= 10.0
		exponent += 1
	elif abs_m < 1.0 and not is_zero_approx(abs_m):
		abs_m *= 10.0
		exponent -= 1
	mantissa = sign_val * abs_m


func add(other: BigNumber) -> BigNumber:
	if other.is_zero():
		return duplicate_bn()
	if is_zero():
		return other.duplicate_bn()
	var diff: int = exponent - other.exponent
	if diff > MAX_ADD_EXP_DIFF:
		return duplicate_bn()
	if diff < -MAX_ADD_EXP_DIFF:
		return other.duplicate_bn()
	if diff >= 0:
		var scaled: float = other.mantissa / pow(10.0, float(diff))
		return BigNumber.new(mantissa + scaled, exponent)
	else:
		var scaled_self: float = mantissa / pow(10.0, float(-diff))
		return BigNumber.new(scaled_self + other.mantissa, other.exponent)


func add_float(value: float) -> BigNumber:
	return add(BigNumber.from_float(value))


func sub(other: BigNumber) -> BigNumber:
	return add(other.negated())


func sub_float(value: float) -> BigNumber:
	return add(BigNumber.from_float(-value))


func mul(other: BigNumber) -> BigNumber:
	if is_zero() or other.is_zero():
		return BigNumber.zero()
	return BigNumber.new(mantissa * other.mantissa, exponent + other.exponent)


func mul_float(factor: float) -> BigNumber:
	if is_zero() or is_zero_approx(factor) or is_nan(factor) or is_inf(factor):
		return BigNumber.zero()
	return mul(BigNumber.from_float(factor))


func div(other: BigNumber) -> BigNumber:
	if is_zero() or other.is_zero():
		return BigNumber.zero()
	return BigNumber.new(mantissa / other.mantissa, exponent - other.exponent)


func div_float(divisor: float) -> BigNumber:
	if is_zero() or is_zero_approx(divisor) or is_nan(divisor) or is_inf(divisor):
		return BigNumber.zero()
	return div(BigNumber.from_float(divisor))


func pow_float(power: float) -> BigNumber:
	if is_zero_approx(power):
		return BigNumber.one()
	if is_zero():
		return BigNumber.zero()
	if mantissa < 0.0:
		return BigNumber.zero()
	var log10_val: float = (log(mantissa) / log(10.0) + float(exponent)) * power
	var new_exp: int = int(floor(log10_val))
	var frac: float = log10_val - float(new_exp)
	var new_mant: float = pow(10.0, frac)
	return BigNumber.new(new_mant, new_exp)


func pow_int(power: int) -> BigNumber:
	return pow_float(float(power))


func floor_val() -> BigNumber:
	if is_zero():
		return BigNumber.zero()
	if exponent < 0:
		return BigNumber.zero() if mantissa >= 0.0 else BigNumber.from_float(-1.0)
	if exponent < 15:
		return BigNumber.from_float(floor(to_float()))
	return duplicate_bn()


func cmp(other: BigNumber) -> int:
	if is_zero() and other.is_zero():
		return 0
	if mantissa < 0.0 and other.mantissa >= 0.0:
		return -1
	if mantissa >= 0.0 and other.mantissa < 0.0:
		return 1
	var sign_dir: int = -1 if mantissa < 0.0 else 1
	if exponent < other.exponent:
		return -1 * sign_dir
	if exponent > other.exponent:
		return 1 * sign_dir
	if is_equal_approx(mantissa, other.mantissa):
		return 0
	return (-1 if mantissa < other.mantissa else 1)


func gt(other: BigNumber) -> bool:
	return cmp(other) > 0


func gte(other: BigNumber) -> bool:
	return cmp(other) >= 0


func lt(other: BigNumber) -> bool:
	return cmp(other) < 0


func lte(other: BigNumber) -> bool:
	return cmp(other) <= 0


func eq(other: BigNumber) -> bool:
	return cmp(other) == 0


static func max_val(a: BigNumber, b: BigNumber) -> BigNumber:
	return a.duplicate_bn() if a.gte(b) else b.duplicate_bn()


static func min_val(a: BigNumber, b: BigNumber) -> BigNumber:
	return a.duplicate_bn() if a.lte(b) else b.duplicate_bn()


static func clamp_val(val: BigNumber, min_bn: BigNumber, max_bn: BigNumber) -> BigNumber:
	if val.lt(min_bn):
		return min_bn.duplicate_bn()
	if val.gt(max_bn):
		return max_bn.duplicate_bn()
	return val.duplicate_bn()


func to_float() -> float:
	if is_zero():
		return 0.0
	if exponent > 307:
		return 1e307 if mantissa > 0.0 else -1e307
	if exponent < -307:
		return 0.0
	return mantissa * pow(10.0, float(exponent))


func format(decimals: int = 2) -> String:
	if is_zero():
		return "0"
	var sign_prefix: String = "-" if mantissa < 0.0 else ""
	var abs_m: float = absf(mantissa)
	if exponent < 0:
		var val: float = abs_m * pow(10.0, float(exponent))
		return "%s%.*f" % [sign_prefix, decimals, val]
	if exponent < 3:
		var whole: float = abs_m * pow(10.0, float(exponent))
		if is_equal_approx(whole, round(whole)):
			return "%s%d" % [sign_prefix, int(round(whole))]
		return "%s%.*f" % [sign_prefix, min(decimals, 1), whole]

	var tier: int = int(floor(float(exponent) / 3.0))
	if tier < SUFFIXES.size():
		var rem: int = exponent % 3
		var scaled: float = abs_m * pow(10.0, float(rem))
		# Handle rounding up at 999.995+
		var round_limit: float = 1000.0 - (0.5 * pow(10.0, float(-decimals)))
		if scaled >= round_limit and tier + 1 < SUFFIXES.size():
			scaled /= 1000.0
			tier += 1
		var formatted_num: String = ("%.*f" % [decimals, scaled]).rstrip("0").rstrip(".")
		return "%s%s%s" % [sign_prefix, formatted_num, SUFFIXES[tier]]

	var sci_num: String = ("%.*f" % [decimals, abs_m]).rstrip("0").rstrip(".")
	return "%s%se+%d" % [sign_prefix, sci_num, exponent]
