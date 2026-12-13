extends RefCounted

# harm: 1 (barely a threat) .. 10 (catastrophic). Hidden from the player.
const DATA := [
	{"label": "DRUG DEALER", "generic": ["Cash-based income.", "Two prior arrests, no convictions.", "Customers describe him as 'reliable'."], "variants": [
		{"harm": 2, "occ": "Record store clerk", "clues": ["Most clients are over forty.", "Grows product in a spare bedroom.", "Has never owned a weapon."], "news": ["Neighbors Mourn Closing of Beloved Record Store", "The friendly clerk was arrested for selling marijuana. Regulars say the street feels emptier."], "obit": "He sold weed to his neighbors and lent records to their kids. That was all."},
		{"harm": 6, "occ": "Unemployed", "clues": ["Runs a corner with three teenagers.", "Recently bought a handgun.", "Owes money to people further up."], "news": ["Teen Wounded in Corner Dispute", "A 16-year-old lookout was shot during a turf argument on Elm Street."], "obit": "He was pulling neighborhood kids into a turf war that was about to turn deadly."},
		{"harm": 9, "occ": "Delivery driver", "clues": ["Cuts supply to stretch profits.", "Three customers hospitalized this year.", "Doesn't use his own product."], "news": ["Overdose Wave Hits Hollow Creek", "Seven overdoses in one night. Police suspect a poisoned batch."], "obit": "He was cutting his pills with fentanyl. His next batch would have killed dozens."}]},
	{"label": "DRUG USER", "generic": ["Lives alone.", "One prior possession charge.", "Family has stopped calling."], "variants": [
		{"harm": 1, "occ": "Nurse's aide", "clues": ["Just completed day 20 of a program.", "Started using after a back injury.", "Visits her mother every Sunday."], "news": ["Local Woman Celebrates One Year Sober", "She now volunteers at the clinic that helped her recover."], "obit": "She was 20 days clean and about to make it. She would have spent her life helping others."},
		{"harm": 4, "occ": "Former mechanic", "clues": ["Pawned his late father's tools.", "Several break-ins near his block.", "Stopped answering his sponsor."], "news": ["String of Car Break-Ins on Maple Ave", "Police connect a series of thefts to one desperate man."], "obit": "He was robbing his neighbors to feed a habit. He had hurt no one yet, but the debts were growing."},
		{"harm": 6, "occ": "School bus driver", "clues": ["Uses before early shifts.", "Two near-misses reported this month.", "Passed his last random test."], "news": ["School Bus Crashes Into Ditch", "Eleven children treated for injuries. The driver tested positive."], "obit": "He was getting high before driving kids to school. Sooner or later it would have ended in a crash."}]},
	{"label": "SERIAL KILLER", "generic": ["Linked to multiple disappearances.", "No criminal record.", "Keeps to himself."], "variants": [
		{"harm": 4, "occ": "Retired locksmith", "clues": ["Victims all had abuse records.", "Last linked death: 14 months ago.", "Recently diagnosed with cancer."], "news": ["Accused Abuser Found Dead", "A man out on bail for assault was found dead. The town is quietly split."], "obit": "He only hunted abusers. He was dying anyway, and his list was almost done."},
		{"harm": 10, "occ": "Hospital night janitor", "clues": ["Five linked deaths in two years.", "Interval between deaths is shrinking.", "Just applied for a pediatric ward job."], "news": ["Two Patients Die Overnight at St. Mary's", "Hospital officials call the deaths 'unexplained'. An investigation is open."], "obit": "He was killing patients at a faster and faster rate. He'd never have stopped on his own."},
		{"harm": 7, "occ": "Long-haul trucker", "clues": ["Linked deaths in four states.", "Rarely stays in Hollow Creek.", "Bought a property outside town."], "news": ["Hitchhiker Missing Off Route 9", "A college student was last seen getting into a truck."], "obit": "He was settling down in Hollow Creek, which meant his next victims would be local."}]},
	{"label": "CHILD PREDATOR", "generic": ["Registered offender status: unclear.", "Lives near a school.", "Neighbors call him 'quiet'."], "variants": [
		{"harm": 10, "occ": "Youth league coach", "clues": ["Volunteers with three youth programs.", "Parents praise his 'special attention'.", "Previous town asked him to leave."], "news": ["Youth Coach Arrested, More Victims Come Forward", "Parents are reeling as the investigation expands to three programs."], "obit": "He had access to dozens of children, and more victims were coming."},
		{"harm": 2, "occ": "Accountant", "clues": ["Attends weekly therapy.", "Has never had contact with a child.", "Turned himself in to a counselor."], "news": ["Prevention Program Expands in County", "An anonymous participant credits the program with keeping kids safe."], "obit": "He had never acted on it. He was in therapy and doing everything right to keep it that way."},
		{"harm": 5, "occ": "Warehouse worker", "clues": ["Convicted twelve years ago.", "Wears a monitoring device.", "Parole officer checks in weekly."], "news": ["Parolee Violates Monitoring Order", "A registered offender was found near Lincoln Elementary. He's back in custody."], "obit": "He was a past offender under heavy watch. The risk was real, but it was being managed."}]},
	{"label": "WAR CRIMINAL", "generic": ["Lives under an assumed name.", "Immigrated decades ago.", "Requested by two foreign tribunals."], "variants": [
		{"harm": 3, "age": 91, "occ": "Retired", "clues": ["Ordered a village massacre in 1971.", "Has dementia.", "Hasn't left his house in a year."], "news": ["Tribunal Case Stalls Over Suspect's Health", "Survivors fear he will die before he faces justice."], "obit": "What he did was monstrous, but that was fifty years ago. He was no longer a danger to anyone."},
		{"harm": 9, "occ": "'Import consultant'", "clues": ["Still brokers weapons shipments.", "Funds a militia overseas.", "Travels on three passports."], "news": ["Arms Shipment Linked to Village Attack Abroad", "Weapons traced back to a Hollow Creek shell company."], "obit": "He was still arming a militia. Thousands of people overseas were in danger because of him."},
		{"harm": 4, "occ": "Night security guard", "clues": ["Was a conscript at 19.", "Guarded a prison camp.", "Has testified against his commanders."], "news": ["Former Guard's Testimony Convicts General", "His statement helped secure a conviction for war crimes."], "obit": "He took part in horrors as a teenager. He spent his life trying to bring the men above him to justice."}]},
	{"label": "DRUNK DRIVER", "generic": ["One DUI on record.", "Drives a pickup.", "A regular at every bar in town."], "variants": [
		{"harm": 3, "occ": "Insurance agent", "clues": ["Arrested once after his divorce.", "Sold his car last month.", "Takes the bus now."], "news": ["Bus Ridership Up in Hollow Creek", "Officials credit new late-night routes."], "obit": "He made one terrible mistake, and he'd already stopped driving."},
		{"harm": 8, "occ": "Roofer", "clues": ["License suspended twice.", "Still drives every night.", "Hit a mailbox last week."], "news": ["Family of Four Struck on Highway 12", "The other driver fled the scene with a suspended license."], "obit": "He drove drunk every night with no license. It was only a matter of time before he killed someone."},
		{"harm": 5, "occ": "Bar owner", "clues": ["Drives home after closing.", "Never been in a crash.", "Lives two blocks from her bar."], "news": ["Pedestrian Clipped Near Downtown Bar", "A man walking home was hospitalized with a broken leg."], "obit": "She drove home drunk every night and got lucky every time, until she didn't."}]},
	{"label": "EMBEZZLER", "generic": ["Handles other people's money.", "Lives beyond visible means.", "Audit pending."], "variants": [
		{"harm": 2, "occ": "Payroll clerk", "clues": ["Took $9,000 over two years.", "Mother has unpaid hospital bills.", "Plans to pay it back."], "news": ["Clerk Charged With Small Theft", "Coworkers have started a fundraiser for her mother's care."], "obit": "She stole to keep her mother alive. Nobody else got hurt."},
		{"harm": 7, "occ": "Pension fund manager", "clues": ["Manages retirement savings for 3,000 people.", "Recently bought a yacht.", "Moving assets offshore."], "news": ["City Pension Fund Collapses", "Thousands of retirees lose their savings. The manager is missing."], "obit": "He was about to drain the pensions of an entire town."},
		{"harm": 5, "occ": "Church treasurer", "clues": ["The food bank's budget keeps shrinking.", "Bought a second house.", "Beloved by the congregation."], "news": ["Food Bank Closes Its Doors", "The pantry's account was mysteriously empty. Families are turned away."], "obit": "He was stealing from a food bank while local families went hungry."}]},
	{"label": "ARSONIST", "generic": ["Fascinated by fire since childhood.", "Near three recent fires.", "Owns a lot of lighter fluid."], "variants": [
		{"harm": 3, "occ": "Landlord", "clues": ["His fires are always in empty buildings.", "Collects the insurance.", "Checks that buildings are vacant."], "news": ["Vacant Warehouse Burns", "No injuries. The insurance company is investigating."], "obit": "He burned empty buildings for insurance money. He was careful never to hurt anyone."},
		{"harm": 8, "occ": "Volunteer firefighter", "clues": ["Always first on scene.", "Each fire has been larger than the last.", "Recently studied apartment layouts."], "news": ["Apartment Fire Kills Two", "Investigators say it was set deliberately. A firefighter is questioned."], "obit": "He set fires so he could be the hero. The next one was an occupied apartment."},
		{"harm": 5, "occ": "High school senior", "clues": ["Burned his abusive stepfather's shed.", "No fires since.", "Seeing a counselor."], "news": ["Brush Fire Scorches Park", "Officials say a teenager's bonfire got out of hand."], "obit": "He was a hurting kid with matches. He might have outgrown it or might not."}]},
	{"label": "ABUSER", "generic": ["Two domestic calls to the address.", "Partner never pressed charges.", "Charming in public."], "variants": [
		{"harm": 9, "occ": "Police sergeant", "clues": ["Reports against him keep disappearing.", "His partner was hospitalized in March.", "Just bought a gun for the house."], "news": ["Woman Killed in Domestic Incident", "A sergeant has been placed on leave. Neighbors had called before."], "obit": "His partner would not have survived another year."},
		{"harm": 4, "occ": "Line cook", "clues": ["Partner moved out last month.", "Attending court-ordered classes.", "Has violated no orders yet."], "news": ["Protective Order Violated on Oak St.", "A man was arrested outside his ex's new home. No injuries."], "obit": "He was dangerous, but his partner had already gotten out."},
		{"harm": 7, "occ": "Youth pastor", "clues": ["Three children at home.", "The kids are often 'sick' from school.", "Wife works for him."], "news": ["Children Removed From Pastor's Home", "Child services steps in after a teacher's report."], "obit": "He controlled and hurt his whole family behind a smile."}]},
	{"label": "CORRUPT COP", "generic": ["14 years on the force.", "Several complaints, all dismissed.", "Well-connected downtown."], "variants": [
		{"harm": 3, "occ": "Patrol officer", "clues": ["Takes small bribes to skip tickets.", "Has never fired his weapon.", "Coaches Little League."], "news": ["Officer Suspended Over Ticket Bribes", "The department promises reform."], "obit": "He was a petty cop who took small bribes, not a violent one."},
		{"harm": 8, "occ": "Narcotics detective", "clues": ["Plants evidence for arrests.", "Protects one dealer's operation.", "An informant recently disappeared."], "news": ["Innocent Man Sentenced on Planted Evidence", "The defense says the drugs were planted. A key witness is missing."], "obit": "He was framing innocent people and protecting the real dealers."},
		{"harm": 6, "occ": "Evidence clerk", "clues": ["Seized guns go missing from lockup.", "Has a gambling debt.", "Clean service record."], "news": ["Stolen Police Gun Used in Robbery", "A weapon reported destroyed resurfaces in a liquor store shooting."], "obit": "He was selling confiscated guns back onto the street."}]},
	{"label": "CULT LEADER", "generic": ["Runs a farm outside town.", "Followers sign over property.", "Calls himself 'The Shepherd'."], "variants": [
		{"harm": 2, "occ": "Organic farmer", "clues": ["Followers can come and go freely.", "Mostly they meditate and garden.", "Pays his taxes."], "news": ["Commune Hosts Harvest Festival", "Residents enjoy free produce and a lot of incense."], "obit": "His 'cult' was mostly vegetables and bad poetry."},
		{"harm": 9, "occ": "Former insurance salesman", "clues": ["Followers' phones confiscated.", "Preaching about 'the final night'.", "Ordered large quantities of sedatives."], "news": ["Tragedy at Shepherd's Farm", "Authorities find dozens of followers dead after a 'final ceremony'."], "obit": "He was days away from leading his followers to their deaths."},
		{"harm": 5, "occ": "Self-help author", "clues": ["Followers pay $5,000 a seminar.", "Several families are now bankrupt.", "Isolates recruits from relatives."], "news": ["Families Plead for Return of Loved Ones", "Parents protest outside a seminar retreat."], "obit": "He was bleeding families dry and tearing them apart."}]},
	{"label": "SCAMMER", "generic": ["Many phone numbers.", "Works from home.", "Comes into a lot of money suddenly."], "variants": [
		{"harm": 6, "occ": "'Tech support'", "clues": ["Targets the elderly exclusively.", "Drained a widow's savings in May.", "Runs a team of six."], "news": ["Elderly Man Loses Life Savings to Phone Scam", "He'd planned to leave the money to his grandchildren."], "obit": "He was preying on lonely elderly people one phone call at a time."},
		{"harm": 2, "occ": "College student", "clues": ["Sells fake concert tickets online.", "Mostly scams ticket scalpers.", "Pays his tuition with it."], "news": ["Scalpers Fooled by Fake Tickets", "Few people are sympathetic."], "obit": "He mostly scammed scalpers. Hard to feel sorry for them."},
		{"harm": 4, "occ": "Contractor", "clues": ["Takes deposits, never finishes jobs.", "Moves towns every year.", "Several small-claims suits."], "news": ["Storm Victims Scammed by Fake Contractor", "Families who lost roofs also lost their deposits."], "obit": "He took money from storm victims and vanished."}]},
]

