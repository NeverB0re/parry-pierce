extends RefCounted
## Art for the existing satellite sockets and projected paths.
const BASE := "res://art/original/satellite/"
const CombatArt := preload("res://scripts/combat_art.gd")
const PANEL := preload(BASE + "solar_panel.png")
const WING_COLLAR := preload(BASE + "wing_collar.png")
const WING_CONNECTOR := preload(BASE + "wing_connector.png")
const MAST := preload(BASE + "mast.png")
const SHELL := preload(BASE + "shell.png")
const FIN := preload(BASE + "fin.png")
const HUB := preload(BASE + "hub.png")
const CORE := preload(BASE + "core.png")
const SPAR := preload(BASE + "spar.png")
const ORBIT := preload(BASE + "orbit.png")
const CLAMP := preload(BASE + "clamp.png")
const BEARING := preload(BASE + "bearing.png")
const NODE := preload(BASE + "node.png")

static func stamp(ci: CanvasItem, texture: Texture2D, at: Vector2, extent: Vector2, angle := 0.0, tint := Color.WHITE) -> void:
	CombatArt.stamp_texture(ci,texture,at,extent,tint,angle)

static func link(ci: CanvasItem, texture: Texture2D, a: Vector2, b: Vector2, width: float, tint := Color.WHITE) -> void:
	stamp(ci,texture,(a+b)*0.5,Vector2(a.distance_to(b),width),(b-a).angle(),tint)

static func gimbal(ci: CanvasItem, path: PackedVector2Array, width: float, center: Vector2, back: bool) -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for j in path.size():
		var d := path[mini(j+1,path.size()-1)] - path[maxi(j-1,0)]
		var normal := d.normalized().orthogonal() * width * 0.5
		vertices.append(path[j] + normal)
		vertices.append(path[j] - normal)
		uv.append(Vector2(0.5,0.0))
		uv.append(Vector2(0.5,1.0))
		var shade := rail_tint(path[j],center,back)
		colors.append(shade)
		colors.append(shade)
		if j > 0:
			var i := j * 2
			indices.append_array(PackedInt32Array([i-2,i-1,i,i-1,i+1,i]))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(),indices,vertices,colors,uv,
		PackedInt32Array(),PackedFloat32Array(),ORBIT.get_rid())

static func rail_tint(point: Vector2, center: Vector2, back: bool) -> Color:
	var light := 0.68 if back else 1.0
	# Front tracks can cross the target when an ellipse becomes shallow.
	# Keep their structure visible and let the small cyan target read beneath.
	var alpha := smoothstep(45.0,210.0,point.distance_to(center))
	return Color(light,light,light,lerpf(0.16,1.0,alpha))
