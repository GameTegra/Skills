# 3B oyunlar: mimari, varlık hattı, sahne kalıpları

**Performansın tek kaynağı [performance.md](performance.md)** (donma nedenleri, overdraw, ölçüm yöntemi, cihaz FPS
kapısı, bütçeler, kabul kriterleri): önce onu oku, çelişkide o geçerli. Bu dosya 3B'ye özel mimari, varlık hattı ve
sahne kalıplarıdır. Görsel kalite hedeftir; aşağıdaki kurallar aynı görüntüyü bütçenin içinde nasıl elde edeceğini
söyler. Varlıklar CC0 kaynaklardan ve kendi betiklerinden gelir; ücretli servis gerekmez.

Player sınırı: Lua'ya yalnız düğümler geçer; malzeme, mesh, doku gibi kaynak nesnelerine erişemez (uniform yazamaz,
`MultiMesh` örneklerini süremez, doku atayamaz) ve köprüde `get_` / `set_` yalnız özelliktir
([platform.md](platform.md) 5. bölüm). Aşağıdaki kalıpların çoğu bu sınırın etrafından dolaşır: değişiklik düğümün
dönüşümüyle ya da görünürlüğüyle anlatılır.

İçindekiler: Cihazda doğrulananlar · Bütçe · Mimari kurallar (piksel, çizim çağrısı, Lua ve animasyon, okunurluk) ·
Varlık hattı (Python'dan mesh) · Teknik kalıplar (düğümden shader'a veri, çizim çağrısını düşürmek, pişmiş ışık,
hareket, kamera ve dokunma, oyuncuyu yönlendirmek, yükleme perdesi) · Sahne kalıpları · Pahalı ama çalışanlar ·
Bilinen açıklar

## Cihazda doğrulananlar (iOS + Android, 2026-10-03)

OBJ mesh, GLB (PackedScene) + malzeme, PBR doku, HDRI yansıma, spatial shader (`TIME`), `AnimationPlayer` `autoplay`
ve Lua'dan `AnimationPlayer.play` **çalışıyor**. Aynı masa oyununun PBR + gölge + HDRI'li sürümü (127 bin üçgen,
35 MB) Android'de hafif takıldı; bütçe içindeki sürümü 1,4 MB. Yeni 3B oyunda ilk iş orta seviye Android'de denetmek.

Benchmark probunda (2026-10-04) 24 → 220 mesh + 221 köprü çağrısı/kare bile iOS 60 / Android 59 fps verdi; tek donma
açılış shader derlemesi (~130 ms; yükleme perdesi + ön ısıtma). Ama ≤ 80 3B çizim çağrısı bütçesinin üstünde (150-220)
Android'de hafif judder başladı, iOS'ta başlamadı: bütçe doğru, Android referans.
Sayılar ve tablo [performance.md](performance.md) "Cihaz ölçümleri"nde.

## Bütçe

Hedefler [performance.md](performance.md) "Bütçeler" tablosunun 3B sütunudur. Bütçe içindeki bir masa oyununda
ölçülenler:

| Kalem | Ölçülen |
| --- | --- |
| Üçgen | 38 bin |
| 3B çizim çağrısı | 67 (32 nesne + 32 gölge lekesi + 3) |
| Toplam çizim çağrısı (2B arayüz dahil) | 131 (arayüz 64) |
| Köprü çağrısı / kare | boşta 0, animasyonda 1-2 |
| Doku | 6 × 256 px + 64 px |
| Zip | 1,4 MB |

Masaüstü ölçümü: `dev/dev_runner.gd` çıkışta `perf:` satırını yazar (Lua ms/kare, köprü çağrısı/kare, çizim çağrısı,
üçgen). 3B payını görmek için `main.tscn`'de 3B kök düğüme geçici `visible = false` verip farka bak. **Masaüstü
fill-rate'i ve shader derlemeyi göstermez** → yeni 3B oyunda cihaz FPS kapısı zorunlu ([performance.md](performance.md)
"Kabul kriterleri").

