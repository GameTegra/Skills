---
name: gametegra-godot
description: "GameTegra uygulamasında çalışan Godot oyunu yapar: fikir ve derinlik, görsel tasarım, Lua 5.4 mantığı, Godot 4.6.1 sahnesi, platform SDK'sı (Storage, Leaderboard, Ads, User, Touch, Multiplayer, Chat), hızlı maç, kodlu oda, oda daveti, Bluetooth ile yakındakilerle oynama, internetsiz oynama, masaüstünde deneme, performans ölçümü ve .pck paketi. Kullanıcı GameTegra için oyun ya da mini oyun istediğinde; bir GameTegra Godot oyununu düzeltmek, derinleştirmek, güzelleştirmek, 3B ya da çok oyunculu yapmak, hızlandırmak istediğinde; miniapp.yaml, LuaBehaviour, Godot.* köprüsü ya da SDK fonksiyon adları sorulduğunda; oyun telefonda açılmadığında ya da sessizce bozulduğunda bu beceriyi kullan, kullanıcı beceriyi adıyla anmasa da. Tek mekanikli basit oyun üretmez: fikri önce derinlik testinden geçirir. Unity oyunu için gametegra-unity."
---

# GameTegra oyunu: Godot

GameTegra bir mobil uygulamadır; oyunlar uygulamanın içindeki **native player**'da açılır. Godot oyunu bir
`.pck` paketidir: sahneleri Godot 4.6.1 ile kurulur, mantığı **Lua 5.4** ile yazılır, platformla (kayıt, sıralama,
reklam, çok oyunculu) Lua SDK'sı üzerinden konuşur. Bu beceri o oyunu fikirden pakete götürür.

Hedef, mağazadaki oyunların yanında durabilen bir oyundur: derinliği olan bir tasarım, kendine ait bir yüz,
telefonda akıcı ve hatasız çalışan bir paket. Hızlı bir demo değil.

## Önce bunu bil

- **Mantık Lua'dır, GDScript değil.** Sahnedeki davranış düğümü bir Lua dosyasını çalıştırır; Lua düğümleri
  `Godot.*` köprüsüyle sürer. Pakette `.gd` olmaz.
- **Player kapalı bir ortamdır.** Oyun ağaca, pencereye, dosyaya, ağa doğrudan erişemez; sinyal, Tween ve çalışma
  anında kaynak yükleme yoktur. Görünen her şey sahnede hazır durur; Lua gösterir, gizler, taşır, yazar.
- **Köprü telefonda hata vermez.** Yanlış ad, kapalı sınıf, boş tutamaç `nil` döner ya da hiçbir şey yapmaz; oyun
  yanlış değerle sürer. Bu yüzden masaüstü çalıştırıcısı aynı durumlarda **durur**: oradaki her hata ve `[DEV]`
  uyarısı telefonda sessizce bozulacak bir yerdir.
- **Platform çağrıları geri çağrılıdır** (`cb(ok, data)`), geç gelir, reddedilebilir, internet yokken susar.
- Yeni çok oyunculu özellikler (her zaman oda veren hızlı maç, oda daveti, Bluetooth oyunu, yetkili oda)
  uygulamanın Aralık 2026 kodundadır; yayınlanmış uygulamada henüz olmayabilir. Oyun bunları çalışma anında
  yoklar ([references/multiplayer.md](references/multiplayer.md)).

## Çıta

- **Basit oyun yapılmaz.** Tek mekanik + tek ekran + skor sayacı bir oyun değil teknik demodur. Fikri
  [references/depth.md](references/depth.md) 1. bölümdeki testten geçir; geçmiyorsa isteği reddetme, **kapsamı
  büyüt** ve ne eklediğini kullanıcıya bir paragrafla söyle. Kullanıcı kapsamı açıkça daraltırsa istediğini yap
  ve neyin eksik kaldığını teslimde söyle.
- **Arayüz ve modeller oyunun yarısıdır.** Düz gri zemin, varsayılan yazı, kutu modeller "ödev" gibi durur.
  Varlık üretmeden önce tasarım turunu yap ([references/design.md](references/design.md) 1. bölüm): rakip
  incelemesi (yalnız görsel dil için; oyun kopyalanmaz), yön kararı, oyunun `STIL.md` dosyası.
