# Player kuralları: Godot oyunu GameTegra'da nasıl çalışır

Uygulamanın içindeki native player'ın oyuna koyduğu kurallar. Masaüstünde her şey çalışır görünse de telefonda
geçerli olan bunlardır; bir çağrının player'da açık olup olmadığından emin değilsen buradan oku. Masaüstü
çalıştırıcısı ve Godot'un kendi tuzakları [godot.md](godot.md)'de, platform çağrıları [sdk.md](sdk.md)'dedir.

Sürüm: buradaki köprü kuralları uygulamanın Aralık 2026 player'ında (Godot 4.6.1, Lua 5.4), player masaüstünde
çalıştırılarak ölçüldü; telefonda ayrıca ölçülmedi. Player değiştikçe kurallar da değişir: kuşkuda kalırsan
küçük bir deneme oyunuyla telefonda ölç, tahmin etme.

## İçindekiler

1. [Model](#1-model)
2. [Proje düzeni](#2-proje-düzeni)
3. [Sahne ve davranış düğümü](#3-sahne-ve-davranış-düğümü)
4. [Lua dosyası: yaşam döngüsü ve kapanma kuralları](#4-lua-dosyası-yaşam-döngüsü-ve-kapanma-kuralları)
5. [Godot köprüsü](#5-godot-köprüsü)
6. [Ekran: ölçeksiz piksel yüzeyi](#6-ekran-ölçeksiz-piksel-yüzeyi)
7. [Dokunmayı sahneye çevirmek](#7-dokunmayı-sahneye-çevirmek)
8. [Güvenli alan, dp, menü düğmesi](#8-güvenli-alan-dp-menü-düğmesi)
9. [miniapp.yaml](#9-miniappyaml)
10. [Paket](#10-paket)
11. [Sık hatalar](#11-sık-hatalar)

## 1. Model

- Player, oyunun `.pck` dosyasını yükler ve giriş sahnesini açar. Motor **Godot 4.6.1**'dir; paketi başka
  sürümle üretme.
- **Oyunun mantığı Lua 5.4'tür, GDScript değil.** Sahnedeki bir davranış düğümü (LuaBehaviour) bir Lua dosyasını
  çalıştırır; Lua sahnedeki düğümleri `Godot.*` köprüsüyle sürer, platformu SDK ile kullanır. Pakette `.gd` ya
  da `.gdc` olmaz: player çalıştırmaz, paketleme betiği de reddeder.
- Player oyunun sahnesini kendi sahnesinin içine koyar: oyun ağaca, pencereye, dosyaya, ağa doğrudan erişemez
  (5. bölüm). Sinyal yoktur; çalışma anında dosyadan kaynak yüklenmez. Görünen her şey sahnede hazır durur,
  Lua gösterir, gizler, taşır, yazar.
- **Köprü telefonda hata vermez.** Kapalı bir sınıf, yanlış yazılmış bir ad, boş bir tutamaç `nil` döner ya da
  hiçbir şey yapmaz; oyun yanlış değerle sürer. Masaüstü çalıştırıcısı bunları hata olarak durdurur: oradaki
  her hatayı ve `[DEV]` uyarısını telefonda sessizce bozulacak bir yer olarak oku ([godot.md](godot.md)).

## 2. Proje düzeni

`scripts/new_game.sh <klasör> "Görünen Ad"` şunu kurar:

| Yol | Ne | Pakete girer mi |
| --- | --- | --- |
| `game/` | Oyunun **bütün** dosyaları: `main.tscn`, `*.lua`, `textures/`, `sounds/`, `fonts/`, modeller | evet |
| `kernel/lua_behaviour.gd` | Davranış düğümünün editördeki kalıbı (`lua_path`, `refs`). Değiştirme, silme | hayır |
| `dev/` | Masaüstü çalıştırıcısı ve SDK taklidi ([godot.md](godot.md)) | hayır |
| `tools/` | `build.sh` (paket), `pck_list.py`, `fix_imports.py`, `scenelib.py`, `assetlib.py` | hayır |
| `addons/lua-gdextension` | Masaüstünde Lua'yı çalıştıran eklenti | hayır |
| `export_presets.cfg` | `Android` ve `iOS` ön ayarları. Adlarını ve `include_filter="*.lua"` satırını değiştirme | — |
| `miniapp.yaml` | Paketin bildirimi (9. bölüm) | evet |

- Player giriş sahnesini `res://game/<entry>` olarak çözer ve bir önceki oyunun dosyalarını yalnız `res://game/`
  altından temizler: `game/` dışına koyduğun dosya ya yüklenmez ya da başka oyunla çakışır.
- `include_filter="*.lua"` olmazsa Lua dosyaları pakete girmez ve oyun boş açılır (`build.sh` bunu yakalar).
- Paketteki `project.godot` ayarları player'da **uygulanmaz** (ekran boyutu, stretch, girdi eşlemeleri, autoload,
  fizik katman adları). Oyun bunlara dayanmasın.

## 3. Sahne ve davranış düğümü

```
[ext_resource type="Script" path="res://kernel/lua_behaviour.gd" id="1_lb"]
...
[node name="Main" type="Node" parent="."]
script = ExtResource("1_lb")
lua_path = "res://game/Main.lua"
refs = {
"skor": NodePath("../UI/Root/Skor"),
"oyuncu": NodePath("../Dunya/Oyuncu")
}
```

- `refs`'teki her düğüm Lua'da `refs.skor` gibi bir **tutamaçtır** (5. bölüm). NodePath davranış düğümüne
  **göredir**; `self` davranış düğümünün kendi tutamacıdır.
- Yanlış yol telefonda yalnız bir hata satırı basar ve tutamaç boş kalır: o tutamaçla yapılan çağrılar
  **sessizce yok sayılır**. `refs`'te olmayan bir ad (`refs.yok`) `nil`'dir. "Yazı değişmiyor, hata da yok"
  görürsen önce `refs` yollarına ve adlarına bak. Çalıştırıcı ikisini de açılışta yazar.
- Sık dokunduğun her düğümü `refs`'e koy; kalanını `Start`'ta bir kez `Godot.child(tutamaç, "Yol/Alt")` ile al
  ve sakla. Her karede arama yapma.
- **Tek davranış yeter.** İkinci bir davranış düğümü yalnız gerçekten ayrı bir katman için eklenir (ör. ağ
  katmanı). Davranışlar aynı Lua makinesini ve aynı SDK'yı paylaşır ama her dosyanın **kendi ortamı** vardır:
  birinin `local`'leri ve yazdığı globaller ötekinde görünmez. Aralarında `Events.emit` / `Events.on` ile
  konuşurlar.
- **Yükleme sırası.** Her davranışın dosyası, düğümü sahneye girdiği anda yüklenir ve `Start`'ı hemen ardından
  çağrılır; sıra Godot'un hazır olma sırasıdır (çocuklar ebeveynden önce, kardeşler ağaçtaki sırayla). Yani ilk
  davranışın `Start`'ı çalışırken sonraki davranışın dosyası **henüz yüklenmemiştir**: `Start`'ta yaydığın olayı
  sonraki davranış duymaz. Başka davranışa ilk durumu `Start`'ta değil ilk `Update`'te ya da `Timer.after(0, …)`
  ile bildir; dinleyen taraf da ilk durumu kendisi sorabilsin. `Update` her karede ağaç sırasıyla çağrılır.

## 4. Lua dosyası: yaşam döngüsü ve kapanma kuralları

```lua
local skor = 0
function Start()                     -- bir kez, sahne açılınca
  Events.on("touchstart", function(t) skor = skor + 1; Godot.Label.set_text(refs.skor, Str(skor)) end)
  Game.ready()
end
function Update(dt)                  -- her kare
  dt = math.min(dt, 0.05)            -- gizlenmeden dönüşte büyük dt gelir
end
function OnDestroy() end             -- oyun kapanırken
```

- Player yalnız `Start`, `Update(dt)` ve `OnDestroy` çağırır. **`Awake` çağrılmaz**: kurulumu `Start`'a koy.
- **Açık olanlar:** `string`, `table`, `math`, `coroutine`; `pcall`, `xpcall`, `error`, `assert`, `pairs`,
  `ipairs`, `next`, `select`, `type`, `tostring`, `tonumber`, `setmetatable`, `getmetatable`, `rawget`,
  `rawset`, `rawequal`, `rawlen`, `print`.
- **Yok (hepsi `nil`):** `require`, `load`, `loadstring`, `dofile`, `loadfile`, `os`, `io`, `debug`, `package`,
  `collectgarbage`, **`utf8`**. Bir dosya başka dosyayı içeri alamaz: ortak kodu dosyaya kopyala ya da ayrı bir
  davranış yap. `utf8` olmadığı için Türkçe metinde `#s` ve `s:sub` **bayt** sayar: harf harf işlemen gerekiyorsa
  `s:gmatch("[\0-\x7F\xC2-\xF4][\x80-\xBF]*")` ile gez; büyük / küçük harfi (`İ`, `ı`, `Ş`…) kendi tablonla çevir.
- **Tanımsız ad hata değildir.** Yanlış yazılmış bir global (`Stroage`, `skorr`) `nil`'dir; hata ancak onu
  çağırınca ya da üstünde işlem yapınca gelir. Durumu `local` tut, adları bir kez yaz.
- **`print` en çok 3 argüman alır**; daha fazlasında telefonda hiçbir şey yazılmaz. Günlük için `Log.info(...)`
  kullan (istediğin kadar argüman).
- **Oyunu kapatan durumlar:** dosya yüklenirken (üst düzeyde) ya da `Start` / `Update` / `OnDestroy` içinde
  yakalanmamış hata; bu üçünden birinin tek çağrısının **0,5 saniyeyi** aşması; bir host cevabının geri
  çağrısındaki hata (`Storage.get`, `Leaderboard.top`, `Ads.show`, `Net.get`…). Kapanırken `OnDestroy` yine
  çağrılır.
- **Yalnız günlüğe yazılanlar:** `Events.on` dinleyicisindeki, `Timer`'daki, `Game.run` gövdesindeki ve akış
  dinleyicisindeki hata. Oyun sürer ama o iş yarım kalır: sessizce çalışmayan bir özellikte günlüğe bak.
- **Hata satırı bir fazladır.** Telefonun günlüğündeki `[string "res://game/Main.lua"]:50:` dosyanın **49.**
  satırıdır (player dosyanın başına bir satır ekler). Çalıştırıcı gerçek satırı yazar.
- 0,5 sn bekçisi yalnız `Start` / `Update` / `OnDestroy`'u izler. Dokunma dinleyicisinde ya da zamanlayıcıda
  sonsuz döngü telefonu **dondurur**. Ağır işi (bölüm üretimi, yol bulma, çözücü) karelere böl:
  `Game.run(function() for i = 1, n do adim(i); if i % 50 == 0 then Wait(0) end end end)`.
- Lua adlarında Türkçe harf olmaz (`local başla` sözdizimi hatasıdır); metinlerde olur. Yerel değişkene
  `pairs`, `next`, `type` gibi ad verme.
- Sayıyı ekrana `Str(n)` ile yaz: `tostring(2.0)` "2.0" yazar.

## 5. Godot köprüsü

```lua
Godot.Label.set_text(h, "Skor")                              -- set_<özellik>(tutamaç, değer)
Godot.CanvasItem.set_visible(h, false)
Godot.Node3D.set_position(h, { x = 0, y = 1, z = -3 })       -- vektör ve renk tablodur
Godot.CanvasItem.set_modulate(h, { r = 1, g = 0.8, b = 0.2, a = 1 })
local p = Godot.Node2D.get_position(h)                       -- get_<özellik>(tutamaç) → { x, y }
Godot.Node3D.rotate_y(h, 0.02)                               -- get_ / set_ ile başlamayan ad metot çağrısıdır
Godot.AnimationPlayer.play(h, "kos")
Godot.AudioStreamPlayer.play(h)
Godot.Node.set(h, "theme_override_colors/font_color", { r = 1, g = 0.9, b = 0.3 })   -- adında / olan özellik
local alt = Godot.child(h, "Govde/Kol")                      -- alt düğümün tutamacı; yoksa nil
```

### Tutamaç

- `self`, `refs.x`, `Godot.child(...)` ve `new()` düğümün kendisini değil bir **tam sayı** verir: player'ın o
  düğüme verdiği numara. Aynı düğüm hep aynı numaradır (karşılaştırılır, tablo anahtarı olur) ama üstünde alan
  ya da metot yoktur. Her iş `Godot.<Sınıf>.<üye>(tutamaç, …)` biçiminde yazılır.
- Tutamaç yalnız **oyunun kendi sahnesindeki** düğümler için geçerlidir. `Godot.child(h, "../..")` gibi sahnenin
  dışına çıkan yol bir numara verse de o numarayla yapılan her çağrı reddedilir.
- `Godot.child` olmayan yol için `nil` döner; `queue_free` edilmiş düğümün tutamacıyla yapılan çağrı `nil` döner.
- **Sınıf adı yalnız bir kapıdır**: düğümün kendi sınıfı ya da atası olan, açık bir sınıf adı yaz. Label için
  `Godot.Label`, `Godot.Control`, `Godot.CanvasItem`, `Godot.Node` aynı işi görür. Yanlış yazılmış (`Godot.Lable`)
  ya da kapalı sınıf adı telefonda sessizce `nil` döner.

### `get_` ve `set_` yalnız özelliktir

- `get_X(h)` düğümün **`X` özelliğini** okur; `set_X(h, v)` **`X` özelliğine tek değer** yazar. İkisi de metot
  **çağırmaz**. Godot'ta adı `get_` / `set_` ile başlayan metotlara bu yüzden ulaşılamaz; telefonda `nil` döner:
  `get_child_count`, `get_children`, `get_parent`, `get_node`, `get_index`, `get_path`, `get_class`, `get_rect`,
  `get_global_rect`, `get_minimum_size`, `get_line_count`, `get_point_count`, `get_animation_list`,
  `get_collision_point`, `get_collider`, `get_overlapping_bodies`; `set_meta` / `get_meta`, `set_deferred`,
  `set_cell` gibi birden çok argüman alan `set_`'ler de çalışmaz.
- Bir adın özellik olup olmadığını Godot'un sınıf belgesindeki **Properties** tablosundan anla. Sık kullanılanlar:
  `position`, `global_position`, `rotation`, `rotation_degrees`, `scale`, `size`, `pivot_offset`, `visible`,
  `modulate`, `self_modulate`, `z_index`, `text`, `color`, `value`, `frame`, `frame_coords`, `flip_h`,
  `velocity`, `quaternion`, `global_transform`, `name`.
- Adında `/` olan özellikler için genel yol: `Godot.Node.set(h, "ad", değer)` ve `Godot.Node.get(h, "ad")`.
  Yazı rengi ve boyutu böyle değişir: `"theme_override_colors/font_color"`, `"theme_override_font_sizes/font_size"`;
  düğüme kendi verini `"metadata/anahtar"` ile iliştirirsin.
- `get_` / `set_` ile başlamayan her ad **metot çağrısıdır**: `show`, `hide`, `is_visible_in_tree`, `rotate_y`,
  `look_at`, `play`, `stop`, `is_playing`, `restart`, `add_point`, `clear_points`, `add_to_group`, `is_in_group`,
  `queue_free`, `move_and_slide`, `is_on_floor`, `is_colliding`, `has_overlapping_bodies`…
  Argüman sayısı tutmazsa çağrı sessizce düşer.
- Ağacı Lua'dan **gezemezsin** (çocuk sayısı, ebeveyn, sınıf adı okunmaz): neyin nerede olduğunu sahneyi kuran
  bilir. Havuzdaki düğümlere sahnede sıralı ad ver (`Mermi1`…`Mermi40`) ve `Start`'ta `Godot.child` ile topla.

### Değerler

| Lua'dan Godot'a (tablonun biçimine göre) | |
| --- | --- |
| `{ x, y }` | Vector2 |
| `{ x, y, z }` | Vector3 |
| `{ x, y, z, w }` | Quaternion |
| `{ r, g, b }` ya da `{ r, g, b, a }` | Color (`a` yazılmazsa 1) |
| `{ v1, v2, … }` (1'den başlayan dizi) | Array; elemanları da çevrilir |
| başka her tablo | Dictionary |

- **Vektörü adlı alanlarla yaz**: `{ x = 2, y = 3 }`. `{ 2, 3 }` bir dizidir, Vector2 **olmaz** ve atama sessizce
  düşer.
- Metin özelliğine sayı yazılabilir (`set_text(h, 5)` "5" yazar) ama `nil` yazma: ekranda `<null>` görünür.
  Boş olabilecek değeri `v or ""` ile yaz.
- Godot'tan Lua'ya: sayı, metin, mantıksal olduğu gibi; Vector2 / Vector3 / Quaternion / Color tablo; düğüm
  tutamaç; Array ve Dictionary tablo (iç içe çevrilir). Dönen tablo bir **kopyadır**: değiştirmek düğümü
  değiştirmez, geri yazman gerekir.
- **Düğüm olmayan nesne Lua'ya geçmez**: doku, malzeme, mesh, font, animasyon, çarpışma sonucu `nil` gelir.
  Lua bir kaynağı ne okuyabilir ne üretebilir ne de bir düğüme atayabilir.
- Rect2, Transform2D / Transform3D, Basis, Vector2i / Vector3i, NodePath ve paketli diziler Lua'ya **açılamayan
  bir değer** olarak gelir: içi okunmaz (`.x`, `#` hata verir) ama aynı türden bir özelliğe olduğu gibi geri
  yazılabilir (`set_global_transform(b, get_global_transform(a))` bir düğümü ötekinin yerine koyar).
  İçini okuman gerekiyorsa bileşenlerini ayrı ayrı oku (`position`, `rotation`, `scale`, `size`).

### Düğüm üretmek

- `Godot.<Sınıf>.new()` yalnız **düğüm sınıfları** için çalışır (malzeme, mesh, doku üretilemez) ve yeni düğümü
  oyun sahnesinin **köküne** ekler. Düğüm taşınamaz: `add_child`, `remove_child`, `move_child`, `reparent`,
  `duplicate` tutamaçla çalışmaz.
- **`new()`'i dosyanın üst düzeyinde ya da `Start`'ta çağırma**: sahne o anda kurulmaktadır, düğüm ağaca
  giremez ve görünmez bir artık olarak kalır. İlk `Update`'te ya da `Timer.after(0, …)` içinde çağır.
- Doğrusu `new()`'e hiç gerek duymamaktır: mermi, düşman, parçacık, kart gibi çoğalan her şey için sahnede hazır
  bir **havuz** kur (gizli düğümler; dokusu, malzemesi, çocukları yerinde); Lua gösterir, taşır, gizler.
  Kökte çıplak bir Label ya da Sprite2D'nin dokusu, fontu, yeri olmaz.
- `queue_free` açıktır ama havuzda gerekmez.

### Kapalı olanlar

- **Kapalı sınıflar** (adlarıyla yapılan her çağrı `nil` döner): motor ve işletim sistemi (`OS`, `Engine`,
  `ProjectSettings`, `Performance`, `Time`, `ClassDB`), dosya ve kaynak (`FileAccess`, `DirAccess`, `ConfigFile`,
  `ResourceLoader`, `ResourceSaver`, `ZIPReader`, `PCKPacker`), ağ (`HTTPRequest`, `HTTPClient`, `WebSocketPeer`,
  `StreamPeerTCP`, `PacketPeerUDP`, `ENetConnection`, `MultiplayerAPI` ve türevleri), şifreleme (`Crypto`,
  `HashingContext`, `Marshalls`), betik (`Script`, `GDScript`, `Expression`, `GDExtension`), iş parçacığı (`Thread`,
  `Mutex`, `Semaphore`, `WorkerThreadPool`), sunucular (`DisplayServer`, `RenderingServer`, `PhysicsServer2D/3D`,
  `NavigationServer2D/3D`, `AudioServer`), girdi (`Input`, `InputMap`), ağaç ve pencere (`SceneTree`, `MainLoop`,
  `Window`, `Viewport`, `SubViewport`), `JavaScriptBridge`, adı `Editor` ile başlayan her sınıf ve eklenti
  sınıfları. **Tekil (singleton) ya da statik çağrı yoktur**: her çağrı oyun sahnesindeki bir düğümün tutamacını
  ister.
- **Kapalı üyeler:** `call`, `callv`, `call_deferred`, `propagate_call`, `connect`, `get_tree`, `get_viewport`,
  `get_window`, `get_script`, `set_script`, `free`, `reparent`, `replace_by`.
- Bunların yerine: zaman `Clock`, rastgelelik `Rand`, kayıt `Storage`, ağ `Net` / `Multiplayer`, dokunma
  `Touch`, ekran boyutu tam ekran bir Control'ün `get_size`'ı (6. bölüm), dil `User.getLanguage`.
- **Sinyal yok.** `pressed`, `timeout`, `animation_finished`, `body_entered` bağlanamaz. Düğmeyi dokunma
  konumuyla kendin ayır (7. bölüm); süreyi `Timer` ile say; animasyonun bittiğini süresinden ya da
  `is_playing`'den bil. `Tween` üretilemez (`create_tween` düğüm vermez): yumuşatmayı `Update`'te kendin hesapla.
- **Kaynak yüklenemez, atanamaz.** Doku, ses, malzeme, sahne değiştirmek için düğümü değiştir: hazır varyantları
  göster / gizle, `modulate` ile boya, `frame` ile kare seç, `AnimationPlayer` ile oynat.
- Her köprü çağrısının bedeli vardır; değişmeyen değeri yeniden gönderme ([performance.md](performance.md)).

### Fizik ve çarpışma

Çarpışma olayları sinyaldir, yani yoktur; sorgu sonuçlarının çoğu da `get_` metodudur ya da düğüm olmayan bir
nesnedir. Lua'ya ulaşanlar:

| Düğüm | Çalışan | Ulaşılamayan |
| --- | --- | --- |
| `CharacterBody2D/3D` | `velocity` özelliği, `move_and_slide()` (çarptı mı), `is_on_floor()`, `is_on_wall()` | `move_and_collide` sonucu, `get_slide_collision` |
| `RayCast2D/3D` | `is_colliding()` | `get_collision_point`, `get_collider`, `get_collision_normal` |
| `ShapeCast2D/3D` | `is_colliding()`, **`collision_result` özelliği**: her çarpışma için `{ collider = tutamaç, point, normal, … }` | `get_collider(i)`, `get_collision_count` |
| `Area2D/3D` | `has_overlapping_bodies()`, `has_overlapping_areas()` | `get_overlapping_bodies` (kimin girdiği) |

- "Neye, nerede çarptım" gerekiyorsa `ShapeCast`'in `collision_result`'ını oku; "bir şeye değiyor muyum" için
  `Area` ya da `RayCast` yeter.
- Çoğu oyunda en sağlamı çarpışmayı **Lua'da hesaplamaktır** (daire–daire, daire–AABB, ızgara hücresi): hızlıdır,
  belirlenimlidir, çok oyunculuda iki telefonda aynı sonucu verir.

## 6. Ekran: ölçeksiz piksel yüzeyi

Player oyunu telefonun **bütün yüzeyinde, piksel olarak ve ölçeksiz** gösterir (1080×2400 gibi; en-boy oranı
telefondan telefona değişir, tablet 3:4'e yaklaşır). Sahneyi 720×1280'e göre kurup bırakırsan telefonda sol
üst köşede küçük kalır. Kalıp: tam ekran bir Control yüzeyin boyutunu verir, arayüzün kökü Lua'dan ölçeklenir.

```
UI (CanvasLayer)
├─ Probe (Control, anchors_preset = 15)        -- yüzeyin boyutunu okumak için; içine zemin de konabilir
└─ Root  (Control, 720×1280)                   -- arayüzün kökü; çocukları kenarlara çapalı
```

```lua
local C = Godot.Control
local vw, vh, olcek = 0, 0, 1

local function yerlesim()
  local b = C.get_size(refs.probe)                       -- yüzey, piksel
  if not b or b.x <= 0 then return end
  vw, vh = b.x, b.y
  olcek = math.min(vw, vh) / 720                         -- kısa kenar 720 tasarım birimi
  C.set_scale(refs.root, { x = olcek, y = olcek })
  C.set_size(refs.root, { x = vw / olcek, y = vh / olcek })   -- kök yüzeyi tam kaplar; şerit kalmaz
end

function Start()
  yerlesim()
  Events.on("safeArea", yerlesim)                        -- dönme, akış kartı ↔ tam ekran
  Events.on("viewTypeChange", yerlesim)
  Timer.every(0.5, yerlesim)                             -- yüzey olaysız da değişebilir
end
```

- Kök yüzeyi tam kapladığı için çocukları **çapayla** yerleştir (üst orta, alt orta, köşe); sabit `y = 1100`
  yazarsan kısa telefonda taşar, uzun telefonda ortada kalır. Uzun (9:20) ve geniş (3:4) yüzeyin ikisinde de
  bak: `--size=1080x2400` ve `--size=1536x2048`.
- Zemin ve arka plan `Probe` gibi tam ekran bir düğümde durur; kenarda boş şerit görünmesin.
- 2B dünya: dünyayı da ölçeklenen bir düğümün altına koy ya da konumları `vw`, `vh`'den hesapla. 3B'de kamera
  yüzeye kendiliğinden uyar; dar ve geniş yüzeyde kadrajı ayrı ayrı denetle (dikeyde görüş açısı dikey
  kenara göre sabittir, yanlar kırpılır).
- **Yön** paketin bildirimindedir (9. bölüm). `auto` oyunda dönünce yüzeyin boyu değişir ve `safeArea` olayı
  gelir: `yerlesim()` yeniden çalışır; `vw > vh` ise yatay yerleşimi kur.
- **Yatay oyun dik yüzeyde.** `orientation: "landscape"` oyun, yüzey dikken (ör. akıştaki kartta) player
  tarafından çeyrek tur döndürülerek çizilir: oyun hep **yatay** bir yüzey görür, dokunma ve güvenli alan da
  döndürülmüş gelir. Oyunun bunun için bir şey yapması gerekmez; dönüş değiştiğinde `safeArea` olayı gelir ve
  `yerlesim()` yeniden çalışır.
- **Player'ın kamerası ve ışığı.** Player'ın kendi sahnesinde bir kamera ((0, 1, 6)'dan -Z'ye bakar, arka plan
  koyu gri) ve bir yön ışığı vardır; ışık oyunun 3B sahnesini de aydınlatır. Oyunun `Camera3D`'si kendiliğinden
  devreye **girmez**: sahnede `current = true` yaz, yoksa oyun player'ın kamerasından görünür. Lua'dan kamera
  değiştirmek için `Godot.Camera3D.make_current(h)`. Işığını ayarlarken player'ın ışığının da eklendiğini hesaba
  kat ([3d.md](3d.md)). Çalıştırıcının sahnesinde aynı kamera ve ışık vardır.

## 7. Dokunmayı sahneye çevirmek

Dokunma uzayı yüzeyin 0..1'idir, **köken sol alt** (y yukarı artar); Godot'un 2B uzayında köken sol üsttedir.
Çeviriyi tek yerde yap ([sdk.md](sdk.md) 6. bölüm parmak tablosunu anlatır):

```lua
local function tasarim(t)                    -- dokunma → Root'un tasarım birimi (köken sol üst)
  return t.x * vw / olcek, (1 - t.y) * vh / olcek
end

local function icinde(dugum, t)              -- dokunma bu Control'ün üstünde mi (düğme isabeti)
  local p, s = C.get_global_position(dugum), C.get_size(dugum)
  local x, y = t.x * vw, (1 - t.y) * vh
  return x >= p.x and x <= p.x + s.x * olcek and y >= p.y and y <= p.y + s.y * olcek
end

Events.on("touchstart", function(t)
  if icinde(refs.oyna, t) then oyna() return end        -- arayüz önce bakar; tükettiyse oyuna geçmez
  oyunaDokun(tasarim(t))
end)
```

- Düğme = Panel + Label; görünmeyen düğmeye isabet sayma (`CanvasItem.is_visible_in_tree`'yi kendi durum
  değişkeninle tut, her dokunuşta köprüden sorma).
- Düğme en az 88×88 tasarım birimi; basınca kısa bir küçülme ve ses ver ([design.md](design.md) "His katmanı").
  Ölçeklenen düğüm ortadan büyüsün diye sahnede `pivot_offset`'i boyutunun yarısı yap.
- Label ve ColorRect'e sahnede `mouse_filter = 2` ver: fare olaylarını yutmasınlar (masaüstü denemesi için).
- 3B'de dokunmayı zemine çevirmek için kameranın konumundan ve açısından ışını Lua'da kendin hesapla ya da
  dokunma uzayını doğrudan oyun düzlemine eşle (`x = (t.x - 0.5) * genislik`).
- Sanal kol gerekiyorsa sahnede gizli bir `Kol` (yuvarlak Panel) ve `Topuz` kur; kol parmağın değdiği yerde
  belirsin, o parmağı `id` ile izlesin, `visibility` `false` gelince bırakılsın. Dokun / kaydır ile oynanan
  oyuna kol koyma.

## 8. Güvenli alan, dp, menü düğmesi

- `Game.info.safeArea` = `{top, bottom, left, right}`, birimi **dp** (mantıksal piksel). Oturum içinde değişir;
  `safeArea` olayında yeniden oku ([sdk.md](sdk.md) 5. bölüm).
- Lua telefonun dp / piksel oranını okuyamaz. Yaklaşık çeviri: kısa kenar ~400 dp sayılır.

```lua
local function dp(v) return v * math.min(vw, vh) / 400 / olcek end      -- dp → tasarım birimi
-- üstteki skor: çentiğin ve menü düğmesinin altı
C.set_position(refs.skor, { x = vw / olcek / 2 - 300, y = dp(Game.info.safeArea.top + 74) + 20 })
```

- **Menü düğmesi.** Tam ekranda (akış kartında değil) uygulama oyunun üstüne 90×40 dp'lik bir hap çizer:
  menü (yeniden yükle, bildir, kapat) ve kapat. `top-right`'ta sağdan 10 dp, üstten `safeArea.top + 26` dp;
  alt köşelerde alttan `safeArea.bottom + 16` dp. Güvenli alana dahil değildir: o köşede kendi düğmeni, sayacını
  koyma. `top-right` için **sağdan 110 dp × üstten `safeArea.top + 74` dp** boş kalsın.
- Alt kenardaki düğmeleri `safeArea.bottom` kadar yukarı al; yatayda `left` / `right` çentiği verir.

## 9. miniapp.yaml

```yaml
name: "Oyunun adı"
orientation: "portrait"
menuButton:
  enabled: true
  position: "top-right"
runtime:
  kind: native
  name: godot
  engine: "4.6"
  api: 2
  entry: "main.tscn"
multiplayer:
  nearby: false
env:
  zorluk: "normal"
```

| Alan | Değer |
| --- | --- |
| `name` (ya da `title`) | Görünen ad |
| `orientation` | `"portrait"` (varsayılan), `"landscape"`, `"auto"`. Her pakette yaz; yazılmaz ya da yanlış yazılırsa `portrait` sayılır |
| `menuButton.enabled` | `true` (varsayılan) / `false`. `false` ise oyunun kendi çıkış düğmesi olmalı (`App.close()`) |
| `menuButton.position` | `top-right` (varsayılan), `top-left`, `bottom-right`, `bottom-left`. Başka yazım sessizce `top-right` olur |
| `menuButton.opacity`, `.color` | 0–1; `"#RRGGBB"` ya da `"#AARRGGBB"` (alfa başta), **tırnakla** |
| `runtime.kind`, `.name` | `native`, `godot` (küçük harf) |
| `runtime.engine` | `"4.6"`, tırnakla |
| `runtime.api` | `2` (SDK v2). 2'den büyüğü reddedilir |
| `runtime.entry` | `res://game/`'e göre giriş sahnesi (`"main.tscn"`) |
| `multiplayer.nearby` | `true` / `false` (YAML boolean, tırnaksız). `true`: oyun "Yakındakilerle oyna"yı sunar ([multiplayer.md](multiplayer.md) 9. bölüm) |
| `env` | Düz metin ayarlar; `App.getEnv` ile okunur. Sır koyma |
| `network.hosts` | Oyunun kendi sunucusunun alan adları; `Net` yalnız bunlara gider ve platformun onayını ister ([sdk.md](sdk.md) 12. bölüm) |

- **Yön kilitler.** `portrait` oyun telefon yan yatsa da dik kalır; `landscape` hep yatay açılır ve iki yatay yön
  arasında döner; `auto` telefonla döner (dik ve iki yatay, ters dik yok). Yatay oyunda `Root`'u 1280×720
  tasarla; `auto` oyunda iki yerleşimi de yaz ve ikisini de dene (`--size=1080x2400`, `--size=2400x1080`).
- **Türler sıkıdır.** `enabled: "true"` (metin) ya da `menuButton: false` yazılırsa dosyanın tamamı okunamaz ve
  oyun açılmaz. Tırnaksız `#RRGGBB` YAML yorumudur, renk yok sayılır.
- Yazma: `runtime.extensions`, `runtime.fallback`, `externalRuntime` (native oyunda reddedilir ya da geçersizdir).

## 10. Paket

```sh
tools/build.sh            # godot PATH'te değilse: GODOT=/yol/Godot tools/build.sh
```

Betik temiz bir kopyada (`addons/`, `dev/`, `tools/` olmadan) `Android` ve `iOS` ön ayarlarıyla `.pck` üretir,
içeriğini denetler ve `build/<klasör-adı>.zip` yazar:

```
miniapp.yaml
bundles/android/game.pck
bundles/ios/game.pck
```

- Denetlenenler: pakette `.gd`, `.gdc`, `.gdextension`, derlenmiş kitaplık yok; `kernel/` yok; giriş sahnesi ve
  sahnedeki her `lua_path` pakette; `game/` dışında dosya yok. Biri tutmazsa çıkış kodu 1'dir: paketi elle
  toparlama, nedeni düzelt.
- `--export-pack` için dışa aktarma şablonu gerekmez (Godot 4.6.1'de şablonsuz denendi).
- Bir platform dışa aktarılamazsa betik onu pakete koymaz ve uyarır; en az biri gerekir. Boş `bundles/<platform>/`
  klasörü paketi reddettirir.
- Yetkili sunuculu oyunda sunucu betiği `.pck`'ye değil, paketin `meta/server/` klasörüne girer
  ([multiplayer.md](multiplayer.md) 11. bölüm); `build.sh` bunu eklemez, zip'e sen eklersin.
- Paketin gerçekten çalıştığını çalıştırıcıda `--pck` ile gör ([godot.md](godot.md) 2. bölüm).

## 11. Sık hatalar

| Belirti (telefonda) | Neden |
| --- | --- |
| Oyun boş / siyah açılıyor | Lua pakete girmemiş (`include_filter`), `entry` yanlış, dosya `game/` dışında ya da yüklenirken hata |
| Arayüz sol üstte küçük | Yüzey ölçeksiz piksel; `yerlesim()` yok ya da `safeArea` olayında yeniden çalışmıyor |
| Yazı / düğüm hiç değişmiyor, hata yok | `refs` yolu ya da adı yanlış (tutamaç boş, `nil`), sınıf adı yanlış yazılmış ya da kapalı |
| Düğmeye basılmıyor | Sinyal bekleniyor; isabet dokunma konumuyla ayrılmalı. Ya da y ekseni çevrilmemiş (`1 - t.y`) |
| Açılışta donup kapanıyor | `Start` 0,5 sn'yi aşıyor: üretimi `Game.run` + `Wait(0)` ile böl |
| Reklamdan / arka plandan dönünce sıçrama | `dt` kısılmamış; `Timer`'lar birikmiş. `dt = math.min(dt, 0.05)` ve `visibility`'de duraklat |
| Skor çentiğin ya da menü düğmesinin altında | Güvenli alan bir kez okunup saklanmış; menü düğmesinin payı bırakılmamış |
| Kayıt geliyor ama oyun kapanıyor | Geri çağrıda `nil` üzerinde işlem: `ok` ve türü denetle |
| `new()` ile üretilen düğüm görünmüyor | `Start`'ta ya da dosya yüklenirken çağrıldı (ağaca girmez); ya da köke eklendi ve dokusu, yeri yok: havuz kullan |
| Çağrı hep `nil` dönüyor | Adı `get_` ile başlayan bir metot (özellik değil), kapalı ya da yanlış yazılmış sınıf, boş tutamaç |
| Atama etkisiz, hata yok | Vektör `{ 2, 3 }` diye yazılmış (`{ x = 2, y = 3 }` olmalı); `set_` iki argümanla çağrılmış; doku / malzeme atanmaya çalışılmış |
| `print` hiçbir şey yazmıyor | 3'ten çok argüman: `Log.info` kullan |
| Günlükteki hata satırı tutmuyor | Telefondaki satır numarası dosyadakinden 1 fazladır |
| İkinci davranış ilk olayı duymuyor | Olay ilk davranışın `Start`'ında yayıldı; o anda ikincinin dosyası yüklenmemişti |
| Masaüstünde çalışıyor, telefonda değil | Çalıştırıcı player değildir: [godot.md](godot.md) "Taklidin kapsamı" |
