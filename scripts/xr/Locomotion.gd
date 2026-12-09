extends RefCounted

# Pure joystick helpers shared by the XR rig and its tests (no state).
const DEADZONE = 0.18

# Radial dead zone rescaled to 0..1 so slow walking starts smoothly and stick
# drift on worn controllers never moves the player.
static func deadzone(value: Vector2, zone: float = DEADZONE) -> Vector2:
	var length: float = value.length()
	if length <= zone or not is_finite(length): return Vector2.ZERO
	return value/length*minf((length-zone)/(1.0-zone),1.0)

# Horizontal walking direction for a head or controller orientation. Looking
# straight down or up still walks where the player faces (view up vector).
static func flat_forward(basis: Basis) -> Vector3:
	var forward: Vector3 = -basis.z+basis.y*basis.z.y
	forward.y = 0.0
	if forward.length_squared() < 0.0001: return Vector3.FORWARD
	return forward.normalized()

static func direction(basis: Basis, stick: Vector2) -> Vector3:
	var forward := flat_forward(basis)
	var right := forward.cross(Vector3.UP)
	return forward*stick.y+right*stick.x

# Smooth turning angle (radians, positive = left) for this frame.
static func smooth_turn_angle(axis: float, degrees_per_second: float, delta: float) -> float:
	var amount: float = deadzone(Vector2(axis,0.0)).x
	return -deg_to_rad(degrees_per_second)*amount*delta
