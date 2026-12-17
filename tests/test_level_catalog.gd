extends TestCase


func test_catalog_lists_levels() -> void:
	var files := LevelCatalog.list()
	assert_true(files.size() >= 1)
	assert_eq(files[0], "res://levels/level_01.json")
	var sorted := files.duplicate()
	sorted.sort()
	assert_eq(files, sorted)


func test_load_index() -> void:
	assert_true(LevelCatalog.load_index(0) != null)
	assert_true(LevelCatalog.load_index(-1) == null)
	assert_true(LevelCatalog.load_index(LevelCatalog.count()) == null)
