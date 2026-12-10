extends Node
## YALNIZ GELİŞTİRME: GameTegra native player'ını masaüstünde taklit eder. Pakete GİRMEZ (export exclude: dev/*).
##
## game/main.tscn'i yükler; kernel/lua_behaviour.gd taşıyan her düğümün .lua dosyasını player'daki sırayla çalıştırır:
## dosya, düğümü hazır olduğu anda yüklenir ve Start'ı hemen çağrılır; sonra her karede Update, kapanışta OnDestroy.
## Godot köprüsü player'ın kurallarını izler: tutamaçlar tam sayıdır, get_/set_ yalnız özellik okur ve yazar, Lua'ya
## yalnız sayı, metin, tablo ve düğüm tutamacı geçer. Player'ın sessizce nil döndüğü yerde çalıştırıcı HATA verir.
## SDK'nın yerini dev/sdk_mock.lua tutar.
##
## Bayraklar `--` sonrasına yazılır; tam liste ve taklidin kapsamı references/godot.md'dedir. Çalıştırıcının kendi bayrakları:
##   --size=1080x2400        pencere boyutu (telefonun piksel yüzeyi; yatay için 2400x1080)
##   --safe=47,34[,0,0]      Game.info.safeArea üst,alt[,sol,sağ] (dp)
##   --tap=1.0:0.5:0.5[:süre]  t saniyede (x,y) noktasına dokun (0..1, köken sol alt); süre verilirse basılı tutar
##   --swipe=t:x0:y0:x1:y1[:süre]  bas, sürükle, bırak
##   --drag=2:12             t0..t1 arası bot 0,7 sn'de bir rastgele yere dokunur
##   --shot=3.5:/yol.png     t saniyede ekran görüntüsü (pencereli çalışmada; --headless ile alınamaz)
##   --quit=10               t saniyede çık
##   --pck=/yol/game.pck     oyunu .pck içinden yükle
##   --entry=sahne.tscn      giriş sahnesi (game/ altında; varsayılan main.tscn)
##   --perf-log              her saniye o karenin çizim çağrısı sayısını yaz
##   --store=ad              ayrı kayıt dosyası (çok pencereli denemede her pencere kendi kaydını tutar)
##   --tap-state, --drag-pos eski Input.Tap* arayüzü için

const STUB := "res://kernel/lua_behaviour.gd"
# Player'da adıyla kapalı sınıflar. Ayrıca Editor*, Script*, GDScript* ile başlayanlar ve çekirdek olmayan sınıflar kapalıdır
const CLOSED_CLASSES := "OS Engine ProjectSettings EngineDebugger FileAccess DirAccess ResourceLoader ResourceSaver ResourceUID PackedDataContainer ConfigFile JavaClassWrapper JavaClass JavaScriptBridge JavaScriptObject NativeMenu HTTPRequest HTTPClient TCPServer UDPServer StreamPeerTCP StreamPeerTLS PacketPeerUDP PacketPeerDTLS WebSocketPeer WebSocketMultiplayerPeer WebRTCPeerConnection ENetConnection ENetMultiplayerPeer MultiplayerAPI Crypto CryptoKey X509Certificate HMACContext HashingContext Marshalls ClassDB GDExtension GDExtensionManager ScriptServer Script GDScript Thread Mutex Semaphore WorkerThreadPool DisplayServer RenderingServer RenderingDevice PhysicsServer2D PhysicsServer3D NavigationServer2D NavigationServer3D AudioServer TextServerManager Performance Time SceneTree Window Viewport SubViewport Input InputMap IP ZIPPacker ZIPReader PCKPacker Expression MainLoop"
# Açık sınıflarda bile kapalı metotlar
const CLOSED_METHODS := ["set_script", "get_script", "call_deferred", "callv", "call", "get_tree", "get_window",
	"get_viewport", "reparent", "replace_by", "propagate_call", "free", "connect"]
