class_name TestCase
extends RefCounted

var failures: Array[String] = []

func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual != expected:
		failures.append("expected <%s> but got <%s> %s" % [str(expected), str(actual), msg])

func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("expected true %s" % msg)

func has_error(errors: Array, word: String) -> bool:
	for e in errors:
		if str(e).contains(word):
			return true
	return false
