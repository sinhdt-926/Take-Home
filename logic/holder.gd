class_name Holder
extends RefCounted
## Khay chờ. Khối mới chèn ngay sau khối cùng màu cuối cùng; đủ 3 cùng màu thì xoá.

var capacity: int
var _items: Array[Dictionary] = []  # mỗi phần tử {"id": int, "color": String}


func _init(p_capacity: int) -> void:
	capacity = p_capacity


## Trả về {"index": vị trí được chèn, "matched": Array[int] id của 3 khối bị xoá (rỗng nếu không)}.
func add(id: int, color: String) -> Dictionary:
	var index := _items.size()
	for i in range(_items.size() - 1, -1, -1):
		if _items[i]["color"] == color:
			index = i + 1
			break
	_items.insert(index, {"id": id, "color": color})

	var matched: Array[int] = []
	var same: Array[int] = []
	for i in _items.size():
		if _items[i]["color"] == color:
			same.append(i)
	if same.size() >= 3:
		for k in 3:
			matched.append(_items[same[k]]["id"])
		for k in [2, 1, 0]:
			_items.remove_at(same[k])
	return {"index": index, "matched": matched}


func is_full() -> bool:
	return _items.size() >= capacity


func is_empty() -> bool:
	return _items.is_empty()


func items() -> Array[Dictionary]:
	return _items.duplicate(true)
