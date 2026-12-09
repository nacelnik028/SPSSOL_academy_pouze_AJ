extends RefCounted

# X/Z footprints of the English classroom floors. ConversationSets lays the
# stage out in its local X/Z plane.
const ENGLISH_FLOOR := Rect2(-1,7,22,12.125)
const ENGLISH_SET := Rect2(-4.7,-3.7,9.4,6.6)
const HOTEL_RUG := Rect2(-1.6,-1.9,3.2,2.3)
const SET_SURFACES := {"hotel":"step_wood","airport":"step_hard","restaurant":"step_wood"}

static func clip_at(at: Vector3, world: Node3D) -> String:
	if not at.is_finite() or at.y < -0.4 or at.y > 0.45: return "step"
	var point := Vector2(at.x,at.z)
	if not ENGLISH_FLOOR.has_point(point): return "step"
	if point.x >= 12.0: return "step_carpet"
	var room = world.conversation_room
	var local: Vector3 = room.stage.to_local(at)
	var floor_point := Vector2(local.x,local.z)
	if ENGLISH_SET.has_point(floor_point):
		if room.active_env=="hotel" and HOTEL_RUG.has_point(floor_point): return "step_carpet"
		return SET_SURFACES.get(room.active_env,"step_vinyl")
	return "step_vinyl"
