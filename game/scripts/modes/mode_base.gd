extends RefCounted
var ctx
var game
var cfg
var s
func init(manager):
	ctx=manager
	game=ctx.game
	cfg=ctx.cfg
	s=ctx.state
func start():pass
func tick(_dt):pass
func point(_p,_victim):pass
func spawn(_p):pass
func departed(_p):pass
func goal(_p):return null
func finish(team,who=0):ctx.finish(team,who)
