extends RefCounted

# Station furnishings share the shell and surface palette of each environment.
# Countertops and large equipment have colliders. Small dressing and markings
# are visual, keeping the student mark and approach aisle free.
const Geo = preload("res://scripts/world/Geometry.gd")
const Sets = preload("res://scripts/english/conversation/ConversationSets.gd")
const Layout = preload("res://scripts/english/conversation/ConversationLayout.gd")

const WALNUT := Color("5c4330")
const OAK := Color("7a5a40")
const STONE := Color("e9e4da")
const STEEL := Color("5d6870")
const DARK := Color("2e3a44")
const PLASTIC := Color("557888")
const PAPER := Color("f4f0e6")
const INK := Color("203341")
const GOLD := Color("d2a75f")

static func build(id: String, root: Node3D) -> Dictionary:
	root.position = Layout.STATION_OFFSETS.get(id,Vector3.ZERO)
	var title := ""
	var reveals := {}
	match id:
		"hotel_reception":
			Sets.hotel_reception(root)
			monitor(root,Vector3(-0.78,1.09,-1.86),"RESERVATIONS")
			sheet(root,Vector3(0.42,1.09,-1.61),"KEY CARD")
			Sets.plaque(root,"← LIFT    ·    BREAKFAST",Vector3(-1.82,2.23,-3.18),1.25,Color("2b2523"),Color("ead29d"),32,0.0026)
		"hotel_guest_services":
			title = "GUEST SERVICES"
			counter(root,2.00,0.95,"wood",OAK,"marble",STONE)
			folded_towels(root,Vector3(-0.64,0.978,-1.76))
			Geo.box(root,Vector3(0.56,1.04,-1.75),Vector3(0.20,0.12,0.15),DARK)
			Geo.box(root,Vector3(0.56,1.105,-1.75),Vector3(0.022,0.02,0.036),Color("3fa677"),0,0.3)
			telephone(root,Vector3(0.78,0.98,-1.91))
			sheet(root,Vector3(0.41,0.982,-1.61),"WAKE-UP CALLS")
			Sets.plaque(root,"GYM / SPA ↓",Vector3(-1.75,2.05,-2.6),1.1,Color("2b2523"))
		"hotel_room_move":
			title = "ROOM ASSISTANCE"
			counter(root,1.70,0.98,"wood",OAK,"marble",STONE)
			suitcase(root,Vector3(-1.45,0,-1.15),Color("6b4430"))
			sheet(root,Vector3(-0.58,1.008,-1.64),"ROOM REPORT")
			key_cards(root,Vector3(0.56,1.01,-1.7))
			two_column_plan(root,Vector3(-1.55,1.74,-2.93),"STREET","GARDEN")
		"hotel_checkout":
			title = "CHECK-OUT"
			counter(root,1.95,1.02,"wood",OAK,"marble",STONE)
			Sets.luggage_trolley(root)
			Sets.plaque(root,"LUGGAGE STORE →",Vector3(2.33,2.48,-2.82),1.55)
			sheet(root,Vector3(-0.48,1.05,-1.61),"CLAIM TICKET")
			key_cards(root,Vector3(0.68,1.05,-1.68))
		"hotel_billing":
			title = "DUTY MANAGER"
			desk(root,"wood",WALNUT,1.75)
			sheet(root,Vector3(-0.37,0.783,-1.54),"GUEST FOLIO",0.29)
			sheet(root,Vector3(0.38,0.783,-1.60),"CORRECTIONS")
			bench(root,Vector3(1.7,0,-1.22),1.0,"leather",Color("6b4430"))
			Sets.plaque(root,"BILLING",Vector3(-1.58,1.66,-2.64),1.0)
		"hotel_reservations":
			title = "RESERVATIONS"
			counter(root,1.95,0.98,"wood",OAK,"marble",STONE)
			monitor(root,Vector3(-0.69,1.01,-1.80),"AVAILABILITY")
			telephone(root,Vector3(0.53,1.02,-1.87))
			sheet(root,Vector3(0.60,1.01,-1.58),"FLEXIBLE RATE")
			two_column_plan(root,Vector3(-1.65,1.78,-2.93),"ARRIVALS","DEPARTURES")
		"hotel_lost_property":
			title = "LOST PROPERTY"
			counter(root,2.00,0.96,"wood",OAK,"marble",STONE)
			var shelf := Vector3(-1.68,0,-2.82)
			Sets.surface(root,"wood",shelf+Vector3(0,0.69,0),Vector3(1.02,1.38,0.39),WALNUT,true)
			for i in 3:
				storage_bin(root,shelf+Vector3(0,0.16+i*0.44,0.233),"L / %02d" % (i+1))
			sheet(root,Vector3(-0.54,0.99,-1.63),"CLAIM FORM")
			Geo.box(root,Vector3(0.60,1.058,-1.77),Vector3(0.32,0.14,0.25),Color("a9916d"))
		"airport_checkin":
			Sets.airport_checkin(root)
			monitor(root,Vector3(1.38,0.78,-2.05),"SCALE")
		"airport_information":
			title = "TERMINAL INFORMATION"
			counter(root,1.45,0.91,"laminate",PAPER,"powder",DARK)
			two_column_plan(root,Vector3(-1.53,1.85,-2.95),"THIS TERMINAL","OTHER TERMINAL")
			Sets.plaque(root,"PHARMACY  ·  LIFTS  ·  TOILETS",Vector3(1.77,2.52,-3.17),1.72,Color("142437"),Color("cce7ff"),32,0.0026)
			sheet(root,Vector3(0.47,0.94,-1.63),"TERMINAL MAP")
			Geo.box(root,Vector3(0.52,0.42,-1.516),Vector3(0.19,0.28,0.012),Color("356883"))
			Geo.text(root,"i",Vector3(0.52,0.42,-1.507),50,0.004,Color.WHITE)
		"airport_security":
			security(root)
		"airport_transfer":
			title = "FLIGHT CONNECTIONS"
			counter(root,1.92,0.95,"laminate",PAPER,"powder",DARK)
			monitor(root,Vector3(-0.61,0.98,-1.85),"CONNECTIONS")
			sheet(root,Vector3(0.54,0.98,-1.61),"TRANSFER PASS")
			Sets.plaque(root,"TRANSFER ROUTES  →",Vector3(2.02,2.51,-3.14),1.67)
			Sets.plaque(root,"A / B        C / D",Vector3(-1.23,2.46,-3.14),1.3)
		"airport_rebooking":
			title = "AIRLINE ASSISTANCE"
			counter(root,2.07,0.93,"laminate",PAPER,"powder",DARK)
			monitor(root,Vector3(-0.63,0.96,-1.79),"REBOOKING")
			telephone(root,Vector3(0.66,0.96,-1.91))
			sheet(root,Vector3(0.60,0.96,-1.63),"VOUCHER")
			Sets.plaque(root,"FLIGHT CHANGES  /  HELP",Vector3(-1.82,1.74,-2.55),1.4,Color("27425a"),Color.WHITE,33,0.0025)
		"airport_baggage":
			title = "BAGGAGE SERVICES"
			counter(root,1.63,0.91,"laminate",PAPER,"powder",DARK)
			Sets.surface(root,"powder",Vector3(-2.22,0.24,-1.5),Vector3(1.18,0.48,2.74),STEEL,true)
			Sets.surface(root,"rubber",Vector3(-2.22,0.503,-1.5),Vector3(0.97,0.055,2.65))
			suitcase(root,Vector3(-2.22,0.53,-0.89),Color("40535e"))
			suitcase(root,Vector3(-2.22,0.53,-2.11),Color("695144"))
			Sets.plaque(root,"ARRIVALS  ·  BELT 2",Vector3(-2.13,1.78,-2.84),1.5)
			sheet(root,Vector3(0.40,0.94,-1.63),"BAGGAGE REPORT")
		"airport_gate":
			title = "DEPARTURE GATE"
			counter(root,1.53,0.97,"laminate",PAPER,"powder",DARK)
			bench(root,Vector3(-2.2,0,0.58),2.15,"leather",Color("2f4f6f"))
			Sets.surface(root,"powder",Vector3(1.28,0.53,-1.49),Vector3(0.28,1.06,0.30),STEEL,true)
			monitor(root,Vector3(1.28,1.07,-1.49),"SCAN PASS",0.25)
			Geo.box(root,Vector3(1.28,1.091,-1.315),Vector3(0.18,0.014,0.012),Color("79e1b4"),0,0.5)
			Sets.plaque(root,"WAIT HERE   ·   BOARDING →",Vector3(-1.62,2.48,-3.16),1.78,Color("17324a"),Color.WHITE,35,0.0027)
			suitcase(root,Vector3(-1.31,0,-0.85),Color("685041"))
		"restaurant_host":
			title = "WELCOME"
			counter(root,1.08,1.04,"wood",WALNUT,"marble",Color("3a3633"))
			sheet(root,Vector3(0,1.074,-1.61),"WAITING LIST",0.28)
			bench(root,Vector3(2.04,0,-1.34),1.32,"leather",Color("6b2f2a"))
			Sets.plaque(root,"PLEASE WAIT TO BE SEATED",Vector3(-1.58,2.2,-2.4),1.51,Color("2b2523"),Color("f3d9a4"),34,0.0026)
		"restaurant_corner":
			title = "CORNER TABLE"
			Sets.restaurant_table(root,true)
		"restaurant_order":
			title = "DINING ROOM"
			Sets.restaurant_table(root,true)
		"restaurant_allergy":
			title = "KITCHEN ENQUIRIES"
			Sets.restaurant_table(root,true)
			Sets.plaque(root,"PLEASE ASK ABOUT INGREDIENTS",Vector3(-1.55,2.31,-2.60),1.58,Color("283b32"),Color("ece8df"),31,0.0029)
			sheet(root,Vector3(-0.37,0.778,-1.84),"KITCHEN CHECK")
		"restaurant_payment":
			title = "TABLE SERVICE"
			Sets.restaurant_table(root,false)
			sheet(root,Vector3(-0.37,0.778,-1.69),"BILL")
			payment_terminal(root,Vector3(0.28,0.777,-1.68))
		"restaurant_complaint":
			title = "RESTAURANT MANAGER"
			Sets.restaurant_table(root,false)
			var original := food(root,Vector3(-0.26,0.786,-1.40),Color("8c6245"))
			var replacement := food(root,Vector3(-0.26,0.786,-1.40),Color("b8753c"))
			replacement.hide()
			reveals["replacement"] = [original,replacement]
		"restaurant_booking":
			title = "RESERVATIONS · PHONE"
			desk(root,"wood",WALNUT,1.66)
			telephone(root,Vector3(0.48,0.78,-1.63))
			sheet(root,Vector3(-0.43,0.783,-1.56),"BOOKING DIARY")
			two_column_plan(root,Vector3(-1.58,1.76,-2.64),"MAIN ROOM","STEP-FREE ENTRY")
			Sets.plaque(root,"PHONE CONVERSATION",Vector3(1.63,1.81,-2.38),1.50)
		"restaurant_takeaway":
			title = "TAKEAWAY COLLECTION"
			counter(root,1.79,0.98,"wood",WALNUT,"marble",Color("3a3633"))
			package_box(root,Vector3(-0.47,1.006,-1.64),Vector3(0.34,0.09,0.26))
			package_box(root,Vector3(-0.15,1.006,-1.58),Vector3(0.20,0.075,0.16))
			sheet(root,Vector3(0.57,1.005,-1.60),"ORDER SLIP")
			monitor(root,Vector3(0.64,1.01,-1.91),"COLLECTION")
		_:
			return {}
	if title != "":
		Sets.plaque(root,title,Vector3(0,2.82,-2.98),2.38,Color("172b38"),Color("f2e5c9"),39,0.0035)
	var ticket_height := {
		"hotel_checkout":1.051, "airport_checkin":1.09,
		"airport_rebooking":0.96, "airport_baggage":0.943,
	}.get(id,0.0) as float
	if ticket_height > 0.0:
		var ticket := Node3D.new()
		root.add_child(ticket)
		sheet(ticket,Vector3(0.23,ticket_height,-1.61),"PASS" if id.begins_with("airport") else "TICKET",0.15)
		ticket.hide()
		reveals["ticket"] = [null,ticket]
	# The sign is side-mounted and is only used for details already disclosed
	# in learning. Exam and free AI retain the identical physical station.
	var status := Node3D.new()
	status.name = "StationStatus"
	root.add_child(status)
	status.position = Vector3(1.54,1.93,-2.68) if id != "airport_security" else Vector3(-2.68,1.68,-2.96)
	var plate := Geo.bevel(status,Vector3(0,0,-0.025),Vector3(1.45,0.49,0.035),Color("12222d"),0.0,0.016)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Geo.text(status,"",Vector3.ZERO,38,0.0018,Color("f6e2af"))
	label.width = 1.34/label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.hide()
	return {"status":status,"label":label,"reveals":reveals}

