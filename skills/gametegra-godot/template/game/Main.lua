-- Şablon davranış: player'ın kurallarıyla çalışan en küçük iskelet. Oyun değildir; kalıpları gösterir:
--  * yerleşim telefonun piksel yüzeyinden hesaplanır (player ölçeklemez); güvenli alan olayla yenilenir
--  * dokunma tek yerde, Touch olaylarıyla okunur (sürükleme dahil)
--  * kayıt okunmadan yazılmaz (references/offline.md); sayı ekrana Str ile yazılır
local N3, C, CI, L = Godot.Node3D, Godot.Control, Godot.CanvasItem, Godot.Label

local durum = "menu"                 -- menu | oyun | bitti
local px, pz, vx, vz, hx, hz = 0, 0, 0, 0, 0, 0
local skor, enIyi, sure = 0, 0, 0
local kayitOkundu = false
local vw, vh, olcek = 0, 0, 1
local yazilan = {}

local function yaz(dugum, anahtar, metin)          -- aynı metni yeniden yazma: her çağrı köprüden geçer
  if yazilan[anahtar] ~= metin then yazilan[anahtar] = metin; L.set_text(dugum, metin) end
end

local function dp(v) return v * math.min(vw, vh) / 400 / olcek end   -- dp → tasarım birimi (yaklaşık)

local function yerlesim()
  local b = C.get_size(refs.probe)
  if not b or b.x <= 0 then return end
  vw, vh = b.x, b.y
  olcek = math.min(vw, vh) / 720                   -- kısa kenar 720 tasarım birimi
  C.set_scale(refs.root, { x = olcek, y = olcek })
  C.set_size(refs.root, { x = vw / olcek, y = vh / olcek })
  -- skor çentiğin ve platformun menü düğmesinin altında durur (sağ üstte 110 dp × safeArea.top + 74 dp boş kalır)
  C.set_position(refs.score, { x = vw / olcek / 2 - 300, y = dp(Game.info.safeArea.top + 74) + 20 })
end

local function menuYazisi(baslik)
  yaz(refs.info, "bilgi", baslik .. "\nEN İYİ " .. Str(enIyi))
end

local function kaydet()
  if kayitOkundu then Storage.set("enIyi", Str(enIyi)) end   -- okunmadan yazarsan sunucudaki kaydı silersin
end

local function oku(deneme)
  Storage.get("enIyi", function(ok, v)
    if not ok then                                             -- okunamadı (internet yok): yazma, yeniden dene
      Timer.after(math.min(30, 3 * deneme), function() oku(deneme + 1) end)
      return
    end
    enIyi = math.max(enIyi, tonumber(v) or 0)                  -- bu oturumda kazanılanı ezme
    kayitOkundu = true
    kaydet()
    if durum ~= "oyun" then menuYazisi(durum == "menu" and "BAŞLAMAK İÇİN DOKUN" or "BİTTİ! TEKRAR İÇİN DOKUN") end
  end)
end

local function hedef(t)                             -- ekran noktası (0..1, köken sol alt) → zemin
  hx, hz = (t.x - 0.5) * 16, (0.5 - t.y) * 16
end

local function basla()
  durum, sure, skor = "oyun", 0, 0
  CI.set_visible(refs.info, false)
  Game.level(1)
end

local function bitir()
  durum, sure = "bitti", 0
  local s = math.floor(skor)
  if s > enIyi then enIyi = s; kaydet() end
  Game.over(s)
  CI.set_visible(refs.info, true)
  menuYazisi("BİTTİ! TEKRAR İÇİN DOKUN")
end

function Start()
  yerlesim()
  Events.on("safeArea", yerlesim)                   -- dönme, akış kartı ↔ tam ekran
  Events.on("viewTypeChange", yerlesim)
  Timer.every(0.5, yerlesim)                        -- yüzeyin boyutu olaysız da değişebilir
  Events.on("touchstart", function(t)
    if durum == "oyun" then hedef(t) elseif sure > 0.4 then basla(); hedef(t) end
  end)
  Events.on("touchmove", function(t) if durum == "oyun" then hedef(t) end end)
  menuYazisi("BAŞLAMAK İÇİN DOKUN")
  oku(1)                                            -- menü kayıt cevabını beklemeden açılır
  Game.ready()
end

function Update(dt)
  dt = math.min(dt, 0.05)                           -- gizlenmeden dönüşte büyük dt gelebilir
  sure = sure + dt
  if durum ~= "oyun" then return end
  local w = 6                                       -- kritik sönümlü yay: yumuşak, aşmadan
  vx = vx + (w * w * (hx - px) - 2 * w * vx) * dt
  vz = vz + (w * w * (hz - pz) - 2 * w * vz) * dt
  px, pz = px + vx * dt, pz + vz * dt
  N3.set_position(refs.player, { x = px, y = 0.5, z = pz })
  N3.rotate_y(refs.player, dt)
  skor = skor + dt
  yaz(refs.score, "skor", Str(math.floor(skor)))
  if skor >= 10 then bitir() end
end
