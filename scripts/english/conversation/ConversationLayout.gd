extends RefCounted

# Stage layout of 04 / Konverzace v angličtině shared by the room (built at game
# start) and the environment builder ConversationSets.gd (loaded only when the
# first environment is chosen, to keep the game start short).

const NPC := Vector3(0,0,-2.3)
const STUDENT := Vector3(0,0,-0.8)
const BUBBLE := Vector3(0,2.22,-2.25)
const DEFAULT_STATIONS := {
	"hotel": "hotel_reception",
	"airport": "airport_checkin",
	"restaurant": "restaurant_order",
}
# Positions in the shared interior. Coordinates keep the centre aisle and the
# exit from the stage clear. The security belt has two student positions.
const STATION_OFFSETS := {
	"hotel_guest_services": Vector3(0.85,0,0.15),
	"hotel_room_move": Vector3(0.55,0,0.2),
	"hotel_checkout": Vector3(-0.45,0,0.08),
	"hotel_billing": Vector3(0.65,0,0.25),
	"hotel_reservations": Vector3(0.90,0,0.28),
	"hotel_lost_property": Vector3(0.25,0,0.5),
	"airport_information": Vector3(0.5,0,0.3),
	"airport_transfer": Vector3(-0.55,0,0.20),
	"airport_rebooking": Vector3(0.75,0,0.3),
	"airport_baggage": Vector3(0,0,0.45),
	"airport_gate": Vector3(0.9,0,0.25),
	"restaurant_host": Vector3(0.65,0,0.75),
	"restaurant_corner": Vector3(-0.95,0,-0.2),
	"restaurant_allergy": Vector3(0.55,0,0.30),
	"restaurant_payment": Vector3(0.7,0,0.18),
	"restaurant_complaint": Vector3(-0.45,0,0.18),
	"restaurant_booking": Vector3(-0.05,0,0.45),
	"restaurant_takeaway": Vector3(0.92,0,0.35),
}
# Every station a conversation may start at or move to (ConversationStations.build,
# pose). Teacher content in obsah/04-konverzace may only name these.
const STATIONS := {
	"hotel": ["hotel_reception","hotel_guest_services","hotel_room_move","hotel_checkout","hotel_billing","hotel_reservations","hotel_lost_property"],
	"airport": ["airport_checkin","airport_information","airport_security","airport_security_pickup","airport_transfer","airport_rebooking","airport_baggage","airport_gate"],
	"restaurant": ["restaurant_host","restaurant_corner","restaurant_order","restaurant_allergy","restaurant_payment","restaurant_complaint","restaurant_booking","restaurant_takeaway"],
}
# Props a cue can reveal, by the scene of the station (ConversationStations reveals).
const STATION_PROPS := {"hotel_checkout":["ticket"],"airport_checkin":["ticket"],"airport_rebooking":["ticket"],
	"airport_baggage":["ticket"],"restaurant_complaint":["replacement"]}
# The lip of the glasses is the highest item on the student's table.
const RESTAURANT_TABLE_DRESSING_TOP := 0.89
const RESTAURANT_PANEL_GAP := 0.04
# Shown on the anteroom boards before the catalogue is read.
const FALLBACK := {"hotel":{"id":"hotel","title":"Hotel","icon":"bell","description":"Recepce hotelu."},
	"airport":{"id":"airport","title":"Letiště","icon":"plane","description":"Check-in, kontrola a přestupy."},
	"restaurant":{"id":"restaurant","title":"Restaurace","icon":"plate","description":"Stůl, objednávka a účet."}}

static func scene_key(station: String) -> String:
	return "airport_security" if station == "airport_security_pickup" else station

# [student, NPC, view yaw] in stage coordinates.
static func pose(station: String) -> Array:
	match station:
		"airport_security":
			return [Vector3(0.27,0,0.84),Vector3(0.11,0,-1.71),0.0]
		"airport_security_pickup":
			return [Vector3(0.20,0,-2.22),Vector3(-2.22,0,-2.22),PI/2]
	var offset: Vector3 = STATION_OFFSETS.get(station,Vector3.ZERO)
	return [STUDENT+offset,NPC+offset,0.0]
