# Mobil performans standardı (Android öncelikli)

Hedef: görsel olarak zengin bir oyun bile **akıcı** olsun. Asıl dertler Android'de takılma, donma ve dalgalı FPS.
Bu dosya 2B ve 3B için **tek** performans kaynağıdır: bütçe, kabul kriteri ve ölçüm yöntemi yalnız burada
tanımlanır. Motora özel dosyalar (3B için [3d.md](3d.md)) sayı tekrarlamaz, buraya bağlanır; çelişki görürsen
**bu dosya geçerlidir**. Bir oyunu 3B'ye çevirirken sıra: önce bu dosya, sonra 3d.md.

Görsel kalite birinci sınıf hedeftir; kısıt ölçülmüş bütçedir. Pahalı bir özellik bütçenin içinde kaldığını cihazda
ölçtüysen kullanılır. Bu dosyadaki sayılar Godot paketleriyle ölçüldü; ilkeler ve kök nedenler motordan bağımsızdır,
motora özel ayar ve adlar "Godot" diye işaretli.

## Cihaz ölçümleri (2026-10-04, gerçek iOS + Android)

İki benchmark probu (yükü kendiliğinden artıran bir 2B ve bir 3B paket, oyun içi telemetriyle) iOS ve Android'de
koşuldu. Bulgular buradaki kuralların **ölçülmüş** temeli:

| | iOS 3B | Android 3B | iOS 2B | Android 2B |
| --- | --- | --- | --- | --- |
| Steady-state FPS | 60 | 59 | 60 | 52 (en kötü **42**) |
| <17 ms kare | %99 | %97 | %98 | **%40** |
| Açılış shader derleme (tek takılma) | 133 ms | 127 ms | 133 ms | 133 ms |
| En ağır yükte | 220 mesh + 221 köprü çağrısı = 60 | aynı = 59 | 280 saydam sprite + ~560 çağrı + blur = 60 | aynı = **42-45** |

**Çıkarımlar (bu dosyanın kuralları bunlara dayanıyor):**

1. **Tek evrensel donma = açılış shader derlemesi (~130 ms), dört koşuda da.** Ön ısıtma steady-state'i
   temizler ama **ilk gerçek çizim karesini maskelemez** → gerçek bir **yükleme perdesi** şart (aşağıda).
2. **iOS pratikte iki modda da kusursuz** (Metal fill + çok çizim çağrısını yutuyor). **Android referans alınmalı.**
3. **3B steady-state ucuz:** 220 çizim çağrısı + 221 köprü çağrısı/kare bile 60 fps. Ama Android'de bütçenin
   (≤ 80 3B çizim çağrısı) **üstünde** hafif judder çıktı (%3 kare 17-33 ms, 59≠60 frame pacing); iOS'ta çıkmadı.
   Bütçe doğru.
4. **Android 2B'nin asıl düşmanı = saydam overdraw + yüksek çağrı birleşimi.** iOS 280 saydam sprite + blur'da
   60; Android 200 sprite'ta 56, 280'de **42**. Üst üste binen büyük saydam sprite + ~400+ çağrı Android fill-rate'ini doldurdu.
5. **Ekranı okuyan blur Android'de pahalı:** −11 fps + **82 ms etkinleşme takılması**; iOS'ta bedava.
6. **"Köprü çağrısı ≤ 20-30/kare" fazla temkinliymiş.** Gerçek: 221 çağrı = 60 fps. Yeni eşik "Bütçeler"de.

### Yükleme perdesi (açılış shader derlemesini maskele): evrensel, cihazda doğrulandı

3B proba eklenip bir Android telefonda ölçüldü: perdesiz sürümde en kötü kare (**127 ms**) oynanışın
başında görünürken, perdeli sürümde aynı ~140 ms derleme yükleme fazına (perde arkasına) kaydı, oynanışın ilk karesi
**16 ms** oldu, oynanış fazlarında > 33 ms kare **0**. Takılma oyuncudan gizlendi.

Açılışta ilk çizim karesi ~130 ms sürer (tüm malzemelerin ilk derlemesi). Oyunu hemen başlatma:

