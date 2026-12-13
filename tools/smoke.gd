extends SceneTree
var g
var failures := 0
const POST := [Vector2(240,290),Vector2(719,290),Vector2(480,398)]

func _initialize():
	call_deferred("test")

func check(ok: bool, label: String):
	if not ok:
		failures+=1
		push_error(label)

func key(k: Key):
	var e:=InputEventKey.new()
	e.keycode=k; e.pressed=true
	root.push_input(e,true)

func click(p: Vector2):
	var e:=InputEventMouseButton.new()
	e.position=p; e.global_position=p; e.pressed=true; e.button_index=MOUSE_BUTTON_LEFT
	root.push_input(e,true)

func order(c: int, p: int):
	click(Vector2(115+310*c,550))
	click(POST[p])

func tick(seconds: float):
	for i in roundi(seconds/g.STEP):
		if not g.running: break
		g.advance(g.STEP)

func rotate(n: int):
	var first := n-1
	var other := 1-first
	order(0,first); order(1,other); order(2,2)
	tick(10.10)
	order(0,2)
	tick(4.0)
	order(1,2); order(2,first)
	tick(4.0)
	order(0,other)
	tick(3.90)

func sorties(n: int):
	var first := n-1
	var other := 1-first
	order(0,2); order(1,2); order(2,2)
	tick(8)
	order(0,first); tick(2.1); order(0,2)
	tick(1.9); order(1,other); tick(2.1); order(1,2)
	tick(1.9); order(2,first); tick(2.1); order(2,2)
	tick(1.9); order(0,first); order(1,other); tick(2)

func test():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	check(g.stage=="day" and not g.running,"starts paused in daylight")
	order(0,0); tick(1.5)
	check(g.units[0].post==-1 and g.power(0)==0 and g.elapsed==0.0,"paused order holds, no defense while in transit")
	key(KEY_SPACE); tick(0.5)
	check(g.power(0)==0,"traversal is not instantaneous")
	tick(0.7)
	check(g.power(0)==100,"arrival activates defense")
	key(KEY_SPACE)
	var old: float=g.elapsed
	tick(0.5); check(is_equal_approx(g.elapsed,old),"pause stops the clock")
	key(KEY_R); key(KEY_SPACE)
	tick(18.0)
	check(g.result=="THE LAMPS WENT OUT" and g.held==0,"all sleep loses")
	click(Vector2(867,636))
	check(g.wall==3 and g.held==0 and not g.running,"click reset restores state")
	key(KEY_Q); key(KEY_A); key(KEY_W); key(KEY_D); key(KEY_SPACE)
	tick(22.0)
	check(g.result=="THE LAMPS WENT OUT" and g.held==2,"static alert depletes power and loses")
	key(KEY_R); key(KEY_SPACE)
	rotate(1); check(g.night==2 and g.wall==3 and g.held==5,"first watch rotation")
	rotate(2); check(g.result=="DAWN HELD" and g.held==10 and g.wall==3,"mirrored rotation wins")
	key(KEY_R); key(KEY_SPACE)
	sorties(1); check(g.night==2 and g.wall==3 and g.held==5,"on-demand first night")
	sorties(2); check(g.result=="DAWN HELD" and g.held==10 and g.wall==3,"on-demand watches win")
	click(Vector2(868,636))
	check(g.night==1 and g.elapsed==0.0 and not g.running and g.result=="","restart after victory")
	if failures==0: print("LANTERN ROTA PASSED: viewport input, travel, pause, rest, static alert and all-rest losses, two clean winning schedules, restart")
	quit(0 if failures==0 else 1)
