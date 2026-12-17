@tool
class_name RoundedBoxMesh
extends PrimitiveMesh
## Hộp bo tròn mọi cạnh, chỉnh được trong Inspector như BoxMesh.
## Cách dựng: lấy BoxMesh chia nhỏ, dồn nửa số đỉnh mỗi cạnh vào vùng mép, rồi đẩy các đỉnh
## vùng mép ra mặt cầu bán kính `radius` quanh "lõi" phẳng.

@export var size := Vector3.ONE:
	set(value):
		size = value
		request_update()
@export_range(0.0, 0.5, 0.01) var radius := 0.2:
	set(value):
		radius = value
		request_update()
## Số đoạn chia mỗi cạnh; một nửa dành cho phần bo.
@export_range(2, 32, 2) var segments := 12:
	set(value):
		segments = value
		request_update()


func _create_mesh_array() -> Array:
	var box := BoxMesh.new()
	box.size = size
	box.subdivide_width = segments - 1
	box.subdivide_height = segments - 1
	box.subdivide_depth = segments - 1
	var arrays := box.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var half := size / 2.0
	var r := minf(radius, minf(half.x, minf(half.y, half.z)))
	var core := half - Vector3.ONE * r
	for i in verts.size():
		var p := _remap(verts[i], half, core)
		var inner := p.clamp(-core, core)
		var n := (p - inner).normalized()
		verts[i] = inner + n * r
		normals[i] = n
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null  # tangent cũ không còn đúng; không dùng normal map
	return arrays


## Nửa trong của lưới chia -> phần phẳng, nửa ngoài -> phần bo (để phần bo đủ mịn).
func _remap(p: Vector3, half: Vector3, core: Vector3) -> Vector3:
	var out := Vector3.ZERO
	for axis in 3:
		var t := absf(p[axis]) / half[axis] if half[axis] > 0.0 else 0.0
		var v := core[axis] * t / 0.5 if t <= 0.5 else core[axis] + (half[axis] - core[axis]) * (t - 0.5) / 0.5
		out[axis] = signf(p[axis]) * v
	return out