# Taklidin (sdk_mock.lua) çağırdığı çalıştırıcı işlevleri
const HOST_FUNCS := ["flag", "flag_value", "rand_value", "iso_time", "ticks", "safe_area", "lua_log", "lua_error",
	"dev_warn", "net_send", "net_poll", "storage_get", "storage_set", "tap_down", "tap_up", "tap_x", "tap_y",
	"touch_held", "touch_x", "touch_y", "gget", "gset", "gcall", "gnew", "gchild"]

var entry := "res://game/main.tscn"
var lua: LuaState
var scene: Node
var hooks := {}             # taklidin çalıştırıcıya verdiği işlevler: __new_env, __wd_arm, __tick, __quit
var behaviours: Array = []  # yüklenme sırasıyla
var update_order: Array = []  # ağaç sırasıyla düğüm kimlikleri (Update bu sırayla çağrılır)
var by_id := {}
var closed_classes := {}
var handles := {}           # tutamaç (tam sayı) -> düğüm
var handle_of := {}         # düğüm kimliği -> tutamaç
var next_handle := 1
var made := {}              # new() ile üretilen düğümlerin kimlikleri
var prop_names := {}        # sınıf -> özellik adları
var method_info := {}       # sınıf -> metot adı -> bilgi
var warned := {}
var flags := {}
var taps: Array = []
var shots: Array = []
var drag := Vector2(-1, -1)
var bot_next := 0.0
var quit_at := -1.0
var t := 0.0
var rng := RandomNumberGenerator.new()
var storage := ConfigFile.new()
var max_update_usec := 0
var sum_update_usec := 0
var n_frames := 0
var n_gcalls := 0
var draw_calls := 0
var perf_sec := -1
var prims := 0
var dead := false
var unloading := false
var unloaded := false
var closed := false
var shooting := false
var sized := false

var tap_is_down := false
var tap_just_down := false
var tap_just_up := false
var tap_pos := Vector2(0.5, 0.5)


func _ready() -> void:
	_parse_args()
	if DisplayServer.get_name() == "headless":
		if not sized:
			get_window().size = Vector2i(1080, 2400)  # başsız çalışmada yüzey 64x64 gelir: bir telefon yüzeyi ver
		if not shots.is_empty():
			push_warning("[DEV] --shot başsız çalışmada alınamaz (çizim yok): pencereli çalıştır")
			shots.clear()
	if flags.has("entry"):
		entry = "res://game/" + str(flags.entry)
	for c in CLOSED_CLASSES.split(" "):
		closed_classes[c] = true
	if flags.has("pck"):
		# Player gibi: oyunu .pck içinden yükle
		if not ProjectSettings.load_resource_pack(flags.pck):
			push_error("[DEV] pck yüklenemedi: " + flags.pck)
		print("[DEV] pck yüklendi: ", flags.pck, " giriş sahnesi var mı: ", ResourceLoader.exists(entry))
	storage.load(_store_path())

	# Player'ın açtığı kitaplıklar: utf8, os, io, package YOK. debug yalnız süre bekçisi için açılır, sonra silinir
	lua = LuaState.new()
	lua.open_libraries(LuaState.LUA_BASE | LuaState.LUA_STRING | LuaState.LUA_TABLE | LuaState.LUA_MATH
		| LuaState.LUA_COROUTINE | LuaState.LUA_DEBUG)
	var host := lua.create_table()
	for f in HOST_FUNCS:
		host.set(f, Callable(self, f))
	lua.globals.set("__host", host)
	if not _check(lua.do_string(FileAccess.get_file_as_string("res://dev/sdk_mock.lua"), "@sdk_mock.lua"), "sdk_mock"):
		dead = true
		return
	for k in ["__new_env", "__wd_arm", "__tick", "__quit"]:
		hooks[k] = lua.globals.get(k)
	for k in ["__new_env", "__wd_arm", "__tick", "__quit", "__host", "dofile", "loadfile", "load", "loadstring",
			"require", "collectgarbage", "debug", "package", "os", "io"]:
		lua.globals.set(k, null)

	scene = load(entry).instantiate()
	for n in _find_behaviours(scene):
		update_order.append(n.get_instance_id())
		n.ready.connect(_boot.bind(n), CONNECT_ONE_SHOT)
	add_child(scene)  # davranışlar bu çağrının içinde, düğümleri hazır oldukça yüklenir


