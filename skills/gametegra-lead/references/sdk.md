# GameTegra Lua SDK başvurusu (SDK v2)

Godot ve Unity oyunlarında **aynı** olan katman: platformla konuşan her çağrı buradadır. Motor çağrıları
(`Godot.*`, `U.*`) [platform.md](platform.md)'dedir. Bu dosya SDK'nın her adını imzasıyla, cevabıyla ve
bilinen hatasıyla verir; bir çağrının biçiminden emin değilsen tahmin etme, buradan oku.

Sürüm: `SDK.version == 2`. Yeni hızlı maç, oda daveti, Bluetooth oyunu ve yetkili oda uygulamanın
Aralık 2026 kodundadır; yayınlanmış uygulamada henüz olmayabilir. Çalışma anında nasıl yoklanacağı ilgili
bölümlerde ve [multiplayer.md](multiplayer.md)'de yazar.

## İçindekiler

1. [Çağrı kuralları ve ortak hatalar](#1-çağrı-kuralları-ve-ortak-hatalar)
2. [Çekirdek: Log, Str, Clock, Rand, Json](#2-çekirdek-log-str-clock-rand-json)
3. [Events ve host olayları](#3-events-ve-host-olayları)
4. [Timer, Game.run, Wait, Async](#4-timer-gamerun-wait-async)
5. [Game: yaşam döngüsü ve güvenli alan](#5-game-yaşam-döngüsü-ve-güvenli-alan)
6. [Touch: dokunma, sürükleme, çoklu parmak](#6-touch-dokunma-sürükleme-çoklu-parmak)
7. [Storage: kalıcı kayıt](#7-storage-kalıcı-kayıt)
8. [Ads: reklam](#8-ads-reklam)
9. [User: oyuncu](#9-user-oyuncu)
10. [Leaderboard: skor tablosu](#10-leaderboard-skor-tablosu)
11. [Analytics, Haptics, Purchase, Share](#11-analytics-haptics-purchase-share)
12. [Net: oyunun kendi sunucusu](#12-net-oyunun-kendi-sunucusu)
13. [App ve Device](#13-app-ve-device)
14. [Sensors](#14-sensors)
15. [Multiplayer](#15-multiplayer)
16. [Chat](#16-chat)
17. [Host metot adları](#17-host-metot-adları)
18. [Native'de olmayan web metotları](#18-nativede-olmayan-web-metotları)

## 1. Çağrı kuralları ve ortak hatalar

- **Global ad alanı SDK'nındır.** `Game`, `Events`, `Storage`… doğrudan yazılır; `require` yoktur.
- **Host'a giden her çağrı `cb(ok, data)` ile cevaplanır.** `ok` yalnız cevabın geldiğini söyler; sonucun
  kendisi `data`'dadır (ör. reklamda ödül `data.status == "completed"` iken verilir). Hata `ok = false` ve
  `data = { error = "...", code = "..." }` (`code` her hatada yoktur).
- **Host cevabının geri çağrısındaki hata oyunu kapatır.** Cevabı işleyen kodda `nil` alan okuma, `tonumber`
  dönüşü üzerinde aritmetik gibi riskli her şeyi denetle; emin değilsen gövdeyi `pcall` ile sar. (`Events`
  dinleyicisi, `Timer`, `Game.run` gövdesi ve akış dinleyicisindeki hata ise yalnız günlüğe yazılır.)
- **Tutamaçlar iki nokta ile çağrılır:** `m:on(...)`, `chat:send(...)`, `g:stop()`. Nokta ile çağrı
  (`m.on(ev, fn)`) hata vermez ama dinleyici kaydolmaz, gönderim sessizce düşer.
- Her şey tek bir ilkele iner: `Host.Call(ad, parametreler, function(ok, data) ... end)`. Host'un izin
  listesinde olmayan bir ad istenirse host'a hiç gidilmez: `cb(false, { error = "not_allowed" })`.

| Hata (`data.error`) | Ne zaman |
| --- | --- |
| `"the host did not answer in time"` | Host 20 sn içinde cevap vermedi |
| `"busy"` | Aynı anda 64'ten çok cevap bekleyen çağrı var |
| `"Do not give consent"` | Oyuncu uygulamanın onay penceresini reddetti |
| `"not_allowed"` (+ `method`) | Host bu çağrıyı bu oyuna açmıyor |
| `"unsupported"` | Çağrı adı var ama host'ta karşılığı yok (`Storage.remove`, `Share.text`) |

Sınırlar: host'a giden tek mesaj 256 KB'ı aşarsa host onu okumadan düşürür ve cevap hiç gelmez. Saniyede
20'den çok günlük satırı (`Log.*`, `print`) düşer.

## 2. Çekirdek: Log, Str, Clock, Rand, Json

Host'a gitmezler, her zaman çalışırlar.

```lua
Log.info(...)  Log.warn(...)  Log.error(...)   -- argümanlar boşlukla birleşir
Str(v)                 -- 35.0 yerine "35" yazar; ekrana sayı basarken tostring yerine bunu kullan
Clock.now()            -- oyun başından beri geçen süre (sn); GERÇEK zamandır, oyun gizliyken de ilerler
Clock.delta()          -- son karenin süresi
Clock.frame()          -- kare sayacı
Rand.seed(42)          -- tohumlu: aynı tohum aynı diziyi verir (tekrar oynatma, ortak dağıtım)
Rand.value()           -- [0, 1)
Rand.range(a, b)       -- kesirli, [a, b)
Rand.int(a, b)         -- tamsayı, a ve b dahil
Rand.pick(t)           -- dizinin rastgele elemanı
Json.encode(t)  Json.decode(s)
```

- Cihazda günlükler okunamayabilir: hata ayıklamayı ekrana yazan bir teşhis paneliyle yap
  ([depth.md](depth.md) "Teşhis paneli").
- Çok oyunculu oyunda rastgelelik paylaşılacaksa `math.random` değil `Rand` kullan ve tohumu ev sahibinden dağıt.

## 3. Events ve host olayları

```lua
local fn = Events.on("puan", function(p) ... end)   -- dinleyiciyi döndürür
Events.emit("puan", 10)                             -- kaç dinleyicinin çağrıldığını döndürür
Events.off("puan", fn)
```

Bir dinleyicideki hata öteki dinleyicileri durdurmaz ve oyunu kapatmaz; yalnız `Log.error` yazılır. Bu
yüzden sessizce çalışmayan bir dinleyici görürsen günlüğe (ya da teşhis paneline) bak.

Host'un gönderdiği olaylar:

| Olay | Yük | Ne zaman |
| --- | --- | --- |
| `safeArea` (ve aynı değerle `safeAreaChanged`) | `{top, bottom, left, right}` | Güvenli alan değişti (dönme, akış kartı ↔ tam ekran) |
| `visibility` | `{visible = true \| false}` | Oyun arka plana gitti / döndü; reklam ya da onay penceresi açıldı / kapandı |
| `viewTypeChange` | `{oldViewType, newViewType}` (`"widget"` \| `"page"`) | Akış kartı ↔ tam ekran |
| `touchstart`, `touchmove`, `touchend` | parmak tablosu | [6. bölüm](#6-touch-dokunma-sürükleme-çoklu-parmak) |
| `ready`, `over` | — , skor | `Game.ready()` / `Game.over(skor)` çağrılınca (SDK'nın kendi olayı) |

**Gizliyken ne olur.** Oyun gizliyken player duraklatılır: `Update` çalışmaz, basılı parmaklar `touchend`
olur. `Clock.now()` ise işlemeye devam eder; dönüşte `Timer`'lar hemen tetiklenebilir ve ilk `dt` büyük
gelebilir. Her `Update`'in başında `dt = math.min(dt, 0.05)` yaz; `visibility` `false` gelince döngü
seslerini durdur, oyunu duraklat.

## 4. Timer, Game.run, Wait, Async

```lua
local t = Timer.after(1.5, fn)     -- bir kez
local u = Timer.every(0.5, fn)     -- tekrarlı
Timer.cancel(u)                    -- tutamaç alır

Game.run(function()                              -- gövde coroutine'de çalışır
  local ok, u = Async(User.getLanguage)          -- host cevabını bekler, oyun döngüsü donmaz
  Wait(2)                                        -- 2 saniye
  local ok2, r = Async(Ads.show, { adKey = "devam", placement = "rewarded" })
  if ok2 and r.status == "completed" then odulVer() end
end)
```

- `Wait` ve `Async` yalnız `Game.run` gövdesinde çalışır; dışında uyarı yazar ve beklemez.
- `Async(fn, ...)` geri çağrıyı `fn`'in **son** argümanına koyar ve `ok, data` döndürür. Yalnız `cb` alan
  çağrılarla kullan: `Haptics.*`, `App.close`, `Game.ready/over/level` geri çağırmaz, onlarla `Async` sonsuza dek bekler.
- `pcall` içinden `Wait` çağırma; bekleyen işleyicileri doğrudan çağır.
- `Timer` ve `Game.run` gövdesindeki hata oyunu kapatmaz, yalnız günlüğe yazılır. Sonsuz döngü ise oyunu
  dondurur (0,5 sn bekçisi yalnız `Start` / `Update` / `OnDestroy`'u izler; [platform.md](platform.md)).

## 5. Game: yaşam döngüsü ve güvenli alan

```lua
Game.ready()        -- oyun oynanmaya hazır: 'ready' olayı + analitik (game_ready). Start'ta bir kez çağır
Game.level(3)       -- bölüm başladı: analitik (level_start)
Game.over(skor)     -- oyun bitti: 'over' olayı + analitik (game_over). Her oyun sonunda bir kez
Game.info.safeArea  -- {top, bottom, left, right}; mantıksal piksel (dp / pt)
SDK.version         -- 2
```

`Game.ready()` yükleme ekranını kaldırmaz; kendi yükleme perdeni sen kaldırırsın.

**Güvenli alan oturum içinde değişir.** Oyun akış kartında açılır (üstte durum çubuğu payı, alt 0), oyuncu
tam ekrana geçince alt kenara sistem hareket çubuğunun payı gelir, yatayda çentik `left` / `right`'a geçer.
Değeri `Start`'ta bir kez okuyup saklarsan düğmeler çubuğun ya da çentiğin altında kalır. Okumayı tek işleve
al, hem açılışta hem olayda çağır:

```lua
local ust, alt, sol, sag = 0, 0, 0, 0

local function guvenliAlan(sa)
  sa = sa or Game.info.safeArea
  local olcek = tuvalYuksekligi / ekranYuksekligiDp    -- sabit çarpan yazma, o anki ekrandan türet
  ust, alt, sol, sag = sa.top * olcek, sa.bottom * olcek, sa.left * olcek, sa.right * olcek
end

function Start()
  guvenliAlan()
  Events.on("safeArea", function(sa) guvenliAlan(sa); arayuzuYerlestir() end)
  arayuzuYerlestir()
end
```

- Olay yalnız değer değiştiğinde, oyun yüklendikten sonra ve oyun ekrandayken gelir; gizliyken değiştiyse
  yeniden göründüğünde son değer gönderilir.
- Yalnız dikey oynanan oyun da `left` / `right`'ı okur: `orientation: "auto"` ile yayınlanan oyun yatayda da çizilir.
- `App.getSafeAreaInsets(cb)` (kısa adı `App.getSafeArea`) host'a gitmeden o anki tabloyu döndürür; `cb`
  verilirse `cb(true, sa)` de çağrılır.
- Platformun menü düğmesinin kapladığı alan güvenli alana dahil **değildir**; ayrıca boş bırakılır
  ([platform.md](platform.md) "Menü düğmesi").

## 6. Touch: dokunma, sürükleme, çoklu parmak

Hazır sanal kol ya da ekran düğmesi yoktur; gerekiyorsa sahnedeki düğümler ve `Touch` ile kendin kurarsın.
Her parmak bir tablodur: `{id, x, y, dx, dy, phase}`.

| Alan | Anlamı |
| --- | --- |
| `x`, `y` | Oyun görünümünde **0..1**, köken **sol-alt**, `y` yukarı. Ekran dönünce ya da kart ↔ tam ekran geçişinde uzay yeni görünüme göre ölçülür |
| `dx`, `dy` | Bir önceki kareden bu yana değişim (aynı birim); `began` karesinde 0 |
| `id` | Parmak basılı kaldıkça sabit |
| `phase` | `began` → her kare `moved` ya da `stationary` → `ended` (kalktı ya da iptal oldu) |

```lua
Touch.list()     -- bu karenin parmakları (ended dahil)
Touch.count()    -- basılı parmak sayısı (ended hariç)
Touch.held()     -- en az bir parmak basılı mı
Touch.pos()      -- en önce basılmış, hâlâ basılı parmağın x, y'si; yoksa nil
Touch.get(id)    -- o parmağın bu karedeki kaydı ya da nil

Events.on("touchstart", function(t) ... end)   -- began
Events.on("touchmove",  function(t) ... end)   -- moved (stationary olay üretmez)
Events.on("touchend",   function(t) ... end)   -- ended
```

- Liste karede bir kez, `Update`'ten **önce** okunur; olaylar da o anda gelir. `Update` içinde `Touch.*`
  aynı karenin değerini verir.
- Tek karede basılıp kalkan dokunma kaybolmaz: bir kare `began`, sonraki kare `ended`.
- Oyun yüklenirken zaten basılı olan parmak kalkana dek yok sayılır.
- Oyun gizlenince, uygulama arka plana gidince ya da odak kaybolunca basılı parmak `ended` olur: sürüklemeyi
  `touchend`'de bitir, "bırakma hiç gelmedi" durumu olmaz.
- Dokunmayı **tek yerde** oku ve oyunun geri kalanına kendi olayınla dağıt. Arayüz önce bakar; basışı
  tükettiyse oyun alanına geçirme.

Nesneyi sürüklemek (parmağı izler) ve bırakmak:

```lua
local tutulan
Events.on("touchstart", function(t) tutulan = tasBul(t.x, t.y) and t.id end)
Events.on("touchmove",  function(t) if t.id == tutulan then tasiKoy(t.x, t.y) end end)
Events.on("touchend",   function(t) if t.id == tutulan then birak(t.x, t.y); tutulan = nil end end)
```

Sürüklemenin yanında dokun-dokun yolunu da bırak: eşiği (yaklaşık 0,035) aşmayan basış dokunuştur. Hareketli
karakteri hedefe kritik sönümlü yayla götür, ani sıçrama olmasın: `v = v + (w*w*(hedef - p) - 2*w*v) * dt;
p = p + v * dt` (`w` 5–7).

**Eski `Input.Tap*`.** `Input.TapDown()` / `Input.TapUp()` bir karelik basma / kalkma darbesi,
`Input.TapPos()` son basma ya da kalkmanın konumudur (aynı 0..1, sol-alt uzay); basılıyken güncellenmez,
sürükleme yoktur. Motorlar arasında biçim farkı vardır: Unity'de `TapPos()` `x, y` döner; Godot'ta yalnız
`x` döner, `y` için `Input.TapPosY()` gerekir. Yeni kodda `Touch` kullan.

## 7. Storage: kalıcı kayıt

```lua
Storage.set("best", 1450, cb)        -- cb isteğe bağlı: cb(ok, data). Değer tostring ile METİN olur
Storage.get("best", function(ok, v) local n = ok and tonumber(v) end)    -- v metin ya da nil
Storage.remove("best", cb)           -- desteklenmez: cb(false, { error = "unsupported" })
```

- Değer her zaman metin saklanır ve metin döner: sayı için `tonumber`, tablo için `Json.encode` /
  `Json.decode`. Tabloyu doğrudan verirsen `"table: 0x…"` saklanır.
- **Hiç yazılmamış anahtar `cb(true, nil)`; başarısız okuma `cb(false, nil)`** (hata metni gelmez). Bu iki
  durumu ayır: başarısız okumadan sonra varsayılan kaydı yazarsan oyuncunun sunucudaki ilerlemesini silersin
  ([offline.md](offline.md)).
- `Storage.get`'e `cb` vermek zorunludur: `cb`'siz `get`, cevap gelince oyunu kapatır. Anahtar boş olamaz.
- Silmek için `Storage.set(k, "")` yaz ve boş metni "yok" say.
- Kayıt oyuna özeldir ve sunucuda tutulur: oyuncu başka telefonda da aynı kaydı görür, internetsizken ise
  okuma ve yazma başarısız olur. Yazma yarım saniye kadar sürebilir; her karede yazma.
- Onay penceresi açıkken (`User.info`, `User.getId`) kayıt cevapları bekler: açılışı kayıt cevabına bağlama.

## 8. Ads: reklam

```lua
Ads.show({ adKey = "devam", placement = "rewarded" }, function(ok, r) ... end)
-- r = { status, adRequestId, reward, errorCode }
```

- `adKey` **zorunludur** (reklamın oyundaki yerini adlandıran etiket: `devam`, `iki_kat`, `ipucu`). Eksikse
  host'a gidilmez: `cb(false, { error = "adKey required" })`.
- `placement`: `"rewarded"` (varsayılan) ya da `"interstitial"`.
- **Ödülü yalnız `r.status == "completed"` iken ver.** Uygulamanın cevabı hata taşısa da `ok` doğru
  gelebilir; hata `errorCode`'dadır.

| `status` | Anlamı |
| --- | --- |
| `completed` | Ödüllü reklam sonuna dek izlendi |
| `closed` | Kapatıldı; ara reklamın normal sonu |
| `noFill` | Gösterilecek reklam yok (`errorCode` `ads_disabled`: uygulamada kapalı) |
| `error` | Gösterilemedi (`errorCode`: `show_failed` …) |

- Reklam boyunca oyun döngüsü durur ve oyun sesi susar; `visibility` `false` / `true` gelir.
- Cevabı zaman aşımıyla bekle (60 sn) ve beklerken düğmede "Yükleniyor…" göster; cevap gelmezse oyuncuyu
  kilitli ekranda bırakma.
- Çok oyunculu odadayken tam ekran reklam isteme: oda bağlantısını koparır ([multiplayer.md](multiplayer.md)).
- Reklamı nerede ve ne için göstereceğin [depth.md](depth.md) "Reklam kuralları"ndadır.

## 9. User: oyuncu

```lua
User.info(cb)          -- cb(ok, { name, email, age }); User.getUserInfo aynı çağrıdır
User.getLanguage(cb)   -- cb(ok, { appLanguage = "tr" | "en", deviceLanguage = "tr-TR" })
User.getId(cb)         -- cb(ok, { id })
```

- `User.info`: `name` oyuncunun adının ilk kelimesi, `age` uygulamadaki yaş sınırıdır (yoksa `nil`).
  Uygulama çağrıyı kendi onay penceresinden geçirebilir; o sırada oyun duraklar ve öteki host cevapları
  bekler. Reddedilirse `cb(false, { error = "Do not give consent" })`. **Gerekmedikçe çağırma**, açılışta hiç çağırma.
- `User.getLanguage`: oyunun dili `appLanguage`'dir (cihaz dili değil). İlk iki harfe bak. Dil değişince
  olay gelmez; açılışta bir kez sor, cevap gelmezse son bilinen dille aç.
- Oturum belirteci (JWT) oyuna hiçbir çağrıyla verilmez.

## 10. Leaderboard: skor tablosu

```lua
Leaderboard.submit(1450, cb)   -- cb(ok, { rank, score, best, owner_id, leaderboard_id, ... })
Leaderboard.top(10, cb)        -- cb(ok, { records = { { rank, username, score, owner_id, ... } }, owner_records, next_cursor })
Leaderboard.create(opts, cb)   Leaderboard.get(opts, cb)   Leaderboard.update(opts, cb)
```

- `submit` ve `top` oyunun tek tablosunu kullanır. Tablo ilk `submit`'te **azalan sıra** ve **"en iyisi
  kalır"** kuralıyla açılır: daha düşük skor göndermek zarar vermez. Açılmamış tablonun `top`'u boş
  `records` ve `owner_records` döndürür.
- `score` tamsayıdır (kesir atılır). `rank` ve `score` **metin gelebilir**: `tonumber` ile oku.
- `owner_records` oyuncunun kendi kaydıdır (ilk n'de olmasa da). Tabloyu çizerken oyuncuyu her zaman göster:
  ilk n'deyse satırını vurgula, değilse listenin altına kendi sırasıyla ekle.
- `create` / `get` / `update` birden çok tablo isteyen oyun içindir ve `leaderboard_id` ister (`get`
  kimliksiz çağrılırsa `{ error = "leaderboard_id is required" }`).
- Bluetooth maçından sonra skor yazma çağrıları `ok = true` ve `{ success = true, skipped = "nearby" }`
  döndürür; skor yazılmaz ([multiplayer.md](multiplayer.md) "Yakındakilerle oyna").

## 11. Analytics, Haptics, Purchase, Share

```lua
Analytics.report("level_end", { level = 3 }, cb)   -- Analytics.reportEvent aynı çağrıdır; cb isteğe bağlı
Haptics.light()  Haptics.medium()  Haptics.heavy() -- Haptics.vibrate() = light; geri çağırmaz
Purchase.pay({ code = "gem_100" }, cb)             -- Purchase.startPurchase aynı çağrıdır
Purchase.pay("gem_100", cb)                        -- metin → { code }
Purchase.pay(4.99, cb)                             -- sayı → { amount }
Share.text("Skorum 1450!", cb)                     -- desteklenmez: cb(false, { error = "unsupported" })
```

- `Game.ready / over / level` kendi analitik olaylarını zaten yollar; `Analytics.report` oyuna özel olaylar içindir.
- **Titreşimde stil yok sayılır:** üç çağrı da aynı titreşimi verir ve Android'de bir saniye sürebilir. Her
  dokunuşta değil, seyrek büyük anlarda kullan (ör. yalnız kaybedince).
- Oyuncu sistem ekran görüntüsü aldığında "oyun anı" paylaşım ekranını uygulama kendisi açar; oyunun bir şey
  yapması gerekmez.

## 12. Net: oyunun kendi sunucusu

```lua
Net.get("https://api.ornek.com/durum", cb)                 -- cb(ok, { status, headers, body, error })
Net.post("https://api.ornek.com/skor", { skor = 1450 }, cb) -- gövde Json.encode ile metne çevrilir
```

- Yalnız `miniapp.yaml`'daki onaylı `network.hosts` adreslerine ve yalnız https ile gider. İzinsiz alan:
  `cb(false, { error = "host_not_allowed" })`.
- İsteği player kısa ömürlü bir oyun belirteciyle imzalar; oyun belirteci göremez, oyuncunun oturumuna erişemez.
- Zaman aşımı 10 saniyedir. `body` metindir; JSON bekliyorsan `Json.decode` et ve başarısızlığı karşıla.

## 13. App ve Device

```lua
App.getParams("ref", cb)            -- oyunun açılış parametresi
App.getEnv("anahtar", cb)           -- miniapp.yaml `env`: cb(ok, { key, value }); anahtarsız çağrı { env = {...} }
App.hasInternetConnection(cb)       -- cb(ok, { hasInternetConnection = true | false })
App.getSafeAreaInsets(cb)           -- App.getSafeArea aynı; host'a gitmez (5. bölüm)
App.close()  App.sendToBackground()  App.showMenu()          -- geri çağırmaz
App.openMiniApp(opts, cb)  App.searchMiniapps("yarış", cb)  App.reportMiniApp({ message = "..." }, cb)
App.getMiniapps(opts, cb)  App.getCategories(cb)  App.getDownloadedMiniApps(cb)
App.getFavorites(cb)  App.addFavorite(oyunKimligi, cb)  App.removeFavorite(oyunKimligi, cb)

Device.capturePhoto(cb)  Device.pickImage(cb)   -- cb(true, { base64 = "data:image/jpeg;base64,…" })
Device.requestLocation(cb)
```

- `App.getEnv` / `App.getParams`: olmayan anahtar `ok = false` ile döner (`"Environment value not found"` gibi).
- `App.hasInternetConnection` uygulamanın kendi yoklamasının sonucudur ve **yanılabilir**: bir ipucu olarak
  kullan, oyunun akışını buna kilitleme ([offline.md](offline.md)).
- `Device.capturePhoto` / `pickImage`: oyuncu vazgeçerse `cb(false, { error = "HOST_METHOD_FAILED", ... })`.
  Dönen veri metindir; Lua bu metni sahnede bir resme çeviremez, yalnız kendi sunucuna (`Net`) yollayabilirsin.
- Katalog çağrıları (`getMiniapps`, `getCategories`, favoriler, `openMiniApp`) başka oyunlara geçiş kuran
  ekranlar içindir; çoğu oyunun bunlara ihtiyacı olmaz.

## 14. Sensors

```lua
local g = Sensors.getGyroscope()         -- Sensors.getAccelerometer() da aynı biçimde
g:on("data", function(v) ... end)        -- { x, y, z }; ham değer
g:on("error", function(e) ... end)
g:stop()
```

Ham değer cihazdan cihaza değişir: alçak geçiren süzgeçten geçir (`a = a + (v.x - a) * 0.15`) ve oyuncuya
dokunmayla da oynama yolu bırak. İşin bitince `g:stop()` çağır.

## 15. Multiplayer

Odalar, hızlı maç, davet, akışlar, op kodları, Bluetooth oyunu ve yetkili oda [multiplayer.md](multiplayer.md)'de
anlatılır. Burada yalnız imzalar vardır.

```lua
Multiplayer.createRoom({ gameMode = "standard", maxPlayers = 2, isPublic = false }, cb)  -- cb(ok, { match_id })
Multiplayer.joinRoom({ match_id = id }, cb)                -- odaya bakar, KATILMAZ
Multiplayer.quickMatch({ gameMode = "standard", maxPlayers = 2 }, cb)   -- cb(true, { match_id, label })
-- isteğe bağlı alanlar: currentMatchId, exclude; Bluetooth oyununda nearby = true ve code

local m = Multiplayer.connectGame("oyun-akisi", { match_id = id, max_players = 2 })
-- aynısı: Multiplayer.listenData({ stream = "oyun-akisi", options = { match_id = id, max_players = 2 } })
m:on("stream.started", function(p) ... end)
m:on("data", function(p) ... end)        -- { match_id, op_code, data }
m:on("error", function(e) ... end)       -- e tablo ya da metin olabilir
m:on("end", function() ... end)
m:stop()

Multiplayer.sendData({ stream = "oyun-akisi", data = { match_id = id, op_code = 1, data = "x=3|y=4" } }, cb)
Multiplayer.stopStream("oyun-akisi")     -- o addaki bütün akışları kapatır
```

Akış olayları: `stream.accepted`, `stream.started`, `data`, `stream.end`, `stream.error`, `end`, `error`.
Tutamaç hemen döner; kurulum hatası `error` olayıyla gelir. `end` ya da `error`'dan sonra akış kapanmıştır.

## 16. Chat

Aynı odadaki oyuncular arasında canlı mesaj.

```lua
local chat = Chat.joinRoomChat("lobi")           -- (oda, persistence = true, hidden = false); tutamaç hemen döner
chat:on("stream.started", function(p) ... end)   -- bağlandı (her yeniden bağlanmada tekrar gelir)
chat:on("message", function(m) ... end)          -- canlı mesaj; kendi gönderdiğin de gelir
chat:on("presence", function(p) ... end)         -- odaya giren / çıkan
chat:on("error", function(e) ... end)
chat:send({ text = "selam" }, cb)                -- cb(ok, { message_id })
chat:getHistory({ limit = 20 }, cb)              -- cb(ok, { messages, next_cursor, prev_cursor })
chat:leave()
chat.channelId   chat.roomName                   -- bağlanınca dolar
Chat.openMatchChat({ room_name = "lobi" }, cb)   -- uygulamanın kendi sohbet ekranı
```

**Bağlanma.** Bağlantı arkadan kurulur. `stream.started` gelene kadar `send` ve `getHistory`
`cb(false, { error = "Room chat not connected yet" })` verir; ilk gönderimi o olaydan sonra yap. Katılma
başarısız olursa (sunucu 15 sn'de cevap vermezse de) `error` gelir. `stream.started` yükü:
`{ connected, channel_id, room_name, presences = { { user_id, session_id, username }, ... } }`.

**Oda adı.** Ad verirsen host başına oyununun kimliğini ekler: oda oyununa özeldir, başka bir oyun aynı adla
giremez. Ad vermezsen (`Chat.joinRoomChat()`) oda açık olan maç akışından türetilir ve mesajlar saklanmaz:
aynı maçtaki herkes kendiliğinden aynı odada buluşur; açık maç akışı yoksa `error` gelir.

**Parametreler.** `persistence` (varsayılan `true`): mesajlar saklanır ve `getHistory` ile okunur. `hidden`
(varsayılan `false`): `true` ise odadakilerin `presences` listesinde görünmezsin.

**Gönderme.** `send` bir tablo alır; düz metin verirsen `{ text = "..." }` olarak gider. Alan değerleri
karşıya **metin** olarak ulaşır (sayı `"5"`, iç tablo JSON metni); yapılı veriyi tek alana `Json.encode` ile
koy. Kendi mesajın da `message` olayıyla sana geri gelir: ekrana oradan yaz, `send`'in `cb`'sinde ikinci kez yazma.

| `message` alanı | |
| --- | --- |
| `message_id`, `channel_id` | |
| `sender_id` | gönderenin kullanıcı kimliği |
| `username` | |
| `content` | gönderilen tablo: `m.content.text` |
| `create_time` | ISO-8601, UTC |

**Geçmiş.** `getHistory` seçenekleri: `limit` (varsayılan 50), `cursor`, `forward` (varsayılan `false`:
yeniden eskiye). Kayıt `{ message_id, sender_id, content, create_time, update_time }` biçimindedir;
`username` ve `channel_id` **yoktur**. Gönderenin adını `sender_id`'yi canlı mesajlardan ya da
`presences`'tan eşleyerek bul.

**Giren / çıkan.** `presence` yükü: `{ event = "presence_changed", joins = { { user_id, session_id, username } }, leaves = { ... } }`.

**Çıkma.** `chat:leave()` bağlantıyı kapatır, `end` gelir ve tutamaç bir daha kullanılmaz. Başka odaya geçmek
için `leave()` ardından yeni `joinRoomChat`; aynı anda birden çok odada olabilirsin. İşi biten odadan çık.

**Uygulama ön plandan çıkınca.** Uygulama arka plana gittiğinde ya da üstüne tam ekran bir şey açıldığında
(ödüllü reklam dahil) host oda bağlantısını kapatır; döndüğünde odaya **kendisi yeniden katılır** ve
`stream.started` bir kez daha gelir. Tutamaç aynı kalır, yeniden `joinRoomChat` çağırma. Arada yazılanlar
canlı gelmez; geçmişi `stream.started`'da okumak hem ilk katılmayı hem her dönüşü karşılar:

```lua
local gorulen = {}

local function yaz(m)
  if gorulen[m.message_id] then return end
  gorulen[m.message_id] = true
  ekranaYaz(m.sender_id, m.content.text)
end

local chat = Chat.joinRoomChat("lobi")
chat:on("message", yaz)
chat:on("stream.started", function()
  chat:getHistory({ limit = 20 }, function(ok, d)
    if not ok then return end
    for i = #d.messages, 1, -1 do yaz(d.messages[i]) end    -- liste yeniden eskiye gelir
  end)
end)
chat:on("error", function(e) odadanDustuk(e) end)   -- yeniden katılınamadıysa tutamaç ölüdür: yeni joinRoomChat
```

**Sınırlar.** 256 KB'ı geçen tek mesaj oyuna iletilmez. Oyun gizliyken biriken canlı itmelerin 256'dan
fazlası düşer; dönüşte geçmişle tamamla.

**Maç sohbeti ekranı.** `Chat.openMatchChat` uygulamanın kendi sohbet ekranını oyunun üstüne açar; oyun o
sırada duraklar. Ad verilmezse açık maçın odası kullanılır, açık maç yoksa
`cb(false, { error = "No active match found" })`. `cb` ekran açılınca çağrılır, kapanmasını beklemez.

## 17. Host metot adları

Bir hata `method` alanında host adını taşır; `Host.Call` ile doğrudan çağrı gerekiyorsa da bu adlar kullanılır.

| SDK çağrısı | Host metodu | SDK çağrısı | Host metodu |
| --- | --- | --- | --- |
| `Ads.show` | `showAd` | `App.getParams` | `getParams` |
| `Storage.set` | `saveData` | `App.getEnv` | `getEnv` |
| `Storage.get` | `loadData` | `App.openMiniApp` | `openMiniApp` |
| `Storage.remove` | `removeData` | `App.searchMiniapps` | `searchMiniapps` |
| `User.info` / `User.getUserInfo` | `getUserInfo` | `App.reportMiniApp` | `reportMiniApp` |
| `User.getLanguage` | `getLanguage` | `App.close` | `close` |
| `User.getId` | `getId` | `App.sendToBackground` | `sendToBackground` |
| `Leaderboard.submit` | `leaderboardSubmit` | `App.showMenu` | `showMenu` |
| `Leaderboard.top` | `leaderboardTop` | `App.getFavorites` | `getFavorites` |
| `Leaderboard.create` | `createLeaderboard` | `App.addFavorite` | `addFavorite` |
| `Leaderboard.get` | `getLeaderboard` | `App.removeFavorite` | `removeFavorite` |
| `Leaderboard.update` | `updateLeaderboard` | `App.getMiniapps` | `get-miniapps` |
| `Analytics.report` / `reportEvent`, `Game.ready / over / level` | `analytics` | `App.getCategories` | `get-categories` |
| `Haptics.*` | `haptics` | `App.getDownloadedMiniApps` | `getDownloadedMiniApps` |
| `Purchase.pay` / `startPurchase` | `startPurchase` | `App.hasInternetConnection` | `hasInternetConnection` |
| `Share.text` | `share` | `Device.capturePhoto` | `capturePhoto` |
| `Net.get` / `Net.post` | `netRequest` | `Device.pickImage` | `pickImage` |
| `Multiplayer.createRoom` | `createRoom` | `Device.requestLocation` | `requestLocation` |
| `Multiplayer.joinRoom` | `joinRoom` | `Multiplayer.connectGame` / `listenData`, `Sensors.*`, `Chat.joinRoomChat` | `startStream` |
| `Multiplayer.quickMatch` | `quickMatch` | `Multiplayer.stopStream`, tutamacın `stop` / `leave`'i | `stopStream` |
| `Multiplayer.sendData` | `sendData` | `chat:send` | `sendRoomMessage` |
| `Chat.openMatchChat` | `openMatchChat` | `chat:getHistory` | `getRoomMessages` |

Akış adları: maç akışına adı oyun verir; `gyroscope`, `accelerometer` ve `room-chat` SDK'nın kendi akışlarıdır.

## 18. Native'de olmayan web metotları

Web oyunları için yazılmış örneklerde görüp arama; native player'da yokturlar:

| Web'de | Native'de |
| --- | --- |
| `getToken` | Oturum belirteci oyuna hiç verilmez; kendi sunucun için `Net` |
| `requestOrientation` | Yön `miniapp.yaml`'dan gelir |
| `captureScreenshot`, `shareGameMoment`, `showLoading` / `hideLoading`, QR, Modal, Alert, `leaveRoom`, `getScore` | Sarmalayıcı yok; `Host.Call` ile istenirse `cb(false, { error = "not_allowed" })` |
| hazır sanal kol / ekran düğmeleri | Yok; `Touch` ile kendin kurarsın |
