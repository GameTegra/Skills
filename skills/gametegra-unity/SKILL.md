---
name: gametegra-unity
description: "GameTegra uygulamasında çalışan Unity oyunu yapar: fikir ve derinlik, görsel tasarım, Lua 5.4 mantığı, Unity 2022.3 prefab'ı ve AssetBundle paketi, U.* köprüsü, platform SDK'sı (Storage, Leaderboard, Ads, User, Touch, Multiplayer, Chat), hızlı maç, kodlu oda, oda daveti, Bluetooth ile yakındakilerle oynama, internetsiz oynama ve 3B varlık hattı. Kullanıcı GameTegra için Unity oyunu ya da mini oyun istediğinde; bir GameTegra Unity oyununu düzeltmek, derinleştirmek, güzelleştirmek, çok oyunculu yapmak ya da hızlandırmak istediğinde; miniapp.yaml, LuaBehaviour, U.* köprüsü, AssetBundle ya da SDK fonksiyon adları sorulduğunda; oyun telefonda açılmadığında, pembe göründüğünde ya da sessizce bozulduğunda bu beceriyi kullan, kullanıcı beceriyi adıyla anmasa da. Tek mekanikli basit oyun üretmez: fikri önce derinlik testinden geçirir. Godot oyunu için gametegra-godot."
---

# GameTegra oyunu: Unity

GameTegra bir mobil uygulamadır; oyunlar uygulamanın içindeki **native player**'da açılır. Unity oyunu bir
**AssetBundle** paketidir: içinde tek bir prefab vardır, mantığı **Lua 5.4** ile yazılır, platformla (kayıt,
sıralama, reklam, çok oyunculu) Lua SDK'sı üzerinden konuşur. Bu beceri o oyunu fikirden pakete götürür.

Hedef, mağazadaki oyunların yanında durabilen bir oyundur: derinliği olan bir tasarım, kendine ait bir yüz,
telefonda akıcı ve hatasız çalışan bir paket. Hızlı bir demo değil.

## Önce bunu bil

- **Telefonda oyunun C#'ı çalışmaz.** Bundle kod taşımaz. Prefab'ın kökündeki `LuaBehaviour` bir Lua metnini
  çalıştırır; Lua nesneleri `U.*` köprüsüyle sürer. C# yalnız editörde, sahneyi kurmak ve paketlemek için yazılır.
- **Player kapalı bir ortamdır.** Oyun kendi sahnesinin dışına, dosyaya, ağa, cihaz bilgisine doğrudan erişemez;
  çalışma anında kaynak yüklenmez. Görünen her şey prefab'da hazır durur; Lua gösterir, gizler, taşır, yazar.
- **Sessiz bozulma ve ani kapanma birlikte vardır.** Bileşen üyesini yanlış tutamaçla çağırmak hiçbir şey yapmaz
  ve `nil` döner; `nil` olan bir üyeyi çağırmak ise oyunu kapatır.
- **Platform çağrıları geri çağrılıdır** (`cb(ok, data)`), geç gelir, reddedilebilir, internet yokken susar.
- **Bu depoda Unity şablonu ve masaüstü çalıştırıcısı yoktur.** Player'ın beklediği sözleşme
  [references/platform.md](references/platform.md) 2. bölümdedir; projeyi, sahne üreticini ve paketleyicini ona
  göre kendin kurarsın. Kurallar bilgisayarda `lua5.4` ile, görüntü telefonda denenir.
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

1. **Unity 2022.3.62f3, gama renk uzayı, yerleşik çizim hattı.** Başka sürümün paketi açılmaz ya da pembe çıkar.
2. **Prefab'da kendi `MonoBehaviour`'un olmaz**; TextMeshPro da olmaz. uGUI olayları (`Button` tıklaması) Lua'ya
   ulaşmaz: düğmeyi dokunma konumuyla Lua sınar.
3. **Tek prefab, kökünde tek `LuaBehaviour`.** İkinci bileşen ikinci Lua makinesidir; dosyaları paketlemede tek
   metinde birleştir.
4. **Önce bileşeni al.** `refs.ad` GameObject tutamacıdır; bileşen üyeleri `U.GetComponent` ile alınan tutamaçla
   çağrılır. Tutamaçları `Start`'ta bir kez al.
5. **Listede olmayan köprü üyesini çağırma.** [references/platform.md](references/platform.md) 5. bölümdeki
   tabloda olmayan üyeyi kullanmadan önce varlığını sına; `nil` çağrısı oyunu kapatır.
6. **Açılışı hiçbir host cevabına bağlama.** Varsayılanla başla; cevap gelince güncelle. Geri çağrıda önce `ok`
   ve `type(data)` bak: geri çağrının içindeki hata oyunu kapatır.
7. **Oyun internetsiz ve her servis reddedilmişken de oynanır** ([references/offline.md](references/offline.md)).
   Kayıt gelmeden üstüne yazma: oyuncunun ilerlemesini silersin.
8. **Yaşam işlevlerinde tek çağrı 0,5 saniyeyi aşarsa oyun kapanır.** Ağır işi karelere böl.
9. **Sahne ayarları prefab'a girmez.** Ortam ışığını ve sisi Lua `Start`'ta kur; shader'da elle sRGB çevirme.
10. **Kuralları görüntüden ayır.** Kurallar `U.*` ve SDK çağırmayan saf Lua'da durur, `lua5.4` ile denenir ve
    benzetimle ölçülür ([references/depth.md](references/depth.md) 2. ve 9. bölüm).
