extends RefCounted

# Shared interiors in stage-local coordinates. ConversationRoom caches the three
# shells and attaches the active station only. RoomSurfaces maps adjacent
# furniture and architectural pieces in world space with the PICO profile.
const Geo = preload("res://scripts/world/Geometry.gd")
const Surfaces = preload("res://scripts/world/RoomSurfaces.gd")
const Decor = preload("res://scripts/world/AcademyDecor.gd")
# Baked furniture (sofa, tables, chairs, seats, suitcases, bottles) in place of boxes.
const Models = preload("res://scripts/english/conversation/ConversationModels.gd")
const BRASS := Color("c9a45c")
# Hotel woods: dark walnut panels and trim, warm oak desk front.
const WALNUT := Color("5c4330")
const OAK := Color("7a5a40")

static func build(env_id: String, root: Node3D) -> void:
	match env_id:
		"hotel": hotel(root)
		"airport": airport(root)
		"restaurant": restaurant(root)

# Low floor marker. It moves with the active student position.
static func mark(root: Node3D) -> MeshInstance3D:
	return Geo.merged(root,"StudentMark",[
		[Vector3(0,0.017,0.28),Vector3(0.60,0.004,0.045)],
		[Vector3(0,0.017,-0.28),Vector3(0.60,0.004,0.045)],
		[Vector3(0.28,0.017,0),Vector3(0.045,0.004,0.51)],
		[Vector3(-0.28,0.017,0),Vector3(0.045,0.004,0.51)]],Geo.material(Color("e7b04f")))

static func surface(parent: Node3D, kind: String, at: Vector3, size: Vector3, color := Color(0,0,0,0), solid := false) -> MeshInstance3D:
	var node = Geo.solid(parent,at,size,Color.WHITE) if solid else Geo.box(parent,at,size,Color.WHITE)
	return Surfaces.apply(node,kind,color)

static func merged(parent: Node3D, node_name: String, parts: Array, kind: String, color: Color) -> MeshInstance3D:
	var node := Geo.merged(parent,node_name,parts,Surfaces.material(kind,color))
	node.set_meta("surface",kind)
	return node

static func plaque(parent: Node3D, words: String, at: Vector3, width: float, plate := Color("1b2733"), ink := Color("f1e7cf"), font := 40, pixel := 0.0042) -> Label3D:
	Geo.bevel(parent,at+Vector3(0,0,-0.03),Vector3(width,0.32,0.04),plate,0.0,0.01)
	return Geo.text(parent,words,at,font,pixel,ink)

static func floor_area(root: Node3D, kind: String, color: Color):
	surface(root,kind,Vector3(0,0.0,-0.4),Vector3(9.4,0.012,6.6),color)
	# Skirting along the back and the side walls.
	merged(root,"Skirting",[[Vector3(0,0.05,-3.24),Vector3(9.4,0.1,0.02)],[Vector3(-4.54,0.05,-0.4),Vector3(0.02,0.1,6.6)],[Vector3(4.54,0.05,-0.4),Vector3(0.02,0.1,6.6)]],"wood",WALNUT)