static func counter(root: Node3D, width: float, height: float, finish: String, color: Color, top: String, top_color: Color):
	Sets.surface(root,finish,Vector3(0,height*0.5,-1.81),Vector3(width,height,0.55),color,true)
	Sets.surface(root,top,Vector3(0,height+0.002,-1.81),Vector3(width+0.06,0.045,0.62),top_color)
	Sets.surface(root,finish,Vector3(0,height*0.49,-1.528),Vector3(width-0.16,height*0.78,0.012),color.darkened(0.21))
	Geo.box(root,Vector3(0,0.083,-1.527),Vector3(width-0.09,0.07,0.013),Color("2f3535"))

static func desk(root: Node3D, finish: String, color: Color, width: float):
	Sets.surface(root,finish,Vector3(0,0.74,-1.65),Vector3(width,0.075,0.64),color,true)
	var legs := []
	for x in [-width*0.43,width*0.43]:
		for z in [-1.88,-1.41]:
			legs.append([Vector3(x,0.35,z),Vector3(0.07,0.7,0.07)])
	Sets.merged(root,"DeskLegs",legs,finish,color)

static func sheet(root: Node3D, at: Vector3, words: String, width := 0.22):
	Geo.box(root,at,Vector3(width,0.007,0.17),PAPER)
	var heading := Geo.text(root,words,at+Vector3(0,0.005,-0.052),29,0.00064,INK)
	heading.rotation.x = -PI/2
	var rules := []
	for i in 4:
		rules.append([at+Vector3(0.01,0.0045,-0.022+i*0.022),Vector3(width-0.070,0.001,0.002)])
	Geo.merged(root,"FormRules",rules,Geo.material(Color("a6aaa6")))