- İlk karede oynanış yerine **tam ekran opak perde** (düz renk panel + "YÜKLENİYOR") göster.
- Perde arkasında, kadraj içinde ama görünmez, **sonradan kullanılacak her malzemeyi/shader'ı bir kez çizdir**
  (3B: zeminin altında; 2B: perdenin altında kalan bir karede). Büyük dokuları da bu karede yükle.
- Birkaç kare (ör. 0,3-0,5 sn) bekle, sonra perdeyi kaldırıp oynanışı başlat. Donma perdenin arkasında kalır.
- Oyunun hazır olduğunu platforma perde kalkınca bildir (çağrı [sdk.md](sdk.md)'de). Ölç: ilk kare hâlâ ~130 ms
  olabilir ama oyuncu perdeyi görür; oynanışın ilk karesi birkaç ms olur.

## Temel kısıt: oyun player'ın içinde çalışır

Oyun bağımsız bir uygulama değil; GameTegra player'ının sahnesinin **içine** konan pakettir ([platform.md](platform.md)).
Sonuç: **render düzeyi ayarları oyunun değil, player'ındır.** Oyunun **gerçek kaldıraçları**: sahne içeriği, kameraya
bağladığı ortam (environment), malzeme/shader piksel maliyeti, görünür çizim çağrısı, overdraw/saydamlık, kare başı
köprü çağrısı, doku/bellek.

**Godot:**

- `project.godot`'taki `rendering/*` (MSAA, `scaling_3d`, `max_fps`, vsync, gölge atlası boyutu, glow/SSAO
  varsayılanları) **yalnız masaüstü dev ortamını** etkiler. Player açılışta kendi `project.binary`'sini okur;
  `load_resource_pack` oyunun ayarlarını **yeniden yüklemez**. Bu ayarlarla cihazda FPS kazanmayı bekleme (dev'de
  görünür, cihazda büyük olasılıkla etkisiz; şüphedeysen cihazda doğrula).
- Lua görünüm (viewport) ve pencere ayarlarına ulaşamaz ([platform.md](platform.md) 5. bölüm): çözünürlüğü ya da
  3B ölçeğini oyundan düşüremezsin. Kaldıraç sahnenin kendisidir.

## İki problem, iki avlanma

| Problem | Belirti | Nerede aranır |
| --- | --- | --- |
| **Donma (takılma)** | Ani tek kare takılma; ilk açılışta/ilk efektte sıçrama | Shader derleme, doku yükleme, tek büyük Update, GC |
| **Sürekli/dalgalı FPS** | Oyun boyunca düşük akıcılık | Overdraw/saydamlık, çizim çağrısı, piksel shader, ışık/gölge, üçgen |

Maliyet sırası (düşük seviye Android GPU): (1) piksel başına iş × ekran alanı → **overdraw ve fill-rate**,
(2) çizim çağrısı, (3) köprü çağrısı, (4) üçgen. Önce fill-rate'i düşür.

## Donma nedenleri ve çözümleri

### 1. Shader derleme takılması: evrensel kural (2B + 3B)