# --- Hotel ---------------------------------------------------------------
# Reception desk (oak front, marble top, brass bell), walnut wall panels with
# the RECEPTION sign and a key rack, wallpapered side wall with framed pictures,
# a leather sofa with a coffee table, a rug, plants, a floor lamp and a luggage
# trolley.
static func hotel(root: Node3D):
	floor_area(root,"parquet",Color("8e6440"))
	surface(root,"rug",Vector3(0,0.009,-0.75),Vector3(3.2,0.006,2.3),Color("7a2f2b"))
	# Back wall: walnut panels with shadow gaps, the sign and the key rack.
	surface(root,"wood",Vector3(0,1.5,-3.3),Vector3(6.4,3.0,0.1),WALNUT,true)
	var gaps := []
	for x in [-2.4,-1.2,0.0,1.2,2.4]: gaps.append([Vector3(x,1.5,-3.248),Vector3(0.012,3.0,0.004)])
	gaps.append([Vector3(0,0.95,-3.248),Vector3(6.4,0.012,0.004)])
	Geo.merged(root,"PanelGaps",gaps,Geo.material(Color("2a1e16")))
	# Side wall on the left: wainscot, wallpaper above a chair rail, pictures.
	var wallpaper := surface(root,"wallpaper",Vector3(-4.6,1.7,-0.4),Vector3(0.1,2.6,6.6),Color("c9b99a"),true)
	# The collider spans the original wall. Render the wallpaper from 0.90 m
	# above the floor, where the wainscot ends, with the rail covering the join.
	wallpaper.position.y = 0.25
	wallpaper.scale.y = 2.1/2.6
	wallpaper.name = "HotelWallpaper"
	surface(root,"wood",Vector3(-4.6,0.45,-0.4),Vector3(0.1,0.9,6.6),WALNUT,true).name = "HotelWainscot"
	merged(root,"ChairRail",[[Vector3(-4.53,0.92,-0.4),Vector3(0.04,0.05,6.6)]],"wood",WALNUT)
	var frames := []
	var pictures := []
	for z in [-1.9,-0.2,1.5]:
		frames.append([Vector3(-4.53,1.85,z),Vector3(0.035,0.92,1.28)])
		pictures.append([Vector3(-4.508,1.85,z),Vector3(0.012,0.76,1.12)])
	Geo.merged(root,"PictureFrames",frames,Geo.material(Color("8a6a3a"),0.4))
	# With PBR textures a triptych of the photo_city skyline (47 x 32 degrees per frame).
	var art := Geo.merged(root,"Pictures",pictures,Surfaces.panorama({"room_rect":Vector4(0,0,6.5,6.5),"height":1.5,"y_offset":1.1,
		"photo_period":8.55,"photo_height":1.06875,"photo_offset":1.28,"photo_shift":0.5357}))
	art.set_meta("surface","panorama")
	# Leather sofa, coffee table with magazines.
	var sofa := surface(root,"leather",Vector3(-3.6,0.22,0.6),Vector3(0.9,0.44,2.1),Color("6b4430"),true)
	if Models.available("hotel_sofa"):
		Models.cover(sofa)
		Models.place(root,"hotel_sofa",Vector3(-3.6,0,0.6),-PI/2)
	else:
		surface(root,"leather",Vector3(-3.98,0.66,0.6),Vector3(0.18,0.62,2.1),Color("6b4430"))
		for z in [-0.42,1.62]: surface(root,"leather",Vector3(-3.6,0.52,z),Vector3(0.9,0.26,0.14),Color("6b4430"))
		var cushions := []
		for z in [0.1,1.1]: cushions.append([Vector3(-3.55,0.5,z),Vector3(0.78,0.12,0.92)])
		merged(root,"SofaCushions",cushions,"leather",Color("6b4430"))
	var coffee := surface(root,"wood",Vector3(-2.5,0.22,0.6),Vector3(0.6,0.44,1.0),WALNUT,true)
	if Models.available("coffee_table"):
		Models.cover(coffee)
		Models.place(root,"coffee_table",Vector3(-2.5,0,0.6))
	else:
		surface(root,"marble",Vector3(-2.5,0.455,0.6),Vector3(0.64,0.03,1.04),Color("e9e4da"))
	Geo.box(root,Vector3(-2.45,0.475,0.4),Vector3(0.22,0.01,0.3),Color("b04a3a"))
	Geo.box(root,Vector3(-2.55,0.48,0.75),Vector3(0.22,0.01,0.3),Color("2f6f8f"))
	Decor.plant(root,Vector3(-3.6,0,-1.7))
	Decor.plant(root,Vector3(2.4,0,-2.6))
	# Floor lamp next to the sofa (glowing shade, no light of its own).
	Geo.cylinder(root,Vector3(-3.6,0.78,2.1),0.018,1.56,Color("2f3a40"),0.4,8)
	Geo.cylinder(root,Vector3(-3.6,0.015,2.1),0.16,0.03,Color("2f3a40"),0.4,16)
	Geo.cylinder(root,Vector3(-3.6,1.6,2.1),0.21,0.28,Color("f4e4c4"),0.0,16).material_override = Geo.material(Color("f4e4c4"),0.0,0.6)