static func monitor(root: Node3D, at: Vector3, words: String, width := 0.42):
	Geo.box(root,at+Vector3(0,0.023,0),Vector3(width*0.51,0.043,0.16),DARK)
	Geo.box(root,at+Vector3(0,0.077,0),Vector3(0.05,0.13,0.053),STEEL)
	Geo.bevel(root,at+Vector3(0,0.203,0),Vector3(width,0.21,0.040),Color("18242c"),0.0,0.008)
	Geo.box(root,at+Vector3(0,0.203,0.024),Vector3(width-0.028,0.173,0.008),Color("223846"),0.0,0.09)
	Geo.text(root,words,at+Vector3(0,0.209,0.030),36,0.00084,Color("ceeaf4"))

static func two_column_plan(root: Node3D, at: Vector3, left: String, right: String):
	Geo.bevel(root,at,Vector3(1.39,0.74,0.051),Color("1b303d"),0.0,0.012)
	for i in 2:
		var x := -0.32 if i==0 else 0.32
		var label := left if i==0 else right
		Geo.text(root,label,at+Vector3(x,0.225,0.035),32,0.00125,Color("f0eadb"))
		var zone := Color("477e8a") if i==0 else Color("7d8e64")
		Geo.box(root,at+Vector3(x,-0.045,0.032),Vector3(0.51,0.30,0.006),zone)
		var paths := []
		for line in 3:
			paths.append([at+Vector3(x,-0.15+line*0.088,0.038),Vector3(0.41,0.015,0.006)])
		paths.append([at+Vector3(x+0.10,-0.06,0.038),Vector3(0.018,0.24,0.006)])
		Geo.merged(root,"PlanLines",paths,Geo.material(Color("d2d9d3")))
	Geo.box(root,at+Vector3(0,-0.11,0.036),Vector3(0.20,0.018,0.005),GOLD)