func _find_behaviours(root: Node) -> Array:
	var out := []
	var s = root.get_script()
	if s != null and s.resource_path == STUB:
		out.append(root)
	for c in root.get_children():
		out.append_array(_find_behaviours(c))
	return out


# Player'daki gibi: davranış, düğümü hazır olduğu anda yüklenir ve Start'ı hemen çağrılır. Sahne o sırada hâlâ
# kurulmaktadır: ağaçta sonra gelen davranışların dosyası henüz yüklenmemiştir, new() ile üretilen düğüm ağaca giremez.
func _boot(n: Node) -> void:
	if dead:
		return
	var path: String = n.get("lua_path")
	if not path.begins_with("res://game/"):
		push_error("[DEV] lua_path res://game/ altında olmalı: %s" % path)
	if not FileAccess.file_exists(path):
		_die("betik yok: %s (player oyunu kapatır)" % path)
		return
	var refs := lua.create_table()
	var rdict: Dictionary = n.get("refs")
	for k in rdict:
		var target: Node = n.get_node_or_null(rdict[k])
		if target == null:
			push_error("[DEV] %s refs.%s bulunamadı: %s (telefonda tutamaç boş kalır, çağrılar sessizce düşer)" % [path, k, rdict[k]])
		refs.set(k, _handle(target))
	var env = hooks["__new_env"].invoke(refs, _handle(n))
	# Player kaynağı bir işlevin içine sarar; sarmalayıcı burada aynı satırda durur ki hata satırı dosyadakiyle aynı
	# olsun (telefonda hata satırı dosyadaki satır + 1'dir)
	var factory = lua.do_string("return function(_ENV) " + FileAccess.get_file_as_string(path) + "\nend", "@" + path)
	if not _check(factory, path) or not _check(factory.invoke(env), path):
		_die("%s yüklenirken hata: player oyunu kapatır" % path)
		return
	if env.get("Awake") is LuaFunction:
		push_warning("[DEV] %s: Awake Godot player'ında çağrılmaz (yalnız Start, Update, OnDestroy)" % path)
	for fname in ["Start", "Update", "OnDestroy"]:
		var f = env.get(fname)
		if f is LuaFunction:
			env.set(fname, hooks["__wd_arm"].invoke(f))
	var b := {"id": n.get_instance_id(), "env": env, "path": path}
	behaviours.append(b)
	by_id[b.id] = b
	_invoke(b, "Start", [])


