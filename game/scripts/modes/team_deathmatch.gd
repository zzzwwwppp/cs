extends "res://scripts/modes/mode_base.gd"
func point(p,_victim):
	game.score[p.team]+=1
	if game.score[p.team]>=cfg.target:finish(p.team)
func tick(_dt):
	if cfg.limit>0 and ctx.elapsed>=cfg.limit and game.score[0]!=game.score[1]:
		finish(int(game.score[1]>game.score[0]))