Mobil renderer her **benzersiz malzemeyi/shader'ı ilk çizimde** derler; cihazda görülebilir donma. Ölçüldü: açılışta
ilk çizim karesi iOS + Android'de ~130 ms. Çözüm iki katmanlı: (a) **yükleme perdesi** ile ilk kareyi maskele
(yukarıda; donmayı oyuncudan gizler), (b) sonradan görünecek her malzemeyi perde arkasında **bir kez çizdir**
(ön ısıtma; steady-state'i temizler). Yalnız ön ısıtma yetmez: ilk kare yine ~130 ms sürer.

- **3B:** her malzemeyi kadraj içinde ama gizli yerde (zeminin altında) bir kez göster ([3d.md](3d.md)).
- **2B:** özel shader taşıyan her düğümü (bildirim kutusu, oyuna özel shader'lar) menü/yükleme sırasında bir kez
  görünür kıl, sonra gizle.
- Oyun başlarken kısa bir yükleme perdesi arkasında tüm benzersiz malzemeleri bir tur çizdir; böylece oynanış
  sırasında derleme donması olmaz.
- **Özel shader'ı az kullan.** Her yeni shader = yeni derleme riski. Statik efekti (bulanıklık, gradyan, kabartma)
  **dokuya pişir** (ör. PIL/numpy betiğiyle), çalışma anında shader'la üretme.
- **Godot:** varsayılan canvas shader'ı (çoğu `Label` / `ColorRect` / `TextureRect`) derleme takılması yapmaz;
  ön ısıtma yalnız özel `ShaderMaterial` ve büyük dokular için gerekir.

### 2. Doku yükleme ve VRAM

- Kayıpsız doku ilk kullanımda ham RGBA olarak VRAM'e yüklenir; **büyük/çok sayıda dokuda** yükleme donması +
  sıkıştırmasız örnekleme (fill-rate) olur.
- **Kural:** küçük UI ikonları kayıpsız kalabilir; **büyük dokular** (≥ 512 px, tam ekran arka plan, atlas)
  VRAM sıkıştırmalı (ETC2/ASTC) olur. Tek paket hem iOS hem Android'de çalışır.
- Dokuyu 2× üretip küçültmek keskinlik verir ama VRAM'i 4'e katlar. Tam ekranı kaplayan dokuda 2× yapma;
  gerçek ekran boyutuna yakın üret.
- Toplam doku belleğini birkaç yüz KB ile birkaç MB arasında tut. Kullanılmayan varyant düğümleri çizilmez ama
  dokuları VRAM'de yer tutar; gereksiz varyant üretme.
- **Godot:** kayıpsız = `compress/mode=0`. Büyük dokuları `game/textures/vram/` altına koy; `tools/fix_imports.py`
  bunlara VRAM sıkıştırma (`compress/mode=2`) uygular.

### 3. Tek Update'in kare bütçesini aşması

- Player, tek bir `Start`/`Update` 0,5 sn'yi aşarsa oyunu kapatır ([platform.md](platform.md)). Hedef: kare başı birkaç ms.
- Uzun hesabı (seviye üretimi, yapay zekâ, karıştırma) karelere dilimle (Godot paketinde `Game.run` + `Wait(0)`,
  [sdk.md](sdk.md)). Dilim boyunu `dt`'ye göre uyarla: kare uzadıysa küçült, rahatsa büyüt (2B grid/bulmaca
  üretiminde de aynısı).
- **Kademeli animasyon bütçesi (2B):** zincirleme düşme/karıştırma/patlama çok nesneyi aynı anda oynatır →
  kare başı köprü çağrısı sıçraması. Aynı anda oynayan nesne sayısını sınırla, animasyonları **gecikmeyle dağıt**
  (`Timer.after` ile), kademeyi 2-4 karede bir ilerlet.

### 4. GC (betik tarafı çöp)

Köprü çağrısına verilen her geçici değer çöp üretir; yoğun karelerde GC micro-stutter.

- İlk savunma: **çağrı sayısını düşür** (değişmeyeni gönderme: son değeri sakla, aynıysa çağırma).
- **Godot (Lua):** her çağrıya verilen `{x=,y=}` / `{r=,g=,b=}` tablosu çöptür. **Tablo yeniden kullanımı (cihazda
  doğrula):** köprü tabloyu okuyup Variant'a kopyalar, referansı tutmaz →
  `set_position` gibi çağrılarda tek bir paylaşılan scratch tablo (`{x=0,y=0}`) yeniden kullanılabilir, kare başı
  onlarca tahsisten kurtarır. Önce cihazda davranışı doğrula, sonra sıcak döngüde uygula.
- Her kare tablo/dizi **oluşturma**; önbellek/scratch kullan. Metinde gereksiz birleştirme yapma, değişmeyen metni
  yeniden gönderme.

### 5. Çalışma anında yükleme: zaten yok

Sahne/kaynak/nesne çalışma anında yüklenmez ([platform.md](platform.md)); her şey pakette hazır + havuz
(Godot: `game/main.tscn`).

## Sürekli FPS nedenleri ve çözümleri

### Overdraw ve saydamlık (fill-rate'in baş düşmanı)

- Üst üste binen saydam yüzeyler piksel maliyetini katlar. **Tam ekran saydam katman** yalnız menüde
  (karartma); oynanışta tam ekran saydamlık yok.
- **Ekranı okuyan shader / bulanıklık = mobilde backbuffer kopyası; pahalı** (Android: −11 fps + 82 ms takılma).
  Bulanık zeminli bildirim kutusu yerine **statik yarı saydam panel** kullan. Bulanık görünüm gerekiyorsa dokuya
  önceden pişir. Godot: `hint_screen_texture`; panel için ekran okumayan `StyleBox`/doku.
- Menü önizlemesi (oyun sahnesi menünün arkasında soluk) varsa **ucuz** tut: ağır parçacık/gölge/efekt
  önizlemede kapalı, tek tint katmanı.

### Çizim çağrısı

- Her görünür yüzey bir çağrı; mobil renderer aynı mesh'leri **birleştirmez**. 3B'de modelleme aracında tek
  mesh'e birleştir ([3d.md](3d.md)). 2B'de gereksiz ayrı düğümden kaçın, atlas kullan.
- Gerçek zamanlı gölge, her gölge atan yüzeyi bir kez daha çizer: gölge açıksa bu çağrıları bütçede say.
  Düz bulmaca/tahtada gölgeyi tamamen kapat. 3B'de ucuz seçenek yumuşak leke dokusu ([3d.md](3d.md)).

### Piksel shader maliyeti

- Ekranın çoğunu kaplayan büyük düz yüzeyler (zemin, masa, tahta, arka plan) **ışıksız** olsun: düz yüzeyde ışık
  zaten sabittir; tonu renge/dokuya göm. Godot: `shading_mode=0`.
- Ekran sonrası efektlerin (glow, SSAO, DOF, renk ayarı) her biri ayrı bir tam ekran geçişi demektir; hepsi
  kapalıyken mobil renderer bu geçişi yapmaz. Açarsan cihaz FPS kapısında ölç. Godot: `Environment`'ın
  glow, SSAO, `adjustment_*` ayarları ve kameranın DOF'u.

### Işık, gölge, üçgen

- Tek yönlü ışıkla başla; ek ışık (Godot: Omni/Spot) ekleyeceksen cihaz FPS kapısında ölç. Gerçek zamanlı gölgenin maliyeti
  yukarıda ("Çizim çağrısı").
- Üçgen bütçesine uy (aşağıdaki tablo). Üçgen en ucuz kalem; önce fill-rate'i ve çağrıyı düşür.

## Ölçüm: masaüstü + cihaz (yayından önce zorunlu kapı)

**Masaüstü:** yalnız CPU / köprü çağrısı / çizim çağrısı / üçgen gösterir; **fill-rate'i, shader derlemeyi ve
throttling'i göstermez.** Gerekli ama yetmez. Godot: `dev/dev_runner.gd` çıkışta `max Update` ve bir
`perf:` satırı (Lua ms/kare, köprü çağrısı/kare, çizim çağrısı, üçgen) yazar.

**Cihaz FPS kapısı (görsel yükü olan her oyunda): oyun içi ekran raporu + telefon ekran görüntüsü.**

`adb` ile ölçüm çalışmıyor (2026-10-04'te denendi): `adb exec-out screencap` oyunu değil boş bir ekranı alır, oyunun
günlük çıktısı da (`Log.info`) logcat'e düşmez. adb yalnız çökme / ANR duman testine yarar. Ölçümü oyunun içinden yap.

Doğru yol:

1. Oyuna bayrak korumalı (ör. `DEBUG_PERF`) **ekranda bir teşhis satırı** koy: her kare FPS, o saniyenin en kötü
   karesi (takılma), kare başı köprü çağrısı, nesne sayısı. ~58 sn sonra tek ekrana sığan bir **RAPOR** göster
   (FPS ort/min, en kötü kare + hangi fazda, takılma sayısı, kare süresi dağılımı, başlangıç işaretleri, faz başına FPS).
2. Oyunu GameTegra uygulamasında aç, ~60 sn oyna, **raporun telefon ekran görüntüsünü al** (telefonun kendi ekran
   görüntüsü oyunu yakalar; adb yakalamaz).
3. **Yayından önce teşhis bayrağını kapat.**

### Kabul kriterleri

Orta seviye Android (referans platform): ort. FPS ≥ 55 (ideali 60), oynanışta en kötü kare ≤ 33 ms, açılış shader
derlemesi (~130 ms) **yükleme perdesinin arkasında** kalmalı; oynanış fazlarında > 33 ms kare ~0. Geçmezse yayınlama;
önce bu dosyadaki nedenleri ele.

## Bütçeler

Oyun ekranı, orta seviye Android:

| Kalem | 2B hedef | 3B hedef |
| --- | --- | --- |
| Ort. FPS | ≥ 55 (60 ideal) | ≥ 55 |
| En kötü kare (oynanışta) | ≤ 33 ms | ≤ 33 ms |
| Toplam çizim çağrısı | ≤ 120 | ≤ 150 (3B ≤ 80 + arayüz) |
| Üçgen | — | ≤ 50 bin |
| Köprü çağrısı / kare | rahat ≤ 200, dikkat ~400, Android'de overdraw ile ~560 = 42 fps | rahat ≤ 200 (221 çağrı = 60 fps ölçüldü) |
| Üst üste binen büyük saydam yüzey | **az** (Android fill-rate'in asıl düşmanı: 280 saydam sprite Android'i 42 fps'e düşürdü) | menü karartması dışında yok |
| Ekranı okuyan shader | **kullanma** (Android: −11 fps + 82 ms takılma) | kullanma |
| Özel shader sayısı | mümkünse 0-2, hepsi ön ısıtılmış + yükleme perdesi | gerektiği kadar, hepsi ön ısıtılmış + yükleme perdesi |
| Doku | küçük UI kayıpsız; büyükler VRAM sıkıştırmalı | ≤ 256 px, toplam birkaç yüz KB |
| Zip | birkaç MB | birkaç MB |

> **Köprü çağrısı bütçesi (2026-10-04 ölçümü):** eski "≤ 20-30" çok temkinliydi; 221 çağrı/kare iki platformda da
> 60 fps verdi. Asıl sınır **tek başına çağrı değil, çağrı + overdraw birleşimi** (Android 2B).
> **Hedef platform Android** (iOS zaten rahat).

## Yeni oyun: performans kontrol listesi

- [ ] Fill-rate: büyük düz yüzeyler ışıksız; overdraw yok; ekran okuma/bulanıklık yok (statik panel).
- [ ] Çizim çağrısı bütçe içinde; gölge açıksa sayıldı; gereksiz varyant yok.
- [ ] **Yükleme perdesi:** açılışta tam ekran perde var; malzemeler perde arkasında ön ısıtıldı; ~130 ms derleme maskelendi.
- [ ] **Ön ısıtma:** tüm özel shader'lar ve büyük dokular ilk karelerde bir kez çizildi.
- [ ] **Saydam overdraw az** (Android 2B'nin asıl düşmanı); ekranı okuyan shader yok.
- [ ] Ekran sonrası efekt, ek ışık, gerçek zamanlı gölge açıksa cihaz FPS kapısında ölçüldü.
- [ ] Köprü çağrısı: değişmeyen değer gönderilmiyor; rahat ≤ 200/kare.
- [ ] Uzun hesap dilimli (`dt`'ye göre uyarlanır); kademeli animasyon dağıtılmış.
- [ ] Büyük dokular VRAM sıkıştırmalı (Godot: `game/textures/vram/`).
- [ ] Masaüstü: max Update birkaç ms, çizim çağrısı/üçgen bütçe içinde, uyarı yok.
- [ ] **Cihaz: ekran raporu + telefon ekran görüntüsüyle kabul kriterlerini geçti** (adb veri vermez).
- [ ] Yayından önce teşhis bayrakları kapalı.

## Mevcut oyunu performans için düzeltme

1. Teşhis bayrağını aç, ekran raporuyla ölç (yukarıdaki "Ölçüm") → darboğazı belirle (takılma mı, sürekli düşük FPS mi).
2. **Takılma** ise: ön ısıtma ekle; büyük dokuyu VRAM sıkıştırmaya al (Godot: `game/textures/vram/`'a taşı,
   `tools/fix_imports.py` ile yeniden içe aktar); büyük Update'i dilimle; kademeli animasyonu dağıt.
3. **Sürekli düşük FPS** ise: ekranı okuyan shader'ı / bulanık zemini statik panelle değiştir; büyük yüzeyleri
   ışıksız yap; gölgeyi/efekti ölç, bütçeyi aşıyorsa kapat; çizim çağrısını düşür (varyant/gölge temizliği).
4. Köprü çağrısını say (masaüstü ölçümü); değişmeyen değeri gönderen yerleri önbelleğe al.
5. Tekrar ölç; kabul kriterlerini geçince yayınla; teşhis bayraklarını kapat.
