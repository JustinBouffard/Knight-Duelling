extends Node

signal difficulty_increased(difficulty: int)
signal score_changed(score: int)

const SCORE_PATH := "user://score.cfg"

var difficulty: int = 0
var kills: int = 0
var best_score: int = 0
var score_storage_available := true

func _ready() -> void:
	var config := ConfigFile.new()
	var error := config.load(SCORE_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not load high score: %s" % error_string(error))
		score_storage_available = false
		return
	best_score = maxi(0, int(config.get_value("score", "best", 0)))

func reset_run() -> void:
	difficulty = 0
	kills = 0
	score_changed.emit(kills)

func kill() -> void:
	kills += 1
	if kills > best_score:
		best_score = kills
		if score_storage_available:
			var config := ConfigFile.new()
			config.set_value("score", "best", best_score)
			var error := config.save(SCORE_PATH)
			if error != OK:
				push_error("Could not save high score: %s" % error_string(error))
	score_changed.emit(kills)
	if kills % 5 == 0:
		difficulty += 10
		difficulty_increased.emit(difficulty)