## Mimari kurallar

Maliyet sırasıyla: (1) piksel başına iş × ekran alanı, (2) çizim çağrısı sayısı, (3) köprü çağrısı, (4) üçgen.
Kurallar buna göre.

### Piksel maliyeti (düşük seviye GPU'da asıl sınır)

- **Büyük düz yüzeyler ışıksız:** zemin, masa, tahta gibi ekranın çoğunu kaplayan düzlemlerde `shading_mode=0`. Düz
  bir düzlemde ışık zaten sabittir; tonu renge/dokuya göm.
- **Nesnelerde köşe ışıklandırması:** shader'da `render_mode vertex_lighting`, StandardMaterial3D'de `shading_mode=2`.
  Az üçgenli mesh'te piksel başına ışıkla farkı yan yana karşılaştırmada görünmedi; farkı gördüğün yerde piksel
  başına ışığı ölçerek kullan.
- **Gerçek zamanlı gölge** her gölge atan mesh'i bir kez daha çizer ([performance.md](performance.md)). Ucuz yol:
  nesnenin çocuğu olan yumuşak leke (64 px alfa doku, ışıksız saydam düzlem). Gölgeyi kapatmak için
  `DirectionalLight3D shadow_enabled=false`, mesh'te `cast_shadow=0`, shader'da `shadows_disabled`. Gerçek gölge
  kullanacaksan tek `DirectionalLight3D` ile, küçük ayrıntılarda `cast_shadow=0` ([godot.md](godot.md)) ve cihazda ölçerek.
- **Ekran sonrası efektler** (glow, SSAO, DOF, `adjustment_*`) her biri ayrı tam ekran geçişidir; hepsi kapalıyken
  mobil renderer bu geçişi yapmaz. Açarsan cihaz FPS kapısında ölç.