func _invoke(b: Dictionary, fname: String, args: Array) -> void:
	if dead and not unloading:
		return
	var f = b.env.get(fname)
	if not (f is LuaFunction):
		return
	var t0 := Time.get_ticks_usec()
	var r = f.invokev(args)
	var dt := Time.get_ticks_usec() - t0
	if fname == "Update":
		max_update_usec = maxi(max_update_usec, dt)
		if t > 3.0:
			sum_update_usec += dt
			if b == behaviours[0]:
				n_frames += 1
				draw_calls = maxi(draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				if flags.has("perf-log") and int(t) != perf_sec:
					perf_sec = int(t)
					print("[DEV] t=%d draw %d" % [perf_sec, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
				prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	if r is LuaError:
		var m := _msg(r)
		if m.contains("frame budget exceeded"):
			_die("%s %s tek çağrıda 0,5 saniyeyi aştı: player oyunu KAPATIR" % [b.path, fname])
		else:
			_die("Lua hatası %s %s: %s (player oyunu kapatır)" % [b.path, fname, m])


# Player'daki gibi: ölümcül hatadan sonra oyun boşaltılır; boşaltılırken her davranışın OnDestroy'u bir kez çağrılır
func _die(msg: String) -> void:
	push_error("[DEV] " + msg)
	if dead:
		return
	dead = true
	_unload.call_deferred()


func _unload() -> void:
	if unloaded:
		return
	unloaded = true
	unloading = true
	for b in behaviours:
		_invoke(b, "OnDestroy", [])
	unloading = false


# Eklenti hata metnini Latin-1 sayarak çevirir: Türkçe harfler bozuk gelir, UTF-8'e geri çevrilir
func _msg(e: LuaError) -> String:
	var s := e.message
	var raw := PackedByteArray()
	for i in s.length():
		var c := s.unicode_at(i)
		if c > 255:
			return s
		raw.append(c)
	var fixed := raw.get_string_from_utf8()
	return fixed if fixed != "" else s


func _check(r, what: String) -> bool:
	if r is LuaError:
		push_error("[DEV] Lua yükleme hatası %s: %s" % [what, _msg(r)])
		return false
	return true


func _process(delta: float) -> void:
	t += delta
	_bot()
	if not dead:
		# Taklit kareyi işler; dönen değer Update'e verilecek dt'dir (oyun gizliyken false: Update çalışmaz)
		var dt = hooks["__tick"].invoke(delta)
		if dt is LuaError:
			push_error("[DEV] sdk_mock hatası: " + _msg(dt))
			dead = true
		elif dt is float or dt is int:
			for id in update_order:
				if by_id.has(id) and is_instance_id_valid(id):
					_invoke(by_id[id], "Update", [dt])
	tap_just_down = false
	tap_just_up = false
	if not shooting:
		for s in shots.duplicate():
			if t >= s.t:
				shots.erase(s)
				shooting = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(s.path)
				print("[DEV] shot ", s.path)
				shooting = false
				break
	if quit_at > 0 and t >= quit_at and not shooting and shots.is_empty():
		quit_at = -1
		print("[DEV] max Update: %.2f ms" % (max_update_usec / 1000.0))
		# performans özeti (3. saniyeden sonra): kare başı toplam Lua süresi, köprü çağrısı, çizim çağrısı ve üçgen tepe değeri
		if n_frames > 0:
			print("[DEV] perf: lua %.2f ms/kare, cagri %d/kare, draw %d, tri %dk" % [sum_update_usec / 1000.0 / n_frames, n_gcalls / n_frames, draw_calls, prims / 1000])
		_shutdown()
		get_tree().quit(1 if dead else 0)  # çıkış kodu 1: oyun telefonda da kapanırdı


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_shutdown()


# Oyun ekranı kapanıyor: OnDestroy çağrılır, açık odalardan bilerek ayrılınır
func _shutdown() -> void:
	if closed or lua == null:
		return
	closed = true
	_unload()
	if hooks.get("__quit") is LuaFunction:
		hooks["__quit"].invoke()


# ------------------------------------------------------------------ Girdi
func _input(e: InputEvent) -> void:
	var vp := get_viewport().get_visible_rect().size
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_set_tap(e.pressed, e.position / vp)
	elif e is InputEventScreenTouch and e.index == 0:
		_set_tap(e.pressed, e.position / vp)
	elif e is InputEventMouseMotion or (e is InputEventScreenDrag and e.index == 0):
		touch_pos = Vector2(e.position.x / vp.x, 1.0 - e.position.y / vp.y)
	if flags.has("drag-pos") and (e is InputEventMouseMotion or (e is InputEventScreenDrag and e.index == 0)):
		# Eski Input.TapPos sürükleme sırasında güncellenmez; yalnız --drag-pos ile
		tap_pos = Vector2(e.position.x / vp.x, 1.0 - e.position.y / vp.y)


func _set_tap(pressed: bool, p: Vector2) -> void:
	tap_pos = Vector2(p.x, 1.0 - p.y)
	touch_pos = tap_pos
	if pressed and not tap_is_down:
		tap_just_down = true
	if not pressed and tap_is_down:
		tap_just_up = true
	tap_is_down = pressed


# Basılıyken canlı konum (Touch)
var touch_pos := Vector2(0.5, 0.5)
var swipes: Array = []


func touch_held() -> bool: return tap_is_down
func touch_x() -> float: return touch_pos.x
func touch_y() -> float: return touch_pos.y


func _bot_swipes() -> void:
	for sw in swipes:
		if not sw.get("down", false):
			if t >= sw.t and not tap_is_down:
				sw["down"] = true
				tap_pos = sw.a
				touch_pos = sw.a
				tap_just_down = true
				tap_is_down = true
		elif not sw.get("done", false):
			var u: float = clamp((t - sw.t) / sw.dur, 0.0, 1.0)
			touch_pos = sw.a.lerp(sw.b, u)
			if u >= 1.0:
				sw["done"] = true
				tap_just_up = true
				tap_is_down = false


func _bot() -> void:
	_bot_swipes()
	# en fazla bir basış/kalkış olayı; sıradaki dokunma bir sonraki karede
	var i := 0
	while i < taps.size():
		var tp: Dictionary = taps[i]
		if not tp.get("down", false):
			if t >= tp.t and not tap_is_down:
				tp["down"] = true
				tap_pos = tp.p
				touch_pos = tp.p
				tap_just_down = true
				tap_is_down = true
				break
		elif t >= tp.t + tp.dur:
			taps.remove_at(i)
			tap_just_up = true
			tap_is_down = false
			break
		i += 1
	if drag.x >= 0 and t >= drag.x and t < drag.y:
		# bot: 0,7 sn'de bir rastgele noktaya dokun
		if t >= bot_next:
			bot_next = t + 0.7
			tap_pos = Vector2(rng.randf_range(0.15, 0.85), rng.randf_range(0.12, 0.6))
			touch_pos = tap_pos
			tap_just_down = true
			tap_is_down = true
		elif tap_is_down and t >= bot_next - 0.6:
			tap_is_down = false
			tap_just_up = true


# Lua tarafından çağrılan köprü metotları -------------------------------------------
# --tap-state: TapDown/TapUp "durum" anlamında (basılıyken hep true) çalışsın
func tap_down() -> bool: return tap_is_down if flags.has("tap-state") else tap_just_down
func tap_up() -> bool: return (not tap_is_down) if flags.has("tap-state") else tap_just_up
func tap_x() -> float: return tap_pos.x
func tap_y() -> float: return tap_pos.y
func flag(name: String) -> bool: return flags.has(name)
func flag_value(name: String) -> String: return str(flags.get(name, ""))
func _store_path() -> String:
	return "user://dev_storage%s.cfg" % (("_" + str(flags.store)) if flags.has("store") else "")
func rand_value() -> float: return rng.randf()
func iso_time() -> String: return Time.get_datetime_string_from_system(true) + "Z"
func safe_area():
	var s: PackedStringArray = str(flags.get("safe", "47,34")).split(",")
	var v := [0.0, 0.0, 0.0, 0.0]
	for i in mini(s.size(), 4):
		v[i] = float(s[i])
	return lua.create_table({"top": v[0], "bottom": v[1], "left": v[2], "right": v[3]})


func lua_log(level: String, msg: String) -> void:
	if level == "error":
		push_error("[LUA] " + msg)
	elif level == "warn":
		push_warning("[LUA] " + msg)
	else:
		print("[LUA:%s] %s" % [level, msg])


func lua_error(msg: String) -> void:
	_die("Lua hatası: " + msg + " (player oyunu kapatır)")


# ---- çok oyunculu taklidi: aynı projenin pencereleri ortak bir dosya üzerinden haberleşir
# ponytail: dosya hiç kısaltılmaz (saklanan sohbet mesajları geçmiştir); açılış yavaşlarsa user:// altındaki dev_net.txt'yi sil
var net_path := "user://dev_net.txt"
var net_lock := ProjectSettings.globalize_path("user://dev_net.lock")
var net_pos := 0


func net_send(line: String) -> void:
	# Godot'ta sona ekleme kipi (O_APPEND) yok: iki pencere aynı anda yazarsa satırlar birbirini ezer.
	# Kilit bir klasördür (oluşturmak atomiktir); 40 ms'de alınamazsa ölü pencereden kalmıştır, kırılır.
	var tries := 0
	while DirAccess.make_dir_absolute(net_lock) != OK and tries < 200:
		OS.delay_usec(200)
		tries += 1
	if not FileAccess.file_exists(net_path):
		FileAccess.open(net_path, FileAccess.WRITE).close()
	var f := FileAccess.open(net_path, FileAccess.READ_WRITE)
	if f == null:
		push_error("[DEV] ortak dosya açılamadı: " + net_path)
	else:
		f.seek_end()
		f.store_line(line)
		f.close()
	DirAccess.remove_absolute(net_lock)


func net_poll() -> String:
	if not FileAccess.file_exists(net_path):
		return ""
	var f := FileAccess.open(net_path, FileAccess.READ)
	var n := f.get_length()
	if n <= net_pos:
		f.close()
		return ""
	f.seek(net_pos)
	var buf := f.get_buffer(n - net_pos)
	f.close()
	var cut := buf.rfind(10) + 1  # yalnız tamamlanmış satırlar: yazılmakta olan satırın yarısı okunmaz
	net_pos += cut
	return buf.slice(0, cut).get_string_from_utf8()


func storage_get(k: String):
	var v = storage.get_value("data", k) if storage.has_section_key("data", k) else null
	return v


func storage_set(k: String, v: String) -> void:
	storage.set_value("data", k, v)
	storage.save(_store_path())


func ticks() -> int: return Time.get_ticks_usec()


# Telefonda sessiz geçen ama büyük olasılıkla hata olan durumlar için uyarı
func dev_warn(msg) -> void:
	push_warning("[DEV] " + str(msg))


# ------------------------------------------------------------------ Godot köprüsü (player'ın kuralları)
func _err(msg: String) -> LuaTable:
	return lua.create_table({"__err": msg})


func _handle(n) -> int:
	if n != null:
		var known = handle_of.get(n.get_instance_id())
		if known != null:
			return known
		handle_of[n.get_instance_id()] = next_handle
	handles[next_handle] = n
	next_handle += 1
	return next_handle - 1


func _class_open(cls: String) -> bool:
	return not closed_classes.has(cls) and not cls.begins_with("Editor") and not cls.begins_with("Script") \
		and not cls.begins_with("GDScript") and ClassDB.class_exists(cls) \
		and ClassDB.class_get_api_type(cls) == ClassDB.API_CORE


# Tutamaçtan düğüme. Düğüm yaşamalı, oyunun sahnesinde olmalı ve adı verilen sınıftan olmalı; değilse hata tablosu döner
func _node(h, cls: String, where: String):
	if not _class_open(cls):
		return _err("%s: '%s' diye bir sınıf yok ya da oyun ortamında kapalı (telefonda çağrı sessizce nil döner)" % [where, cls])
	if not (h is int or h is float) or not handles.has(int(h)):
		return _err("%s: ilk argüman bir düğüm tutamacı değil: %s (telefonda nil döner)" % [where, str(h)])
	var n = handles[int(h)]
	if n == null or not is_instance_valid(n):
		return _err("%s: tutamacın düğümü yok ya da silinmiş (telefonda nil döner)" % where)
	if n != scene and not scene.is_ancestor_of(n) and not made.has(n.get_instance_id()):
		return _err("%s: düğüm oyunun sahnesi dışında: %s (telefonda erişim reddedilir)" % [where, n.name])
	if not n.is_class(cls):
		return _err("%s: düğüm %s değil, %s" % [where, cls, n.get_class()])
	return n


func _has_prop(n: Object, prop: String) -> bool:
	var cls := n.get_class()
	if not prop_names.has(cls):
		var names := {}
		for p in n.get_property_list():
			names[p.name] = true
		prop_names[cls] = names
	if prop_names[cls].has(prop):
		return true
	for p in n.get_property_list():  # düğüme sonradan eklenen özellikler (metadata/... gibi)
		if p.name == prop:
			return true
	return false


func gget(cls, prop, h):
	if t > 3.0:
		n_gcalls += 1
	var where := "Godot.%s.get_%s" % [cls, prop]
	var n = _node(h, str(cls), where)
	if n is LuaTable:
		return n
	if not _has_prop(n, str(prop)):
		return _err("%s: '%s' diye bir özellik yok. get_ yalnız özellik okur, metot çağırmaz (telefonda çalışmaz)" % [where, prop])
	return _to_lua(n.get(str(prop)), where)


func gset(cls, prop, h, v = null):
	if t > 3.0:
		n_gcalls += 1
	var where := "Godot.%s.set_%s" % [cls, prop]
	var n = _node(h, str(cls), where)
	if n is LuaTable:
		return n
	if not _has_prop(n, str(prop)):
		return _err("%s: '%s' diye bir özellik yok. set_ yalnız özellik yazar ve tek değer alır (telefonda hiçbir şey olmaz)" % [where, prop])
	n.set(str(prop), _from_lua(v))
	return null


func gcall(cls, method, h, args = null):
	if t > 3.0:
		n_gcalls += 1
	var where := "Godot.%s.%s" % [cls, method]
	if str(method) in CLOSED_METHODS:
		return _err(where + ": bu üye oyun ortamında kapalı (telefonda nil döner)")
	var n = _node(h, str(cls), where)
	if n is LuaTable:
		return n
	if not n.has_method(str(method)):
		return _err(where + ": böyle bir metot yok (telefonda nil döner)")
	var a := []
	if args is LuaTable:
		for x in args.to_array():
			a.append(_from_lua(x))
	var ncls: String = n.get_class()
	if not method_info.has(ncls):
		var infos := {}
		for m in ClassDB.class_get_method_list(ncls):
			infos[m.name] = m
		method_info[ncls] = infos
	var info = method_info[ncls].get(str(method))
	if info != null:
		var most: int = info.args.size()
		var least: int = most - info.default_args.size()
		if a.size() < least or (a.size() > most and (info.flags & METHOD_FLAG_VARARG) == 0):
			return _err("%s: %d argüman verildi, %s bekleniyor (telefonda çağrı sessizce düşer)" % [where, a.size(),
				str(most) if least == most else "%d-%d" % [least, most]])
		for i in mini(a.size(), most):
			if info.args[i].type == TYPE_OBJECT and a[i] != null:
				return _err("%s: %d. argüman bir nesne ister; düğüm ya da kaynak Lua'dan argüman olarak verilemez" % [where, i + 1])
	return _to_lua(n.callv(str(method), a), where)


func gnew(cls):
	var where := "Godot.%s.new" % cls
	if not _class_open(str(cls)):
		return _err("%s: '%s' diye bir sınıf yok ya da oyun ortamında kapalı (telefonda nil döner)" % [where, cls])
	if not ClassDB.can_instantiate(cls) or not ClassDB.is_parent_class(cls, "Node"):
		return _err(where + ": yalnız düğüm sınıfları üretilebilir; materyal, mesh, doku gibi kaynaklar Lua'ya geçmez (telefonda nil döner)")
	var o: Node = ClassDB.instantiate(cls)
	scene.add_child(o)  # yeni düğüm sahnenin köküne eklenir; Lua'dan başka yere taşınamaz
	if not o.is_inside_tree():
		o.free()
		return _err(where + ": sahne kurulurken (dosya yüklenirken ya da Start içinde) üretilen düğüm ağaca giremez, telefonda görünmez kalır. İlk Update'te ya da Timer.after(0, ...) içinde üret")
	made[o.get_instance_id()] = true
	return _handle(o)


func gchild(h, path):
	var n = _node(h, "Node", "Godot.child")
	if n is LuaTable:
		return n
	var c: Node = n.get_node_or_null(NodePath(str(path)))
	return _handle(c) if c != null else null


# Lua -> Godot: tablo biçimine göre çevrilir. {x,y} Vector2, {x,y,z} Vector3, {x,y,z,w} Quaternion, {r,g,b[,a]} Color,
# 1'den başlayan dizi Array, gerisi Dictionary. Rect2, Transform3D, Basis gibi türler Lua'dan kurulamaz
func _from_lua(v):
	if not (v is LuaTable):
		return v
	var d: Dictionary = v.to_dictionary()
	if d.has("x") and d.has("y"):
		if d.has("w"):
			return Quaternion(d.x, d.y, d.get("z", 0.0), d.w)
		return Vector3(d.x, d.y, d.z) if d.has("z") else Vector2(d.x, d.y)
	if d.has("r") and d.has("g") and d.has("b"):
		return Color(d.r, d.g, d.b, d.get("a", 1.0))
	if d.has(1):
		var arr := []
		var i := 1
		while d.has(i):
			arr.append(_from_lua(d[i]))
			i += 1
		return arr
	return d


# Godot -> Lua: vektör, kuaterniyon ve renk tablo olur; düğüm tutamaç olur; düğüm olmayan nesne (kaynak) nil olur.
# Geri kalan türler (Rect2, Transform3D, Basis, Vector2i, Packed diziler) Lua'ya opak geçer: okunamaz, yalnız geri verilebilir
func _to_lua(v, where := ""):
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME:
			return v
		TYPE_VECTOR2:
			return lua.create_table({"x": v.x, "y": v.y})
		TYPE_VECTOR3:
			return lua.create_table({"x": v.x, "y": v.y, "z": v.z})
		TYPE_QUATERNION:
			return lua.create_table({"x": v.x, "y": v.y, "z": v.z, "w": v.w})
		TYPE_COLOR:
			return lua.create_table({"r": v.r, "g": v.g, "b": v.b, "a": v.a})
		TYPE_OBJECT:
			if is_instance_valid(v) and v is Node:
				return _handle(v)
			_warn_once(where, "düğüm olmayan bir nesne döndü (%s): Lua'ya geçmez, nil gelir" % (v.get_class() if is_instance_valid(v) else "silinmiş"))
			return null
		TYPE_ARRAY:
			var arr := lua.create_table()
			for i in v.size():
				arr.set(i + 1, _to_lua(v[i], where))
			return arr
		TYPE_DICTIONARY:
			var tab := lua.create_table()
			for k in v:
				tab.set(k, _to_lua(v[k], where))
			return tab
	_warn_once(where, "%s türünde bir değer döndü: Lua'da okunamaz (opak), yalnız başka bir özelliğe olduğu gibi geri verilebilir" % type_string(typeof(v)))
	return v


func _warn_once(where: String, msg: String) -> void:
	if where != "" and not warned.has(where):
		warned[where] = true
		push_warning("[DEV] %s: %s" % [where, msg])


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		var k := kv[0]
		var v := kv[1] if kv.size() > 1 else ""
		match k:
			"size":
				var wh := v.split("x")
				get_window().size = Vector2i(int(wh[0]), int(wh[1]))
				sized = true
			"tap":
				var p := v.split(":")
				taps.append({"t": float(p[0]), "p": Vector2(float(p[1]), float(p[2])), "dur": float(p[3]) if p.size() > 3 else 0.08})
			"drag":
				var p := v.split(":")
				drag = Vector2(float(p[0]), float(p[1]))
			"shot":
				var p := v.split(":", true, 1)
				shots.append({"t": float(p[0]), "path": p[1]})
			"swipe":
				var p := v.split(":")
				swipes.append({"t": float(p[0]), "a": Vector2(float(p[1]), float(p[2])), "b": Vector2(float(p[3]), float(p[4])), "dur": float(p[5]) if p.size() > 5 else 0.8})
			"quit":
				quit_at = float(v)
			_:
				flags[k] = v
