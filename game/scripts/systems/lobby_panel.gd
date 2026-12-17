extends RefCounted
var map_id=0
var kind=0
func click(u,cmd):
	var g=u.game
	match cmd:
		"watch":g.room.event("watch")
		"rename":
			g.room.rename_me(u.nick_box.text)
			u.nick_box.release_focus()
		"dispatch":
			g.comms.send(u.lobby_box.text)
			u.lobby_box.clear()
			u.lobby_box.grab_focus()
		"balance":
			g.room.balance()
			g.room.publish()
		"timeout":g.room.pause_match()
		"ballot":
			map_id=g.map_id
			kind=g.contest.cfg.kind
			u.open("ballot")
		"pick_mode":kind=(kind+1)%6
		"pick_map":map_id=(map_id+1)%5
		"res","map_vote","mode_vote":
			g.room.event({"res":"restart","map_vote":"map","mode_vote":"mode"}[cmd],map_id if cmd=="map_vote" else (kind if cmd=="mode_vote" else 0))
