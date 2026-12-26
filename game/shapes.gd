extends RefCounted

# Shared meshes. All dimensions here are world units, a tile measures 1 x 1.
static var meshes := {}
static var paints := {}

static func node(parent: Node, p := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

static func paint(c: Color, glow := 0.0) -> StandardMaterial3D:
	var key := [c,glow]
	if not paints.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.roughness = 0.74
		mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		mat.metallic_specular = 0.32
		if glow > 0:
			mat.emission_enabled = true
			mat.emission = c
			mat.emission_energy_multiplier = glow
		if c.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paints[key] = mat
	return paints[key]

static func put(parent: Node, mesh: Mesh, pos: Vector3, size: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = paint(color,glow)
	parent.add_child(n)
	n.position = pos
	n.scale = size
	if color.a < 1 or glow > 0.8:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func ball(parent: Node, pos: Vector3, size: Vector3, c: Color, glow := 0.0, segments := 20) -> MeshInstance3D:
	if segments==20:
		segments = 10 if size.length()<0.32 else 16
	var key := "s"+str(segments)
	if not meshes.has(key):
		var m := SphereMesh.new()
		m.radial_segments = segments
		m.rings = segments/2
		meshes[key] = m
	return put(parent, meshes[key],pos,size,c,glow)

static func cyl(parent: Node, p: Vector3, radius: float, h: float, c: Color, ratio := 1.0, sides := 28, glow := 0.0) -> MeshInstance3D:
	var key := [ratio,sides]
	if not meshes.has(key):
		var m := CylinderMesh.new()
		m.radial_segments = sides
		m.top_radius = ratio
		m.bottom_radius = 1
		m.height = 1
		meshes[key] = m
	return put(parent,meshes[key],p,Vector3(radius,h,radius),c,glow)

static func ring(parent: Node, p: Vector3, radius: float, w: float, c: Color, glow := 0.0) -> MeshInstance3D:
	var key := ["ring",radius,w]
	if not meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = radius-w
		m.outer_radius = radius+w
		m.rings = 36
		m.ring_segments = 6
		meshes[key] = m
	return put(parent,meshes[key],p,Vector3.ONE,c,glow)

static func box(parent: Node, p: Vector3, size: Vector3, c: Color, bevel := 0.0, glow := 0.0) -> MeshInstance3D:
	if bevel <= 0:
		if not meshes.has("box"):
			meshes.box = BoxMesh.new()
		return put(parent,meshes.box,p,size,c,glow)
	var key := [size,bevel]
	if not meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := size/2
		var core := half - Vector3.ONE * minf(bevel,minf(half.x,minf(half.y,half.z))*0.99)
		var r := half.x - core.x
		for axis in 3:
			var i := (axis+1)%3
			var j := (axis+2)%3
			for side in [-1,1]:
				var a := [-half[i],-core[i]-r*0.5,-core[i],core[i],core[i]+r*0.5,half[i]]
				var b := [-half[j],-core[j]-r*0.5,-core[j],core[j],core[j]+r*0.5,half[j]]
				for x in 5:
					for y in 5:
						for k in [0,2,1,1,2,3]:
							var v := Vector3.ZERO
							v[axis] = half[axis]*side
							v[i] = a[x+k%2]*side
							v[j] = b[y+k/2]
							var inner := v.clamp(-core,core)
							var normal := (v-inner).normalized()
							st.set_normal(normal)
							st.add_vertex(inner + normal*r)
		st.index()
		meshes[key] = st.commit()
	return put(parent,meshes[key],p,Vector3.ONE,c,glow)

static func star(parent: Node, p: Vector3, size: float, c: Color, glow := 0.1, points := 5) -> MeshInstance3D:
	var key := "star"+str(points)
	if not meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var outer := []
		for i in points*2:
			var angle := i*PI/points
			outer.append(Vector3(sin(angle),cos(angle),0)*(1.0 if i%2 == 0 else 0.49))
		for i in points*2:
			for face in [1,-1]:
				var v := Vector3(0,0,0.34*face)
				var a: Vector3 = outer[i]
				var b: Vector3 = outer[(i+face+points*2)%(points*2)]
				for vert in [v,a,b]:
					st.set_normal((b-v).cross(a-v).normalized())
					st.add_vertex(vert)
		meshes[key] = st.commit()
	return put(parent,meshes[key],p,Vector3.ONE*size,c,glow)

# Combine rigid parts of a limb in local space. Keep each joint independently
# animated, and retain separate materials on glowing gems and translucent parts.
static var clay: StandardMaterial3D
static func fuse(joint: Node3D) -> void:
	if clay==null:
		clay = StandardMaterial3D.new()
		clay.vertex_color_use_as_albedo = true
		clay.vertex_color_is_srgb = true
		clay.roughness = 0.74
		clay.metallic_specular = 0.32
	var parts := []
	for n in joint.get_children():
		if n is MeshInstance3D:
			if not n.material_override.emission_enabled and n.material_override.albedo_color.a==1.0:
				parts.append(n)
		elif n is Node3D:
			fuse(n)
	if parts.size()<2:
		return
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for n: MeshInstance3D in parts:
		var data := n.mesh.surface_get_arrays(0)
		var start := points.size()
		var xform := n.transform
		var normal_basis := xform.basis.inverse().transposed()
		var pos: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var norm: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var col: Color = n.material_override.albedo_color
		points.append_array(xform*pos)
		for v in norm:
			normals.append((normal_basis*v).normalized())
			colors.append(col)
		if data[Mesh.ARRAY_INDEX]==null:
			for i in pos.size(): indices.append(i+start)
		else:
			for i in data[Mesh.ARRAY_INDEX]: indices.append(i+start)
		n.free()
	var merged := []
	merged.resize(Mesh.ARRAY_MAX)
	merged[Mesh.ARRAY_VERTEX]=points
	merged[Mesh.ARRAY_NORMAL]=normals
	merged[Mesh.ARRAY_COLOR]=colors
	merged[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,merged)
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = clay
	joint.add_child(item)

# Batch the repeated, stationary foliage and inlays. Leave the interactive cells separate.
static func batch(parent: Node3D) -> void:
	var groups := {}
	for n in parent.find_children("*","MeshInstance3D",true,false):
		var key := [n.mesh,n.material_override]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(n)
	for group in groups.values():
		if group.size() < 3:
			continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = group[0].mesh
		multi.instance_count = group.size()
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = multi
		mm.material_override = group[0].material_override
		mm.cast_shadow = group[0].cast_shadow
		parent.add_child(mm)
		for idx in group.size():
			var n: Node3D = group[idx]
			multi.set_instance_transform(idx, parent.global_transform.affine_inverse()*n.global_transform)
			n.free()