- **Ortam ışığı:** en ucuzu sabit renk (`ambient_light_source=2`, `background_mode=1`). HDRI gökyüzü/yansıma
  çalışır ama paketi büyütür (35 MB'lık sürümün parçasıydı). Tek yönlü ışıkla başla; Omni/Spot eklersen ölç.
- **Saydamlık az ve küçük:** saydam yüzeyler üst üste binmesin, ekranı kaplamasın (tam ekran karartma yalnız menüde).

### Çizim çağrısı

- Her görünür `MeshInstance3D` yüzeyi bir çağrıdır; mobil renderer aynı mesh'leri kendiliğinden birleştirmiyor
  (ölçüldü: 32 özdeş nesne = 32 çağrı).
- Lua `MultiMesh` örneklerini süremez (kaynak nesnesidir). Çok sayıda aynı durağan süs gerekiyorsa model betiğinde
  **tek mesh'e birleştir**.
- Bir nesne = tek yüzey, tek malzeme. Renk farkı için ikinci malzeme yerine köşe rengi.
- Gölge lekesi her nesne için +1 saydam çağrı: ~50 nesneye kadar sorun değil; daha fazlasında lekeyi yalnız ana
  nesnelere koy.
- Gizli düğüm çizilmez; havuz ve varyant düğümleri (skin, tip) çalışma anında bedava, yalnız sahne yüklemesini büyütür.
- **Sayısı değişen özdeş dizi = sayı başına bir birleşik mesh:** sayısı 1..13 arasında değişen özdeş nesneler için
  13 hazır mesh, yalnız o sayınınki görünür → 13 çağrı yerine 1. Bu mesh'leri kendi model
  betiğin üretir.

### Lua ve animasyon (animasyonu çok olan oyunlar için en önemli bölüm)

Her `Godot.*` çağrısının bir bedeli var (bütçe [performance.md](performance.md)); sürekli ve tetiklenen hareketi Lua
dışına taşı:

| İhtiyaç | Doğru araç | Lua'nın işi |
| --- | --- | --- |
| Sürekli döngü (dönen para, sallanan bayrak, nabız, parıltı) | shader `TIME` ya da `AnimationPlayer autoplay` | yok |
| Tetiklenen hareket (zıplama, saldırı, kapı, patlama) | `AnimationPlayer` (tscn'de `Animation` + `AnimationLibrary`) | `Godot.AnimationPlayer.play(h, "ad")`; bittiğini `is_playing` ile ya da süresinden bil (sinyal yok) |
| Karakter (yürüme, koşma) | Blender'da hazırlanmış GLB + animasyon; parçalı gövdede kemik yerine düğüm dönüşü | `play` / `stop` |
| Çok parçacık | `CPUParticles3D` (`restart()`, `emitting` özelliği) | tetikleme |
| Oyun mantığına bağlı konum (oyuncu, mermi, parça) | Lua `set_position` | yalnız hareket eden nesneler (bütçe [performance.md](performance.md)) |

- Değişmeyen değeri yeniden gönderme: görünürlük ve konumun son değerini sakla, aynıysa çağırma.
- Uzun hesap (`Game.run` + `Wait(0)`, [sdk.md](sdk.md)): dilim boyunu `Update`'teki `dt`'ye göre ayarla (kare uzarsa
  küçült, rahatsa büyüt).
- **Ön ısıtma:** sonradan görünecek her malzemeyi ilk karede kadraj içinde ama gizli yerde (zeminin altı) bir kez
  çizdir; yoksa ilk görünüşte derleme takılması olur. Yükleme perdesiyle birlikte ([performance.md](performance.md)).

### Okunurluk: neredeyse bedava üç katman

Düz renk tek başına yetmez: nesneler zeminden ayrılmaz. Piksel maliyeti hemen hiç olmayan üç şey:

1. **Köşe rengine pişirilmiş AO:** Blender'da AO'yu köşe rengine pişir; OBJ'de `v x y z r g b` olarak taşınır,
   shader'da `COLOR.r`.
2. **Kenar tonu shader'ı:** `f = pow(1 - dot(NORMAL, VIEW), 2.2)`; açık nesnede koyu, koyu nesnede açık kenar.
   `ALBEDO = mix(base * ao, edge, f * k)`.
3. **Ton farkı:** nesne ile zemin arasında belirgin açıklık farkı; ışık yandan, ortam ışığı düşük.

## Varlık hattı

Oyunun `tools/` klasöründe üç betik tut (adlar senin; şablon bunları vermez):

1. **Model betiği:** CC0 modeli indirir → Blender'da başsız (headless) işler → OBJ/GLB yazar; aynı modelden Cycles
   ile ikon ve logo render eder.
2. **Varlık betiği:** 2B işaretler, küçük dokular, sesler (`tools/assetlib.py` ses ve basit ikon yardımcılarını verir).
3. **Sahne betiği:** `game/main.tscn`'i yazar (`tools/scenelib.py`).

- **Kaynaklar (CC0):** Poly Haven (model, doku, HDRI), Kenney, Quaternius, KayKit (düşük poligonlu, animasyonlu
  GLB karakterler). Nereden, hangi koşulla ve hangi betikle alınacağı [design.md](design.md) 6. bölümde
  (`scripts/polyhaven.py`, `scripts/kenney.py`). İndirilenleri proje dışında bir önbellekte tut.
- **Blender'da işleme (model betiğinin yapması gerekenler):** nesne başına `decimate` (oran 0,4-0,5; önce köşe
  birleştirme, sonra açıya göre yumuşatma); AO'yu köşe rengine pişir; OBJ ya da GLB olarak
  dışa aktar. Dokusuz, köşe renkli nesnede UV gerekmez; doku kullanacaksan UV'yi koru. Bütçeye uyan hedef: nesne
  başına 0,5k-2k üçgen.
- **İkon / logo:** aynı modelden Cycles (CPU) ile saydam zeminli ikon (nesneyi kadraja sığdırarak) ve logo (kamera
  konumu + bakış noktası vererek) render et; malzemeleri oyundaki renklere eşitlersen ikon oyunla aynı görünür.
- **OBJ → doğrudan Mesh:** `add_ext("ArrayMesh", "res://game/models/x.obj", ...)`, malzeme
  `surface_material_override/0`. Durağan nesnelerin varsayılanı. OBJ'nin içe aktarma ayarları:
  `generate_tangents=false`, `generate_lods=false`, `generate_shadow_mesh=false` (bunları kendin yaz; şablonun
  `tools/fix_imports.py`'si doku ve sesle ilgilenir).
- **GLB → PackedScene** (animasyonlu/iskeletli nesneler): `[node name="X" parent="W3" instance=ExtResource(...)]`;
  içteki mesh'e malzeme vermek için `[node name="<blender nesne adı>" parent="W3/X" index="0"]` + dosya sonunda
  `[editable path="W3/X"]`.

### Python'dan mesh (Blender'sız)

Hazır model bulunmayan, oyuna özel düzgün geometrileri (kart, karo, tahta, çerçeve, raf) Python'dan doğrudan OBJ
olarak yaz. Kendi betiğinde gerekenler:

- yuvarlak köşeli düz kart (UV 0..1);
- kalınlıklı, pahlı karo: ön yüz UV 0..1; yan/arka yüzler dokunun alt-orta **yazısız** noktasını örnekler ve köşe
  tonuyla koyulaşır → tek yüzey, tek çizim;
- disk ve plaka;
- kapalı yol boyunca profil süpürme (çerçeve, kenar; yol = daire ya da yuvarlak dikdörtgen);
- delikli düz yüzey: deliği dış sınıra bir köprüyle bağla, kulak kesme (ear clipping) uygula, alanı denetle;
- kutulardan ve tornadan parça (köşe rengi = tam renk).

OBJ'de `v x y z r g b` köşe rengi **doğrusal uzayda** okunur: 0,3 ekranda ~0,58 görünür. Koyu ahşap için
~(0,15, 0,07, 0,03). Malzeme: düz yüzlü nesnede `shading_mode=0` + `vertex_color_use_as_albedo` + kendi yüz dokusu
(`texture_filter=5`); ahşap `shading_mode=2`.

**Betikle kurulan model + yazılımsal ikon:** torna (lathe), kutu, kiriş ve küreyi bir dönüşüm yığınıyla birleştiren
küçük bir mesh sınıfı yaz; aynı üçgenleri Pillow / numpy'de küçük z-tamponlu bir rasterleştiriciyle çizip ikon ve
logo üret. Bu yol Blender istemez; karakter, araç, bitki gibi organik modeller için hazır CC0 modeli kullan.

## Teknik kalıplar

Lua malzemeye, uniform'a ve kaynaklara erişemediği için soru hep aynıdır: "bu değişikliği **düğümün dönüşümüyle ya
da görünürlüğüyle** nasıl anlatırım?" Aşağıdakiler bu sorunun denenmiş cevaplarıdır.

### Düğümden shader'a veri taşımak

- **Ölçek = parametre.** Düz düzlemde (`PlaneMesh`) Y ölçeği görünümü değiştirmez; shader `vertex()` içinde
  `length(MODEL_MATRIX[1].xyz)` okur. Doluluk çubuğu, saydamlık, nabız şiddeti tek `set_scale` ile taşınır.
- **Ölçek oranı = parametre (kalın mesh'te).** Shader `length(M[0]) / length(M[2])` ya da `length(M[1]) / length(M[0])`
  oranını okur; %2'lik fark gözle görünmez. Vurulma flaşı (ezilme + beyazlama tek `set_scale`), skin sırası
  (`1 + k * 0,02`) böyle taşınır: 6 skin için 6 kat düğüm yerine tek shader.
- **Konum = faz.** `MODEL_MATRIX[3].xz`'den faz: nesne ilerledikçe yürür ya da sallanır, durunca durur; Lua yalnız
  konum gönderir. `TIME * hız + dot(konum, …)` kalabalığın aynı anda adım atmasını önler. Kanat, esneme `TIME` ile.
- **Boyutu ölçekten okuyan düzlem.** Seçim çerçevesi ve gölge 1×1 `PlaneMesh`; shader yarı boyutu `MODEL_MATRIX`
  sütun uzunluklarından alır ve yuvarlak dikdörtgeni dünya biriminde çizer: uzun dizide kenar kalınlığı bozulmaz.
  Çerçevede `blend_mix` + `depth_test_disabled` (açık renkli yüzeyde `blend_add` görünmez).
- **Kameradan türetilen etki.** `focus = cam.xz + fwd.xz * cam.y / -fwd.y` (`INV_VIEW_MATRIX`) kameranın baktığı
  zemin noktasıdır; sis ve ışık havuzu buna göre hesaplanır, uniform göndermek gerekmez.
- **Parça kimliği UV'de.** Çok parçalı karakter tek mesh, tek shader: `UV.x = (parça + 0,5) / 16`, `UV.y = pivot / 4`
  (Godot OBJ içe aktarıcısı v'yi ters çevirir: dosyaya `1 - pivot / 4` yaz). Salınım pivot etrafında shader'da;
  hareket biçimi (yürüyen, uçan, dönen) malzeme başına uniform.
- **Zemin işaretleri tek shader.** Şekil (çerçeve, dolgu, köşe ayraçları, halka, çizgili uyarı) malzemede uniform,
  saydamlık Y ölçeğinde. Yazı ya da rozet gereken yerde 2B düğüm 3B noktanın izdüşümüne konur.

### Çizim çağrısını düşürmek

- **Seviye = tek mesh + palet dokusu.** Zemin, yol, süsler, yapılar tek OBJ; ışık köşe rengine pişer (`COLOR.r`),
  renk `UV.x` ile 16×1 palet dokusundan gelir. Skin = aynı mesh'i başka paletli malzemeyle taşıyan düğüm.
- **Varyant mesh.** n ürünlü raf, 1–8'lik yığın, sayısı değişen dizi: her sayı için hazır bir mesh, yalnız biri
  görünür.
- **Kapalı yığın = üstteki 2–3 nesne + gövde mesh'i** (yalnız yan yüzler, Y ölçeği = yükseklik).
- **Çok sayıda farklı yüz** (kart, karo, taş): her nesne kendi düğümü ve kendi yüz dokulu malzemesiyle durur
  (aynı shader, tek derleme; küçük kayıpsız dokular). Görünen nesne sayısı çizim çağrısıdır; görünmeyeni gizle.
- **Opak yumuşak gölge.** Leke köşe renginde koyuluk taşır (merkez 1, kenar 0); shader zemin rengini zeminle **aynı
  fonksiyonla** yeniden hesaplar ve karartır: saydamlık ve ek geçiş yok.
- **Gölge mesh'in içinde.** Hareketli küçük nesnede gölge, mesh'in parçası olan koyu bir disktir (`VERTEX.y` eşiğiyle
  animasyondan muaf); ek çizim yok.
- **Büyük düz oyun alanı = birkaç çizim.** Zemin tek pişirilmiş doku (desen + dip gölgesi; `game/textures/vram/`),
  çerçeve betikle üretilmiş mesh, süsler ayrı köşe renkli mesh. Ölçüleri tek dosyada tut: model ve sahne betiği
  aynı sayıları okur.

### Pişmiş ışık

- **Tamamen ışıksız sahne.** Işık düğümü yok; bütün mesh'ler köşe renginde AO ve güneş tonu taşır, tek `unshaded`
  shader çizer. Sıcak ışık havuzları (meşale, lamba) köşe rengine ton + parlaklık olarak pişer; uzak köşeler soğuk
  ve koyu kalır.
- Parlak nesnede (küre, metal) ışık `unshaded` shader içinde hesaplanır (`VIEW_MATRIX` ile sabit dünya yönü, `VIEW`
  ile parlak nokta).
- Sınır: dönen nesnede pişmiş ışık da onunla döner. Dönen ana nesnelerde ışığı shader'da hesapla.

### Hareket

- **Serbest dönen küre:** yönelimi Lua'da kuaterniyon olarak tut, `set_quaternion` ile yaz. Konum üst düğümde, dönme
  çocuk mesh'te dursun (gölge lekesi dönmez).
- **Yuvarlanan küp (fizik motoru yok, Lua'da kinematik):** son yönelim önceden bilinir (hedef yüz başına temel
  kuaterniyon × rastgele sapma); kare başına yönelim = yuvarlanma ekseni etrafında *kalan yol / kenar × 90°* geri
  döndürülmüş son yönelim (kaymadan yuvarlanır, tam yüzüne oturur). Yükseklik =
  `max(yarı boy + sekme, küpün dönmüş düşey yarı boyu)`: zemine gömülmez, köşesi üzerinde döner.
- **Çevrilen düz nesne:** Node3D + iki yarım mesh (yüz ve sırt 180° dönük; her yarı = üst yüz + orta düzleme inen yan
  etek). Dururken yalnız üstteki yarı görünür (1 çizim); dönerken yükseklik yayı (≥ yarı en) zemine gömülmeyi
  önler. Derinlik testi sıralamayı kendiliğinden çözer.
- **Mantık düzlemde, çizim 3B'de.** Fizik, yol bulma ve yerleşim düz bir koordinatta kalır; yalnız çizim ve dokunma
  3B'ye çevrilir. Model betiği aynı sabitleri okur: yerleşimin tek kaynağı olur.
- **Sonsuz dünya:** tek mesh karolar (birkaç yerleşim × 4 dönüş) bir havuzda döner; katı engelleri model betiği Lua
  dosyasına veri bloğu olarak yazar, karo değişince kovalara dağıtılır (çarpışma araması 3×3 kova).

### Kamera ve dokunma

- **Dokunma = izdüşüm.** Her adayın merkezini kendi `project()` fonksiyonunla ekrana izdüşür, o derinlikteki
  piksel / birim oranıyla yarı boyutu karşılaştır; eğik yüzeyde de çalışır. Uzun nesnede (figür, raf) önce gövde
  hizasındaki düzlemi, sonra zemini dene: arkasındaki kareyi örtse de doğru seçilir.
- **2B arayüz 3B'ye bağlı.** Etiket, düğme, sayaç konumları 3B noktaların izdüşümünden hesaplanır. Genel bir
  "noktaları sığdır" fonksiyonu yaz: verilen dünya noktalarını ekran bölgesine sığdırır (dikey ve yatay kendiliğinden
  uyar).
- **Kamera:** fov sahnede sabit; uzaklık ekran oranından, görünen zemin köşe ışınlarının zemine değdiği noktalardan
  hesaplanır. Sığdırmayı yalnız kamera konumuyla yap ve birkaç oranda (uzun dikey, kısa dikey, 4:3, yatay) ekran
  görüntüsüyle doğrula. fov'u hep fiziksel dikey eksende say: dikeyde `tH = tanF, tV = tanF / A`, yatayda
  `tV = tanF, tH = tanF * A`.
- **Kamera özelliğini özellik adıyla yaz** (`set_fov`, `set_keep_aspect`). `set_keep_aspect_mode` bir metot adıdır:
  telefonda sessizce düşer, sahne ekrandan taşar. Çalıştırıcı bunu hata olarak yakalar.
- **Düz görünüm gereken 3B:** kamerayı neredeyse tepeden (≈ 76°) ve dar açıyla (fov ≈ 12°, uzaktan) kur: perspektif
  bozulmaz, kalınlık yine görünür.
- **Kameraya dönük duran nesne:** kamera eğimi A ise nesneyi X ekseninde ~(90° − A) kaldır; biraz eksik bırak ki
  perspektif hissi kalsın.
- **Dikey ekranda yatay sahne:** kamera `rotation.z = 90°`; izdüşüm "sanal yatay kadraj"da yapılır, dokunma
  `(nx, ny) → (-ny, nx)`.
- **Menü:** hedef etrafında yörünge, oyuna yumuşak geçiş. Menü önizlemesinde 3B sahne bir karartma katmanıyla
  soluklaşır, sahneye bağlı 2B etiketler gizlenir.
- **Sayılar `Label3D`** (billboard, `no_depth_test`, havuz); ön ısıtmada alfa 0,01 ile çizdir.

### Oyuncuyu yönlendirmek

- **Ne yapacağını anlamıyorsa:** durumdan hesaplanan tek bir "sıradaki iş" kartı + hedefin üstünde `TIME` ile
  zıplayan 3B ok + oyuncunun ayağında hedefe dönen yer oku. Etiketi nesnenin **üstüne zeminsiz** yaz: zeminli kart
  sahneyi kapatır.
- **Kural öğretirken:** tek bölgede sıra etiketi + duruma göre hesaplanan tek cümle; nesneye dokununca aynı bölgede
  kartı ve etki alanı; yeni tür ilk göründüğünde kart kendiliğinden açılır; rakibin hamleleri gecikmeyle teker teker
  oynatılır. Anlamı belirsiz ikon yerine **kelime** yaz.

### Yükleme perdesi

Üstte opak bir `CanvasLayer` (tam ekran `ColorRect`); ilk karelerde sonradan görünecek bütün düğümler küçük
ölçekte kadraja serilip bir kez çizilir (doku yükleme ve shader derleme perdenin arkasında kalır), sonra perde
kalkar ve oyun döngüsü başlar ([performance.md](performance.md)).

## Sahne kalıpları

- **3B sahne + 2B arayüz:** oyun kendi `Camera3D` (`current = true`) + `Environment`'ını kurar; HUD ve menü üstteki `CanvasLayer`'larda
  kalır. Menüde 3B sahneyi `CanvasLayer(layer=0)` + `ColorRect` ile karart.
- **Kamera ve dokunma (Lua, saf matematik, köprü çağrısı yok):** sabit eğim + `keep_aspect=1` sahnede; kendi
  `project()` fonksiyonunla noktaları ekran bölgesine sığdır, tersiyle dokunmayı düzleme izdüşür. Kameraya sahnede
  `current = true` yaz: yazmazsan oyun player'ın kamerasından görünür ([platform.md](platform.md) 6. bölüm).
- **Varyant = düğüm + görünürlük:** skin, tip, renk değişimi ayrı düğümlerle (malzemeye erişim yok).
- **Vurgu havuzu:** az sayıda düzlem, Lua taşır/gösterir. Nabız shader'da. Kritik vurgunun altına düz
  `StandardMaterial3D` kopyası.
- **Animasyonu tscn'de yaz:** value track + `AnimationLibrary` (sahne betiğinde küçük bir yardımcı); döngü ve
  tetiklemeli için ayrı `AnimationPlayer`.

## Pahalı ama çalışanlar (ölçülmüş maliyet)

PBR doku seti (renk + normal + ARM), HDRI gökyüzü/yansıma, gerçek zamanlı gölge, glow, 1k+ doku, nesne başına 2k'dan
fazla üçgen. Hepsi cihazda çalışır. Bir masa oyununun bunlarla yapılmış sürümü 35 MB ve 127 bin üçgendi ve Android'de
hafif takıldı; bütçe içindeki sürümü 1,4 MB ve 38 bin üçgen. Bunları kullanabilirsin: bütçenin içinde kaldığını
cihaz FPS kapısında ölçtüysen ([performance.md](performance.md)).

## Bilinen açıklar

- Her nesne düğümü çok sayıda varyant taşıyınca (ör. 32 nesne × 6 tip = 192 mesh düğümü, çoğu gizli) çizime etkisi
  olmaz ama sahne yüklemesi büyür. Varyant sayısını gereken kadar tut.
- 2B arayüz tek başına onlarca çizim çağrısıdır; 3B bütçesi daralırsa önce buraya bak.
- Yatay ekranda 2B paneller ortada durursa 3B alan küçük kalır; yatay öncelikli 3B oyunda panelleri yana al.