static func hotel_reception(root: Node3D):
	plaque(root,"RECEPTION",Vector3(0,2.6,-3.2),2.2,Color("1c2530"),Color("e8c98a"),64,0.0042)
	surface(root,"wood",Vector3(1.75,1.62,-3.22),Vector3(0.95,0.66,0.04),WALNUT)
	var keys := []
	var tags := []
	for row in 3:
		for col in 4:
			var at := Vector3(1.42+col*0.22,1.82-row*0.19,-3.19)
			keys.append([at,Vector3(0.012,0.06,0.012)])
			tags.append([at+Vector3(0,-0.06,0.002),Vector3(0.04,0.05,0.006)])
	Geo.merged(root,"KeyRack",keys,Geo.material(BRASS,0.6))
	Geo.merged(root,"KeyTags",tags,Geo.material(Color("7a2f2b")))
	# Desk: oak front with recessed panels, marble top, bell, guest book, brochures.
	surface(root,"wood",Vector3(0,0.52,-1.8),Vector3(3.0,1.04,0.5),OAK,true)
	var recess := []
	for x in [-1.0,0.0,1.0]: recess.append([Vector3(x,0.55,-1.548),Vector3(0.8,0.62,0.006)])
	merged(root,"DeskPanels",recess,"wood",WALNUT)
	surface(root,"marble",Vector3(0,1.06,-1.8),Vector3(3.1,0.045,0.6),Color("e9e4da"))
	surface(root,"marble",Vector3(0,0.03,-1.8),Vector3(3.05,0.06,0.52),Color("e9e4da"))
	Geo.cylinder(root,Vector3(0.75,1.093,-1.72),0.06,0.018,BRASS,0.6,20)
	var bell := Geo.cylinder(root,Vector3(0.75,1.125,-1.72),0.05,0.05,BRASS.lightened(0.1),0.6,20)
	bell.scale = Vector3(1,0.8,1)
	Geo.box(root,Vector3(-0.75,1.095,-1.8),Vector3(0.34,0.025,0.24),Color("2d3c4f"))
	Geo.box(root,Vector3(-0.75,1.109,-1.8),Vector3(0.3,0.004,0.21),Color("f4f0e6"))
	for i in 3: Geo.box(root,Vector3(1.25+i*0.08,1.15,-1.92),Vector3(0.07,0.14,0.01),[Color("2f6f8f"),Color("d18b2c"),Color("4c7a4c")][i])

static func luggage_trolley(root: Node3D):
	# Brass luggage trolley with two suitcases, right of the desk (decor).
	var trolley := []
	for dx in [-0.3,0.3]:
		trolley.append([Vector3(2.6+dx,0.95,-1.0),Vector3(0.03,1.8,0.03)])
	trolley.append([Vector3(2.6,1.85,-1.0),Vector3(0.66,0.03,0.03)])
	trolley.append([Vector3(2.6,0.1,-1.0),Vector3(0.7,0.03,0.5)])
	Geo.merged(root,"LuggageTrolley",trolley,Geo.material(BRASS,0.6))
	if Models.available("suitcase_leather"):
		# One model (0.55 x 0.46 x 0.24 m) scaled to both cases, the locks towards the student.
		Models.place(root,"suitcase_leather",Vector3(2.6,0.36,-1.0),PI,Vector3(1.0,0.48/0.46,0.26/0.24))
		# The upper case rests on the folded handle of the lower one.
		Models.place(root,"suitcase_leather",Vector3(2.6,0.795,-0.98),PI,Vector3(0.46/0.55,0.34/0.46,0.2/0.24))
	else:
		surface(root,"leather",Vector3(2.6,0.36,-1.0),Vector3(0.55,0.48,0.26),Color("2d4a5c"))
		surface(root,"leather",Vector3(2.6,0.77,-0.98),Vector3(0.46,0.34,0.2),Color("2d4a5c"))

