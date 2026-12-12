extends Node

var difficulty: int = 0
var kills: int = 0
signal difficulty_increased

func kill():
	kills += 1
	if kills != 0 and kills % 5 == 0:
		difficulty += 1
		difficulty_increased.emit(difficulty)
	
