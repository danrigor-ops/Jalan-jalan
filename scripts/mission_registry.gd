extends RefCounted

const ENTRIES := [
	{"id": "M01", "name": "The First Delivery", "needs": []},
	{"id": "M02", "name": "The Last Bus", "needs": ["M01"]},
	{"id": "M03", "name": "Kaset 97", "needs": ["M02"]},
	{"id": "M04", "name": "Licence to Stall", "needs": ["M03"]},
	{"id": "M05", "name": "Somebody Else's Van", "needs": ["M03"]},
	{"id": "M06", "name": "Closing Time", "needs": ["M04", "M05"]},
	{"id": "M07", "name": "The Megajaya Lease", "needs": ["M06"]},
	{"id": "M08", "name": "Terms of Trade", "needs": ["M07"]},
	{"id": "M09", "name": "High Water", "needs": ["M08"]}
]

var completed: Array[String] = []

func sync_legacy(game) -> void:
	# Derive existing milestones without awarding their money a second time.
	if game.job >= game.Job.AWNING_READY:
		record("M01")
	if game.job >= game.Job.LAST_BUS_DONE:
		record("M02")
	if game.job >= game.Job.COMPLETE:
		record("M03")
	if game.job >= game.Job.PORT_STORY_DONE:
		record("M07")
	if game.trade_outcome != game.Terms.Outcome.UNDECIDED:
		record("M08")
	if game.storm.stage == game.HighWater.Stage.COMPLETE:
		record("M09")

func record(id: String) -> bool:
	if id in completed:
		return false
	completed.append(id)
	return true

func available(id: String) -> bool:
	for entry in ENTRIES:
		if entry.id == id:
			for required: String in entry.needs:
				if required not in completed:
					return false
			return id not in completed
	return false

func restore(save: ConfigFile) -> void:
	completed.clear()
	var stored: Variant = save.get_value("campaign", "completed", [])
	if stored is not Array:
		return
	for entry in ENTRIES:
		if entry.id in stored:
			record(entry.id)

func save_to(save: ConfigFile) -> void:
	save.set_value("campaign", "version", 1)
	save.set_value("campaign", "completed", completed)