# --- Airport -------------------------------------------------------------
# Check-in desk with a monitor, the baggage belt with a scale display and a
# suitcase, the check-in sign, departures board, queue posts with tape, a row
# of seats and windows onto the apron (unshaded image, no lights).
static func airport(root: Node3D):
	floor_area(root,"airport_tile",Color("cfd3d4"))
	surface(root,"plaster",Vector3(0,1.5,-3.3),Vector3(6.4,3.0,0.1),Color("dfe4e6"),true)
	Geo.box(root,Vector3(0,2.7,-3.24),Vector3(6.4,0.43,0.02),Color("17324a"))
	# A row of seats by the windows, facing the room.
	if Models.available("airport_seats"):
		Models.place(root,"airport_seats",Vector3(3.95,0,2.025),PI/2)
	else:
		var seats := []
		var frame := []
		for i in 4:
			seats.append([Vector3(3.9,0.45,1.2+i*0.55),Vector3(0.5,0.08,0.5)])
			seats.append([Vector3(4.12,0.72,1.2+i*0.55),Vector3(0.06,0.5,0.48)])
		frame.append([Vector3(3.95,0.2,2.03),Vector3(0.1,0.4,2.3)])
		merged(root,"Seats",seats,"leather",Color("2f4f6f"))
		merged(root,"SeatFrame",frame,"powder",Color("5d6870"))
	# Windows onto the apron on the right side wall.
	surface(root,"plaster",Vector3(4.6,1.5,-0.4),Vector3(0.1,3.0,6.6),Color("dfe4e6"),true)
	var glass := surface(root,"apron",Vector3(4.538,1.75,-0.8),Vector3(0.012,1.9,4.6))
	glass.name = "ApronWindows"
	var mullions := []
	for z in [-3.1,-1.95,-0.8,0.35,1.5]: mullions.append([Vector3(4.525,1.75,z),Vector3(0.04,1.95,0.08)])
	for y in [0.8,2.7]: mullions.append([Vector3(4.525,y,-0.8),Vector3(0.04,0.08,4.7)])
	merged(root,"WindowFrames",mullions,"powder",Color("5d6870"))
	Decor.plant(root,Vector3(-3.9,0,2.5))


