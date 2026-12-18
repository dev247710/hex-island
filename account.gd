extends Control

const GOLD = Color("efc578")
const CREAM = Color("fff3d9")
const INK = Color("13232c")
const API = "http://127.0.0.1:17350/v2/account/authenticate/email"
var http := HTTPRequest.new()
var guest_login:=false
var profile_mode:=false
var renaming:=false
signal profile_closed(changed:bool)
var signup := false
var busy := false
var form := VBoxContainer.new()
var name_row := HBoxContainer.new()
var randomize_name := Button.new()
var handle := LineEdit.new()
var email := LineEdit.new()
var password := LineEdit.new()
var repeat := LineEdit.new()
var guest := Button.new()
var guest_username:=Label.new()
var divider := Label.new()
var submit := Button.new()
var switch := Button.new()
var message := Label.new()
var heading := Label.new()
var scroll := ScrollContainer.new()
var card := PanelContainer.new()

func box(bg:Color, edge:Color, radius:=8):
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style

func _ready():
	var bg := TextureRect.new()
	bg.texture = preload("res://towns/02-Millbrook.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("15112042")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	center.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.add_child(center)
	center.add_child(card)
	var panel = box(Color("10212bf7"), GOLD, 18)
	panel.set_content_margin_all(24)
	panel.shadow_size = 14
	panel.shadow_color = Color("00000066")
	card.add_theme_stylebox_override("panel",panel)
	card.add_child(form)
	form.add_theme_constant_override("separation",10)
	var brand := Label.new()
	brand.text = "✦   H E X   I S L A N D   ✦"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_color_override("font_color",GOLD)
	brand.add_theme_font_size_override("font_size",14)
	form.add_child(brand)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","Times New Roman","serif"])
	serif.font_weight = 700
	heading.add_theme_font_override("font",serif)
	heading.add_theme_font_size_override("font_size",29)
	heading.add_theme_color_override("font_color",CREAM)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	form.add_child(heading)
	guest.text = "Play as Guest"
	guest.pressed.connect(play_guest)
	form.add_child(guest)
	guest_username.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	guest_username.add_theme_font_size_override("font_size",15)
	guest_username.add_theme_color_override("font_color",GOLD)
	guest_username.clip_text=true
	form.add_child(guest_username)
	if not profile_mode: guest_username.text=preload("res://guest.gd").saved_name()
	divider.text = "Guest access depends on this device. Register to protect your name and progress."
	divider.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	divider.add_theme_font_size_override("font_size",13)
	divider.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	divider.add_theme_color_override("font_color", Color("b7c6cb"))
	form.add_child(divider)
	form.add_child(name_row)
	name_row.add_theme_constant_override("separation",8)
	field(handle,"Username",false)
	handle.size_flags_horizontal = SIZE_EXPAND_FILL
	handle.max_length = 20
	randomize_name.text = "Random"
	randomize_name.tooltip_text = "Suggest another username"
	randomize_name.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	randomize_name.add_theme_stylebox_override("normal",box(Color("243c47"),GOLD))
	randomize_name.add_theme_stylebox_override("hover",box(Color("395560"),GOLD))
	randomize_name.add_theme_color_override("font_color",GOLD)
	name_row.add_child(randomize_name)
	randomize_name.pressed.connect(suggest_name)
	field(email,"Email address",false)
	email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	field(password,"Password",true)
	field(repeat,"Confirm password",true)
	handle.text_submitted.connect(func(_s):
		if renaming: send()
		else: email.grab_focus())
	email.text_submitted.connect(func(_s): password.grab_focus())
	password.text_submitted.connect(func(_s):
		if signup: repeat.grab_focus()
		else: send())
	repeat.text_submitted.connect(func(_s): send())
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size",14)
	message.add_theme_color_override("font_color",Color("ffcaac"))
	form.add_child(message)
	for b in [guest,submit,switch]:
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.custom_minimum_size.y = 44
		if b != guest: form.add_child(b)
	submit.add_theme_stylebox_override("normal",box(GOLD,CREAM))
	submit.add_theme_stylebox_override("hover",box(CREAM,GOLD))
	submit.add_theme_stylebox_override("pressed",box(Color("dba651"),GOLD))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		submit.add_theme_color_override(state,INK)
	for state in ["normal","hover","pressed"]:
		guest.add_theme_stylebox_override(state,submit.get_theme_stylebox(state))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		guest.add_theme_color_override(state,INK)
	switch.flat = true
	switch.add_theme_color_override("font_color",GOLD)
	submit.pressed.connect(send)
	switch.pressed.connect(func():
		if profile_mode: profile_closed.emit(false)
		else: mode(!signup))
	add_child(http)
	http.timeout = 12
	http.max_redirects = 0
	http.request_completed.connect(done)
	resized.connect(layout)
	layout()
	mode(profile_mode)
	if profile_mode:
		handle.text=get_tree().get_meta("identity").username
		switch.text="Back to Profile"
		handle.editable=renaming
		randomize_name.visible=renaming
		message.text="Keep this name and protect your guest account. You can rename it after registration."
		if renaming:
			heading.text="Change username"
			for field_node in [email,password,repeat]: field_node.hide()
			submit.text="Save Name"
			message.text="You can change your username once every 30 days."

func _input(event):
	if profile_mode and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not busy: profile_closed.emit(false)

func layout():
	card.custom_minimum_size.x = clampf(size.x-32,250,390)
	switch.add_theme_font_size_override("font_size",14 if size.x < 380 else 16)

func field(input:LineEdit,hint:String,secret:bool):
	input.placeholder_text = hint
	input.secret = secret
	input.custom_minimum_size.y = 46
	input.add_theme_stylebox_override("normal",box(Color("091820"),Color("45616a")))
	input.add_theme_stylebox_override("focus",box(Color("10202c"),GOLD))
	input.add_theme_color_override("font_placeholder_color",Color("b7c6cb"))
	if input == handle: name_row.add_child(input)
	else: form.add_child(input)

func mode(create:bool):
	if busy: return
	if profile_mode and not create: return
	signup = create
	guest.visible = !signup
	guest_username.visible=not signup and not guest_username.text.is_empty()
	divider.visible = !signup
	if !signup:
		submit.add_theme_stylebox_override("normal",box(Color("243c47"),GOLD))
		submit.add_theme_color_override("font_color",CREAM)
		submit.add_theme_color_override("font_focus_color",CREAM)
	else:
		submit.add_theme_stylebox_override("normal",guest.get_theme_stylebox("normal"))
		submit.add_theme_color_override("font_color",INK)
		submit.add_theme_color_override("font_focus_color",INK)
	name_row.visible = signup
	repeat.visible = signup
	password.clear()
	repeat.clear()
	password.placeholder_text = "Password (8+ characters)" if signup else "Password"
	heading.text = "Create account" if signup else "Welcome"
	submit.text = "Create Account" if signup else "Sign In"
	switch.text = "Already registered? Sign in" if signup else "Create Account"
	message.text = ""
	if signup: handle.grab_focus()
	else: guest.grab_focus()

func play_guest():
	if signup or busy or profile_mode: return
	if OS.has_feature("web") or not FileAccess.file_exists("user://playtest.key"):
		message.text="Connect the private playtest tunnel first."
		return
	guest_login=true
	pending(true)
	var identity=await preload("res://guest.gd").authenticate(self,FileAccess.get_file_as_string("user://playtest.key").strip_edges())
	guest_login=false
	if identity.is_empty():
		pending(false)
		message.text="Couldn’t open the guest session. Check your connection."
		return
	get_tree().change_scene_to_file("res://island.tscn")

func pending(value:bool):
	busy = value
	randomize_name.disabled = value
	guest.disabled = value
	submit.disabled = value
	switch.disabled = value
	for input in [email,handle,password,repeat]: input.editable = !value
	if profile_mode and not renaming: handle.editable=false
	message.text = "Connecting…" if value else ""

const ROOTS = ["Ash","Alder","Briar","Cedar","Copper","Dawn","Dusk","Ember","Fern","Frost","Hazel","Ivy","Jade","Lark","Maple","Mist","Moon","Oak","Pine","Raven","Reed","Rose","Rowan","Silver","Snow","Star","Storm","Thorn","Vale","Willow","Winter","Wren"]
const ENDINGS = ["brook","bloom","crest","cliff","dell","fall","field","flame","ford","fox","gale","glen","guard","hawk","heart","hill","leaf","light","mere","mist","peak","shade","song","spark","stone","stride","thorn","vale","watch","wind","wing","wood"]

static func blocked(player:String) -> bool:
	var normalized := player.to_lower().replace("_","")
	var base := normalized.rstrip("0123456789")
	for digit in ["0","1","3","4","5","7","8"]:
		normalized = normalized.replace(digit,{"0":"o","1":"i","3":"e","4":"a","5":"s","7":"t","8":"b"}[digit])
	var compact := ""
	for c in normalized:
		if !compact.ends_with(c): compact += c
	for word in ["fuck","shit","bitch","cunt","dickhead","ashole","bastard","pussy","whore","slut","nigger","nigga","faggot","cockhead","motherfucker","wanker"]:
		if word in normalized or word in compact or word.replace("gg","g").replace("ss","s") in compact: return true
	return base in ["ass","dick","cock","piss","crap","prick","twat"] or normalized in ["ass","dick","cock","piss","crap","prick","twat","dicks","cocks","pricks"]

static func guest_name()->String:
	for attempt in 32:
		var candidate:=str(ROOTS.pick_random(),ENDINGS.pick_random(),randi_range(100000,999999))
		if not blocked(candidate): return candidate.to_lower()
	return "traveler"+Crypto.new().generate_random_bytes(5).hex_encode()

func suggest_name():
	if busy or !signup: return
	for attempt in 32:
		var candidate := str(ROOTS.pick_random(),ENDINGS.pick_random(),randi_range(10,99))
		if !blocked(candidate) and candidate.to_lower() != handle.text.to_lower():
			handle.text = candidate
			handle.caret_column = candidate.length()
			message.text = "Availability checked when you save."
			return

func send():
	if busy: return
	var address = email.text.strip_edges().to_lower()
	var player = handle.text.strip_edges()
	var valid := RegEx.new()
	valid.compile("^[a-zA-Z0-9_]{3,20}$")
	if signup and !valid.search(player):
		message.text = "Use 3–20 letters, numbers or underscores for your name."
		return
	if signup and blocked(player):
		message.text = "Please choose a different username."
		return
	if renaming:
		if player.to_lower()==get_tree().get_meta("identity").username.to_lower():
			message.text="Choose a different username."
			return
		pending(true)
		var error:=await preload("res://rename.gd").change(self,player.to_lower())
		pending(false)
		if error.is_empty(): profile_closed.emit(true)
		else: message.text=error
		return
	valid.compile("^[^ @]+@[^ @]+[.][^ @]+$")
	if !valid.search(address):
		message.text = "Enter a valid email address."
		return
	if password.text.length() < 8 or password.text.to_utf8_buffer().size() > 72:
		message.text = "Use at least 8 characters and up to 72 bytes."
		return
	if signup and password.text != repeat.text:
		message.text = "Passwords don’t match."
		return
	if profile_mode:
		pending(true)
		var linked:=await preload("res://guest.gd").link(self,address,password.text)
		password.clear()
		repeat.clear()
		if linked: profile_closed.emit(true)
		else:
			pending(false)
			message.text="Couldn’t link this email. Check your connection or try another address."
		return
	if OS.has_feature("web") or !FileAccess.file_exists("user://playtest.key"):
		message.text = "Connect the private playtest tunnel first."
		return
	var key = FileAccess.get_file_as_string("user://playtest.key").strip_edges()
	var url = API + ("?create=true&username="+player.to_lower().uri_encode() if signup else "?create=false")
	var headers = ["Content-Type: application/json","Authorization: Basic "+Marshalls.utf8_to_base64(key+":")]
	pending(true)
	if http.request(url,headers,HTTPClient.METHOD_POST,JSON.stringify({"email":address,"password":password.text})) != OK:
		pending(false)
		message.text = "Couldn’t connect. Check the playtest tunnel."

func done(result,code,_headers,body):
	if guest_login: return
	pending(false)
	if result != HTTPRequest.RESULT_SUCCESS or code == 0 or code >= 500:
		message.text = "Server unavailable. Check the playtest tunnel."
		return
	if code != 200:
		if signup and "username is already in use" in body.get_string_from_utf8().to_lower():
			message.text = "Username taken. Try another or tap Random."
			return
		message.text = "Try another name or email, or sign in." if signup else "Check your email and password."
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if !(data is Dictionary) or str(data.get("token","")).count(".") != 2:
		message.text = "Invalid server response."
		return
	if signup and !data.get("created",false):
		if profile_mode:
			message.text="That email is registered. Use a new email to keep this guest session."
			return
		mode(false)
		message.text = "Already registered. Sign in from the start screen."
		return
	password.clear()
	repeat.clear()
	pending(true)
	message.text="Opening your private profile…"
	var identity:={}
	var key=await preload("res://private_save.gd").unlock(self,data.token,identity)
	if key.size()!=32:
		pending(false)
		mode(false)
		message.text="Couldn’t open your private profile. Please sign in again."
		return
	var scope:=email.text.strip_edges().to_lower().sha256_text()
	var path:="user://visited_"+scope+".cfg"
	if FileAccess.file_exists(path+".secure") and ConfigFile.new().load_encrypted(path+".secure",key)!=OK:
		pending(false)
		mode(false)
		message.text="Couldn’t unlock your local save. It has not been changed."
		return
	get_tree().set_meta("save_key",key)
	get_tree().set_meta("identity",identity)
	get_tree().set_meta("session_token",data.token)
	get_tree().set_meta("refresh_token",data.get("refresh_token",""))
	get_tree().set_meta("player_scope",scope)
	if profile_mode:
		profile_closed.emit(true)
		return
	get_tree().change_scene_to_file("res://island.tscn")