11. **Denemeden "çalışıyor" deme.** Görüntü yalnız telefonda görülür; çok oyunculu iki gerçek telefonda denenir.
    Telefonda denemediğin şeyi teslimde açıkça söyle.

## İş akışı

1. **Fikir ve kapsam.** Derinlik testi, asgari kapsam, ekran akışı: [references/depth.md](references/depth.md).
   Çok oyunculuysa önce aktarıcı mı yetkili sunucu mu kararını ver
   ([references/multiplayer.md](references/multiplayer.md) 1. bölüm).
2. **Tasarım turu.** [references/design.md](references/design.md): rakip incelemesi, yön, `STIL.md`, varlık
   kaynakları (yalnız özgür lisanslı kaynaklar; betikler `scripts/` altında).
3. **Projeyi kur.** Unity 2022.3.62f3 ve araçlar: [references/unity.md](references/unity.md) "Kurulum".
   `LuaBehaviour` kalıbı, Lua'yı `TextAsset` yapmak, proje düzeni:
   [references/platform.md](references/platform.md) 2. bölüm.
4. **Kuralları yaz ve ölç.** Saf Lua; botlar ve görselsiz benzetimle zorluk
   ([references/depth.md](references/depth.md) 9. bölüm).
5. **Sahne üreticisini yaz.** Prefab koddan kurulur, havuzlanır, Lua'ya tutamaçla verilir:
   [references/unity.md](references/unity.md) "Sahne üreticisi". 3B varlık hattı, shader ve bütçe:
   [references/3d.md](references/3d.md). His ve ses: [references/design.md](references/design.md) 4–5. bölüm.
6. **Lua'yı yaz.** Köprü, ekran, dokunma, güvenli alan: [references/platform.md](references/platform.md)
   4–8. bölüm.
7. **Platformu bağla.** Kayıt, sıralama, reklam, dil, görevler: [references/sdk.md](references/sdk.md) ve
   [references/depth.md](references/depth.md) 4–6. bölüm. Çok oyunculu:
   [references/multiplayer.md](references/multiplayer.md).
8. **Paketle.** Paketleyicinin adımları, denetimleri ve paketin biçimi:
   [references/platform.md](references/platform.md) 10. bölüm. Derleme günlüğünde `Shader error in` varsa paketi
   verme.
9. **Dene ve ölç.** Kurallar `lua5.4` ile; görüntü, dokunma, performans telefonda, oyunun içindeki teşhis
   paneliyle ([references/platform.md](references/platform.md) 11. bölüm,
   [references/performance.md](references/performance.md)).
10. **Teslim.** [references/depth.md](references/depth.md) 13. bölümdeki listeyi gez ve aşağıdaki raporu yaz.

## Teslim raporu

Kısa ve dürüst yaz:

- Ne yapıldı: kapsam, sistemler, ekranlar; kullanıcının isteğine göre neyin eklendiği ya da eksik bırakıldığı.
- Nasıl denendi: kural testleri, benzetimin sonucu, paketleyicinin denetimi, hangi platformların bundle'ı üretildi.
- **Ne denenmedi:** telefonda açılmadıysa "telefonda denenmedi"; iOS'ta denenmediyse o; çok oyunculu iki
  telefonda denenmediyse o; ölçülmeyen performans.
- Varlıkların kaynağı ve lisansı (`STIL.md`).

## Başvurular

| Dosya | Ne zaman oku |
| --- | --- |
| [references/platform.md](references/platform.md) | Proje kurmadan ve Lua yazmadan önce: player'ın sözleşmesi, prefab, Lua kuralları, `U.*` köprüsü ve doğrulanmış üyeler, ekran, dokunma, `miniapp.yaml`, paket, sık hatalar |
| [references/unity.md](references/unity.md) | Kurulum, sahne üreticisi, editör ve Lua tuzakları, bölüm doğrulama |
| [references/3d.md](references/3d.md) | 3B: içe aktarma biçimleri, Lua'dan animasyon, Blender hattı, boya maskesi, shader kalıpları, bütçe, gama |
| [references/sdk.md](references/sdk.md) | Bir platform çağrısı yazarken: her SDK adı, imzası, cevabı, hatası; host metot adları |
| [references/depth.md](references/depth.md) | Fikri tartarken ve oyunu "oyun" yapan katmanı kurarken: çıta, mimari, ekran akışı, meta sistemler, zorluk ölçümü, teslim listesi |
| [references/design.md](references/design.md) | Görsel karar, his, ses ve ücretsiz varlık kaynakları |
| [references/multiplayer.md](references/multiplayer.md) | Oda, hızlı maç, davet, akış, Bluetooth ile yakın oyun, yetkili oda |
| [references/offline.md](references/offline.md) | İnternetsiz oynama ve ilerlemeyi silmeyen kayıt |
| [references/performance.md](references/performance.md) | Donma ve FPS: nedenler, bütçeler, cihazda ölçüm (sayılar Godot paketleriyle ölçüldü; ilkeler ortaktır) |

## Betikler

`scripts/kenney.py`, `scripts/polyhaven.py`, `scripts/sheet.py`: CC0 varlık seçimi ve önizleme sayfası
([references/design.md](references/design.md) 6. bölüm).