static func airport_checkin(root: Node3D):
	Geo.text(root,"CHECK-IN 12\nACADEMY AIR",Vector3(2.32,2.7,-3.225),48,0.0022,Color("ffffff")).name = "CheckInSign"
	Geo.bevel(root,Vector3(2.32,2.22,-3.22),Vector3(1.46,0.32,0.04),Color("0d1620"),0.0,0.01)
	# Desk: white laminate, dark worktop, monitor and printer.
	surface(root,"laminate",Vector3(-0.35,0.52,-1.8),Vector3(2.2,1.04,0.55),Color("e6eaec"),true)
	surface(root,"powder",Vector3(-0.35,1.06,-1.8),Vector3(2.26,0.04,0.62),Color("2e3a44"))
	Geo.box(root,Vector3(-0.35,0.86,-1.52),Vector3(2.2,0.05,0.02),Color("1f6fb5"))
	Geo.bevel(root,Vector3(-0.75,1.28,-2.02),Vector3(0.48,0.3,0.03),Color("111920"),0.2,0.01)
	Geo.box(root,Vector3(-0.75,1.1,-2.0),Vector3(0.06,0.12,0.06),Color("2e3a44"))
	Geo.box(root,Vector3(0.1,1.12,-2.0),Vector3(0.3,0.1,0.24),Color("cfd5d8"))
	# Baggage belt with the scale display and a suitcase.
	surface(root,"powder",Vector3(1.35,0.2,-1.7),Vector3(1.1,0.4,0.75),Color("3a4650"),true)
	surface(root,"rubber",Vector3(1.35,0.42,-1.7),Vector3(1.0,0.03,0.66),Color("26292d"))
	Geo.bevel(root,Vector3(1.35,0.78,-2.08),Vector3(0.34,0.18,0.05),Color("101820"),0.0,0.01)
	if Models.available("suitcase_shell"):
		Models.place(root,"suitcase_shell",Vector3(1.35,0.66,-1.7))
	else:
		surface(root,"powder",Vector3(1.35,0.66,-1.7),Vector3(0.62,0.44,0.26),Color("8a2f3a"))
		Geo.box(root,Vector3(1.35,0.9,-1.7),Vector3(0.22,0.04,0.03),Color("1d1d1d"))
	# Departures board (unlit, light text on dark).
	var board := Node3D.new(); board.name = "DeparturesBoard"; root.add_child(board)
	board.position = Vector3(-2.37,2.02,-3.20)
	Geo.bevel(board,Vector3.ZERO,Vector3(1.62,0.93,0.055),Color("0d1620"),0.0,0.012)
	Geo.text(board,"DEPARTURES / ODLETY",Vector3(0,0.34,0.032),52,0.0015,Color("eaf3fb"))
	Geo.box(board,Vector3(0,0.251,0.03),Vector3(1.44,0.012,0.008),Color("40779a"))
	var columns := [
		"AA 460  BERLIN\nAA 413  BRUSSELS\nAA 745  MANCHESTER\nAA 520  OSLO",
		"14:35  B18\n15:10  A08\n15:45  C12\n16:05  B03",
		"ON TIME\nDELAYED\nBOARDING\nON TIME",
	]
	for i in columns.size():
		var color := Color("ffd37a") if i == 2 else Color("eaf3fb")
		var line := Geo.text(board,columns[i],Vector3([-0.73,-0.06,0.28][i],-0.075,0.032),42,0.00134,color)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.line_spacing = 38.0
	# Queue posts with tape (decor, outside the student's area).
	var posts := []
	var tapes := []
	var modelled := Models.available("queue_post")
	# The model pulls the tape out of the head of the post (0.93 m).
	var tape_y := 0.93 if modelled else 0.9
	for x in [-3.6,-2.4,-1.2]:
		for z in [0.4,1.6]:
			if modelled: Models.place(root,"queue_post",Vector3(x,0,z))
			else:
				posts.append([Vector3(x,0.48,z),Vector3(0.06,0.96,0.06)])
				posts.append([Vector3(x,0.02,z),Vector3(0.3,0.04,0.3)])
		tapes.append([Vector3(x,tape_y,1.0),Vector3(0.025,0.05,1.2)])
	for z in [0.4,1.6]: tapes.append([Vector3(-2.4,tape_y,z),Vector3(2.4,0.05,0.025)])
	if not posts.is_empty(): merged(root,"QueuePosts",posts,"powder",Color("9aa4aa"))
	Geo.merged(root,"QueueTape",tapes,Geo.material(Color("2a5db0")))

