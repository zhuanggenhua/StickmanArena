extends RefCounted

# Actor identity determines only starting equipment. A copied action keeps
# the appearance of the skill the player cast. Basics have no binding.
const INITIAL := {"soldier": &"spartan", "animeMan": &"martial"}
const BINDINGS := {
	"010": &"spartan", "011": &"spartan", "012": &"spartan", "013": &"spartan",
	"020": &"spartan", "021": &"spartan", "022": &"spartan", "023": &"spartan",
	"030": &"spartan", "031": &"spartan", "032": &"spartan", "033": &"spartan",
	"040": &"spartan", "041": &"spartan", "042": &"spartan",
	"110": &"ninja", "111": &"ninja", "112": &"martial", "113": &"martial",
	"120": &"martial", "121": &"ninja", "122": &"martial", "123": &"martial",
	"130": &"martial", "131": &"ninja", "132": &"martial", "133": &"ninja",
	"140": &"martial", "141": &"martial", "142": &"ninja",
}


static func resolve(current: StringName, selected: String) -> StringName:
	return BINDINGS.get(selected, current)
