extends "res://tests/pause_repair.gd"

# Shared helpers of the 3D suites: the isolated save and settings, check(),
# frames(), click() and capture() come from pause_repair.gd; a suite that
# extends this file overrides run().

func ticks(count_value: int):
	for tick in count_value: await physics_frame

# Walks with the real input actions, as a player on the keyboard does.
func walk_to(point: Vector3):
	var player = shell.world.player
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for step in 360:
		if shell.mode=="pause":
			print("TEST: continuing after desktop focus loss during walk")
			shell.return_to_world()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var difference: Vector3 = point-player.position
		difference.y = 0
		if difference.length()<0.14: break
		player.rotation.y = atan2(-difference.x,-difference.z)
		Input.action_press("walk_forward",minf(1,difference.length()*3))
		Input.action_press("walk_fast")
		await physics_frame
	Input.action_release("walk_forward")
	Input.action_release("walk_fast")
	await frames()
	check(Vector2(player.position.x-point.x,player.position.z-point.z).length()<0.4,"Fyzická chůze "+str(point)+" → "+str(player.position)+" / "+shell.mode)