- **Belirli bir oyunun kopyası yapılmaz.** Referans alınan şey türdür; ad, tema, mekanik ayrıntısı ve bütün
  görseller özgün olur.

## Altın kurallar

Her biri telefonda yaşanmış bir bozulmanın karşılığıdır; nedenleri başvurularda yazar.

1. **Çalıştırıcının çıktısı temiz olmadan paket üretme.** Hata ya da `[DEV]` uyarısı = telefonda sessiz bozulma.
2. **`get_X` / `set_X` yalnız özelliktir.** `get_child_count`, `get_node`, `set_deferred` gibi metotlar köprüden
   çağrılamaz, `nil` döner. Vektör ve renk **adlı** tabloyla yazılır (`{ x = 5, y = 7 }`); `{ 5, 7 }` etkisizdir.
3. **Her şeyi sahnede kur, havuzla.** `new()` ile üretilen düğüm yüklenirken ve `Start`'ta ağaca girmez;
   `add_child`, `duplicate`, sinyal, Tween yoktur.
4. **Açılışı hiçbir host cevabına bağlama.** Varsayılanla başla; cevap gelince güncelle. Geri çağrıda önce `ok`
   ve `type(data)` bak: geri çağrının içindeki hata oyunu kapatır.
5. **Oyun internetsiz ve her servis reddedilmişken de oynanır** ([references/offline.md](references/offline.md)).
   Kayıt gelmeden üstüne yazma: oyuncunun ilerlemesini silersin.
6. **Tek çağrı 0,5 saniyeyi aşarsa oyun kapanır.** Ağır işi (bölüm üretimi, yapay zekâ araması) karelere böl.
7. **Yüzey ölçeksiz pikseldir.** Yerleşimi Lua kurar; öğeler kenarlara çapalanır; güvenli alan ve menü düğmesinin
   köşesi boş bırakılır. En az iki yüzeyde (uzun telefon, tablet) ekran görüntüsüne **bak**.
8. **Kuralları görüntüden ayır.** Kurallar saf Lua'da durur, benzetimle ölçülür
   ([references/depth.md](references/depth.md) 2. ve 9. bölüm); çok oyunculuda aynı kurallar iki telefonda aynı
   sonucu verir.
9. **Ölçmeden "akıcı", denemeden "çalışıyor" deme.** Performans cihazda ölçülür
   ([references/performance.md](references/performance.md)); çok oyunculu iki gerçek telefonda denenir. Telefonda
   denemediğin şeyi teslimde açıkça söyle.

## İş akışı

1. **Fikir ve kapsam.** Derinlik testi, asgari kapsam, ekran akışı: [references/depth.md](references/depth.md).
   Çok oyunculuysa önce aktarıcı mı yetkili sunucu mu kararını ver
   ([references/multiplayer.md](references/multiplayer.md) 1. bölüm).
2. **Tasarım turu.** [references/design.md](references/design.md): rakip incelemesi, yön, `STIL.md`, varlık
   kaynakları (yalnız özgür lisanslı kaynaklar; betikler `scripts/` altında).
3. **Projeyi kur.**

   ```sh
   <skill>/scripts/new_game.sh ~/oyunlar/<klasör> "Görünen Ad"     # Godot 4.6.1; ayrıntı references/godot.md 1. bölüm
   cd ~/oyunlar/<klasör> && godot --headless --path . -- --quit=3   # şablon çalışıyor mu
   ```

4. **Kuralları yaz ve ölç.** Saf Lua; botlar ve görselsiz benzetimle zorluk
   ([references/depth.md](references/depth.md) 9. bölüm).
5. **Sahneyi ve görünümü kur.** Sahne dosyası, görsel kalıplar: [references/godot.md](references/godot.md)
   4–8. bölüm; 3B ise [references/3d.md](references/3d.md); his ve ses
   [references/design.md](references/design.md) 4–5. bölüm. Köprü kuralları:
   [references/platform.md](references/platform.md).
6. **Platformu bağla.** Kayıt, sıralama, reklam, dil, görevler: [references/sdk.md](references/sdk.md) ve
   [references/depth.md](references/depth.md) 4–6. bölüm. Çok oyunculu:
   [references/multiplayer.md](references/multiplayer.md).
