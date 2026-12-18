extends RefCounted

const HOST = "http://127.0.0.1:17350/v2/"
const COLLECTION = "hex_private"
const KEY = "local_save"

static func request(parent:Node, token:String, endpoint:String, method:int, payload:Dictionary={}) -> Dictionary:
	return await send(parent,"Bearer "+token,endpoint,method,payload)

# Only retry rejected sessions. A transport failure might follow a committed write.
static func authenticated(parent:Node,endpoint:String,method:int,payload:Dictionary)->Dictionary:
	var tree:=parent.get_tree()
	var token:String=tree.get_meta("session_token","")
	var response:=await request(parent,token,endpoint,method,payload)
	if response.get("status")!=401: return response
	var refresh:String=tree.get_meta("refresh_token","")
	if refresh.is_empty() or not FileAccess.file_exists("user://playtest.key"): return response
	var key:=FileAccess.get_file_as_string("user://playtest.key").strip_edges()
	var renewed:=await send(parent,"Basic "+Marshalls.utf8_to_base64(key+":"),"account/session/refresh",HTTPClient.METHOD_POST,{"token":refresh})
	if not renewed.has("data"): return renewed
	var fresh:String=renewed.data.get("token","")
	if fresh.is_empty() or tree.get_meta("session_token")!=token: return response
	var rotated:String=renewed.data.get("refresh_token","")
	tree.set_meta("session_token",fresh)
	if not rotated.is_empty(): tree.set_meta("refresh_token",rotated)
	return await request(parent,fresh,endpoint,method,payload)

static func send(parent:Node,authorization:String,endpoint:String,method:int,payload:Dictionary)->Dictionary:
	var req := HTTPRequest.new()
	req.timeout = 10
	req.max_redirects = 0
	parent.add_child(req)
	var headers := ["Content-Type: application/json","Authorization: "+authorization]
	var err := req.request(HOST+endpoint,headers,method,JSON.stringify(payload) if payload else "")
	if err != OK:
		req.queue_free()
		return {}
	var res = await req.request_completed
	req.queue_free()
	if res[0]!=HTTPRequest.RESULT_SUCCESS: return {}
	if res[1]!=200: return {"status":res[1]}
	var json:=JSON.new()
	if json.parse(res[3].get_string_from_utf8())!=OK or not json.data is Dictionary: return {}
	return {"data":json.data}

static func unlock(parent:Node,token:String,identity:Dictionary)->PackedByteArray:
	# The authenticated account owns this private object. Never put the key in a local file.
	var account = await request(parent,token,"account",HTTPClient.METHOD_GET)
	var uid:String=account.get("data",{}).get("user",{}).get("id","")
	if uid.is_empty(): return PackedByteArray()
	identity.username=account.data.user.get("username","")
	identity.uid=uid
	identity.guest=account.data.get("email","").is_empty()
	var query={"object_ids":[{"collection":COLLECTION,"key":KEY,"user_id":uid}]}
	for attempt in 2:
		var read=await request(parent,token,"storage",HTTPClient.METHOD_POST,query)
		if not read.has("data"): break
		var objects=read.data.get("objects",[])
		if objects.size()==1:
			var obj=objects[0]
			if obj.get("user_id")!=uid or obj.get("permission_read")!=1 or obj.get("permission_write")!=1: break
			var json:=JSON.new()
			if json.parse(obj.get("value",""))!=OK or not json.data is Dictionary: break
			var hex:String=json.data.get("secret","")
			if hex.length()==64 and hex.is_valid_hex_number(false): return hex.hex_decode()
			break
		if attempt>0 or not objects.is_empty(): break
		var secret:=Crypto.new().generate_random_bytes(32)
		if secret.size()!=32: break
		var obj={"collection":COLLECTION,"key":KEY,"version":"*","permission_read":1,"permission_write":1,
			"value":JSON.stringify({"secret":secret.hex_encode()})}
		await request(parent,token,"storage",HTTPClient.METHOD_PUT,{"objects":[obj]})
	return PackedByteArray()

