extends RefCounted

const Geo=preload("res://scripts/world/Geometry.gd")
const Surfaces=preload("res://scripts/world/RoomSurfaces.gd")

static func plant(parent: Node3D, at: Vector3):
	Geo.solid(parent,at+Vector3(0,0.28,0),Vector3(0.65,0.56,0.65),Color("80928d"))
	Geo.bevel(parent,at+Vector3(0,0.55,0),Vector3(0.7,0.08,0.7),Color("afbcab"),0,0.03)
	Geo.box(parent,at+Vector3(0,0.6,0),Vector3(0.53,0.04,0.53),Color("3b4b3b"))
	for i in 7:
		var angle=TAU*i/7
		var stalk=Geo.cylinder(parent,at+Vector3(sin(angle)*0.13,1.06,cos(angle)*0.13),0.015,0.95,Color("4f7864"),0,8)
		stalk.rotation=Vector3(0,angle,0.15)
		for h in [0.95,1.25,1.5]:
			var leaf=Geo.bevel(parent,at+Vector3(sin(angle)*0.22,h,cos(angle)*0.22),Vector3(0.17,0.4,0.055),Color("527f69") if i%2 else Color("78a080"),0,0.025)
			leaf.rotation=Vector3(0,angle,0.5 if i%2 else -0.5)