7. **Dene.** Aşağıdaki koşuların hepsi hatasız ve uyarısız bitmeli (bayraklar
   [references/godot.md](references/godot.md) 2. bölüm):

   ```sh
   godot --headless --path . -- --quit=20 --tap=1:0.5:0.5 ...        # tam bir oyun turu (kendi dokunuşların)
   godot --headless --path . -- --quit=20 --offline ...              # internet yok
   godot --headless --path . -- --quit=20 --host-dead ...            # uygulama cevap vermiyor
   godot --headless --path . -- --quit=20 --hide=5:3 --ads-fail --consent-deny --lang-en ...
   godot --path . -- --size=1080x2400 --shot=3:"$PWD/uzun.png" --quit=4      # sonra aç ve bak
   godot --path . -- --size=1536x2048 --shot=3:"$PWD/tablet.png" --quit=4
   ```

   Çok oyunculuda iki pencere (`--name`, `--store`), `--net-loss`, `--sock-dead`; yakın oyunda `--bt-off`,
   `--bt-denied`, `--nearby-failed`; davette `--invite`.
8. **Ölç.** [references/performance.md](references/performance.md): bütçeler, yükleme perdesi, cihazdaki ekran
   raporu.
9. **Paketle ve paketten çalıştır.**

   ```sh
   tools/build.sh                                  # build/<klasör>.zip; denetimden geçmezse çıkış kodu 1
   ```

   Paketin kendisini çalıştırıcıda `--pck` ile aç ([references/godot.md](references/godot.md) 2. bölüm).
10. **Teslim.** [references/depth.md](references/depth.md) 13. bölümdeki listeyi gez ve aşağıdaki raporu yaz.

## Teslim raporu

Kısa ve dürüst yaz:

- Ne yapıldı: kapsam, sistemler, ekranlar; kullanıcının isteğine göre neyin eklendiği ya da eksik bırakıldığı.
- Nasıl denendi: hangi çalıştırıcı koşuları, benzetimin sonucu, paketten çalıştırma.
- **Ne denenmedi:** telefonda açılmadıysa "telefonda denenmedi"; çok oyunculu iki telefonda denenmediyse o;
  ölçülmeyen performans.
- Varlıkların kaynağı ve lisansı (`STIL.md`).

## Başvurular

| Dosya | Ne zaman oku |
| --- | --- |
| [references/platform.md](references/platform.md) | Lua ya da sahne yazmadan önce: player'ın kuralları, köprü, ekran, dokunma, güvenli alan, `miniapp.yaml`, paket, sık hatalar |
| [references/sdk.md](references/sdk.md) | Bir platform çağrısı yazarken: her SDK adı, imzası, cevabı, hatası; host metot adları |
| [references/depth.md](references/depth.md) | Fikri tartarken ve oyunu "oyun" yapan katmanı kurarken: çıta, mimari, ekran akışı, meta sistemler, zorluk ölçümü, teslim listesi |
| [references/design.md](references/design.md) | Görsel karar, his, ses ve ücretsiz varlık kaynakları |
| [references/multiplayer.md](references/multiplayer.md) | Oda, hızlı maç, davet, akış, Bluetooth ile yakın oyun, yetkili oda |
| [references/offline.md](references/offline.md) | İnternetsiz oynama ve ilerlemeyi silmeyen kayıt |
| [references/godot.md](references/godot.md) | Kurulum, masaüstü çalıştırıcısı ve taklidinin kapsamı, sahne dosyası yazmak, Godot tuzakları |
| [references/3d.md](references/3d.md) | 3B oyun: bütçe, mimari, varlık hattı, teknik kalıplar |
| [references/performance.md](references/performance.md) | Donma ve FPS: nedenler, bütçeler, ölçüm, kabul |

## Betikler ve şablon

| Yol | Ne |
| --- | --- |
| `scripts/new_game.sh` | Şablondan çalışır bir proje kurar |
| `scripts/kenney.py`, `scripts/polyhaven.py`, `scripts/sheet.py` | CC0 varlık seçimi ve önizleme sayfası ([references/design.md](references/design.md) 6. bölüm) |
| `template/dev/` | Masaüstü çalıştırıcısı ve SDK taklidi (pakete girmez) |
| `template/tools/build.sh` | Paketler ve paketi denetler |
| `template/tools/scenelib.py`, `assetlib.py` | Sahne dosyası ve basit ses / görsel üretimi için yardımcılar |