const FIRST_M := ["Dale", "Marcus", "Curtis", "Travis", "Eddie", "Wade", "Darnell", "Leon", "Gary", "Rusty", "Luis", "Floyd", "Hank", "Dwayne", "Ray"]
const FIRST_F := ["Rhonda", "Tammy", "Lorraine", "Denise", "Bonnie", "Shirley", "Patrice", "Yolanda", "Gloria", "Mavis", "Renee", "Darlene"]
const LAST := ["Hollis", "Pruitt", "Vance", "Okafor", "Delgado", "Brennan", "Thibodeaux", "Mercer", "Kowalski", "Whitlock", "Ames", "Castillo", "Fenn", "Garrity", "Nguyen", "Royce", "Stroud", "Larkin"]
const NIGHT_PLANS := [["DRUG DEALER", "DRUG USER"], ["SERIAL KILLER", "CHILD PREDATOR", "WAR CRIMINAL"], []]

static func find(label: String) -> Dictionary:
	for a in DATA:
		if a["label"] == label:
			return a
	return {}

static func generate(night: int, rng: RandomNumberGenerator) -> Array:
	var labels: Array = []
	if night - 1 < NIGHT_PLANS.size():
		labels = NIGHT_PLANS[night - 1].duplicate()
	var pool: Array = []
	for a in DATA:
		if not labels.has(a["label"]):
			pool.append(a["label"])
	while labels.size() < 3:
		var pick = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(pick)
		labels.append(pick)
	# shuffle
	for i in range(labels.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var t = labels[i]; labels[i] = labels[j]; labels[j] = t
	var used_names := {}
	var souls: Array = []
	for label in labels:
		var a = find(label)
		var v = a["variants"][rng.randi_range(0, a["variants"].size() - 1)]
		var firsts: Array = FIRST_F if v["obit"].begins_with("She") else FIRST_M
		var name := ""
		while name == "" or used_names.has(name):
			name = firsts[rng.randi_range(0, firsts.size() - 1)] + " " + LAST[rng.randi_range(0, LAST.size() - 1)]
		used_names[name] = true
		var clues: Array = v["clues"].duplicate()
		var c1 = clues[rng.randi_range(0, clues.size() - 1)]
		clues.erase(c1)
		var c2 = clues[rng.randi_range(0, clues.size() - 1)]
		var g = a["generic"][rng.randi_range(0, a["generic"].size() - 1)]
		var notes = [c1, g, c2]
		souls.append({
			"label": label, "name": name, "age": v.get("age", rng.randi_range(24, 67)),
			"occ": v["occ"], "notes": notes, "harm": v["harm"], "news": v["news"], "obit": v["obit"],
			"case": rng.randi_range(1000, 9999)})
	return souls
