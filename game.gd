extends Node2D

const SIZE := Vector2(960,684)
const POS := [Vector2(244,314),Vector2(716,314),Vector2(480,397)]
const POST_NAMES := ["WEST GATE","EAST GATE","REST CAMP"]
const NAMES := ["ASH", "REED", "FLINT"]
const SQUAD_KEYS := ["Q","W","E"]
const POST_KEYS := ["A","D","S"]
const TINTS := [Color("#efbc78"),Color("#a3dbbd"),Color("#cdb6ed")]
const INK := Color("#e8eddb")
const MUTED := Color("#a6b5af")
const PANEL := Color("#1c292c")
const LINE := Color("#425656")
const DARK := Color("#111b20")
const GOLD := Color("#ffc875")
const MINT := Color("#9de0bc")
const RED := Color("#ef8d7d")
const DAY := 6.0
const NIGHT := 16.0
const TRAVEL := 1.1
const STEP := 0.05
const MAP := Rect2(22,116,916,364)
const RUN := Rect2(670,611,140,56)
const RESET := Rect2(820,611,118,56)
const POST_RECTS := [Rect2(151,264,186,95),Rect2(623,264,186,95),Rect2(382,365,196,89)]
const WAVE_TEXT := ["I","II","III","IV"]

var units: Array[Dictionary] = []
var trees := PackedVector2Array()
var selected := 0
var night := 1
var wave := 0
var elapsed := 0.0
var carry := 0.0
var wall := 3
var held := 0
var stage := "day"
var running := false
var result := ""
var report := "Assign crews before dusk. Use the camp to restore watch power."
var flash := [-10.0,-10.0]
var repel := [true,true]
var anim := 0.0
var font: Font

func _ready() -> void:
	font = ThemeDB.fallback_font
	var rng := RandomNumberGenerator.new()
	rng.seed = 199311
	for i in 650:
		var p := Vector2(rng.randf_range(30,931),rng.randf_range(194,259))
		if absf(p.x-244)>39 and absf(p.x-716)>39:
			trees.append(p)
	reset()

func reset() -> void:
	units.clear()
	for i in 3:
		units.append({"post":2, "target":2, "left":0.0, "energy":100.0, "from":POS[2], "pos":POS[2]})
	selected=0; night=1; wave=0; elapsed=0.0; carry=0.0; wall=3; held=0
	stage="day"; result=""; running=false; anim=0.0
	flash=[-10.0,-10.0]; repel=[true,true]
	report="Assign crews before dusk. Use the camp to restore watch power."
	queue_redraw()

func crew_rect(i: int) -> Rect2:
	return Rect2(22+i*310,510,296,86)

func assign(post: int) -> void:
	if result!="": return
	var u := units[selected]
	if u.target==post: return
	u.target=post
	u.from=u.pos
	u.left=TRAVEL
	u.post=-1
	report="%s → %s. Travel: 1.1 s; no defense en route." % [NAMES[selected],POST_NAMES[post]]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Q: selected=0
			KEY_W: selected=1
			KEY_E: selected=2
			KEY_A: assign(0)
			KEY_D: assign(1)
			KEY_S: assign(2)
			KEY_SPACE:
				if result=="": running=not running
			KEY_R: reset()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p: Vector2=event.position
		if RESET.has_point(p): reset()
		elif RUN.has_point(p):
			if result=="": running=not running
		else:
			for i in 3:
				if crew_rect(i).has_point(p): selected=i
				if POST_RECTS[i].has_point(p): assign(i)
	queue_redraw()

func watch_power(energy: float) -> int:
	var morale := 0.80 if energy<40.0 else (0.90 if energy<65.0 else 1.0)
	return int(floor(energy*morale+0.001))

func power(post: int) -> int:
	var total := 0
	for u in units:
		if u.post==post: total+=watch_power(u.energy)
	return total

func requirement(i: int) -> Vector2i:
	var v: Vector2i=[Vector2i(50,0),Vector2i(0,53),Vector2i(68,0),Vector2i(56,56)][i]
	return v if night==1 else Vector2i(v.y,v.x)

