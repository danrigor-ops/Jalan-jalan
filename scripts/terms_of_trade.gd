extends RefCounted

const Town = preload("res://scripts/pekan_lama.gd")
const Port = preload("res://scripts/pelabuhan_besar.gd")

enum Stage { OFFER, DEVI, AZMAN, ELAINE, CHOOSE, COMPLETE }
enum Outcome { UNDECIDED, CHARTER, CONTRACT }

const SHOP_BONUS := 5
const SIGNING_PAY := 140
const DOCK_BONUS := 15

const STEPS := {
	Stage.OFFER: {
		"port": false, "spot": Town.SHOP, "objective": "Ask Uncle Lim about the berth",
		"speaker": "UNCLE LIM", "lines": [
			"The lease is on hold, but someone still has to run the berth.",
			"Devi has a traders' charter. Hear her out before you sign anything."
		]
	},
	Stage.DEVI: {
		"port": false, "spot": Town.KASET, "objective": "Get Devi's charter at Kaset 97",
		"speaker": "DEVI", "lines": [
			"We can share the morning slot and split the freight costs.",
			"Lim's sales and mine would improve. Take the charter to Azman."
		]
	},
	Stage.AZMAN: {
		"port": true, "spot": Port.COOP, "objective": "Take the charter to Azman at Koperasi Bayu",
		"speaker": "AZMAN", "lines": [
			"Megajaya offered a paid deal if their trucks get the morning slot.",
			"The crews are split. Take both proposals to Elaine at the port office."
		]
	},
	Stage.ELAINE: {
		"port": true, "spot": Port.OFFICE, "objective": "Bring both proposals to Elaine",
		"speaker": "ELAINE TAN", "lines": [
			"Your two shops can share the morning slot under Devi's charter.",
			"Or Megajaya can take the slot and pay you and the dock crews more.",
			"The traders asked you to decide. Read both terms before you sign."
		]
	},
	Stage.CHOOSE: {
		"port": true, "spot": Port.OFFICE,
		"objective": "Choose the port agreement at Elaine's office"
	}
}

static func outcome_label(outcome: Outcome) -> String:
	if outcome == Outcome.CHARTER:
		return "Traders' charter"
	if outcome == Outcome.CONTRACT:
		return "Megajaya contract"
	return ""