static func telephone(root: Node3D, at: Vector3):
	Geo.bevel(root,at+Vector3(0,0.033,0),Vector3(0.24,0.065,0.18),DARK,0.0,0.014)
	Geo.bevel(root,at+Vector3(-0.064,0.073,0),Vector3(0.053,0.039,0.17),Color("17222a"),0.0,0.009)
	var keys := []
	for i in 9: keys.append([at+Vector3(0.011+0.027*(i%3),0.071,-0.027+floori(i/3.0)*0.025),Vector3(0.015,0.009,0.014)])
	Geo.merged(root,"PhoneKeys",keys,Geo.material(Color("a0a9a7")))

static func folded_towels(root: Node3D, at: Vector3):
	for i in 3:
		Sets.surface(root,"linen",at+Vector3(0,0.025+i*0.049,i*0.014),Vector3(0.35,0.046,0.24),PAPER)

static func key_cards(root: Node3D, at: Vector3):
	for i in 2:
		Geo.bevel(root,at+Vector3(i*0.12,0.007,0),Vector3(0.092,0.013,0.061),Color("3c667b"),0.0,0.003)
		Geo.box(root,at+Vector3(i*0.12,0.015,0.016),Vector3(0.069,0.001,0.009),GOLD)

static func suitcase(root: Node3D, at: Vector3, color: Color):
	Geo.bevel(root,at+Vector3(0,0.27,0),Vector3(0.52,0.46,0.25),color,0.06,0.03)
	Geo.box(root,at+Vector3(0,0.525,0),Vector3(0.18,0.039,0.035),Color("282c2c"))
	for x in [-0.185,0.185]:
		for z in [-0.091,0.091]:
			Geo.box(root,at+Vector3(x,0.025,z),Vector3(0.056,0.054,0.048),DARK)
	Geo.box(root,at+Vector3(0.12,0.389,0.128),Vector3(0.083,0.113,0.006),PAPER)

