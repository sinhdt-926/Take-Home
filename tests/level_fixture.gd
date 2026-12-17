class_name LevelFixture
extends RefCounted
## Dụng cụ cho test: chỉ vẽ phần ruột bãi, fixture tự thêm viền "#", làn và hàng khay 7 ô "K".
## Ruột rộng max(7, dòng dài nhất), nới thành số lẻ; dòng ngắn được đệm "#" bên phải.

const DEFAULT_COLORS := {
	"R": "red", "G": "green", "B": "blue", "Y": "yellow",
	"P": "purple", "O": "orange", "C": "cyan", "I": "pink",
}


static func grid(lot: Array) -> Array[String]:
	var inner := LevelData.TRAY_SIZE
	for line in lot:
		inner = maxi(inner, str(line).length())
	if inner % 2 == 0:
		inner += 1
	var w := inner + 2
	var rows: Array[String] = [LevelData.OBSTACLE.repeat(w)]
	for line in lot:
		var s := str(line)
		rows.append("#" + s + "#".repeat(inner - s.length()) + "#")
	rows.append(".".repeat(w))
	var side := (w - LevelData.TRAY_SIZE) / 2
	rows.append(".".repeat(side) + "K".repeat(LevelData.TRAY_SIZE) + ".".repeat(side))
	return rows


static func level(lot: Array, colors: Dictionary = DEFAULT_COLORS) -> LevelData:
	return LevelData.from_dict({"colors": colors, "grid": grid(lot)})


## Toạ độ trong ruột bãi -> toạ độ trên lưới (bỏ qua viền).
static func cell(x: int, y: int) -> Vector2i:
	return Vector2i(x + 1, y + 1)
