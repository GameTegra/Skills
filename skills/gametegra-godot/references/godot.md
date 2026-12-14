# Godot 4.6.1: kurulum, masaüstü çalıştırıcısı, kalıplar

Oyunun telefonda uyması gereken kurallar [platform.md](platform.md)'dedir. Burada bilgisayardaki çalışma düzeni
var: proje nasıl kurulur, oyun telefona gitmeden nasıl denenir, çalıştırıcı neyi taklit eder neyi etmez, sahne
ve varlık üretiminde işe yarayan kalıplar.

## İçindekiler

1. [Kurulum](#1-kurulum)
2. [Masaüstü çalıştırıcısı](#2-masaüstü-çalıştırıcısı)
3. [Taklidin kapsamı](#3-taklidin-kapsamı)
4. [Sahne (.tscn) yazmak](#4-sahne-tscn-yazmak)
5. [Görsel kalıplar](#5-görsel-kalıplar)
6. [2B görsel üretimi: SDF ve kabartma](#6-2b-görsel-üretimi-sdf-ve-kabartma)
7. [Import ve paket ayarları](#7-import-ve-paket-ayarları)
8. [2B'de performans kalıpları](#8-2bde-performans-kalıpları)
9. [Lua ve sahne tuzakları](#9-lua-ve-sahne-tuzakları)
10. [Denenmiş kalıplar](#10-denenmiş-kalıplar)

## 1. Kurulum

- **Godot 4.6.1** gerekir, tam bu sürüm: player bu sürümle derlenmiştir, `tools/build.sh` başka sürümü reddeder.
  `godot` PATH'te değilse komutlara `GODOT=/yol/Godot` ver.
- Yeni oyun: `scripts/new_game.sh <klasör> "Görünen Ad"`. Şablonu kopyalar, `miniapp.yaml` yazar, projeyi import
  eder. Klasör adı paket dosyasının adı olur (`build/<klasör>.zip`): boşluksuz, Türkçe harfsiz yaz.
- Çalıştırıcı Lua için üçüncü taraf bir eklenti ister: Lua GDExtension 0.8.2 (MIT). `new_game.sh` onu yayın
  sayfasından indirir ve sha256 özetini denetler; elinde kopyası varsa `LUA_ADDON=/yol/addons/lua-gdextension`
  ile ver, indirme yapılmaz. Eklenti yalnız masaüstü içindir, pakete girmez.
- Yeni projede ilk import eklenti kaydı sırasında çökebilir; ikincisi temiz geçer (`new_game.sh` ikisini de
  yapar). Elle: `godot --headless --path . --import`.
- Paket için dışa aktarma şablonu gerekmez.
- `tools/assetlib.py` `numpy` ve `Pillow`, `scripts/sheet.py` `Pillow` ister; yoksa bir sanal ortam kur
  (`python3 -m venv .venv && .venv/bin/pip install numpy pillow`). Öteki betikler yalnız standart kitaplığı
  kullanır.

## 2. Masaüstü çalıştırıcısı

Proje açılınca oyun değil `dev/dev_runner.tscn` çalışır: player'ın yerini tutar, `game/main.tscn`'i yükler ve
SDK'nın yerine `dev/sdk_mock.lua`'yı koyar. Bayraklar `--` sonrasına yazılır.

```sh
godot --path .                                              # pencerede oyna (fare = parmak)
godot --headless --path . -- --quit=8 --tap=1:0.5:0.5 --swipe=2:0.3:0.4:0.7:0.4:1     # penceresiz, betikli
godot --path . -- --size=1080x2400 --safe=59,34 --shot=3:"$PWD/oyun.png" --quit=4    # ekran görüntüsü
godot --path . -- --name=Ada --store=a &  godot --path . -- --name=Bora --store=b    # iki oyuncu
```

| Bayrak | Ne yapar |
| --- | --- |
| `--size=1080x2400` | Yüzeyin piksel boyutu (varsayılan 1080×2400; yatay `2400x1080`, tablet `1536x2048`) |
| `--safe=üst,alt[,sol,sağ]` | `Game.info.safeArea`, dp (varsayılan `47,34`) |
| `--safe-at=t:üst,alt[,sol,sağ]` | t. saniyede güvenli alan değişir ve `safeArea` olayı gelir |
| `--tap=t:x:y[:süre]` | t. saniyede (x, y)'ye dokun (0..1, köken sol alt); süre verilirse basılı tutar. Birden çok yazılır |
| `--swipe=t:x0:y0:x1:y1[:süre]` | Bas, sürükle, bırak |
| `--drag=t0:t1` | t0..t1 arasında 0,7 saniyede bir rastgele yere dokunan bot |
| `--hide=t:süre` | t. saniyede oyun gizlenir (`visibility`), süre sonunda büyük bir `dt` ile döner |
| `--quit=t` | t. saniyede kapan |
| `--shot=t:/tam/yol.png` | t. saniyede ekran görüntüsü. Yalnız pencereli çalışmada; `--headless` ile alınmaz |
| `--pck=/tam/yol/game.pck` | Oyunu paketten yükle |
| `--entry=sahne.tscn` | Başka giriş sahnesi (`game/` altında) |
| `--perf-log` | Her saniye çizim çağrısı sayısını yaz |
| `--store=ad` | Ayrı kayıt dosyası; çok pencereli denemede her pencereye ayrı ver |
| `--name=Ada` | Oyuncunun adı (kimliği `u-Ada` olur) |
| `--offline[=N]` | İnternet yok (N verilirse yalnız ilk N saniye) |
| `--ads-fail` | Reklam dolmaz (`noFill`) |
| `--host-dead[=N]` | Uygulama cevap vermez: çağrılar zaman aşımına düşer |
| `--sock-dead=N` | N. saniyeden sonra oda bağlantısı sessizce kopar |
| `--net-loss` | Başkasından gelen oda mesajlarının yaklaşık üçte biri düşer |
| `--lang-en`, `--consent-deny`, `--no-lb-name` | Dil İngilizce; kullanıcı bilgisine izin verilmez; sıralamada kendi satırı yok |
| `--env=a:1,b:2`, `--param=a:1` | `App.getEnv` ve `App.getParams` değerleri |
| `--invite=<oda>:<kod>`, `--no-invites` | Açılışta bekleyen oda daveti; daveti bilmeyen eski uygulama |
| `--bt-off`, `--bt-denied`, `--nearby-failed` | Yakın oyunda Bluetooth kapalı / izin yok / yayın başlamadı |

- **Hata = telefonda sessiz bozulma.** Player köprüde hata vermez, `nil` döner; çalıştırıcı aynı yerde durur ve
  nedenini yazar (`'get_child_count' diye bir özellik yok…`). `[DEV]` uyarıları da böyledir: tanımsız global,
  olmayan `refs` adı, 3'ten çok argümanlı `print`, Lua'ya geçemeyen değer. Çıktıda hata ya da `[DEV]` uyarısı
  varken paketi üretme. Hata ve uyarı satırları `ERROR:` / `WARNING:` ile başlar; çıkıştaki düz `[DEV] max
  Update` ve `[DEV] perf` satırları özettir, uyarı değildir.
- Oyunu kapatacak bir durumda (yüklenirken / `Start` / `Update` hatası, 0,5 saniyeyi aşan çağrı, host cevabının
  geri çağrısında hata) çalıştırıcı bunu yazar, oyunu durdurur ve çıkış kodu 1 döner: betikli koşularda çıkış
  koduna bak.
- **Çok pencere.** Aynı makinedeki pencereler ortak bir dosya üzerinden konuşur (oda, hızlı maç, akış, sohbet):
  her pencereye ayrı `--name` ve `--store` ver. Penceresiz de çalışır. Eski odalar kafanı karıştırırsa projenin
  kullanıcı verisi klasöründeki `dev_net.txt`'yi sil (Godot'ta Project → Open User Data Folder).
- **Paketten deneme.** `--pck` paketteki dosyaları projedekilerin üstüne bindirir; pakette eksik bir dosya
  projeden bulunur ve hata gizlenir. Gerçek deneme için `new_game.sh` ile boş bir proje kur, `game/` klasörünü
  sil, zip'i bir yere aç ve `--pck=<açılan-yer>/bundles/android/game.pck` ile çalıştır.
- **Ekran görüntüsüne bak.** Her görsel değişiklikten sonra `--shot` ile en az iki yüzeyde (uzun telefon, tablet)
  görüntü al ve aç; metnin taşmadığını, düğmelerin güvenli alanda kaldığını gözünle gör. Penceresiz koşu mantığı
  dener, görüntüyü denemez.
- zsh'de `$TAPS` gibi bir değişken kelimelere bölünmez: çoklu `--tap` üretirken `${=TAPS}` kullan.
- `timeout` komutu her sistemde yoktur: koşuyu `--quit=t` ile kendisi bitirsin.
- Teşhis için `Log.info(...)` çıktıya yazar; yayından önce kaldır.

## 3. Taklidin kapsamı

Çalıştırıcı player değildir; "masaüstünde çalışıyor" telefonda çalıştığını **göstermez**. Neyin ölçülüp
taklit edildiğini, neyin edilmediğini bil.

**Player'la aynı davrananlar** (aynı sınama oyunu gerçek player'da ve çalıştırıcıda koşturularak karşılaştırıldı):

- Davranışların yüklenme sırası ve `Start`'ın çağrıldığı an, `Update` sırası, `Awake`'in çağrılmaması.
- Her dosyanın kendi ortamı; tanımsız adın `nil` olması; olmayan kitaplıklar (`os`, `io`, `require`, `utf8`…);
  3 argümanlı `print`.
- Köprü: tam sayı tutamaçlar, `get_` / `set_`'in yalnız özellik olması, değer çevirisi, Lua'ya yalnız düğümün
  geçmesi, açılamayan değerler, `new()`'in kuralları, kapalı sınıflar ve üyeler.
- 0,5 saniye bekçisi; oyunu kapatan ve yalnız günlüğe yazılan hatalar; kapanırken `OnDestroy`.
- Player'ın varsayılan kamerası ve ışığı.

**Çalıştırıcının bilerek farklı olduğu yerler:**

- Telefonun sessizce `nil` döndüğü köprü çağrısında **hata verir**.
- Hata satırı dosyadaki gerçek satırdır; telefonda bir fazlası yazar.
- Uygulamanın cevap vermediği durumda (`--host-dead`) 3 saniye bekler; telefonda bu süre 20 saniyedir.
- Sonu `(mock)` ile biten hata metinleri uydurmadır: hata metnine göre karar verme, koda göre ver.

**Taklit edilmeyenler** (yalnız telefonda denenir):

- Performans. Masaüstü ekran kartı telefonun onlarca katıdır: kare süresi, shader derleme takılması, bellek
  yalnız cihazda ölçülür ([performance.md](performance.md)).
- Yatay oyunun dik yüzeyde çeyrek tur döndürülmesi (çalıştırıcıda `--size=2400x1080` ile yatay yüzey açılır).
- Çoklu dokunma (fare tek parmaktır), sensörler, fotoğraf ve konum, titreşimin kendisi.
- Gerçek `Net` istekleri (hep `host_not_allowed` döner), satın alma, katalog çağrıları.
- Yetkili sunuculu oda (sunucu betiği çalışmaz), odanın sunucudaki ömrü, yakın masanın açan kişi çıkınca
  kapanması, sohbette kimin çevrimiçi olduğu ve geçmişin sayfalanması.
- Kullanıcıya izin sorulurken oyunun duraklaması; `viewTypeChange` olayı.
- `Json` çıktısında anahtar sırası ve sayı yazımı farklı olabilir: metni karşılaştırma, çözüp değerine bak.

Telefonda farklı davranan bir şey görürsen önce onu küçük bir deneme oyunuyla yalıt, sonra oyunu düzelt.

## 4. Sahne (.tscn) yazmak

Büyük ve havuzlu sahneleri elle değil Python'dan yaz: `tools/scenelib.py` (`add_ext`, `add_sub`, `node`, `mat`,
`label_settings`, `stylebox`, `ctrl`, `label`, `button`, `refs`, `limb_tf`, `write`; yardımcılar `v2`, `v3`,
`col`, `rgb`). Sahne betiğinde `from scenelib import *`. Sahneyi betikten üretmek havuzu (40 mermi, 60 düşman,
her biri dokusu ve çocuklarıyla) bir döngüyle kurmanı ve `refs` sözlüğünü aynı yerden yazmanı sağlar.

- Başlık `[gd_scene format=3]`; `load_steps` ve `uid` gerekmez.
- Node3D'de `position`, `rotation` (radyan, YXZ) ve `scale` doğrudan yazılır; dönüşüm matrisi gerekmez.
- Control: `layout_mode = 1`, `anchors_preset = -1`, `anchor_*`, `offset_*`. CanvasLayer'ın doğrudan çocukları
  `layout_mode = 3`. Label ve ColorRect'e `mouse_filter = 2`.
- Stil: `LabelSettings` (font, boyut, dış çizgi, gölge) ve `StyleBoxFlat` (köşe yarıçapı, kenarlık, gölge).
  Yazının rengi ve boyutu Lua'dan değişecekse `LabelSettings` yerine tema geçersiz kılmalarını kullan
  ([platform.md](platform.md) 5. bölüm).
- Kökün boyutu, ölçeği ve düğme isabeti Lua'dan hesaplanır: [platform.md](platform.md) 6. ve 7. bölüm.
  Ölçeklenen düğüm ortadan büyüsün diye sahnede `pivot_offset`'i boyutunun yarısı yap.
- Kilitli / boş yıldız gibi durumları ayrı doku yerine `modulate` ile karart; Lua doku atayamaz.
- 3B oyunda kameraya sahnede `current = true` yaz: yazmazsan oyun player'ın kamerasından görünür.

## 5. Görsel kalıplar

Görsel dilin nasıl seçileceği [design.md](design.md)'de, 3B varlık hattı [3d.md](3d.md)'dedir. Buradakiler Godot'ta
denenmiş ayarlardır.

- **Ortam:** `ProceduralSkyMaterial` + `Environment`; ton eşleme ACES, sis, parıltı. `sun_angle_max`'ı küçük tut
  (4 civarı; 20'de gökyüzü beyazlar). Parıltı tam ekran bir geçiştir: cihazda ölç.
- **Cephe ve zemin dokusu:** triplanar dünya UV'si (`uv1_triplanar` + `uv1_world_triplanar`). Kutular ölçeklense de
  doku bozulmaz.
- **Emisyon:** emisyon **dokusunu** triplanar ile birlikte kullanma (bütün yüzey parlar); aydınlık pencereyi
  albedoya çiz. Dokusuz düz emisyon rengi sorun çıkarmaz.
- **Okunurluk:** oyuncunun çarpacağı, toplayacağı, basacağı şey arka plandan renk ve malzeme olarak net ayrılsın.
- **Parçacık:** `CPUParticles2D/3D`, `one_shot`; tetiklemek için `restart()`. Hız hissi için kameraya bağlı,
  `local_coords` açık ince parçacıklar.
- **Gölge:** tek `DirectionalLight3D`, `directional_shadow_max_distance` ~90. Yönlü ışık gölgesi her gölge atan
  mesh'i bir kez daha çizer: arka planda ve küçük ayrıntıda `cast_shadow = 0`.
- **Ses:** `tools/assetlib.py` WAV üretir (`save_wav`, `shaped_noise`, `engine_loop`, `crash_snd`, `whoosh`,
  `blip`, `click`, `coin`). Adında `loop` ya da `engine` geçen WAV'ı `tools/fix_imports.py` kusursuz döngüye alır.
  Hazır ses kaynakları [design.md](design.md)'de.
- **Font:** Türkçe harfleri olmayan font kutucuk çizer; seçmeden önce `ğ ü ş ı ö ç İ` ile dene
  ([design.md](design.md)). Büyük CJK fontunu pakete koyma; gereken glifleri dokuya bas.

## 6. 2B görsel üretimi: SDF ve kabartma

Hazır varlık bulamadığın ya da oyuna özel olması gereken 2B görselleri (karo, taş, düğme, rozet, logo) düz çizim
yerine işaretli mesafe alanıyla (SDF, numpy + Pillow) üret. Kendi `tools/` betiğinde:

- **Şekil:** yuvarlak dikdörtgen, daire, altıgen, çokgen, doğru parçası, yıldız için SDF; birleşim / fark /
  kesişim ile bileşik şekil.
- **Kabartma:** SDF'den derinlik ve profille (yuvarlak ya da kubbe) ışıklı kabartma; yanında dolgu, dış çizgi,
  parıltı, gölge, katman bindirme ve kırpma.
- **Doku:** ahşap, çuha, taş, ışık havuzlu koyu zemin, fBm gürültü.
- **Yazı:** fonttan metin maskesi → oyulmuş ya da kabartmalı yazı (logo).
- **Koyu dış çizgi** (SDF'yi birkaç piksel genişletip koyu doldur) küçük boyutta okunurluğu sağlar.
- Dokuyu **2×** üret (tasarım 96 → 192 px), `TextureRect expand_mode = 1` küçültür; tam ekran dokuda 2× yapma.
  Renk varyantı gerekiyorsa dokuyu açık gri üret, Lua'da `self_modulate` ile boya.
- Basit ikonlar için `tools/assetlib.py`'de `radial_glow`, `star_icon`, `heart_icon` var.

## 7. Import ve paket ayarları

- `tools/fix_imports.py` dokuları kayıpsız yapar (`compress/mode=0`, mipmap açık); `game/textures/vram/`
  altındakileri VRAM sıkıştırmalı yapar. Tam ekran arka plan, atlas ve 512 px'ten büyük dokuları oraya koy.
- `project.godot`'taki `textures/vram_compression/import_etc2_astc=true` ve
  `editor/export/convert_text_resources_to_binary=false` satırlarını değiştirme: ilki Android paketi için
  gerekir, ikincisi sahnenin pakete düz metin olarak girmesini sağlar.
- `tools/build.sh` temiz bir kopyada çalışır (`addons`, `dev`, `tools`, `build`, `.godot` kopyalanmaz), `Android`
  ve `iOS` ön ayarlarıyla paketi üretir, denetler, `build/<klasör>.zip` yazar ([platform.md](platform.md) 10. bölüm).
- Paketin içini görmek için `tools/pck_list.py <pck>`. `.godot/imported/*` paketin doğal parçasıdır.

## 8. 2B'de performans kalıpları

Bütçe, ölçüm ve kabul ölçütleri [performance.md](performance.md)'dedir; buradakiler 2B'ye özel uygulamadır.

- Her `Godot.*` çağrısının ölçülür bir bedeli vardır (telefonda masaüstünün katları). Çalıştırıcı çıkışta
  `perf:` satırında kare başına çağrı sayısını yazar.
- Değişmeyen değeri yeniden gönderme: son değeri sakla, aynıysa çağırma (görünürlük, konum, boyut, metin).
- Duran nesneyi güncelleme; yalnız hareket ya da animasyon varken çağır.
- Süs animasyonlarını (dönen para, bulut, sallanan uzuv) 2–4 karede bir ve sırayla güncelle (`(kare + i) % 2`).
- Ağaçta arama yapma; düğümleri `Start`'ta bir kez `Godot.child` ile al.
- **Ön ısıtma:** özel `ShaderMaterial` taşıyan düğümleri yükleme perdesinin arkasında bir kez görünür kıl, sonra
  gizle.
- **Ekranı okuyan shader kullanma** (`hint_screen_texture`, bulanıklık): bulanık kutu yerine yarı saydam panel;
  bulanık görünüm gerekiyorsa dokuya pişir.
- **Üst üste çizim:** üst üste binen büyük saydam yüzeylerden kaçın; tam ekran saydamlık yalnız menüde.
- **Çöp:** her köprü çağrısının `{ x =, y = }` tablosu çöp üretir; önce çağrı sayısını düşür, sonra sıcak döngüde
  tek bir tabloyu yeniden kullan.
- Sonsuz ilerleyen oyunda dünyayı değil oyuncuyu ve kamerayı ilerlet; geçilen havuz nesnelerini öne taşı.
- Çok sayıda çarpışmayı Lua'da hesapla ([platform.md](platform.md) "Fizik ve çarpışma").

## 9. Lua ve sahne tuzakları

- **`z_index` arayüzün üstüne çıkar:** pozitif `z_index` verilen düğüm aynı CanvasLayer'daki menü panellerinin
  üstünde çizilir. Oyun alanının kök düğümüne sahnede negatif `z_index` ver; çocuklar göreli kalır.
- **Lua'dan canvas shader'a veri = `self_modulate`:** malzemeye erişilemez ama canvas shader `vertex()` içinde
  `COLOR`'ı okuyabilir (`varying vec4 Q; Q = COLOR; COLOR = vec4(1.0);`). Nesne başına sabit parametreler ayrı
  `ShaderMaterial` alt kaynağıdır. Üst düğümlerin `modulate`'i de çarpılır. Telefonda doğrulanmadı: kullanmadan
  önce cihazda dene.
- **Dokusu sahnede sabit düğümlerle rastgelelik:** doku Lua'dan atanamaz; karıştırılan şey düğümlerin konumudur
  (kart, taş, karo). Çok yüzlü tek doku için `frame` / `frame_coords` kullan.
- Lua'da yerel değişkene `pairs`, `next`, `type` gibi ad verme (`local pairs = 0` yineleyiciyi gölgeler).
- **İlk davranışın `Start`'ında yayılan olayı sonraki davranış duymaz** ([platform.md](platform.md) 3. bölüm).
- Deneme bayrakları (`DEBUG_OLUMSUZ`, `DEBUG_OTOMATIK`) dosyanın başında dursun; yayından önce `false`.

## 10. Denenmiş kalıplar

- **Dokunduğun yere yürü:** dokunmayı zemin düzlemine çevir; çarpışma daire–AABB.
- **Sonsuz zemin:** kamerayı izleyen zemin, düşman havuzu, süsleri hücre özetiyle (hash) yerleştir.
- **Sıra tabanlı oyun:** kural motoru ve yapay zekâ Lua'da, sıra akışı `Game.run` + `Wait` ile
  ([sdk.md](sdk.md)).
- **Virajlı yol:** yolun merkezini ilerleme ekseninin fonksiyonu olarak tanımla; rampa ve sıçrama aynı
  fonksiyondan gelir.
- **Bölüm tablosu:** bölümleri bir tabloda tut ve çözülebilir olduklarını kendi betiğinle (çözücü, benzetim)
  denetle; çözülemeyen bölüm yayına girmesin ([depth.md](depth.md)).
