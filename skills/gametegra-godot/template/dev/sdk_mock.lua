-- GELİŞTİRME İÇİN: GameTegra Lua SDK v2'nin masaüstü taklidi. Pakete girmez (export exclude: dev/*).
--
-- Oyunun gördüğü adlar, imzalar ve cevap biçimleri references/sdk.md ile aynıdır. Uygulamanın (host'un)
-- yerini aşağıdaki HOST tablosu tutar; aynı makinedeki pencereler ortak bir dosya üzerinden konuşur
-- (odalar, hızlı maç, akış, sohbet). Neyin taklit edilmediği references/godot.md'de yazar.
-- Sonu "(mock)" ile biten hata metinleri uydurmadır: gerçek metin farklı olabilir, metne göre karar verme.
-- `__host` global'ini dev_runner.gd verir.

local host = __host
local sethook = debug and debug.sethook   -- süre bekçisi için; oyun ortamında debug yoktur
local unpack, pack = table.unpack, table.pack
local now, delta, frame = 0, 0, 0

local function flag(n) return host.flag(n) and true or false end
local function flagv(n) local v = host.flag_value(n); if v ~= nil and v ~= "" then return tostring(v) end end
local function within(name)                 -- --ad ya da --ad=N (yalnız ilk N saniye)
  if not flag(name) then return false end
  local n = tonumber(flagv(name) or "")
  return not n or now < n
end
local function offline() return within("offline") end

-- ------------------------------------------------------------------ çekirdek
local function Str(v)
  if type(v) == "number" and v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
  return tostring(v)
end

local function join(...)
  local out = {}
  for i = 1, select("#", ...) do out[i] = Str((select(i, ...))) end
  return table.concat(out, " ")
end

local Log = {
  info = function(...) host.lua_log("info", join(...)) end,
  warn = function(...) host.lua_log("warn", join(...)) end,
  error = function(...) host.lua_log("error", join(...)) end,
}

local seed = 0
local function rnd() seed = (1103515245 * seed + 12345) % 2147483648; return seed / 2147483648 end
local Rand = {
  seed = function(s) seed = math.floor(s or now * 1000) % 2147483648 end,
  value = rnd,
  range = function(a, b) return a + rnd() * (b - a) end,
  int = function(a, b) return math.floor(a + rnd() * (b - a + 1)) end,
  pick = function(t) return t[math.floor(rnd() * #t) + 1] end,
}
Rand.seed(math.floor(host.rand_value() * 2147483648))

-- Json: player'da motorun kendi JSON'u çalışır; anahtar sırası ve sayı yazımı farklı olabilir.
local Json = {}
do
  local esc = { ['"'] = '\\"', ["\\"] = "\\\\", ["\b"] = "\\b", ["\f"] = "\\f", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
  local function quote(s)
    return '"' .. s:gsub('[%c"\\]', function(c) return esc[c] or string.format("\\u%04x", c:byte()) end) .. '"'
  end
  local function enc(v, seen)
    local t = type(v)
    if v == nil then return "null" end
    if t == "boolean" then return v and "true" or "false" end
    if t == "number" then
      if v ~= v or v == math.huge or v == -math.huge then return "null" end
      if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
      return string.format("%.14g", v)
    end
    if t == "string" then return quote(v) end
    if t ~= "table" then error("Json.encode: " .. t .. " yazılamaz", 0) end
    if seen[v] then error("Json.encode: tablo kendini içeriyor", 0) end
    seen[v] = true
    local out, n = {}, #v
    if n > 0 then                                         -- dizi
      for i = 1, n do out[i] = enc(v[i], seen) end
      seen[v] = nil
      return "[" .. table.concat(out, ",") .. "]"
    end
    local keys = {}                                        -- nesne (boş tablo da nesnedir: {})
    for k in pairs(v) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    for i, k in ipairs(keys) do
      local val = v[k]; if val == nil then val = v[tonumber(k)] end
      out[i] = quote(k) .. ":" .. enc(val, seen)
    end
    seen[v] = nil
    return "{" .. table.concat(out, ",") .. "}"
  end
  function Json.encode(v) return enc(v, {}) end

  local function utf8char(n)
    if n < 0x80 then return string.char(n) end
    if n < 0x800 then return string.char(0xC0 | (n >> 6), 0x80 | (n & 0x3F)) end
    if n < 0x10000 then return string.char(0xE0 | (n >> 12), 0x80 | ((n >> 6) & 0x3F), 0x80 | (n & 0x3F)) end
    return string.char(0xF0 | (n >> 18), 0x80 | ((n >> 12) & 0x3F), 0x80 | ((n >> 6) & 0x3F), 0x80 | (n & 0x3F))
  end
  local unesc = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
  function Json.decode(s)
    if type(s) ~= "string" then error("Json.decode: metin bekleniyor", 0) end
    local i = 1
    local function ws() i = s:find("%S", i) or #s + 1 end
    local function fail(m) error("Json.decode: " .. m .. " (konum " .. i .. ")", 0) end
    local value
    local function str()
      local out = {}
      i = i + 1
      while true do
        local c = s:sub(i, i)
        if c == "" then fail("bitmemiş metin") end
        if c == '"' then i = i + 1; return table.concat(out) end
        if c == "\\" then
          local e = s:sub(i + 1, i + 1)
          if e == "u" then
            local n = tonumber(s:sub(i + 2, i + 5), 16) or fail("bozuk \\u")
            i = i + 6
            if n >= 0xD800 and n < 0xDC00 and s:sub(i, i + 1) == "\\u" then       -- vekil çift
              local lo = tonumber(s:sub(i + 2, i + 5), 16)
              if lo and lo >= 0xDC00 and lo < 0xE000 then n = 0x10000 + ((n - 0xD800) << 10) + (lo - 0xDC00); i = i + 6 end
            end
            out[#out + 1] = utf8char(n)
          else
            out[#out + 1] = unesc[e] or fail("bozuk kaçış")
            i = i + 2
          end
        else
          local j = s:find('["\\]', i) or fail("bitmemiş metin")
          out[#out + 1] = s:sub(i, j - 1)
          i = j
        end
      end
    end
    function value()
      ws()
      local c = s:sub(i, i)
      if c == "{" then
        local t = {}
        i = i + 1; ws()
        if s:sub(i, i) == "}" then i = i + 1; return t end
        while true do
          ws(); if s:sub(i, i) ~= '"' then fail("anahtar bekleniyor") end
          local k = str()
          ws(); if s:sub(i, i) ~= ":" then fail("':' bekleniyor") end
          i = i + 1
          t[k] = value()
          ws(); local d = s:sub(i, i); i = i + 1
          if d == "}" then return t end
          if d ~= "," then fail("',' ya da '}' bekleniyor") end
        end
      elseif c == "[" then
        local t, n = {}, 0
        i = i + 1; ws()
        if s:sub(i, i) == "]" then i = i + 1; return t end
        while true do
          n = n + 1; t[n] = value()
          ws(); local d = s:sub(i, i); i = i + 1
          if d == "]" then return t end
          if d ~= "," then fail("',' ya da ']' bekleniyor") end
        end
      elseif c == '"' then return str()
      elseif s:sub(i, i + 3) == "true" then i = i + 4; return true
      elseif s:sub(i, i + 4) == "false" then i = i + 5; return false
      elseif s:sub(i, i + 3) == "null" then i = i + 4; return nil
      end
      local num = s:match("^-?%d+%.?%d*[eE]?[+-]?%d*", i)
      if not num or not tonumber(num) then fail("beklenmeyen karakter") end
      i = i + #num
      return tonumber(num)
    end
    local v = value()
    ws(); if i <= #s then fail("fazladan veri") end
    return v
  end
end

-- ------------------------------------------------------------------ Events
local listeners = {}
local Events = {}
function Events.on(name, fn)
  listeners[name] = listeners[name] or {}
  table.insert(listeners[name], fn)
  return fn
end
function Events.off(name, fn)
  local l = listeners[name]; if not l then return end
  for i = #l, 1, -1 do if l[i] == fn then table.remove(l, i) end end
end
function Events.emit(name, ...)                 -- dinleyicideki hata yalnız günlüğe yazılır (player'daki gibi)
  local l = listeners[name]; if not l then return 0 end
  local n = 0
  for i = 1, #l do
    local ok, err = pcall(l[i], ...)
    if not ok then Log.error("Events." .. name .. ": " .. tostring(err)) end
    n = n + 1
  end
  return n
end

-- ------------------------------------------------------------------ Timer, Game.run, Wait, Async
local timers, tasks, current = {}, {}, nil
local Timer = {}
function Timer.after(sec, fn) local t = { at = now + sec, fn = fn }; timers[#timers + 1] = t; return t end
function Timer.every(sec, fn) local t = { at = now + sec, fn = fn, every = sec }; timers[#timers + 1] = t; return t end
function Timer.cancel(t)
  for i = #timers, 1, -1 do if timers[i] == t then table.remove(timers, i) end end
end

local function resume(task)
  current = task
  local ok, err = coroutine.resume(task.co)
  current = nil
  if not ok then Log.error("Game.run: " .. tostring(err)) end
  return ok
end

local Game = {}
function Game.run(fn)                            -- gövde hemen, ilk Wait / Async'e kadar çalışır
  local task = { co = coroutine.create(fn), wake = 0 }
  tasks[#tasks + 1] = task
  resume(task)
  return task
end

local function Wait(sec)
  local task = current
  if not task then Log.warn("Wait yalnız Game.run içinde kullanılır"); return end
  task.wake = now + (sec or 0)
  coroutine.yield()
end

local function Async(fn, ...)
  local task = current
  if not task then Log.warn("Async yalnız Game.run içinde kullanılır"); return false end
  local done, res = false, nil
  local args = pack(...)
  args[args.n + 1] = function(ok, data) done = true; res = { ok, data } end
  fn(unpack(args, 1, args.n + 1))
  while not done do
    task.wake = 0
    coroutine.yield()
  end
  return res[1], res[2]
end

-- ------------------------------------------------------------------ Touch (masaüstünde tek parmak: fare)
local touchList, finger, fingerSeq, ignoreFinger = {}, nil, 0, host.touch_held()
local TOUCH_EVENT = { began = "touchstart", moved = "touchmove", ended = "touchend" }

local function endFinger()
  if not finger then return end
  local t = { id = finger.id, x = finger.x, y = finger.y, dx = 0, dy = 0, phase = "ended" }
  finger = nil
  return t
end

local function readTouches()
  local held, edge = host.touch_held(), host.tap_down()
  local x, y = host.touch_x(), host.touch_y()
  touchList = {}
  if ignoreFinger then                           -- oyun yüklenirken basılı olan parmak kalkana dek yok sayılır
    if held then return end
    ignoreFinger = false
  end
  if finger then
    if held and not finger.tap then
      local t = { id = finger.id, x = x, y = y, dx = x - finger.x, dy = y - finger.y }
      t.phase = (t.dx ~= 0 or t.dy ~= 0) and "moved" or "stationary"
      finger.x, finger.y = x, y
      touchList[1] = t
    else
      touchList[1] = endFinger()
    end
  elseif held or edge then                       -- tek karede basılıp kalkan dokunma: bu kare began, sonraki ended
    fingerSeq = fingerSeq + 1
    if not held then x, y = host.tap_x(), host.tap_y() end
    finger = { id = fingerSeq, x = x, y = y, tap = not held }
    touchList[1] = { id = fingerSeq, x = x, y = y, dx = 0, dy = 0, phase = "began" }
  end
  local t = touchList[1]
  if t and TOUCH_EVENT[t.phase] then Events.emit(TOUCH_EVENT[t.phase], t) end
end

local Touch = {
  list = function() return touchList end,
  get = function(id) local t = touchList[1]; if t and t.id == id then return t end end,
  count = function() return finger and 1 or 0 end,
  held = function() return finger ~= nil end,
  pos = function() if finger then return finger.x, finger.y end return nil end,
}

-- ------------------------------------------------------------------ host köprüsü
local ALLOWED = {}
for name in ([[showAd saveData loadData removeData getUserInfo leaderboardSubmit leaderboardTop analytics haptics
  share netRequest getLanguage getId startPurchase createLeaderboard getLeaderboard updateLeaderboard createRoom
  joinRoom quickMatch startStream stopStream sendData sendRoomMessage getRoomMessages openMatchChat getParams
  getEnv openMiniApp searchMiniapps reportMiniApp close sendToBackground showMenu capturePhoto pickImage
  requestLocation getFavorites addFavorite removeFavorite get-miniapps get-categories getDownloadedMiniApps
  hasInternetConnection]]):gmatch("%S+") do ALLOWED[name] = true end

local HOST = {}
local replies = {}                              -- { at, cb, ok, data }: cevaplar sonraki karelerde gelir
local function reply(cb, sec, ok, data) replies[#replies + 1] = { at = now + (sec or 0), cb = cb, ok = ok, data = data } end

local Host = {}
function Host.Call(name, params, cb)
  cb = cb or function() end
  if not ALLOWED[name] then return reply(cb, 0, false, { error = "not_allowed", method = name }) end
  if #replies >= 64 then return reply(cb, 0, false, { error = "busy" }) end
  if within("host-dead") then                    -- köprü cevap vermiyor: gerçekte 20 sn, burada 3 sn
    return reply(cb, 3, false, { error = "the host did not answer in time" })
  end
  local fn = HOST[name]
  if not fn then return reply(cb, 0.1, false, { error = "'" .. name .. "' masaüstünde taklit edilmez (mock)" }) end
  fn(params or {}, function(ok, data, sec) reply(cb, sec or 0.2, ok, data) end)
end
local function call(name, params, cb) Host.Call(name, params or {}, cb) end
local NETWORK = { error = "network error (mock)" }

-- gizlenme: reklam, uygulamanın arka plana gitmesi (--hide=T:süre)
local hideAsked, hiddenUntil, hiddenFor, afterHide = nil, nil, 0, {}
local function hide(sec, fn)                     -- bir sonraki karenin başında başlar
  hideAsked = math.max(hideAsked or 0, sec)
  if fn then afterHide[#afterHide + 1] = fn end
end

-- ---- pencerenin oyuncusu
local devName
local function me()
  if not devName then devName = flagv("name") or ("dev" .. math.floor(host.rand_value() * 1000)) end
  return devName
end
local function uid() return "u-" .. me() end

-- ---- reklam, kayıt, oyuncu, skor tablosu
local adSeq = 0
function HOST.showAd(p, done)
  adSeq = adSeq + 1
  Log.info("[host] reklam:", p.adKey, "/", p.placement)
  if offline() or flag("ads-fail") then return done(true, { status = "noFill", adRequestId = "dev-ad-" .. adSeq }, 0.3) end
  local status = p.placement == "interstitial" and "closed" or "completed"
  hide(1.0, function() done(true, { status = status, adRequestId = "dev-ad-" .. adSeq }, 0) end)
end

function HOST.saveData(p, done)
  if offline() then return done(false, NETWORK) end
  if type(p.key) ~= "string" or p.key == "" then return done(false, { error = "key is required (mock)" }) end
  host.storage_set(p.key, tostring(p.value))
  done(true, { success = true }, 0.3)
end
function HOST.loadData(p, done)
  if offline() then return done(false, NETWORK) end
  done(true, { value = host.storage_get(tostring(p.key)) }, 0.05)
end
function HOST.removeData(_, done) done(false, { error = "unsupported" }) end
function HOST.share(_, done) done(false, { error = "unsupported" }) end

function HOST.getUserInfo(_, done)
  if flag("consent-deny") then return done(false, { error = "Do not give consent" }, 0.3) end
  done(true, { name = me(), email = "dev@example.com", age = 25 }, 0.3)
end
function HOST.getLanguage(_, done)
  done(true, { appLanguage = flag("lang-en") and "en" or "tr", deviceLanguage = "tr-TR" })
end
function HOST.getId(_, done) done(true, { id = uid() }, 0.05) end

local lastNear = false                           -- son açılan maç akışı yakın masaysa skor yazılmaz
function HOST.leaderboardSubmit(p, done)
  if lastNear then return done(true, { success = true, skipped = "nearby" }) end
  if offline() then return done(false, NETWORK) end
  local score = math.floor(tonumber(p.score) or 0)
  local best = tonumber(host.storage_get("__lb_best"))
  if not best or score > best then best = score; host.storage_set("__lb_best", Str(best)) end
  local rank = 1 + math.floor(math.max(0, 5000 - best) / 250)
  -- rank ve score BİLEREK metin: cihazda da metin gelebilir, tonumber ile oku
  done(true, { rank = Str(rank), score = Str(best), best = best, owner_id = uid(), leaderboard_id = "dev_default", success = true }, 0.4)
end
function HOST.leaderboardTop(p, done)
  if offline() then return done(false, NETWORK) end
  local best = tonumber(host.storage_get("__lb_best"))
  if not best then return done(true, { records = {}, owner_records = {}, success = true }, 0.3) end   -- tablo açılmamış
  local n, list = tonumber(p.limit) or 10, {}
  for i = 1, n do list[i] = { rank = Str(i), username = "oyuncu" .. i, score = Str((n - i + 1) * 900), owner_id = "id" .. i } end
  local own = flag("no-lb-name") and {} or { { rank = "99", username = me(), score = Str(best), owner_id = uid() } }
  done(true, { records = list, owner_records = own, next_cursor = "", success = true }, 0.3)
end
local function board(write)
  return function(p, done)
    if type(p.leaderboard_id) ~= "string" or p.leaderboard_id == "" then return done(false, { error = "leaderboard_id is required" }) end
    if write and lastNear then return done(true, { success = true, skipped = "nearby" }) end
    if offline() then return done(false, NETWORK) end
    done(true, { success = true, leaderboard_id = p.leaderboard_id, records = {}, owner_records = {} })
  end
end
HOST.createLeaderboard, HOST.updateLeaderboard, HOST.getLeaderboard = board(true), board(true), board(false)

function HOST.analytics(p, done)
  Log.info("[host] analitik:", p.event, Json.encode(p.props or {}))
  if offline() then return done(false, NETWORK) end
  done(true, { success = true })
end
function HOST.haptics(p, done) host.lua_log("haptic", tostring(p.style)); done(true, {}) end
function HOST.netRequest(_, done) done(false, { error = "host_not_allowed" }) end

local function pairsOf(name)                     -- --env=a:1,b:2
  local t = {}
  for k, v in (flagv(name) or ""):gmatch("([^:,]+):([^,]*)") do t[k] = v end
  return t
end
local function lookup(flagName, listKey, missing)
  return function(p, done)
    local t = pairsOf(flagName)
    if p.key == nil then return done(true, { [listKey] = t }) end
    if t[p.key] == nil then return done(false, { error = missing }) end
    done(true, { key = p.key, value = t[p.key] })
  end
end
HOST.getEnv = lookup("env", "env", "Environment value not found")
HOST.getParams = lookup("param", "params", "Parameter value not found (mock)")
function HOST.hasInternetConnection(_, done) done(true, { hasInternetConnection = not offline() }, 0.05) end
function HOST.close(_, done) Log.info("[host] App.close(): oyun telefonda kapanırdı"); done(true, {}) end
function HOST.sendToBackground(_, done) Log.info("[host] App.sendToBackground()"); done(true, {}) end
function HOST.showMenu(_, done) Log.info("[host] App.showMenu()"); done(true, {}) end
local function cancelled(_, done) done(false, { error = "HOST_METHOD_FAILED" }) end
HOST.capturePhoto, HOST.pickImage, HOST.requestLocation = cancelled, cancelled, cancelled
function HOST.openMatchChat(_, done) Log.info("[host] sohbet ekranı açılırdı"); done(true, { success = true }) end

-- ------------------------------------------------------------------ pencereler arası ağ taklidi
-- Aynı makinedeki pencereler ortak bir dosyaya satır yazar ve okur. Satır: tür <TAB> alanlar.
--   J kapıyı çaldım, H odanın durumu (J'ye cevap), E girdim, L ayrıldım, X oda hızlı maça kapandı (op 9001),
--   D veri, Q hızlı maç sorusu, P oda / kod sorusu, A cevap, C sohbet mesajı (saklananlar geçmiştir).
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64I = {}
for i = 1, #B64 do B64I[B64:byte(i)] = i - 1 end
local function b64enc(s)
  local out = {}
  for i = 1, #s, 3 do
    local a, b, c = s:byte(i, i + 2)
    local n = (a << 16) | ((b or 0) << 8) | (c or 0)
    out[#out + 1] = B64:sub((n >> 18) + 1, (n >> 18) + 1) .. B64:sub(((n >> 12) & 63) + 1, ((n >> 12) & 63) + 1)
      .. (b and B64:sub(((n >> 6) & 63) + 1, ((n >> 6) & 63) + 1) or "=") .. (c and B64:sub((n & 63) + 1, (n & 63) + 1) or "=")
  end
  return table.concat(out)
end
local function b64dec(s)
  local out, acc, bits = {}, 0, 0
  for i = 1, #s do
    local v = B64I[s:byte(i)]
    if v then
      acc, bits = (acc << 6) | v, bits + 6
      if bits >= 8 then bits = bits - 8; out[#out + 1] = string.char((acc >> bits) & 255); acc = acc & ((1 << bits) - 1) end
    end
  end
  return table.concat(out)
end

local streams = {}                               -- id -> akış
local rooms = {}                                 -- match -> { max, public, mode, near, code, closed, own, members, seen }
local chatLog = {}                               -- oda adı -> saklanan mesajlar (eskiden yeniye)
local waiting = {}                               -- soru kimliği -> { match -> true }
local netOpen, qSeq, msgSeq = false, 0, 0
local onLine

local function ingest(text, missed)
  for line in text:gmatch("[^\n]+") do
    local ok, err = pcall(onLine, line, missed)  -- iki pencere aynı anda yazdıysa satır bozuk olabilir: atlanır
    if not ok then Log.warn("[mock] ortak dosyada okunamayan satır atlandı: " .. tostring(err)) end
  end
end
local function send(...)
  if not netOpen then netOpen = true; ingest(host.net_poll(), true) end   -- menüdeyken yazılanlar: kaçırıldı
  host.net_send(table.concat({ ... }, "\t"))
end
local function id8()
  local abc, out = "0123456789abcdefghijklmnopqrstuvwxyz", {}
  for i = 1, 8 do local k = math.floor(host.rand_value() * 36) + 1; out[i] = abc:sub(k, k) end
  return table.concat(out)
end

local function newRoom(p, public, near, id)
  id = id or ((near and "yakin-" or "dev-") .. id8())
  rooms[id] = { max = p.maxPlayers, public = public, mode = p.gameMode, near = near, own = true, members = {}, seen = {} }
  return id
end
local function room(match)                       -- bu pencerenin kurmadığı oda: durumu H cevaplarından öğrenilir
  rooms[match] = rooms[match] or { max = 99, public = false, mode = "", near = match:sub(1, 6) == "yakin-", members = {}, seen = {} }
  return rooms[match]
end
local function count(r, except)
  local n = 0
  for pid in pairs(r.members) do if pid ~= except then n = n + 1 end end
  return n
end
local function liveOn(match)                     -- bu odada açık (kabul edilmiş) akışım
  for _, s in pairs(streams) do if s.match == match and s.started then return s end end
end
local function ask(fn, kind, ...)                -- soruyu yaz, 0,4 sn cevap topla
  qSeq = qSeq + 1
  local q = id8() .. qSeq
  waiting[q] = {}
  send(kind, q, ...)
  Timer.after(0.4, function() local found = waiting[q]; waiting[q] = nil; fn(found) end)
end

local function emitter()
  local ls, e = {}, {}
  function e:on(evt, fn)
    if type(self) ~= "table" then Log.warn("[mock] tutamaç nokta ile çağrıldı: dinleyici kaydolmadı (':' kullan)"); return end
    ls[evt] = ls[evt] or {}; table.insert(ls[evt], fn); return fn
  end
  function e:off(evt, fn)
    local l = type(self) == "table" and ls[evt]; if not l then return end
    for i = #l, 1, -1 do if l[i] == fn then table.remove(l, i) end end
  end
  function e:emit(evt, p)                        -- akış dinleyicisindeki hata yalnız günlüğe yazılır
    local l = type(self) == "table" and ls[evt]; if not l then return end
    for i = 1, #l do
      local ok, err = pcall(l[i], p)
      if not ok then Log.error("stream " .. tostring(evt) .. ": " .. tostring(err)) end
    end
  end
  return e
end

local function person(pid, name) return { user_id = pid, session_id = pid .. "-s", username = name } end
local function system(s, op, data) s.e:emit("data", { match_id = s.match, op_code = op, data = data }) end
local function presence(s, joins, leaves)
  system(s, 99, { event = "presence_changed", joins = joins, leaves = leaves, player_count = count(rooms[s.match]) })
end
local function chatStarted(s)
  return { event = "started", connected = true, channel_id = "ch:" .. s.chat, room_name = s.chat, presences = {} }
end

local function fail(s, err)                      -- akış hatayla kapanır
  if streams[s.id] ~= s then return end
  streams[s.id] = nil
  s.e:emit("error", err)
end
local function leave(s)                          -- bilerek ayrılma
  if not (s.match and s.joined) then return end
  s.joined = false
  rooms[s.match].members[s.pid] = nil
  send("L", s.match, s.pid)
end

local streamSeq = 0
local function listen(name, options)
  if type(name) ~= "string" or name == "" then error("stream adi gerekli", 3) end
  streamSeq = streamSeq + 1
  local e = emitter()
  local s = { id = "dev_" .. streamSeq, name = name, e = e, options = options or {} }
  e.id, e.stream = s.id, name
  function e:stop(reason)
    if streams[s.id] ~= s then return end
    streams[s.id] = nil
    call("stopStream", { id = s.id })
    leave(s)
    e:emit("end", reason)
  end
  for _, other in pairs(streams) do
    if other.name == name and other.match then
      Log.warn("[mock] '" .. name .. "' adıyla ikinci bağlantı: bu addan gönderilen veri KAYBOLUR; her bağlantıda yeni akış adı kullan")
      s.clash, other.clash = true, true
    end
  end
  streams[s.id] = s
  call("startStream", { id = s.id, stream = name, options = s.options }, function(ok, d)
    if not ok then fail(s, type(d) == "table" and d.error or d) end
  end)
  return e
end

function HOST.startStream(p, done)
  local s = streams[p.id]
  if not s then return done(true, {}) end
  local o = p.options or {}
  if p.stream == "gyroscope" or p.stream == "accelerometer" then return done(false, { error = "sensör masaüstünde yok (mock)" }, 0.1) end
  if p.stream == "room-chat" then
    local name, keep = o.room_name, o.persistence ~= false
    if name == nil or name == "" then                        -- adsız: açık maç akışının odası, mesajlar saklanmaz
      local m
      for _, x in pairs(streams) do if x.match and x.started then m = x.match end end
      if not m then return done(false, { error = "No active match found (mock)" }, 0.1) end
      name, keep = "match:" .. m, false
    end
    if offline() then return done(false, NETWORK) end
    s.chat, s.keep = name, keep
    done(true, { streamId = s.id }, 0)
    Timer.after(0.3, function()
      if streams[s.id] ~= s then return end
      s.started = true
      s.e:emit("stream.started", chatStarted(s))
    end)
    return
  end
  local match = o.match_id
  if type(match) ~= "string" or match == "" then return done(false, { error = "match_id is required (mock)" }, 0.1) end
  local r = room(match)
  if not r.near and offline() then return done(false, NETWORK) end
  s.match, s.pid, s.joined, s.heard, s.refused = match, r.near and id8() or uid(), true, {}, false
  send("J", match, s.pid)
  done(true, { streamId = s.id }, 0)
  Timer.after(0, function() if streams[s.id] == s then s.e:emit("stream.accepted", { event = "accepted" }) end end)
  Timer.after(r.near and 0.6 or 0.3, function()              -- H cevapları toplandı: kabul ya da ret
    if streams[s.id] ~= s then return end
    if s.refused or (not r.own and not next(s.heard)) then   -- dolu, başlamış ya da kapanmış (kimse yok)
      s.joined = false
      return fail(s, { message = "join_refused" })
    end
    s.started, lastNear = true, r.near
    r.members[s.pid], r.seen[s.pid] = me(), true
    send("E", match, s.pid, me())
    local own = person(uid(), me())                          -- kendi kaydın hesap kimliğinle gelir
    own.session_id = s.pid .. "-s"
    local joins = { own }
    for pid, name in pairs(s.heard) do r.members[pid], r.seen[pid] = name, true; joins[#joins + 1] = person(pid, name) end
    s.e:emit("stream.started", { event = "started", connected = true, match_id = match })
    presence(s, joins, {})
  end)
end

function HOST.stopStream(p, done)
  for id, s in pairs(streams) do
    if p.stream ~= nil and s.name == p.stream then streams[id] = nil; leave(s); s.e:emit("end") end
  end
  done(true, {})
end

function HOST.sendData(p, done)
  local s
  for _, x in pairs(streams) do if x.name == p.stream and x.match and x.started then s = x end end
  if not s then return done(false, { error = "bu adla açık akış yok (mock)" }, 0) end
  local d = type(p.payload) == "table" and p.payload or {}
  local op, body, r = math.floor(tonumber(d.op_code) or 0), d.data, rooms[s.match]
  local kind = "s"
  if type(body) == "table" then kind, body = "t", Json.encode(body) else body = tostring(body == nil and "" or body) end
  if #body > 256 * 1024 then return Log.warn("[mock] 256 KB'ı aşan mesaj: host okumadan düşürür, cevap hiç gelmez") end
  local dead = flag("sock-dead") and now >= (tonumber(flagv("sock-dead") or "") or 0)   -- soket sessizce kapalı
  if dead or s.clash then return done(true, {}, 0) end                            -- ok = true teslim kanıtı değildir
  if op >= 9000 and op <= 9099 then                          -- platformun op kodları kimseye iletilmez
    if op == 9001 then r.closed = true; send("X", s.match) end
    return done(true, {}, 0)
  end
  if (r.near and #body > 16380) or (d.fast == true and #body > 160) then
    Log.warn("[mock] mesaj sınırı aştı, gönderilmedi (" .. #body .. " bayt)")
    return done(true, {}, 0)
  end
  send("D", s.match, s.pid, Str(op), (r.near and d.fast == true) and "1" or "0", kind, b64enc(body))
  done(true, {}, 0)
end

local function modeOk(p)
  if type(p.maxPlayers) ~= "number" or p.maxPlayers < 2 then return { error = "maxPlayers is required", code = "MAX_PLAYERS_REQUIRED" } end
  if type(p.gameMode) ~= "string" or not p.gameMode:match("^[%w_-]+$") or #p.gameMode > 64 then
    return { error = "invalid gameMode", code = "INVALID_GAME_MODE" }
  end
end
local function radio(p)                                      -- yakın masa: Bluetooth'un durumu
  if p.nearby ~= true then return end
  for _, e in ipairs({ "bt_off", "bt_denied", "nearby_failed" }) do
    if flag((e:gsub("_", "-"))) then return { error = e } end
  end
end

function HOST.quickMatch(p, done)
  local bad = modeOk(p) or radio(p)
  if bad then return done(false, bad) end
  local near, mine, skip = p.nearby == true, p.currentMatchId, {}
  if not near and offline() then return done(false, NETWORK) end
  for _, m in ipairs(type(p.exclude) == "table" and p.exclude or {}) do skip[m] = true end
  ask(function(found)
    local best                     -- "en eski oda": pencereler saat paylaşmaz, kimliği küçük olan eski sayılır
    for match in pairs(found) do
      if not skip[match] and match ~= mine and (not mine or match < mine) and (not best or match < best) then best = match end
    end
    local id = best or mine or newRoom(p, true, near)        -- currentMatchId varken oda açılmaz
    if not rooms[id] then room(id) end
    done(true, { match_id = id, success = true, nearby = near or nil, label = {} }, 0)   -- label'ın içeriği taklit edilmez
  end, "Q", p.gameMode, Str(p.maxPlayers), near and "1" or "0")
end

function HOST.createRoom(p, done)
  local bad = modeOk(p) or radio(p)
  if bad then return done(false, bad) end
  if p.nearby ~= true then
    if offline() then return done(false, NETWORK) end
    return done(true, { match_id = newRoom(p, p.isPublic == true, false), success = true }, 0.4)
  end
  local code = tostring(p.code or "")
  if not code:match("^[1-9]%d%d%d$") then return done(false, { error = "nearby_unsupported" }) end
  ask(function(found)
    if next(found) then return done(false, { error = "code_taken" }, 0) end
    local id = newRoom(p, false, true, "yakin-" .. code .. "-" .. id8())
    rooms[id].code = code
    done(true, { match_id = id, success = true, nearby = true, code = code }, 0)
  end, "P", "", code)
end

local invite = flagv("invite")                               -- --invite=<oda>:<kod>: bekleyen davet (bir kez tüketilir)
function HOST.joinRoom(p, done)
  if p.invite ~= nil then
    if flag("no-invites") then return done(false, { error = "invite is not supported (mock)" }) end
    local out = { invites = true }
    if p.invite == "pending" and invite then
      local m, c = invite:match("^([^:]*):?(.*)$")
      out.invite, invite = { matchId = m, code = c }, nil
    elseif p.invite == "send" then
      local r = rooms[p.matchId or ""]
      out.reason = (not r or not liveOn(p.matchId)) and "not_in_room" or r.near and "near" or r.public and "not_private" or nil
      out.opened = out.reason == nil
      if out.opened then Log.info("[host] davet sayfası açılırdı: oda", p.matchId, "kod", p.code) end
    end
    return done(true, out, 0.1)
  end
  local bad = radio(p)
  if bad then return done(false, bad) end
  if p.nearby == true and p.code ~= nil then                 -- yakın masayı kodla bul
    return ask(function(found)
      local match = next(found)
      if not match then return done(false, { error = "not_found" }, 0) end
      done(true, { match_id = match, success = true, nearby = true }, 0)
    end, "P", "", tostring(p.code))
  end
  local match = p.match_id
  if type(match) ~= "string" or match == "" then return done(false, { error = "match_id is required (mock)" }) end
  local near = match:sub(1, 6) == "yakin-"
  if not near and offline() then return done(false, NETWORK) end
  if liveOn(match) then return done(true, { match_id = match, success = true, nearby = near or nil }) end
  ask(function(found)
    if not found[match] then return done(false, { error = "match not found (mock)" }, 0) end
    done(true, { match_id = match, success = true, nearby = near or nil }, 0)
  end, "P", match, "")
end

-- ---- sohbet
local function chatOf(channel)
  for _, s in pairs(streams) do if s.chat and s.started and "ch:" .. s.chat == channel then return s end end
end
function HOST.sendRoomMessage(p, done)
  local s = chatOf(p.channel_id)
  if not s then return done(false, { error = "channel not found (mock)" }) end
  if offline() then return done(false, NETWORK) end
  local content = {}                                         -- alan değerleri karşıya METİN olarak ulaşır
  for k, v in pairs(type(p.content) == "table" and p.content or { text = tostring(p.content) }) do
    content[k] = type(v) == "table" and Json.encode(v) or type(v) == "string" and v or Str(v)
  end
  msgSeq = msgSeq + 1
  local id = "m-" .. id8() .. "-" .. msgSeq
  send("C", s.chat, uid(), me(), id, host.iso_time(), s.keep and "1" or "0", b64enc(Json.encode(content)))
  done(true, { success = true, message_id = id }, 0.1)
end
function HOST.getRoomMessages(p, done)                       -- cursor taklit edilmez
  local s = chatOf(p.channel_id)
  if not s then return done(false, { error = "channel not found (mock)" }) end
  if offline() then return done(false, NETWORK) end
  local all, out, limit = chatLog[s.chat] or {}, {}, tonumber(p.limit) or 50
  if p.forward then
    for i = 1, math.min(limit, #all) do out[#out + 1] = all[i] end
  else
    for i = #all, math.max(1, #all - limit + 1), -1 do out[#out + 1] = all[i] end      -- yeniden eskiye
  end
  done(true, { success = true, messages = out, next_cursor = "", prev_cursor = "" }, 0.15)
end

-- ---- ortak dosyadan gelen satır. missed: pencere o sırada dinlemiyordu (açılış, menü, gizlenme):
-- oda durumu güncellenir, ama veri ve canlı sohbet mesajı oyuna verilmez.
function onLine(line, missed)
  local f = {}
  for part in (line .. "\t"):gmatch("([^\t]*)\t") do f[#f + 1] = part end
  local kind, match = f[1], f[2]
  if kind == "J" then                                        -- J oda kapıyıÇalan
    local s, r = liveOn(match), rooms[match]
    if s and f[3] ~= s.pid then
      send("H", match, f[3], s.pid, me(), Str(count(r, f[3])), Str(r.max), r.closed and "1" or "0",
        r.seen[f[3]] and "1" or "0", r.public and "1" or "0", r.mode or "", r.code or "")
    end
  elseif kind == "H" then                                    -- H oda kime kimden ad kişi enÇok kapalı tanıdık açık mod kod
    for _, s in pairs(streams) do
      if s.match == match and s.joined and not s.started and f[3] == s.pid then
        local r = rooms[match]
        r.max, r.closed, r.public, r.mode = tonumber(f[7]) or r.max, f[8] == "1", f[10] == "1", f[11]
        if f[12] and f[12] ~= "" then r.code = f[12] end
        s.heard[f[4]] = f[5]
        -- dolu oda kimseyi almaz; başlamış oda (9001) yalnız daha önce içinde olanı geri alır
        if (tonumber(f[6]) or 0) >= r.max or (r.closed and f[9] ~= "1") then s.refused = true end
      end
    end
  elseif kind == "E" then                                    -- E oda giren ad (yeniden bağlanan da yollar)
    for _, s in pairs(streams) do
      if s.match == match and s.joined and f[3] ~= s.pid then
        if s.started then
          local r = rooms[match]
          r.members[f[3]], r.seen[f[3]] = f[4], true
          presence(s, { person(f[3], f[4]) }, {})            -- yeniden bağlanan aynı kimlikle yine "katıldı" gelir
        else
          s.heard[f[3]] = f[4]
        end
      end
    end
  elseif kind == "L" then
    for _, s in pairs(streams) do
      if s.match == match and s.joined and f[3] ~= s.pid then
        local r = rooms[match]
        if s.started and r.members[f[3]] then
          local name = r.members[f[3]]
          r.members[f[3]] = nil
          presence(s, {}, { person(f[3], name) })
        elseif not s.started then
          s.heard[f[3]] = nil
        end
      end
    end
  elseif kind == "X" then
    if rooms[match] then rooms[match].closed = true end
  elseif kind == "D" then                                    -- D oda gönderen op hızlı tür gövde
    local s = liveOn(match)
    if not s or missed or not f[7] or not tonumber(f[4]) then return end   -- eksik alanlı (bozuk) satır oyuna verilmez
    local own = f[3] == s.pid
    if own and f[5] == "1" then return end                   -- yakın masanın hızlı şeridi yankılanmaz
    if not own and flag("net-loss") and host.rand_value() < 0.3 then return end
    local data = { raw = f[7] }                              -- metin gövde base64 sarılı gelir
    if f[6] == "t" then local ok, t = pcall(Json.decode, b64dec(f[7])); data = ok and t or {} end
    system(s, tonumber(f[4]), data)
  elseif kind == "Q" then                                    -- Q soru mod enÇok yakın: açık odam uyuyorsa cevapla
    for m, r in pairs(rooms) do
      if liveOn(m) and r.public and not r.closed and count(r) < r.max and r.mode == f[3] and Str(r.max) == f[4]
        and (r.near and "1" or "0") == f[5] then send("A", f[2], m) end
    end
  elseif kind == "P" then                                    -- P soru oda kod: oda kimliği ya da yakın masa kodu
    for m, r in pairs(rooms) do
      if liveOn(m) and ((f[3] ~= "" and m == f[3]) or (f[4] ~= "" and r.near and r.code == f[4])) then send("A", f[2], m) end
    end
  elseif kind == "A" then
    if waiting[f[2]] then waiting[f[2]][f[3]] = true end
  elseif kind == "C" then                                    -- C oda gönderen ad kimlik zaman sakla içerik
    local ok, content = pcall(Json.decode, b64dec(f[8] or ""))
    content = ok and type(content) == "table" and content or {}
    if f[7] == "1" then
      chatLog[match] = chatLog[match] or {}
      table.insert(chatLog[match], { message_id = f[5], sender_id = f[3], content = content, create_time = f[6], update_time = f[6] })
    end
    if missed then return end
    for _, s in pairs(streams) do
      if s.chat == match and s.started then
        s.e:emit("data", { op_code = 100, data = { message_id = f[5], channel_id = "ch:" .. s.chat, sender_id = f[3],
          username = f[4], content = content, create_time = f[6] } })
      end
    end
  end
end

ingest(host.net_poll(), true)                                -- açılış: dosyadaki eski sohbet kayıtları geçmiştir

local function reconnect()                                   -- gizlenmeden dönüş: akışlar kendiliğinden yeniden bağlanır
  if netOpen then ingest(host.net_poll(), true) end          -- arada gelenler kaçırıldı
  for _, s in pairs(streams) do
    if s.started and s.match then
      system(s, 97, { event = "reconnecting" })
      send("E", s.match, s.pid, me())
      system(s, 98, { event = "reconnected", attempt = 1 })
    elseif s.started and s.chat then
      s.e:emit("stream.started", chatStarted(s))             -- sohbet odasına yeniden katılındı
    end
  end
end

function __quit()                                            -- pencere kapanıyor: odalardan bilerek ayrılma
  for _, s in pairs(streams) do leave(s) end
end

-- ------------------------------------------------------------------ SDK'nın oyuna görünen yüzü
local Ads = {
  show = function(opts, cb)
    cb = cb or function() end
    if type(opts) ~= "table" or type(opts.adKey) ~= "string" or opts.adKey == "" then return cb(false, { error = "adKey required" }) end
    call("showAd", { adKey = opts.adKey, placement = opts.placement or "rewarded" }, cb)
  end,
}
local Storage = {
  set = function(k, v, cb) call("saveData", { key = k, value = tostring(v) }, cb) end,
  get = function(k, cb) call("loadData", { key = k }, function(ok, d) cb(ok, d and d.value) end) end,   -- cb'siz get cevapta oyunu kapatır
  remove = function(k, cb) call("removeData", { key = k }, cb) end,
}
local User = {
  info = function(cb) call("getUserInfo", {}, cb) end,
  getLanguage = function(cb) call("getLanguage", {}, cb) end,
  getId = function(cb) call("getId", {}, cb) end,
}
User.getUserInfo = User.info
local Leaderboard = {
  submit = function(score, cb) call("leaderboardSubmit", { score = score }, cb) end,
  top = function(n, cb) call("leaderboardTop", { limit = n or 10 }, cb) end,
  create = function(o, cb) call("createLeaderboard", o, cb) end,
  get = function(o, cb) call("getLeaderboard", o, cb) end,
  update = function(o, cb) call("updateLeaderboard", o, cb) end,
}
local Analytics = { report = function(event, props, cb) call("analytics", { event = event, props = props or {} }, cb) end }
Analytics.reportEvent = Analytics.report
local Haptics = {}
for _, style in ipairs({ "light", "medium", "heavy" }) do Haptics[style] = function() call("haptics", { style = style }) end end
Haptics.vibrate = Haptics.light
local Purchase = {
  pay = function(o, cb) call("startPurchase", type(o) == "table" and o or type(o) == "string" and { code = o } or { amount = o }, cb) end,
}
Purchase.startPurchase = Purchase.pay
local Share = { text = function(s, cb) call("share", { text = s }, cb) end }
local Net = {
  get = function(url, cb) call("netRequest", { method = "GET", url = url }, cb) end,
  post = function(url, body, cb) call("netRequest", { method = "POST", url = url, body = Json.encode(body or {}) }, cb) end,
}
local App = {
  getParams = function(key, cb) call("getParams", { key = key }, cb) end,
  getEnv = function(key, cb) call("getEnv", { key = key }, cb) end,
  openMiniApp = function(o, cb) call("openMiniApp", o, cb) end,
  searchMiniapps = function(q, cb) call("searchMiniapps", type(q) == "table" and q or { query = q }, cb) end,
  reportMiniApp = function(o, cb) call("reportMiniApp", o, cb) end,
  close = function() call("close") end,
  sendToBackground = function() call("sendToBackground") end,
  showMenu = function() call("showMenu") end,
  getFavorites = function(cb) call("getFavorites", {}, cb) end,
  addFavorite = function(id, cb) call("addFavorite", { game_id = id }, cb) end,
  removeFavorite = function(id, cb) call("removeFavorite", { game_id = id }, cb) end,
  getMiniapps = function(o, cb) call("get-miniapps", o, cb) end,
  getCategories = function(cb) call("get-categories", {}, cb) end,
  getDownloadedMiniApps = function(cb) call("getDownloadedMiniApps", {}, cb) end,
  hasInternetConnection = function(cb) call("hasInternetConnection", {}, cb) end,
}
local Device = {
  capturePhoto = function(cb) call("capturePhoto", {}, cb) end,
  pickImage = function(cb) call("pickImage", {}, cb) end,
  requestLocation = function(cb) call("requestLocation", {}, cb) end,
}
local Multiplayer = {
  createRoom = function(o, cb) call("createRoom", o, cb) end,
  joinRoom = function(o, cb) call("joinRoom", o, cb) end,
  quickMatch = function(o, cb) call("quickMatch", o, cb) end,
  listenData = function(p) return listen(p and p.stream, p and p.options) end,
  connectGame = function(stream, o) return listen(stream, o) end,
  sendData = function(p, cb) call("sendData", { stream = p.stream, payload = p.data or p.payload }, cb) end,
  stopStream = function(stream) call("stopStream", { stream = stream }) end,
}
local Sensors = {
  getGyroscope = function(o) return listen("gyroscope", o) end,
  getAccelerometer = function(o) return listen("accelerometer", o) end,
}
local Chat = {
  joinRoomChat = function(roomName, persistence, hidden)
    local e = listen("room-chat", { room_name = roomName or "", persistence = persistence ~= false, hidden = hidden == true })
    local h = emitter()
    local on, off = h.on, h.off
    h.roomName, h.stream = roomName or "", e
    e:on("stream.started", function(p) if type(p) == "table" and p.channel_id then h.channelId = p.channel_id end end)
    e:on("data", function(p)
      if type(p) ~= "table" or p.data == nil then return end
      if p.op_code == 100 then h:emit("message", p.data) elseif p.op_code == 101 then h:emit("presence", p.data) end
    end)
    function h:on(evt, fn)
      if type(self) ~= "table" then Log.warn("[mock] tutamaç nokta ile çağrıldı: dinleyici kaydolmadı (':' kullan)"); return end
      if evt == "message" or evt == "presence" then return on(h, evt, fn) end
      return e:on(evt, fn)
    end
    function h:off(evt, fn) if evt == "message" or evt == "presence" then off(h, evt, fn) else e:off(evt, fn) end end
    local function connected(cb)
      if h.channelId then return true end
      if cb then cb(false, { error = "Room chat not connected yet" }) end
    end
    function h:send(content, cb)
      if connected(cb) then call("sendRoomMessage", { channel_id = h.channelId, content = content }, cb) end
    end
    function h:getHistory(o, cb)
      o = o or {}
      if connected(cb) then call("getRoomMessages", { channel_id = h.channelId, limit = o.limit or 50, cursor = o.cursor, forward = o.forward or false }, cb) end
    end
    function h:leave() e:stop("user_left") end
    return h
  end,
  openMatchChat = function(o, cb) call("openMatchChat", o, cb) end,
}

local function readSafe()
  local s = host.safe_area()
  return { top = s.top, bottom = s.bottom, left = s.left, right = s.right }
end
Game.info = { safeArea = readSafe() }
function App.getSafeAreaInsets(cb)
  local sa = Game.info.safeArea
  if cb then cb(true, sa) end
  return sa
end
App.getSafeArea = App.getSafeAreaInsets
local function setSafe(sa)
  Game.info.safeArea = sa
  Events.emit("safeArea", sa)
  Events.emit("safeAreaChanged", sa)
end
function Game.ready() Events.emit("ready"); call("analytics", { event = "game_ready", props = {} }) end
function Game.over(score) Events.emit("over", score); call("analytics", { event = "game_over", props = { score = score } }) end
function Game.level(n) call("analytics", { event = "level_start", props = { level = n } }) end

local sdk = {
  Log = Log, Str = Str, Rand = Rand, Json = Json, Events = Events, Timer = Timer, Game = Game, Wait = Wait, Async = Async,
  Touch = Touch, Host = Host, Ads = Ads, Storage = Storage, User = User, Leaderboard = Leaderboard, Analytics = Analytics,
  Haptics = Haptics, Purchase = Purchase, Share = Share, Net = Net, App = App, Device = Device, Multiplayer = Multiplayer,
  Sensors = Sensors, Chat = Chat, SDK = { version = 2 },
  Clock = { now = function() return now end, delta = function() return delta end, frame = function() return frame end },
  Input = {                                       -- eski arayüz; yeni kodda Touch
    TapDown = function() return host.tap_down() end,
    TapUp = function() return host.tap_up() end,
    TapPos = function() return host.tap_x() end,
    TapPosY = function() return host.tap_y() end,
  },
}

-- ------------------------------------------------------------------ Godot köprüsü
-- Yönlendirme player'daki gibidir: get_X bir ÖZELLİK okur, set_X bir özellik yazar (tek değer), new() düğüm üretir,
-- geri kalan her ad metot çağrısıdır. Player'ın sessizce nil döndüğü yerde (olmayan sınıf ya da üye, kapalı üye,
-- geçersiz tutamaç) çalıştırıcı hata verir: hatayı telefona gitmeden görürsün.
local function bad(r) return type(r) == "table" and rawget(r, "__err") end
local Godot = setmetatable({}, {
  __index = function(root, cls)
    local c = setmetatable({}, {
      __index = function(t, member)
        local f
        if member:sub(1, 4) == "get_" then
          local prop = member:sub(5)
          f = function(h) local r = host.gget(cls, prop, h); if bad(r) then error(r.__err, 2) end; return r end
        elseif member:sub(1, 4) == "set_" then
          local prop = member:sub(5)
          f = function(h, v) local r = host.gset(cls, prop, h, v); if bad(r) then error(r.__err, 2) end end
        elseif member == "new" then
          f = function() local r = host.gnew(cls); if bad(r) then error(r.__err, 2) end; return r end
        else
          f = function(h, ...) local r = host.gcall(cls, member, h, { ... }); if bad(r) then error(r.__err, 2) end; return r end
        end
        rawset(t, member, f)
        return f
      end,
    })
    rawset(root, cls, c)
    return c
  end,
})
rawset(Godot, "child", function(h, path) local r = host.gchild(h, path); if bad(r) then error(r.__err, 2) end; return r end)
sdk.Godot = Godot

-- ------------------------------------------------------------------ davranış ortamı, süre bekçisi ve kare
-- Player'daki gibi: SDK adları ortak globallerdir; her davranışın kendi ortamı vardır, yazdığı globaller orada
-- kalır, bulamadığı adı ortak globallerde arar. Tanımsız bir ad telefonda nil'dir; burada da nil'dir ama adı bir
-- kez uyarı olarak yazılır (çoğu zaman yazım hatasıdır).
for k, v in pairs(sdk) do _G[k] = v end
_G.print = function(...)
  if select("#", ...) > 3 then
    host.dev_warn("print en çok 3 argüman alır: telefonda bu satır HİÇ yazılmaz. Log.info kullan")
    return
  end
  Log.info(...)
end
local LIFE = { Awake = 1, Start = 1, Update = 1, OnDestroy = 1 }
local ABSENT = { require = 1, load = 1, loadstring = 1, dofile = 1, loadfile = 1, os = 1, io = 1, debug = 1, package = 1,
  collectgarbage = 1, utf8 = 1 }
local warned = {}
setmetatable(_G, {
  __index = function(_, k)
    if type(k) == "string" and not LIFE[k] and not warned[k] then
      warned[k] = true
      host.dev_warn(ABSENT[k] and ("'" .. k .. "' oyun ortamında yok (telefonda nil)")
        or ("tanımsız global okundu: " .. k .. " (telefonda nil)"))
    end
  end,
})

function __new_env(refs, node)                   -- her davranışa ayrı ortam; refs adı -> düğüm tutamacı (tam sayı)
  setmetatable(refs, { __index = function(_, k)
    host.dev_warn("refs." .. tostring(k) .. " sahnede tanımlı değil (telefonda nil)")
  end })
  return setmetatable({ self = node, refs = refs }, { __index = _G })
end

-- Süre bekçisi: Start, Update ve OnDestroy tek çağrıda 0,5 saniyeyi aşarsa player oyunu kapatır. Player'daki gibi
-- kanca her Lua işlev çağrısında ve 10000 komutta bir saate bakar (bunun bedeli telefonda da ödenir).
function __wd_arm(fn)
  if type(fn) ~= "function" or not sethook then return fn end
  return function(...)
    local deadline = host.ticks() + 500000
    sethook(function()
      if host.ticks() > deadline then sethook(); error("frame budget exceeded", 0) end
    end, "c", 10000)
    local r = pack(pcall(fn, ...))
    sethook()
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2, r.n)
  end
end

local scheduled = {}                             -- --hide=T:süre  ve  --safe-at=T:üst,alt[,sol,sağ]
do
  local t, d = (flagv("hide") or ""):match("^([%d.]+):([%d.]+)$")
  if t then scheduled[#scheduled + 1] = { at = tonumber(t), fn = function() hide(tonumber(d)) end } end
  local st, list = (flagv("safe-at") or ""):match("^([%d.]+):(.+)$")
  if st then
    local v = {}
    for n in list:gmatch("[%d.]+") do v[#v + 1] = tonumber(n) end
    scheduled[#scheduled + 1] = { at = tonumber(st), fn = function() setSafe({ top = v[1] or 0, bottom = v[2] or 0, left = v[3] or 0, right = v[4] or 0 }) end }
  end
end

-- Çalıştırıcı her karede çağırır. Dönen değer davranışların Update'ine verilecek dt'dir; oyun gizliyken false.
function __tick(dt)
  now = now + dt
  for i = #scheduled, 1, -1 do
    if now >= scheduled[i].at then local fn = table.remove(scheduled, i).fn; fn() end
  end
  if hideAsked then
    local starting = not hiddenUntil
    hiddenUntil, hideAsked = math.max(hiddenUntil or 0, now + hideAsked), nil
    if starting then                                     -- gizlenme başlıyor: reklam, onay penceresi, arka plan
      hiddenFor = 0
      local t = endFinger()                              -- basılı parmak bırakılır
      if t then ignoreFinger = true; Events.emit("touchend", t) end
      Events.emit("visibility", { visible = false })     -- telefonda gizlenirken mi dönüşte mi geldiği ölçülmedi
      return false
    end
  end
  if hiddenUntil then                                    -- gizliyken Update çalışmaz, cevaplar bekler, saat işler
    hiddenFor = hiddenFor + dt
    if now < hiddenUntil then return false end
    hiddenUntil, dt = nil, hiddenFor                     -- dönüşte ilk dt büyük gelir
    Events.emit("visibility", { visible = true })
    reconnect()
    local fns = afterHide
    afterHide = {}
    for i = 1, #fns do fns[i]() end
  end
  delta, frame = dt, frame + 1
  if netOpen then ingest(host.net_poll()) end
  local due = {}
  for i = #replies, 1, -1 do
    if now >= replies[i].at then table.insert(due, 1, table.remove(replies, i)) end
  end
  for i = 1, #due do                                     -- host cevabının geri çağrısındaki hata oyunu KAPATIR
    local ok, err = pcall(due[i].cb, due[i].ok, due[i].data)
    if not ok then host.lua_error("host cevabının geri çağrısında hata: " .. tostring(err)) end
  end
  readTouches()
  for i = #timers, 1, -1 do
    local t = timers[i]
    if t and now >= t.at then
      if t.every then t.at = now + t.every else table.remove(timers, i) end
      local ok, err = pcall(t.fn)
      if not ok then Log.error("Timer: " .. tostring(err)) end
    end
  end
  for i = #tasks, 1, -1 do
    local task = tasks[i]
    if coroutine.status(task.co) == "dead" then
      table.remove(tasks, i)
    elseif now >= task.wake then
      if not resume(task) then table.remove(tasks, i) end
    end
  end
  return dt
end