# --- Restaurant ----------------------------------------------------------
# The student's table (linen tablecloth, plates, glasses, cutlery, a candle and
# the menu), chairs, a bar with a marble top, bottles and stools, the slate
# board with today's specials and pendant lamps.
static func restaurant(root: Node3D):
	floor_area(root,"parquet",Color("6e4a33"))
	var height := 3.925 # Underside of the classroom ceiling.
	surface(root,"brick",Vector3(0,height*0.5,-3.3),Vector3(9.1,height,0.1),Color("a86f52"),true)
	plaque(root,"THE ACADEMY KITCHEN",Vector3(-0.4,2.62,-3.2),2.8,Color("2a1d17"),Color("f3d9a4"),56,0.0042)
	for x in [-4.6,4.6]:
		surface(root,"plaster",Vector3(x,height*0.5,-0.4),Vector3(0.1,height,6.6),Color("d8c7ad"),true)
	# Bar with a dark marble top, shelves of bottles and stools.
	surface(root,"wood",Vector3(3.1,0.55,-2.2),Vector3(2.4,1.1,0.6),Color("5a3c2a"),true)
	var bar_panels := []
	for x in [2.3,3.1,3.9]: bar_panels.append([Vector3(x,0.55,-1.897),Vector3(0.66,0.8,0.006)])
	merged(root,"BarPanels",bar_panels,"wood",Color("4a3122"))
	surface(root,"marble",Vector3(3.1,1.12,-2.2),Vector3(2.5,0.045,0.7),Color("3a3633"))
	var shelves := []
	for y in [1.4,1.85]: shelves.append([Vector3(3.1,y,-3.15),Vector3(2.5,0.03,0.22)])
	merged(root,"BarShelves",shelves,"wood",Color("4a3324"))
	if Models.available("bar_bottles"):
		# 2 x 9 bottles standing on the shelves (origin on the lower shelf).
		Models.place(root,"bar_bottles",Vector3(3.1,1.415,-3.12))
	else:
		var bottles := []
		var labels := []
		for row in 2:
			for i in 9:
				var at := Vector3(2.1+i*0.25,1.55+row*0.45,-3.12)
				bottles.append([at,Vector3(0.07,0.26,0.07)])
				labels.append([at+Vector3(0,-0.02,0.036),Vector3(0.05,0.06,0.002)])
		Geo.merged(root,"Bottles",bottles,Geo.material(Color("2f5a3f"),0.3))
		Geo.merged(root,"BottleLabels",labels,Geo.material(Color("efe6cf")))
	for x in [2.4,3.8]:
		var column := surface(root,"powder",Vector3(x,0.38,-1.55),Vector3(0.06,0.76,0.06),Color("2a2a2a"),true)
		if Models.available("bar_stool"):
			Models.cover(column)
			Models.place(root,"bar_stool",Vector3(x,0,-1.55))
		else:
			surface(root,"leather",Vector3(x,0.78,-1.55),Vector3(0.38,0.06,0.38),Color("6b2f2a"))
	# Today's specials on a slate board in a wooden frame (left).
	surface(root,"wood",Vector3(-2.6,1.45,-2.63),Vector3(1.4,1.1,0.04),Color("4a3324"))
	surface(root,"slate",Vector3(-2.6,1.45,-2.605),Vector3(1.28,0.98,0.012),Color("26302c"))
	var specials := Geo.text(root,"THE ACADEMY KITCHEN\n\nAsk your server about\ntoday's specials",Vector3(-2.6,1.45,-2.595),30,0.0011,Color("f0efe8"))
	specials.name = "SpecialsBoard"
	merged(root,"Easel",[[Vector3(-3.0,0.5,-2.66),Vector3(0.05,1.0,0.05)],[Vector3(-2.2,0.5,-2.66),Vector3(0.05,1.0,0.05)]],"wood",Color("4a3324"))
	# Pendant lamps over the table and the bar (glowing shades only). The one over
	# the table hangs high enough to stay above the line of sight from the
	# student's eyes to the speech bubble (tests/conversation_captures.gd).
	for at in [Vector3(2.5,2.15,-2.2),Vector3(3.7,2.15,-2.2)]:
		var cord: float = 3.1-at.y
		Geo.cylinder(root,at+Vector3(0,cord*0.5,0),0.008,cord,Color("222222"),0.0,6)
		Geo.cylinder(root,at,0.16,0.18,Color("f2d39a"),0.0,16).material_override = Geo.material(Color("f2d39a"),0.0,0.7)
	Decor.plant(root,Vector3(-3.9,0,1.8))