static func bench(root: Node3D, at: Vector3, width: float, finish: String, color: Color):
	Sets.surface(root,finish,at+Vector3(0,0.425,0),Vector3(width,0.12,0.44),color,true)
	Sets.surface(root,finish,at+Vector3(0,0.67,-0.19),Vector3(width,0.42,0.075),color)
	var supports := []
	for x in [-width*0.4,width*0.4]:
		supports.append([at+Vector3(x,0.21,0),Vector3(0.085,0.41,0.32)])
	Geo.merged(root,"BenchSupports",supports,Geo.material(DARK))

static func storage_bin(root: Node3D, at: Vector3, words: String):
	Geo.bevel(root,at,Vector3(0.72,0.29,0.18),Color("485e64"),0.0,0.014)
	Geo.text(root,words,at+Vector3(0,0,0.096),32,0.00182,Color("dbe6e5"))

static func payment_terminal(root: Node3D, at: Vector3):
	Geo.bevel(root,at+Vector3(0,0.046,0),Vector3(0.15,0.083,0.21),Color("1f292d"),0,0.011)
	Geo.box(root,at+Vector3(0,0.09,-0.044),Vector3(0.108,0.006,0.07),Color("80b1a0"),0,0.2)
	var keys := []
	for i in 9: keys.append([at+Vector3(-0.03+0.03*(i%3),0.09,0.009+floori(i/3.0)*0.025),Vector3(0.021,0.009,0.014)])
	Geo.merged(root,"TerminalKeys",keys,Geo.material(Color("b4babc")))

static func package_box(root: Node3D, at: Vector3, size: Vector3):
	Geo.bevel(root,at+Vector3(0,size.y*0.5,0),size,Color("c2a782"),0,0.012)
	Geo.box(root,at+Vector3(0,size.y+0.004,0),Vector3(size.x*0.43,0.006,size.z*0.32),PAPER)

static func food(root: Node3D, at: Vector3, color: Color) -> Node3D:
	var meal := Node3D.new()
	root.add_child(meal)
	meal.position = at
	var course := Geo.cylinder(meal,Vector3(-0.025,0.017,0),0.066,0.034,color,0.0,12)
	course.scale = Vector3(1,1,0.65)
	for i in 3:
		Geo.cylinder(meal,Vector3(0.041,0.016,(i-1)*0.028),0.016,0.027,Color("7d914d"),0.0,7)
	return meal

