extends TestCase


func _colors(h: Holder) -> Array:
	return h.items().map(func(it): return it["color"])


func test_insert_after_same_color() -> void:
	var h := Holder.new(7)
	h.add(0, "red")
	h.add(1, "blue")
	var r := h.add(2, "red")
	assert_eq(r["index"], 1)
	assert_eq(_colors(h), ["red", "red", "blue"])


func test_triple_match() -> void:
	var h := Holder.new(7)
	h.add(0, "red")
	h.add(1, "red")
	var r := h.add(2, "red")
	assert_eq(r["matched"], [0, 1, 2])
	assert_true(h.is_empty())


func test_match_keeps_other_colors() -> void:
	var h := Holder.new(7)
	h.add(0, "red")
	h.add(1, "blue")
	h.add(2, "red")
	h.add(3, "red")
	assert_eq(_colors(h), ["blue"])


func test_full_but_match_not_lose() -> void:
	var h := Holder.new(3)
	h.add(0, "red")
	h.add(1, "red")
	h.add(2, "red")
	assert_true(not h.is_full())


func test_full() -> void:
	var h := Holder.new(3)
	h.add(0, "red")
	h.add(1, "blue")
	h.add(2, "green")
	assert_true(h.is_full())
