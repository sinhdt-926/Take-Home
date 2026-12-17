class_name LevelCatalog
extends RefCounted
## Danh sách màn = mọi file .json trong res://levels, sắp theo tên.
## Thêm level_06.json là có màn 6, không phải sửa code.

const LEVEL_DIR := "res://levels"


static func list() -> PackedStringArray:
	var files := PackedStringArray()
	for file in DirAccess.get_files_at(LEVEL_DIR):
		if file.ends_with(".json"):
			files.append(LEVEL_DIR + "/" + file)
	files.sort()
	return files


static func count() -> int:
	return list().size()


## Trả về null nếu chỉ số ngoài phạm vi hoặc file hỏng.
static func load_index(index: int) -> LevelData:
	var files := list()
	if index < 0 or index >= files.size():
		return null
	return LevelData.load_file(files[index])