func strike(req: Vector2i) -> void:
	var parts: PackedStringArray=[]
	for side in 2:
		var need: int=req[side]
		if need==0: continue
		var have := power(side)
		repel[side]=have>=need
		flash[side]=anim
		if repel[side]: held+=1
		else: wall-=1
		parts.append("%s %s %d/%d" % ["WEST" if side==0 else "EAST","held" if repel[side] else "breached",have,need])
	report="   ·   ".join(parts)
	if wall<=0:
		wall=0; result="THE LAMPS WENT OUT"; running=false

func advance(dt: float) -> void:
	anim+=dt
	for u in units:
		if u.left>0.0:
			u.left=maxf(0.0,u.left-dt)
			u.pos=u.from.lerp(POS[u.target],1.0-u.left/TRAVEL)
			if u.left<=0.00001: u.left=0.0; u.post=u.target; u.pos=POS[u.target]
		elif u.post==2:
			u.energy=minf(100.0,u.energy+15.0*dt)
		elif stage=="night":
			u.energy=maxf(0.0,u.energy-5.0*dt)
	elapsed+=dt
	if stage=="day":
		if elapsed+0.00001>=DAY:
			stage="night"; elapsed=0.0; wave=0
			report="Night %d. Watch drains stamina. The camp restores it." % night
		return
	if elapsed+0.00001<float(wave+1)*4.0: return
	strike(requirement(wave))
	wave+=1
	if result!="" or wave<4: return
	if night==2:
		result="DAWN HELD"; running=false; return
	night+=1; stage="day"; elapsed=0.0; wave=0
	report+="   |   Dawn: recover and swap sides."

func _process(delta: float) -> void:
	if not running: return
	carry+=minf(delta,0.25)
	while carry>=STEP and running:
		carry-=STEP
		advance(STEP)
	queue_redraw()

func txt(value: String, x: float, y: float, size: int=20, color: Color=INK) -> void:
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func card(rect: Rect2, fill: Color=PANEL, outline: Color=LINE) -> void:
	draw_rect(rect,fill)
	draw_rect(rect,outline,false,1.0)

func route(a: Vector2, b: Vector2) -> void:
	draw_line(a,b,Color("#4b5751"),15.0,true)
	draw_dashed_line(a,b,Color("#899383"),1.0,9.0,true,true)