static func security(root: Node3D):
	# One continuous belt, two viewpoints. Its scanner straddles the belt;
	# the passenger frame is beside it, with an unobstructed opening.
	Sets.surface(root,"powder",Vector3(-1.40,0.36,-0.64),Vector3(0.94,0.72,4.56),STEEL,true)
	Sets.surface(root,"rubber",Vector3(-1.40,0.756,-0.64),Vector3(0.76,0.059,4.52))
	var rails := []
	for side in [-1,1]:
		rails.append([Vector3(-1.40+side*0.42,0.803,-0.64),Vector3(0.052,0.069,4.54)])
		for z in [-2.68,-1.26,0.27,1.48]:
			rails.append([Vector3(-1.40+side*0.36,0.101,z),Vector3(0.12,0.20,0.26)])
	Sets.merged(root,"BeltRails",rails,"powder",STEEL)
	var scanner := []
	for x in [-1.88,-0.92]:
		scanner.append([Vector3(x,1.10,-1.02),Vector3(0.20,0.74,1.13)])
	scanner.append([Vector3(-1.40,1.56,-1.02),Vector3(1.16,0.28,1.13)])
	# Boxes above the conveyor and under the scanner share the same seam-free material.
	Sets.merged(root,"BaggageScanner",scanner,"powder",STEEL)
	var strips := []
	for i in 8:
		for z in [-1.596,-0.444]: strips.append([Vector3(-1.775+i*0.108,1.068,z),Vector3(0.095,0.57,0.023)])
	Sets.merged(root,"ScannerCurtain",strips,"rubber",Color("2b2f33"))
	Geo.text(root,"X-RAY",Vector3(-1.40,1.56,-0.451),34,0.0022,Color.WHITE)
	monitor(root,Vector3(-2.0,0.84,-0.14),"TRAYS",0.31)
	for z in [1.14,0.60,-1.89,-2.46]:
		tray(root,Vector3(-1.40,0.79,z))
	Geo.box(root,Vector3(-1.39,0.845,0.61),Vector3(0.31,0.025,0.24),Color("252f37"))
	var frame := []
	for x in [1.25,2.34]:
		Sets.surface(root,"powder",Vector3(x,1.10,-1.80),Vector3(0.16,2.20,0.31),STEEL,true)
		frame.append([Vector3(x,0.034,-1.80),Vector3(0.31,0.066,0.45)])
	frame.append([Vector3(1.795,2.29,-1.80),Vector3(1.25,0.20,0.31)])
	Sets.merged(root,"PassengerScreeningFrame",frame,"powder",STEEL)
	Geo.box(root,Vector3(2.34,1.84,-1.633),Vector3(0.049,0.084,0.015),Color("78cc9f"),0,0.5)
	Sets.plaque(root,"SECURITY SCREENING",Vector3(0,2.80,-3.12),2.30,Color("17324a"))
	Sets.plaque(root,"COLLECT BELONGINGS",Vector3(-2.57,2.53,-2.86),1.63,Color("17324a"),Color.WHITE,36,0.003)
	var markings := []
	for x in [1.22,2.37]:
		markings.append([Vector3(x,0.015,0.27),Vector3(0.046,0.005,2.22)])
	for z in [1.15,0.78,0.41]:
		markings.append([Vector3(1.79,0.016,z),Vector3(0.31,0.005,0.047)])
	Geo.merged(root,"ScreeningLane",markings,Geo.material(GOLD))

static func tray(root: Node3D, at: Vector3):
	var parts := [[at+Vector3(0,0.015,0),Vector3(0.61,0.035,0.46)]]
	for side in [-1,1]:
		parts.append([at+Vector3(side*0.29,0.049,0),Vector3(0.026,0.056,0.46)])
		parts.append([at+Vector3(0,0.049,side*0.217),Vector3(0.554,0.056,0.026)])
	Sets.merged(root,"SecurityTray",parts,"laminate",PLASTIC)