static func restaurant_table(root: Node3D, with_menu: bool):
	# The student's table between the student and the waiter.
	var pedestal := surface(root,"wood",Vector3(0,0.37,-1.55),Vector3(0.12,0.74,0.12),Color("4a3324"),true)
	if Models.available("restaurant_table"):
		# Cast-iron base and a cloth draped on all sides, the top at 0.77 m as before.
		Models.cover(pedestal)
		Models.place(root,"restaurant_table",Vector3(0,0,-1.55))
	else:
		surface(root,"wood",Vector3(0,0.015,-1.55),Vector3(0.5,0.03,0.5),Color("4a3324"))
		surface(root,"linen",Vector3(0,0.755,-1.55),Vector3(1.0,0.03,0.8),Color("f3f1ea"))
		surface(root,"linen",Vector3(0,0.62,-1.15),Vector3(1.0,0.27,0.012),Color("f3f1ea"))
		surface(root,"linen",Vector3(0,0.62,-1.95),Vector3(1.0,0.27,0.012),Color("f3f1ea"))
	for x in [-0.26,0.26]:
		plate(root,Vector3(x,0.777,-1.40))
		Geo.cylinder(root,Vector3(x+0.13,0.826,-1.57),0.031,0.109,Color("cfe3ea"),0.0,12)
	var cutlery := []
	for x in [-0.26,0.26]:
		cutlery.append([Vector3(x-0.15,0.775,-1.38),Vector3(0.015,0.006,0.19)])
		cutlery.append([Vector3(x+0.15,0.775,-1.38),Vector3(0.015,0.006,0.19)])
	Geo.merged(root,"Cutlery",cutlery,Geo.material(Color("c7ccd0"),0.7))
	Geo.cylinder(root,Vector3(0,0.81,-1.72),0.025,0.09,Color("f6efe0"),0.0,12)
	Geo.cylinder(root,Vector3(0,0.87,-1.72),0.008,0.03,Color("ffc861"),0.0,6).material_override = Geo.material(Color("ffc861"),0.0,1.2)
	if with_menu:
		var menu := Geo.bevel(root,Vector3(0,0.776,-1.49),Vector3(0.21,0.008,0.3),Color("2a3b2f"),0.0,0.003)
		menu.name = "MenuCard"
		var menu_text := Geo.text(root,"MENU\nTomato soup £5\nGrilled chicken £14\nMushroom risotto £12\nFish and chips £13\nApple pie £6\n(cvičné ceny)",Vector3(0,0.782,-1.49),24,0.00055,Color("f2ead2"))
		menu_text.rotation.x = -PI/2
		menu_text.name = "MenuText"
	# Chairs beside the table (wooden frame, leather seat).
	for x in [-0.85,0.85]:
		var base := surface(root,"wood",Vector3(x,0.22,-1.55),Vector3(0.44,0.44,0.44),Color("5a3c2a"),true)
		if Models.available("bistro_chair"):
			# The back away from the table, the seat towards it.
			Models.cover(base)
			Models.place(root,"bistro_chair",Vector3(x,0,-1.55),PI/2 if x > 0 else -PI/2)
		else:
			surface(root,"leather",Vector3(x,0.46,-1.55),Vector3(0.46,0.05,0.46),Color("6b2f2a"))
			surface(root,"wood",Vector3(x+(0.2 if x > 0 else -0.2),0.8,-1.55),Vector3(0.05,0.66,0.44),Color("5a3c2a"))

static func plate(root: Node3D, at: Vector3):
	Geo.cylinder(root,at,0.11,0.013,Color("edebe1"),0.0,24)
	Geo.cylinder(root,at+Vector3(0,-0.007,0),0.083,0.01,Color("d0cfc5"),0.0,20)

# Approximate stage-local AABB of an environment (tests: inside the stage, free path).
static func footprint() -> AABB:
	return AABB(Vector3(-4.7,0,-3.4),Vector3(9.4,3.925,6.6))