func _draw() -> void:
	if font==null: return
	var dark := stage=="night"
	draw_rect(Rect2(Vector2.ZERO,SIZE),DARK)
	draw_rect(Rect2(22,19,3,69),GOLD)
	txt("LANTERN ROTA",37,54,36)
	txt("FEN REFUGE  /  TWO NIGHTS, THREE CREWS",39,81,16,MUTED)
	txt("NIGHT %d / 2" % night,558,49,19,MINT if dark else GOLD)
	txt("WALL",740,49,18)
	for i in 3:
		draw_rect(Rect2(800+i*32,32,24,17),MINT if i<wall else Color("#493539"))
	var live := "START" if anim==0 else ("RUNNING" if running else "PAUSED")
	var remaining := maxf(0.0,(NIGHT if dark else DAY)-elapsed)
	txt("%s  ·  %s %04.1f" % [live,"DAWN IN" if dark else "DUSK IN",remaining],557,80,17,MUTED)
	card(MAP,Color("#172828") if dark else Color("#304139"))
	var horizon := Color("#24324a") if dark else Color("#595f4e")
	draw_rect(Rect2(23,117,914,75),horizon)
	draw_circle(Vector2(879,151),21,GOLD if not dark else Color("#b8c6dc"))
	if dark: draw_circle(Vector2(887,145),17,horizon)
	var bank := PackedVector2Array([Vector2(23,204),Vector2(150,178),Vector2(310,205),Vector2(429,173),Vector2(639,193),Vector2(795,171),Vector2(937,197),Vector2(937,248),Vector2(23,248)])
	draw_colored_polygon(bank,Color("#263844") if dark else Color("#415349"))
	for i in trees.size():
		if i%2==0:
			var p:=trees[i]
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-14),p+Vector2(-6,4),p+Vector2(6,4)]),Color("#101f24") if dark else Color("#2a4135"))
	for p in [POS[0],POS[1]]:
		route(p,POS[2])
		draw_dashed_line(p+Vector2(0,-106),p,Color("#907771"),2.0,11)
	draw_line(Vector2(64,310),Vector2(895,310),LINE,6.0)
	var next := Vector2i.ZERO if wave>=4 else requirement(wave)
	for side in 2:
		var now_power := power(side)
		var hot := dark and next[side]>0 and result==""
		var p: Vector2=POS[side]
		if hot:
			for j in mini(9,next[side]/7):
				var fra:=clampf((elapsed-float(wave)*4.0)/4.0,0.0,1.0)
				var x:=p.x+float(j%3-1)*19.0
				var y:=205+float(j/3)*7.0+fra*46.0
				draw_circle(Vector2(x,y),7,Color("#472d35"))
				draw_circle(Vector2(x-2,y-2),2,RED)
				draw_circle(Vector2(x+2,y-2),2,RED)
		if anim-flash[side]<0.7:
			draw_arc(p,65.0+(anim-flash[side])*40,0,TAU,48,MINT if repel[side] else RED,3,true)
		card(POST_RECTS[side],Color("#1c2a2e"),RED if hot else LINE)
		txt("[%s] %s" % [POST_KEYS[side], POST_NAMES[side]],p.x-75,290,18)
		txt("POWER %d" % now_power,p.x-75,316,20,MINT if now_power>=next[side] else GOLD)
		txt("Incoming %d" % next[side] if hot else "No incoming wave",p.x-75,341,16,RED if hot else MUTED)
	card(POST_RECTS[2],Color("#203332"),MINT)
	txt("[S] REST CAMP",406,397,19,MINT)
	txt("Recovers stamina",406,426,17)
	for i in 3:
		var u:=units[i]
		var pos: Vector2=u.pos+Vector2((i-1)*25,-12 if u.post<0 else 46)
		draw_circle(pos,12,TINTS[i])
		if i==selected: draw_arc(pos,16,0,TAU,24,INK,2,true)
		txt(str(i+1),pos.x-4,pos.y+5,14,DARK)
	txt("WAVES",42,143,15,INK)
	for i in 4:
		var req:=requirement(i)
		var color:=MUTED if i<wave else (GOLD if i==wave else INK)
		var label: String="%s %ss   W%d / E%d" % [WAVE_TEXT[i],4*(i+1),req.x,req.y]
		txt(label,122+i*170,143,16,color)
	txt("Move crews before the wave reaches the gate.",42,169,16,MUTED)
	txt("CREWS  /  100 STAMINA MAX",22,502,15,MUTED)
	for i in 3:
		var u:=units[i]
		var rect:=crew_rect(i)
		card(rect,Color("#253537") if i==selected else PANEL,TINTS[i] if i==selected else LINE)
		txt("[%s] %s" % [SQUAD_KEYS[i],NAMES[i]],rect.position.x+13,535,21,TINTS[i])
		var task: String=POST_NAMES[u.target] if u.left<=0 else "→ "+POST_NAMES[u.target]
		txt(task,rect.position.x+145,534,16,INK)
		draw_rect(Rect2(rect.position.x+13,545,270,9),Color("#3c4d4c"))
		draw_rect(Rect2(rect.position.x+13,545,270.0*u.energy/100.0,9),TINTS[i])
		var morale := "STEADY" if u.energy>=65.0 else ("TIRED" if u.energy>=40.0 else "SHAKEN")
		txt("%d stamina  ·  %d power  ·  %s" % [int(u.energy+0.001),watch_power(u.energy),morale],rect.position.x+13,580,16,MUTED)
	txt(report,22,628,16,GOLD)
	txt("Click a crew, then a post. Orders can be given while paused.",22,656,16,MUTED)
	card(RUN,Color("#314f47"),MINT)
	txt("SPACE  "+("PAUSE" if running else ("START" if anim==0 else "RUN")),682,644,16,MINT)
	card(RESET)
	txt("R  RESET",843,644,16,INK)
	if result!="":
		card(Rect2(225,176,510,151),Color("#152025"),MINT if wall>0 else RED)
		txt(result,250,224,38,MINT if wall>0 else RED)
		txt("%d gate attacks repelled   /   %d wall remaining" % [held,wall],251,262,20)
		txt("Press R or RESET to plan another watch.",251,298,16,MUTED)
