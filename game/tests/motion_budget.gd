extends SceneTree

const Budget = preload("res://tests/core_motion_bench.gd").ProcessBudget

func _initialize() -> void:
	var measured := Budget.new()
	# Sixth window run: interval count, total us and maximum us for each route.
	for route in [[600,9999108,21526],[600,9998887,22234],[600,9998526,22466],[600,9999715,22154]]:
		measured.record(route[0],route[1],route[2])
	var ok := measured.summary(false)=="process_rate=PASS process_interval_budget=MISSED display_fps=UNVERIFIED"
	ok = ok and measured.summary(true)=="process_rate=NOT_MEASURED process_interval_budget=NOT_MEASURED display_fps=UNVERIFIED"

	var boundary := Budget.new()
	boundary.record(600,10000000,16670)
	ok = ok and boundary.summary(false)=="process_rate=PASS process_interval_budget=WITHIN display_fps=UNVERIFIED"
	# 60.00 after formatting, just below 60 before rounding. A faster route
	# must not hide this miss, even if the pooled rate exceeds 60.
	boundary.record(600,10000001,16670)
	boundary.record(600,9900000,16500)
	ok = ok and boundary.rate_missed and not boundary.interval_missed
	boundary.record(600,10000000,16671)
	ok = ok and boundary.interval_missed
	if not ok:
		push_error("Motion rate or interval budget verdict changed")
	else:
		print("MOTION BUDGET PASS")
	quit(int(not ok))
