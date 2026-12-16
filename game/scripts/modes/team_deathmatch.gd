extends "res://scripts/modes/mode_base.gd"
func point(p,_victim):
	game.score[p.team]+=1
	if game.score[p.team]>=game.GOAL:finish(p.team)
