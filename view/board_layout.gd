class_name BoardLayout
extends RefCounted
## Toán thuần cho cảnh 3D: đổi ô <-> toạ độ, vị trí ô khay, khung camera.
## Cả lưới của màn (bãi + làn + khay) nằm trên mặt phẳng XZ, căn giữa quanh gốc;
## y của ô tăng về phía +Z (gần camera), nên khay hiện ở dưới màn hình.

const CELL := 1.0
const CAMERA_PITCH_DEG := 55.0
const MARGIN := 1.0
const TOP_UI_SPACE := 1.5  # chừa chỗ cho thanh UI phía trên

var width: int
var height: int
var tray_cells: Array[Vector2i]


func _init(p_width: int, p_height: int, p_tray_cells: Array[Vector2i]) -> void:
	width = p_width
	height = p_height
	tray_cells = p_tray_cells


func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3(c.x - (width - 1) / 2.0, 0.0, c.y - (height - 1) / 2.0) * CELL


## Ngoài lưới -> Vector2i(-1, -1).
func world_to_cell(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / CELL + (width - 1) / 2.0), roundi(p.z / CELL + (height - 1) / 2.0))
	if c.x < 0 or c.y < 0 or c.x >= width or c.y >= height:
		return Vector2i(-1, -1)
	return c


## Tâm ô khay thứ i (một ô "K" của lưới).
func tray_slot_pos(i: int) -> Vector3:
	return cell_to_world(tray_cells[i])


## Mép trên (xa camera) và mép dưới (gần camera) của lưới theo trục Z.
func content_min_z() -> float:
	return -height / 2.0 * CELL


func content_max_z() -> float:
	return height / 2.0 * CELL


func content_width() -> float:
	return width * CELL


func content_depth() -> float:
	return content_max_z() - content_min_z()


## Điểm camera nhìn vào: tâm lưới.
func focus_point() -> Vector3:
	return Vector3.ZERO


## Kích thước camera trực giao (Keep Width => size là bề ngang nhìn thấy).
## viewport_aspect = chiều cao / chiều rộng của viewport.
func camera_size(viewport_aspect: float) -> float:
	var need_width := content_width() + MARGIN * 2.0
	var projected_depth := content_depth() * sin(deg_to_rad(CAMERA_PITCH_DEG))
	var need_height := projected_depth + MARGIN * 2.0 + TOP_UI_SPACE
	return maxf(need_width, need_height / viewport_aspect)


func floor_size() -> Vector2:
	return Vector2(content_width() + MARGIN * 4.0, content_depth() + MARGIN * 4.0)
