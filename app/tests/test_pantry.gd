extends GdUnitTestSuite


func test_intake_placeholder_is_callable() -> void:
	var pantry: Pantry = Pantry.new()
	pantry.intake(&"wood", 1)
	assert_bool(true).is_true()
