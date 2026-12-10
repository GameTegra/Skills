-- Godot şablonundaki masaüstü SDK taklidinin (dev/sdk_mock.lua) denemesi. Godot gerekmez:
--   lua5.4 tools/mock_test.lua
-- Her "pencere" taklidin ayrı bir kopyasıdır; ortak dosyanın yerini `net` listesi tutar.
local ROOT = (arg[0]:match("^(.*)/tools/[^/]+$") or ".")
local MOCK = ROOT .. "/skills/gametegra-godot/template/dev/sdk_mock.lua"

local net, W, checks = {}, {}, 0
local function ok(v, what) checks = checks + 1; if not v then error("OLMADI: " .. what, 2) end end
local function eq(a, b, what)
  checks = checks + 1
  if a ~= b then error(("OLMADI: %s (beklenen %s, gelen %s)"):format(what, tostring(b), tostring(a)), 2) end
end

local function window(name, flags)
  local h = { flags = flags or {}, store = {}, pos = 0, logs = {}, errors = {}, calls = {}, warns = {},
    held = false, edge = false, x = 0.5, y = 0.5 }
  h.flags.name = name
  function h:flag(n) return self.flags[n] ~= nil end
  function h:flag_value(n) local v = self.flags[n]; return (v == nil or v == true) and "" or tostring(v) end
  function h:lua_log(level, msg) self.logs[#self.logs + 1] = level .. ": " .. msg end
  function h:lua_error(msg) self.errors[#self.errors + 1] = msg end
  function h:rand_value() return math.random() end
  function h:touch_held() return self.held end
  function h:touch_x() return self.x end
  function h:touch_y() return self.y end
  function h:tap_down() return self.edge end
  function h:tap_up() return false end
  function h:tap_x() return self.x end
  function h:tap_y() return self.y end
  function h:safe_area() return { top = 47, bottom = 34, left = 0, right = 0 } end
  function h:storage_get(k) return self.store[k] end
  function h:storage_set(k, v) self.store[k] = v end
  function h:net_send(line) net[#net + 1] = line end
  function h:net_poll()
    local out = {}
    for i = self.pos + 1, #net do out[#out + 1] = net[i] end
    self.pos = #net
    return #out > 0 and table.concat(out, "\n") .. "\n" or ""
  end
  function h:iso_time() return "2026-01-01T00:00:00Z" end
  function h:ticks() return os.clock() * 1e6 end
  function h:dev_warn(msg) self.warns[#self.warns + 1] = msg end
  function h:gget(cls, prop, node) self.calls[#self.calls + 1] = { "get", cls, prop, node }; return self.ret end
  function h:gset(cls, prop, node, v) self.calls[#self.calls + 1] = { "set", cls, prop, node, v }; return self.ret end
  function h:gcall(cls, method, node, args) self.calls[#self.calls + 1] = { "call", cls, method, node, args }; return self.ret end
  function h:gnew(cls) return "new:" .. cls end
  function h:gchild(node, path) return path ~= "yok" and (tostring(node) .. "/" .. path) or nil end
  -- Her pencere ayrı bir Lua durumudur: taklit kendi global tablosuna yüklenir. Çalıştırıcı taklide işlevleri düz
  -- çağrılacak biçimde verir (host.ad(...)); debug dışında oyuna kapalı kitaplıklar burada da yoktur
  local G = {}
  for _, k in ipairs({ "assert", "error", "getmetatable", "ipairs", "next", "pairs", "pcall", "rawequal", "rawget",
    "rawlen", "rawset", "select", "setmetatable", "tonumber", "tostring", "type", "xpcall", "string", "table", "math",
    "coroutine", "debug" }) do G[k] = _G[k] end
  G._G = G
  G.__host = setmetatable({}, { __index = function(_, k)
    local f = h[k]
    return f and function(...) return f(h, ...) end
  end })
  assert(loadfile(MOCK, "t", G))()
  local w = { name = name, host = h, G = G, tick = G.__tick, new_env = G.__new_env, arm = G.__wd_arm, quit = G.__quit, dts = {} }
  G.__host, G.debug = nil, nil
  w.sdk = w.new_env({ kutu = 7 }, 3)
  function w.warned(pat) for _, l in ipairs(h.warns) do if l:find(pat, 1, true) then return true end end return false end
  function w.log(pat) for _, l in ipairs(h.logs) do if l:find(pat, 1, true) then return true end end return false end
  W[#W + 1] = w
  return w
end

local function step(sec)                          -- bütün pencereler birlikte ilerler
  for _ = 1, math.max(1, math.floor(sec * 60 + 0.5)) do
    for _, w in ipairs(W) do
      local dt = w.tick(1 / 60)
      if dt then w.dts[#w.dts + 1] = dt end
      w.host.edge = false
    end
  end
end
local function wait(fn, ...)                       -- cb(ok, data) alan çağrıyı bekler
  local res
  local args = table.pack(...)
  args[args.n + 1] = function(o, d) res = { o, d } end
  fn(table.unpack(args, 1, args.n + 1))
  for _ = 1, 600 do if res then break end step(1 / 60) end
  ok(res, "cevap geldi")
  return res[1], res[2]
end
local function b64(s)                              -- references/multiplayer.md'deki çözücünün aynısı
  local abc, map, out, acc, bit = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", {}, {}, 0, 0
  for i = 1, #abc do map[abc:byte(i)] = i - 1 end
  for i = 1, #s do
    local v = map[s:byte(i)]
    if v then
      acc, bit = acc * 64 + v, bit + 6
      if bit >= 8 then bit = bit - 8; out[#out + 1] = string.char(acc >> bit); acc = acc & ((1 << bit) - 1) end
    end
  end
  return table.concat(out)
end
local function connect(w, stream, match)           -- akış aç, olayları topla
  local c = { ev = {}, data = {}, sys = {} }
  c.m = w.sdk.Multiplayer.connectGame(stream, { match_id = match })
  for _, e in ipairs({ "stream.accepted", "stream.started", "error", "end" }) do
    c.m:on(e, function(p) c.ev[#c.ev + 1] = e; c[e] = p == nil and true or p end)
  end
  c.m:on("data", function(p)
    if type(p.data) == "table" and p.data.raw then c.data[#c.data + 1] = { op = p.op_code, text = b64(p.data.raw) }
    else c.sys[#c.sys + 1] = p end
  end)
  return c
end
local function last(t) return t[#t] end
local function send(w, stream, match, op, text, fast)
  w.sdk.Multiplayer.sendData({ stream = stream, data = { match_id = match, op_code = op, data = text, fast = fast } })
end

math.randomseed(7)

-- ------------------------------------------------------------------ çekirdek
do
  local a = window("Ada")
  local S = a.sdk
  eq(S.SDK.version, 2, "SDK.version")
  eq(S.Str(35.0), "35", "Str tam sayı"); eq(S.Str(1.5), "1.5", "Str kesir"); eq(S.Str("x"), "x", "Str metin")
  S.Rand.seed(42)
  eq(S.Rand.value(), ((1103515245 * 42 + 12345) % 2147483648) / 2147483648, "Rand telefondaki diziyi verir")
  S.Rand.seed(42); local r1 = S.Rand.int(1, 6); S.Rand.seed(42); eq(S.Rand.int(1, 6), r1, "aynı tohum aynı sayı")

  local t = { ad = "Çağrı \"x\"\n", n = 3, k = 1.5, liste = { 1, 2, { a = true } }, bos = {}, hayir = false }
  local back = S.Json.decode(S.Json.encode(t))
  eq(back.ad, t.ad, "Json metin"); eq(back.n, 3, "Json sayı"); eq(back.k, 1.5, "Json kesir")
  eq(back.liste[3].a, true, "Json iç içe"); eq(back.hayir, false, "Json false"); eq(next(back.bos), nil, "Json boş tablo")
  eq(S.Json.encode({}), "{}", "boş tablo nesnedir")
  eq(S.Json.decode('"\\u00e7\\ud83d\\ude00"'), "ç😀", "Json \\u")
  eq(S.Json.decode(' [1, 2.5e1, -3] ')[2], 25, "Json üs")
  ok(not pcall(S.Json.decode, "{bozuk"), "bozuk Json hata verir")
  ok(not pcall(S.Json.decode, "[1] x"), "fazladan veri hata verir")

  local seen = {}
  S.Events.on("x", function() error("patladı") end)
  S.Events.on("x", function(v) seen[#seen + 1] = v end)
  eq(S.Events.emit("x", 5), 2, "emit dinleyici sayısını döner"); eq(seen[1], 5, "hatalı dinleyici ötekini durdurmaz")
  ok(a.log("Events.x"), "dinleyici hatası günlüğe yazılır"); eq(#a.host.errors, 0, "dinleyici hatası oyunu kapatmaz")

  local order = {}
  S.Timer.after(0.2, function() order[#order + 1] = "after" end)
  local ev = S.Timer.every(0.1, function() order[#order + 1] = "every" end)
  S.Game.run(function()
    order[#order + 1] = "run"
    S.Wait(0.35)
    order[#order + 1] = "wait"
    local o, d = S.Async(S.User.getLanguage)
    order[#order + 1] = o and d.appLanguage or "?"
  end)
  eq(order[1], "run", "Game.run gövdesi hemen başlar")
  step(0.34); S.Timer.cancel(ev)
  eq(table.concat(order, ","), "run,every,after,every,every", "Timer sırası")
  step(1); eq(last(order), "tr", "Wait ve Async"); eq(order[#order - 1], "wait", "Wait sonrası")
  S.Wait(1); ok(a.log("Wait yalnız"), "Game.run dışında Wait uyarır")

  -- ortam: telefondaki gibi tanımsız ad nil'dir, hata değildir; çalıştırıcı bir kez uyarır
  eq(S.self, 3, "self davranış düğümünün tutamacıdır"); eq(S.refs.kutu, 7, "refs tutamaç verir")
  eq(S.refs.yok, nil, "olmayan ref nil"); ok(a.warned("refs.yok"), "olmayan ref uyarılır")
  eq(S.tanimsiz, nil, "tanımsız global nil"); ok(a.warned("tanımsız global okundu: tanimsiz"), "tanımsız global uyarılır")
  local n = #a.host.warns; eq(S.tanimsiz, nil, "ikinci okuma"); eq(#a.host.warns, n, "aynı ad bir kez uyarılır")
  eq(S.Update, nil, "yaşam döngüsü adı uyarısız nil"); eq(#a.host.warns, n, "Update için uyarı yok")
  S.yeni = 5; eq(rawget(a.G, "yeni"), nil, "davranışın yazdığı global kendi ortamında kalır")
  eq(S.Storage, a.G.Storage, "SDK adları ortak globallerdir"); eq(S.math, math, "standart kitaplık görünür")
  S.print("a", "b", "c", "d"); ok(a.warned("print en çok 3"), "4 argümanlı print uyarılır ve yazılmaz")
  ok(not a.log("a b c d"), "4 argümanlı print yazılmadı"); S.print("x1", 2); ok(a.log("x1 2"), "print günlüğe gider")
  -- Godot köprüsü: get_/set_ özellik, new düğüm, gerisi metot
  a.host.ret = { x = 1, y = 2 }
  eq(S.Godot.Control.get_size(9).y, 2, "özellik okuma değeri döndürür")
  local c = last(a.host.calls); eq(c[1] .. c[2] .. c[3] .. c[4], "getControlsize9", "get_X özellik okumaya gider")
  a.host.ret = nil
  S.Godot.Node3D.set_position(9, { x = 1, y = 2, z = 3 }); c = last(a.host.calls)
  eq(c[1] .. c[3], "setposition", "set_X özellik yazmaya gider"); eq(c[5].z, 3, "değer geçer")
  S.Godot.Node.add_to_group(9, "g", true); c = last(a.host.calls)
  eq(c[1] .. c[3] .. c[5][1], "calladd_to_groupg", "diğer adlar metot çağrısıdır"); eq(c[5][2], true, "argümanlar dizi olarak gider")
  eq(S.Godot.Label.new(), "new:Label", "new düğüm üretir"); eq(S.Godot.child(9, "A/B"), "9/A/B", "child"); eq(S.Godot.child(9, "yok"), nil, "olmayan çocuk nil")
  a.host.ret = { __err = "kapalı üye" }
  local okc, msg = pcall(function() local v = S.Godot.Node.get_tree(9); return v end)
  ok(not okc and tostring(msg):find("kapalı üye", 1, true), "köprünün hatası Lua hatası olur")
  ok(tostring(msg):find("mock_test.lua", 1, true), "hata oyun kodunun satırını gösterir")
  a.host.ret = nil
  -- süre bekçisi
  local armed = a.arm(function(x) return x * 2, "iki" end)
  local r1, r2 = armed(4); eq(r1, 8, "bekçi dönüş değerini korur"); eq(r2, "iki", "bekçi ikinci değeri korur")
  local okw, werr = pcall(a.arm(function() while true do end end))
  ok(not okw and tostring(werr):find("frame budget exceeded", 1, true), "sonsuz döngü 0,5 saniyede kesilir")
  local oke, eerr = pcall(a.arm(function() error("patladı") end)); ok(not oke and tostring(eerr):find("patladı", 1, true), "bekçi hatayı geçirir")

  -- kayıt, köprü hataları
  local o, v = wait(S.Storage.get, "kayit"); eq(o, true, "hiç yazılmamış anahtar: ok"); eq(v, nil, "hiç yazılmamış anahtar: nil")
  o = wait(S.Storage.set, "kayit", 12); eq(o, true, "Storage.set")
  o, v = wait(S.Storage.get, "kayit"); eq(v, "12", "değer metin döner")
  o, v = wait(S.Storage.remove, "kayit"); eq(o, false, "remove yok"); eq(v.error, "unsupported", "remove: unsupported")
  o, v = wait(S.Share.text, "x"); eq(v.error, "unsupported", "Share.text: unsupported")
  o, v = wait(S.Host.Call, "getToken", {}); eq(v.error, "not_allowed", "izinsiz ad"); eq(v.method, "getToken", "method alanı")
  o, v = wait(S.Net.get, "https://ornek.test/x"); eq(v.error, "host_not_allowed", "Net izinli değil")
  o, v = wait(S.App.hasInternetConnection); eq(v.hasInternetConnection, true, "internet var")
  eq(S.App.getSafeAreaInsets().top, 47, "güvenli alan host'a gitmeden döner"); eq(S.Game.info.safeArea.bottom, 34, "Game.info.safeArea")
  o, v = wait(S.User.info); eq(v.name, "Ada", "User.info"); o, v = wait(S.User.getId); eq(v.id, "u-Ada", "User.getId")

  -- skor tablosu
  o, v = wait(S.Leaderboard.top, 3); eq(#v.records, 0, "açılmamış tablo boş"); eq(#v.owner_records, 0, "kendi kaydı yok")
  o, v = wait(S.Leaderboard.submit, 1450.7); eq(v.best, 1450, "skor tamsayıdır"); eq(type(v.rank), "string", "rank metin gelir")
  o, v = wait(S.Leaderboard.submit, 900); eq(v.best, 1450, "en iyisi kalır")
  o, v = wait(S.Leaderboard.top, 3); eq(#v.records, 3, "ilk üç"); eq(v.owner_records[1].username, "Ada", "kendi kaydı")
  o, v = wait(S.Leaderboard.get, {}); eq(v.error, "leaderboard_id is required", "kimliksiz tablo")

  -- reklam ve gizlenme
  local sync
  S.Ads.show({}, function(o2, d) sync = d.error end); eq(sync, "adKey required", "adKey yoksa host'a gidilmez")
  local vis, rew = {}, nil
  S.Events.on("visibility", function(p) vis[#vis + 1] = p.visible end)
  S.Timer.after(0.5, function() vis[#vis + 1] = "timer" end)
  a.dts = {}
  S.Ads.show({ adKey = "devam" }, function(o2, d) rew = d.status end)
  step(0.5); eq(vis[1], false, "reklamda visibility false"); eq(#a.dts, 0, "gizliyken Update çalışmaz"); eq(rew, nil, "cevap bekler")
  step(0.7); eq(vis[2], true, "dönüşte visibility true"); eq(rew, "completed", "ödüllü reklam: completed")
  eq(vis[3], "timer", "dönüşte bekleyen Timer hemen tetiklenir"); ok(a.dts[1] > 0.9, "dönüşte ilk dt büyük gelir")
  o, v = wait(S.Ads.show, { adKey = "ara", placement = "interstitial" }); eq(v.status, "closed", "ara reklam: closed")

  -- dokunma
  local tev = {}
  for _, e in ipairs({ "touchstart", "touchmove", "touchend" }) do
    S.Events.on(e, function(t2) tev[#tev + 1] = e .. ":" .. t2.phase .. ":" .. t2.id end)
  end
  local h = a.host
  h.held, h.edge, h.x, h.y = true, true, 0.2, 0.3; step(1 / 60)
  eq(tev[1], "touchstart:began:1", "basış"); eq(S.Touch.count(), 1, "Touch.count"); eq(select(2, S.Touch.pos()), 0.3, "Touch.pos")
  step(1 / 60); eq(S.Touch.list()[1].phase, "stationary", "kıpırdamayan parmak"); eq(#tev, 1, "stationary olay üretmez")
  h.x = 0.25; step(1 / 60); eq(tev[2], "touchmove:moved:1", "sürükleme"); ok(math.abs(S.Touch.list()[1].dx - 0.05) < 1e-9, "dx")
  h.held = false; step(1 / 60); eq(tev[3], "touchend:ended:1", "bırakma"); eq(S.Touch.held(), false, "Touch.held")
  eq(S.Touch.get(1).phase, "ended", "Touch.get bırakılan parmağı o karede verir"); step(1 / 60); eq(S.Touch.get(1), nil, "sonraki karede yok")
  h.edge = true; step(1 / 60); eq(tev[4], "touchstart:began:2", "tek karelik dokunuş: began")
  step(1 / 60); eq(tev[5], "touchend:ended:2", "tek karelik dokunuş: sonraki kare ended")
  h.held, h.edge = true, true; step(1 / 60)
  S.Ads.show({ adKey = "devam" }); step(0.1); eq(tev[7], "touchend:ended:3", "gizlenince basılı parmak bırakılır")
  step(1.2); eq(#tev, 7, "hâlâ basılı fare kalkana dek yok sayılır"); h.held = false; step(0.1)

  -- host cevabının geri çağrısındaki hata oyunu kapatır
  S.Storage.get("kayit", function() error("geri çağrıda hata") end); step(0.3)
  eq(#a.host.errors, 1, "geri çağrı hatası oyunu kapatır")
  S.Storage.get("kayit"); step(0.3); eq(#a.host.errors, 2, "cb'siz Storage.get cevapta oyunu kapatır")
end

-- ------------------------------------------------------------------ bayraklar: internetsiz, ölü köprü, dil, env
do
  W = {}
  local b = window("Bora", { offline = "2", ["ads-fail"] = true, ["lang-en"] = true, env = "mod:zor,can:3", ["consent-deny"] = true })
  local S = b.sdk
  local o, v = wait(S.Storage.get, "k"); eq(o, false, "internetsiz okuma başarısız"); eq(v, nil, "hata metni gelmez")
  o, v = wait(S.Storage.set, "k", "1"); eq(o, false, "internetsiz yazma başarısız")
  o, v = wait(S.App.hasInternetConnection); eq(v.hasInternetConnection, false, "internet yok")
  o, v = wait(S.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 2 }); eq(o, false, "internetsiz hızlı maç ağ hatası"); eq(v.code, nil, "ağ hatasında code yok")
  o, v = wait(S.Ads.show, { adKey = "devam" }); eq(v.status, "noFill", "reklam yok")
  step(2); o, v = wait(S.Storage.get, "k"); eq(o, true, "--offline=N: N saniye sonra internet gelir")
  o, v = wait(S.User.getLanguage); eq(v.appLanguage, "en", "dil"); o, v = wait(S.User.info); eq(v.error, "Do not give consent", "onay reddi")
  o, v = wait(S.App.getEnv, "mod"); eq(v.value, "zor", "getEnv"); o, v = wait(S.App.getEnv, "yok"); eq(v.error, "Environment value not found", "olmayan env")
  o, v = wait(S.App.getEnv, nil); eq(v.env.can, "3", "anahtarsız getEnv")

  W = {}
  local c = window("Cem", { ["host-dead"] = true })
  local n, busy = 0, 0
  for _ = 1, 70 do c.sdk.User.getId(function(o2, d) n = n + 1; if d.error == "busy" then busy = busy + 1 end end) end
  step(3.2); eq(n, 70, "ölü köprüde her çağrı hatayla döner"); eq(busy, 6, "64'ten sonrası busy")
  o, v = wait(c.sdk.User.getId); eq(v.error, "the host did not answer in time", "köprü cevap vermedi")
end

-- ------------------------------------------------------------------ hızlı maç, akış, veri, 9001, geri dönüş
local function fresh() W, net = {}, {} end
do
  fresh()
  local a, b = window("Ada"), window("Bora")
  local Q = { gameMode = "std", maxPlayers = 2 }
  local o, v = wait(a.sdk.Multiplayer.quickMatch, Q)
  eq(o, true, "hızlı maç her zaman oda verir"); local ra = v.match_id; ok(ra:match("^dev%-"), "oda kimliği"); ok(v.label, "label")
  local ca = connect(a, "a-1", ra); step(0.5)
  eq(table.concat(ca.ev, ","), "stream.accepted,stream.started", "akış olayları")
  eq(ca.sys[1].op_code, 99, "op 99"); eq(ca.sys[1].data.player_count, 1, "tek başına"); eq(ca.sys[1].data.joins[1].user_id, "u-Ada", "kendi katılma kaydı")
  o, v = wait(b.sdk.Multiplayer.quickMatch, Q); eq(v.match_id, ra, "sonradan arayan bekleyenin odasını alır")
  o, v = wait(b.sdk.Multiplayer.joinRoom, { match_id = ra }); eq(o, true, "joinRoom odaya bakar"); eq(#b.host.logs > -1 and #W, 2, "iki pencere")
  local cb = connect(b, "b-1", ra); step(0.5)
  eq(cb["stream.started"].match_id, ra, "stream.started"); eq(cb.sys[1].data.player_count, 2, "ikinci oyuncu ikisini görür")
  eq(#cb.sys[1].data.joins, 2, "ilk kadro"); eq(last(ca.sys).data.joins[1].username, "Bora", "bekleyen yeni geleni görür")
  send(a, "a-1", ra, 1, "g=ornek|t=hamle|x=3"); step(0.1)
  eq(last(cb.data).text, "g=ornek|t=hamle|x=3", "veri karşıya base64 sarılı ulaşır"); eq(last(ca.data).text, "g=ornek|t=hamle|x=3", "gönderen yankısını alır")
  -- iki pencere aynı anda yazarsa ortak dosyada bozuk satır kalabilir: atlanır, oyun sürer
  for _, bozuk in ipairs({ "D\t" .. ra, "D\t" .. ra .. "\tu-X\t1\t0\tt", "\255\254 bozuk", "\t\t", "C\t" .. ra .. "\tu-X\tX\t1\t0\t1" }) do net[#net + 1] = bozuk end
  step(0.1)
  ok(#a.host.errors == 0 and #b.host.errors == 0, "bozuk satır oyunu kapatmaz")
  send(a, "a-1", ra, 1, "g=ornek|t=hamle|x=4"); step(0.1)
  eq(last(cb.data).text, "g=ornek|t=hamle|x=4", "bozuk satırdan sonra veri akar")
  send(b, "yok", ra, 1, "x"); local so, sv = wait(b.sdk.Multiplayer.sendData, { stream = "yok", data = { match_id = ra, op_code = 1, data = "x" } })
  eq(so, false, "açık akış olmadan gönderilmez")
  local nb = #cb.data + #cb.sys
  send(a, "a-1", ra, 9001, "{}"); send(a, "a-1", ra, 9020, "x"); step(0.1)
  eq(#cb.data + #cb.sys, nb, "9000–9099 kimseye iletilmez")

  local c = window("Cem")
  o, v = wait(c.sdk.Multiplayer.quickMatch, Q); ok(v.match_id ~= ra, "dolu / başlamış oda hızlı maça çıkmaz")
  local cc = connect(c, "c-1", ra); step(0.5)
  eq(cc.error.message, "join_refused", "dolu odaya katılım reddi"); eq(cc["stream.started"], nil, "rette stream.started gelmez")
  eq(last(ca.sys).data.player_count, 2, "reddedilen oyuncu kadroya girmez")

  cb.m:stop(); step(0.1)
  eq(last(ca.sys).data.leaves[1].username, "Bora", "ayrılan görülür"); eq(last(ca.sys).data.player_count, 1, "sayı düşer"); eq(last(cb.ev), "end", "stop: end")
  cc = connect(c, "c-2", ra); step(0.5); eq(cc.error.message, "join_refused", "başlamış oda (9001) yeni oyuncu almaz")
  cb = connect(b, "b-2", ra); step(0.5); ok(cb["stream.started"], "başlamış odaya daha önce içinde olan geri döner")

  -- reklam: bağlantı kopar, dönüşte yeniden bağlanır; aradaki veri kaybolur
  local na = #ca.data
  a.sdk.Ads.show({ adKey = "devam" }); step(0.2)
  send(b, "b-2", ra, 1, "g=ornek|kayip"); step(1.2)
  eq(#ca.data, na, "gizliyken gelen veri kaybolur"); eq(ca.sys[#ca.sys - 1].data.event, "reconnecting", "op 97"); eq(last(ca.sys).op_code, 98, "op 98")
  eq(last(cb.sys).data.joins[1].user_id, "u-Ada", "yeniden bağlanan aynı kimlikle yine katıldı gelir")
  eq(last(cb.sys).data.player_count, 2, "yeniden bağlanan yeni oyuncu sayılmaz")

  a.quit(); step(0.1); eq(last(cb.sys).data.leaves[1].user_id, "u-Ada", "pencere kapanınca odadan çıkılır")
  o, v = wait(c.sdk.Multiplayer.joinRoom, { match_id = "dev-yokoda" }); eq(o, false, "olmayan oda")
  local m = b.sdk.Multiplayer.connectGame("b-3", { match_id = ra }); m.on("data", function() end)
  ok(b.log("nokta ile"), "nokta ile çağrı uyarır"); ok(b.log("ikinci bağlantı") == false, "ayrı adlı bağlantı uyarmaz")
  b.sdk.Multiplayer.connectGame("b-3", { match_id = ra }); ok(b.log("ikinci bağlantı"), "aynı adla ikinci bağlantı uyarır")
end

-- ------------------------------------------------------------------ aynı anda arayan iki oyuncu: biri ötekine geçer
do
  fresh()
  local a, b = window("Ada"), window("Bora")
  local Q = { gameMode = "std", maxPlayers = 4 }
  local ra, rb
  a.sdk.Multiplayer.quickMatch(Q, function(_, d) ra = d.match_id end)
  b.sdk.Multiplayer.quickMatch(Q, function(_, d) rb = d.match_id end)
  step(0.6); ok(ra and rb and ra ~= rb, "aynı anda arayanlara iki ayrı oda açılır")
  connect(a, "a-1", ra); connect(b, "b-1", rb); step(0.5)
  local _, va = wait(a.sdk.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 4, currentMatchId = ra })
  local _, vb = wait(b.sdk.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 4, currentMatchId = rb })
  local old = ra < rb and ra or rb
  eq(va.match_id, old, "yeniden soran A eski odayı alır"); eq(vb.match_id, old, "yeniden soran B eski odayı alır")
  local _, vx = wait(a.sdk.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 4, currentMatchId = ra, exclude = { rb } })
  ok(vx.match_id == ra, "dışlanan oda verilmez, currentMatchId varken oda açılmaz")
  local _, vm = wait(a.sdk.Multiplayer.quickMatch, { gameMode = "baska", maxPlayers = 4 }); ok(vm.match_id ~= ra and vm.match_id ~= rb, "başka mod başka oda")
  local o, e = wait(a.sdk.Multiplayer.quickMatch, { gameMode = "std" }); eq(e.code, "MAX_PLAYERS_REQUIRED", "maxPlayers zorunlu")
  o, e = wait(a.sdk.Multiplayer.createRoom, { gameMode = "a b", maxPlayers = 2 }); eq(e.code, "INVALID_GAME_MODE", "gameMode biçimi")
end

-- ------------------------------------------------------------------ kodla oda (sohbet rehberi), davet
do
  fresh()
  local a = window("Ada")
  local _, v = wait(a.sdk.Multiplayer.createRoom, { gameMode = "std", maxPlayers = 4 })
  local ra = v.match_id
  local rehber = a.sdk.Chat.joinRoomChat("ornek-kodlar", true, true)
  local o, e = wait(function(cb) rehber:send({ text = "x" }, cb) end); eq(e.error, "Room chat not connected yet", "bağlanmadan gönderilmez")
  local live = {}
  rehber:on("message", function(m) live[#live + 1] = m end)
  step(0.5); ok(rehber.channelId, "channelId bağlanınca dolar")
  o, v = wait(function(cb) rehber:send({ g = "ornek", kod = 4821, oda = ra }, cb) end); ok(v.message_id, "send: message_id")
  step(0.1); eq(live[1].content.kod, "4821", "alan değerleri metin olarak ulaşır; kendi mesajın da gelir"); eq(live[1].username, "Ada", "canlı mesajda username")
  local ca = connect(a, "a-1", ra); step(0.5)

  local b = window("Bora")                         -- rehbere mesajdan SONRA açılan pencere: geçmişten okur
  local rb = b.sdk.Chat.joinRoomChat("ornek-kodlar", true, true); step(0.5)
  o, v = wait(function(cb) rb:getHistory({ limit = 20 }, cb) end)
  eq(#v.messages, 1, "geçmiş"); eq(v.messages[1].content.oda, ra, "kod → oda kaydı"); eq(v.messages[1].username, nil, "geçmişte username yok")
  o, v = wait(b.sdk.Multiplayer.joinRoom, { match_id = ra }); eq(o, true, "oda duruyor")
  local cb = connect(b, "b-1", ra); step(0.5); eq(cb.sys[1].data.player_count, 2, "kodla giren odada")
  local isimsiz = b.sdk.Chat.joinRoomChat(); step(0.5); eq(isimsiz.roomName, "", "adsız oda açık maçtan türetilir"); ok(isimsiz.channelId, "adsız oda bağlandı")
  rb:leave(); step(0.1); o, e = wait(function(cb2) rb:send({ text = "x" }, cb2) end); eq(o, false, "ayrılınca gönderilmez")

  o, v = wait(a.sdk.Multiplayer.joinRoom, { invite = "supported" }); eq(v.invites, true, "davet biliniyor")
  o, v = wait(a.sdk.Multiplayer.joinRoom, { invite = "pending" }); eq(v.invite, nil, "bekleyen davet yok")
  o, v = wait(a.sdk.Multiplayer.joinRoom, { invite = "send", matchId = ra, code = "4821" }); eq(v.opened, true, "kodlu odadan davet")
  o, v = wait(a.sdk.Multiplayer.joinRoom, { invite = "send", matchId = "dev-baska", code = "1" }); eq(v.reason, "not_in_room", "odada değil")
  local c = window("Cem", { invite = ra .. ":4821" })
  o, v = wait(c.sdk.Multiplayer.joinRoom, { invite = "pending" }); eq(v.invite.matchId, ra, "bekleyen davet"); eq(v.invite.code, "4821", "davetin kodu")
  o, v = wait(c.sdk.Multiplayer.joinRoom, { invite = "pending" }); eq(v.invite, nil, "davet bir kez tüketilir")
  local d = window("Deniz", { ["no-invites"] = true })
  o, v = wait(d.sdk.Multiplayer.joinRoom, { invite = "supported" }); eq(o, false, "daveti bilmeyen uygulama hata verir")
  local _, pub = wait(c.sdk.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 2 })
  connect(c, "c-1", pub.match_id); step(0.5)
  o, v = wait(c.sdk.Multiplayer.joinRoom, { invite = "send", matchId = pub.match_id, code = "" }); eq(v.reason, "not_private", "hızlı maç odasından davet yok")
end

-- ------------------------------------------------------------------ yakındakilerle oyna
do
  fresh()
  local a, b = window("Ada"), window("Bora")
  local N = { gameMode = "std", maxPlayers = 4, nearby = true, code = "4821" }
  local o, v = wait(a.sdk.Multiplayer.createRoom, N)
  eq(v.nearby, true, "yakın masa"); eq(v.code, "4821", "kod döner"); ok(v.match_id:match("^yakin%-"), "yakın masa kimliği")
  local ra = v.match_id
  local ca = connect(a, "a-1", ra); step(0.8); ok(ca["stream.started"], "yakın akış açıldı")
  o, v = wait(b.sdk.Multiplayer.createRoom, N); eq(v.error, "code_taken", "kod kullanılıyor")
  o, v = wait(b.sdk.Multiplayer.joinRoom, { code = "1111", nearby = true }); eq(v.error, "not_found", "kod bulunamadı")
  o, v = wait(b.sdk.Multiplayer.createRoom, { gameMode = "std", maxPlayers = 4, nearby = true }); eq(v.error, "nearby_unsupported", "kodsuz yakın oda")
  o, v = wait(b.sdk.Multiplayer.createRoom, { gameMode = "std", maxPlayers = 4, nearby = true, code = "0421" }); eq(v.error, "nearby_unsupported", "geçersiz kod")
  o, v = wait(b.sdk.Multiplayer.joinRoom, { code = "4821", nearby = true }); eq(v.match_id, ra, "kodla bulundu"); eq(v.nearby, true, "nearby işareti")
  local cb = connect(b, "b-1", ra); step(0.8)
  ok(last(ca.sys).data.joins[1].user_id ~= "u-Bora", "yakın masada başkasının kimliği geçicidir"); eq(cb.sys[1].data.joins[1].user_id, "u-Bora", "kendi kaydın hesap kimliğin")
  send(a, "a-1", ra, 11, "g=ornek|x=312", true); step(0.1)
  eq(last(cb.data).text, "g=ornek|x=312", "hızlı şerit karşıya ulaşır"); eq(#ca.data, 0, "hızlı şeridin yankısı gelmez")
  send(a, "a-1", ra, 11, ("x"):rep(161), true); send(a, "a-1", ra, 1, ("y"):rep(16381)); step(0.1)
  eq(#cb.data, 1, "sınırı aşan mesaj gönderilmez")
  send(a, "a-1", ra, 1, "g=ornek|guvenilir"); step(0.1); eq(last(ca.data).text, "g=ornek|guvenilir", "güvenilir yolun yankısı gelir")
  o, v = wait(a.sdk.Leaderboard.submit, 500); eq(v.skipped, "nearby", "yakın maçtan sonra skor yazılmaz")
  o, v = wait(a.sdk.Multiplayer.joinRoom, { invite = "send", matchId = ra, code = "4821" }); eq(v.reason, "near", "yakın masada davet yok")
  o, v = wait(b.sdk.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 4, nearby = true }); ok(v.match_id ~= ra and v.nearby, "kodlu masa hızlı maça çıkmaz")

  local c = window("Cem", { ["bt-off"] = true })
  o, v = wait(c.sdk.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 4, nearby = true }); eq(v.error, "bt_off", "Bluetooth kapalı")
  o, v = wait(c.sdk.Multiplayer.quickMatch, { gameMode = "std", maxPlayers = 4 }); eq(o, true, "nearby taşımayan çağrı sunucuya gider")
  local d = window("Deniz", { offline = true })
  o, v = wait(d.sdk.Multiplayer.joinRoom, { code = "4821", nearby = true }); eq(v.match_id, ra, "internetsizken yakın masa bulunur")
  local cd = connect(d, "d-1", ra); step(0.8); ok(cd["stream.started"], "internetsizken yakın masaya girilir")
end

print(("sdk_mock: %d denetim tamam"):format(checks))
