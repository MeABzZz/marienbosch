# SPDX-License-Identifier: AGPL-3.0-or-later
# SurfaceTool-to-ArrayMesh pipeline adapted from OpenSC4 CityView/Meshes/Terrain.gd
# (db0bf4a; OpenSC4 contributors). Shape uses attributed OSM-derived cells only.
extends MeshInstance3D

func build(model: RefCounted) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(model.rows.size()):
		for x in range(model.rows[z].length()):
			var kind: String = model.terrain(Vector2i(x,z))
			var y := -0.12 if kind == "~" else 0.0
			var shade := Color("#678557")
			if kind == "~":
				shade = Color("#3e8692") if model.shoreline(Vector2i(x,z)) else Color("#377581")
			elif kind == ":":
				shade = Color("#bfc495")
			elif kind == "T":
				shade = Color("#536f4c")
			var n := posmod(x * 97 + z * 53 + x * z, 17)
			shade = shade.lerp(Color.WHITE, float(n) / (190.0 if kind == "~" else 155.0))
			for offset in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				st.set_color(shade)
				st.add_vertex(Vector3(x+offset.x,y,z+offset.y))
	var ground := ArrayMesh.new()
	st.generate_normals()
	st.commit(ground)
	mesh = ground
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_override = mat
