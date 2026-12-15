# Unity'de 3B: model hattı, malzeme, shader, bütçe

Unity bir modelleme aracı değildir; model üç yoldan gelir. **Önce en üstteki kademe yeter mi diye bak**, yetmiyorsa bir
alta in. Görsel hedef ve ilkeler [design.md](design.md), ortak performans standardı [performance.md](performance.md); bu
dosya Unity tarafındaki el işini, tuzakları ve cihazda ölçülmüş bütçeleri verir. Sahneyi kuran editör betiği (sahne
üreticisi) [unity.md](unity.md)'de.

| Kademe | Ne zaman | Nasıl | Blender |
| --- | --- | --- | --- |
| 1. Koddan mesh | düzgün geometrili parçalar: karo, top, pul, zar, kart, zemin, kutu | sahne üreticisinde `Mesh` kur: düzlem, küp, dönel gövde (profil eğrisini dikey eksende döndür) | yok |
| 2. Hazır düşük poligonlu CC0 model | araç, karakter, bina, eşya, ağaç | hazır FBX'i içe aktar, üreticide mesh varlığına pişir | yok |
| 3. Ağır / özel model | yüksek poligonlu kaynak (Poly Haven), parça birleştirme, AO, GLB karakter, betikle kurulan özel model | Blender'ı başlıksız bir Python betiğiyle sür, FBX ver; Unity tarafı 2. kademeyle aynı | var (başlıksız) |

Hepsi ücretsiz ve betikle çalışır. ProBuilder'ın bileşeni pakete giremez (prefab'da yalnız Unity'nin yerleşik bileşenleri ve
player'ın `LuaBehaviour`'ı olur, bkz. [platform.md](platform.md)); koddan mesh aynı işi görür. Üç kademeyi tek sahnede
kullanan bir deneme (5 model + animasyonlu karakter) ~470 KB paket oldu.

İçindekiler: Akış · Üç içe aktarma biçimi · Lua'dan animasyon · Kaynaklar · Betikle Blender modelleme · Boya maskesi ·
Eklemli nesne · Derinliğe göre parçalanmış büyük sahne · Malzeme paylaşımı ve instancing · Kamera sığdırma ve dokunma
düzlemi · Zemin shader'da · Kendi ışığını taşıyan gece sahnesi · Lua'da fizik ve çarpışma · Görselsiz benzetimle
zorluk · Bütçe ve tuzaklar · Gama renk uzayı

## Akış

1. **Kaynağı getir.** Nereden ve hangi koşulla alınacağı [design.md](design.md) 6. bölümde: Kenney kitinin zip'ini
   insan tarayıcıdan indirir, `scripts/kenney.py` açar ve modeli seçer; Poly Haven için `scripts/polyhaven.py`. FBX'i ve
   paletini oyunun `Models/` klasörüne koy. Kenney `mini-characters` FBX'inde iskelet ve 32 animasyon hazır gelir.
2. **3. kademede Blender betiği** kaynağı açar, önce nesne adlarını listeler, istenen nesneyi seçer, sadeleştirir
   (`decimate` ör. 0,4), ortam gölgesini (AO) köşe rengine pişirir (ölçülen hatta `ao` ayarı 64), FBX verir. GLB karakterde
   iskeleti ve yalnız seçilen animasyonları (ör. `Idle`, `Walk`) FBX'e taşır.
3. **Sahne üreticisi** FBX'ten mesh varlığı çıkarır ve prefab'ı kurar (aşağıdaki üç biçimden biriyle).

## Üç içe aktarma biçimi

Kendi editör betiğin FBX'i şu üç biçimden biriyle mesh varlığına çevirir:

- **Pişmiş tek mesh** (varsayılan seçim): modelin tamamı (ya da adı verilen bir parçası, ör. tekerlek) **tek mesh, tek
  malzeme, tek çizim çağrısı** olur. Kaynak malzeme renkleri, Kenney paleti (`Models/<dosya>.png`) ve Blender'ın pişirdiği
  ortam gölgesi köşe rengine yazılır; bu biçimde UV ve doku atılır (dokuyu korumak için parçalı biçim). Boyut verilirse
  (> 0) en uzun kenar o olur. Pivot: taban ortası (varsayılan), merkez (kendi ekseninde dönecek parça) ya da kaynak orijin.
  Çıktı `Models/<dosya>_baked.asset`.
- **Parçalı:** kaynak malzeme başına bir alt mesh, UV korunur. Parçayı Lua'dan ayrı boyamak (takım rengi, görünüm) ya da
  palet dokusunu kullanmak için. `renderer.sharedMaterials` dizisini kaynak malzeme sırasına göre ver; doku gerekiyorsa
  malzeme `Models/<dosya>` dokusunu taşır. **Alt mesh sayısı = çizim çağrısı sayısı.**
- **İskeletli:** FBX hiyerarşisi (kemikler + `SkinnedMeshRenderer`) sahneye girer, mesh'ler ilk biçimdeki gibi pişirilir,
  kökte eski tip **`Animation`** bileşeni olur (Animator / denetleyici yok). Klip seçmezsen FBX'teki bütün animasyonlar
  pakete girer: **seç**, döngüsüz olanları (`jump`, `die`) işaretle. İlk klip açılışta oynar. Üretici bulduğu klip adlarını
  günlüğe yazsın. Blender animasyon adları `iskelet|ad` gelir: yalnız `ad` kısmını kullan, büyük-küçük harf ayırma.

Köşe rengini okuyan shader'da `_Color` köşe rengiyle çarpılır: görünüm / takım rengi için beyaz modeli boya. FBX'in kendisi,
paleti ve Unity'nin FBX'ten ürettiği Standard malzemeler pakete girmemeli: prefab yalnız pişirilmiş mesh varlıklarına ve
seçilen kliplere başvursun. `Models/` altındaki kaynakları projede tut (küçük, yeniden üretim için); indirme önbelleğini değil.

## Lua'dan animasyon

```lua
local animH = U.GetComponent(refs.hero, "Animation")
U.Animation.CrossFade(animH, "walk", 0.15)     -- yumuşak geçiş; aynı animasyonu her kare yeniden isteme (durumu Lua'da tut)
U.Animation.Play(animH, "jump")                -- anında
U.Transform.set_eulerAngles(heroT, { x = 0, y = yaw, z = 0 })   -- heroT: Transform tutamacı; karakterin önü +Z
```

`U.*` nesne API'si ve tutamaçlar [platform.md](platform.md)'de. Yön açısı için iki argümanlı bir `atan2` gerekir; iki
argümanlı `math.atan`'a güvenmeden önce [platform.md](platform.md)'ye bak, yoksa kendi `atan2`'ni yaz, dönüşü kareden kareye
yumuşat. Tek seferlik animasyondan (`jump`) sonra `idle`'a dönüşü Lua bir sayaçla yapar.

**Cihazda doğrulandı (2026-10-13):** üç kademe de çiziliyor, 59 fps / en düşük 58, takılma 0 (5 model + iskeletli
karakter). `Animation` bileşeni ve `SkinnedMeshRenderer` tutamaç döndürüyor; `U.Animation.Play`, `CrossFade`,
`PlayQueued`, `IsPlaying`, `get_isPlaying`, `GetClipCount` çalışıyor.

## Kaynaklar (hepsi CC0)

Kaynakların listesi, lisansları ve betikler [design.md](design.md) 6. bölümdedir. Unity'ye özel olanlar:

- **Kenney:** modeller düşük poligonludur, Blender gerekmez. Kitlerin paleti hep `colormap.png` adını taşır:
  `Models/<ad>.png` olarak kopyala ki kitler karışmasın (`kenney.copy` bunu yapar), üreticin paleti bu adla arasın.
- **Kenney ASCII FBX'leri Unity'ye modele göre farklı ölçekte gelir** (biri 10 kat, öteki 23 kat). Boyu GLB'den ölç
  (Blender `import_scene.gltf`; ASCII FBX Blender'da açılmaz) ve pişirirken en uzun kenarı `boy × ölçek` olarak ver.
- **Poly Haven:** yüksek poligonlu → her zaman 3. kademe (`decimate` 0,3–0,5, `ao` 64). Hedef nesne başına 0,5k–2k üçgen.
- **Quaternius / KayKit:** zip'i elle indir, FBX'i `Models/`'e koy (2. kademe); GLB ise Blender'da FBX'e çevir (iskelet +
  animasyon). GLB karakter → FBX yolu örnek bir GLB ile denenmedi.
- **İkon ve logo:** oyunun kendi modelleriyle render et, başlığı Pillow ile bas. Kendi ışığını shader'da taşıyan sahnede
  (aşağıda) render'ı Unity'de al: Blender önizlemesi o ışığı taşımaz.

## Betikle Blender modelleme

Hazır model yetmeyince parçalar Blender'da **betikle** kurulur (elle modelleme yok): küp / silindir / torus + bevel modifier +
boolean + bmesh, `.blend` kaydedilir → AO köşe rengine pişirilmiş FBX (`ao` 48, UV kapalı) → Unity'de kaynak boyutunda
(0) ve kaynak orijinle pişmiş tek mesh. Kendi Blender yardımcılarında işe yarayan ilkeller: kutu, silindir, küre,
ikosfer, torna (lathe), torus, boru, prizma, yuvarlatılmış dikdörtgen; yontulmuş taş / kaya için köşeleri tohumlu
kaydıran bir `jitter`. Tuzaklar:

- Nesneyi `location=(...)` ile kurup **konumu uygulamazsan** dışa aktarım nesneyi orijine taşır, parça kayar. Her
  parçada `transform_apply(location=True, rotation=True, scale=True)`.
- FBX çevrimi (`axis_forward=-Z, axis_up=Y, bake_space_transform`) modeli **dikey eksende 180° döndürür**: Blender +X →
  Unity −X **ve** +Y → Unity −Z (aynalama değil, sahne ters çıkar). Çözüm: dışa aktarmadan önce nesneyi Z'de 180°
  çevirip uygula; o zaman Blender x, y = Unity x, z olur. Blender Z → Unity Y doğru gelir.
- AO pişirirken diğer nesneleri gizle; o zaman aynı sahnede üst üste duran nesneler pişirmeyi bozmaz.
- **Kopya sırası:** pişirme malzemeleri siler; kaynak modelin kopyalarını kaynağı pişirmeden önce al.
- İkinci model aynı parça adını alırsa Blender onu `body.001` yapar: dışa aktarımdan sonra adları `<dosya>_<ad>` yap.
- Yalnız üst yüzü olan halka `recalc_face_normals` ile aşağı bakabilir → arka yüz ayıklanır, görünmez. Açık yüzeyde normali
  elle yukarı çevir.
- Görünmeyen yüzleri at (kapalı alt yüzler, zeminin altı), pah segmentini 1–2 tut.
- Kazınmış rakam / yazı: Blender metin eğrisi → mesh, `resolution_u = 2`, rakam başına ~60 üçgen.
- Önce EEVEE önizleme render'ına bak, sonra oyunda ekran görüntüsüne.

## Boya maskesi: tek mesh, tek çizim çağrısı, çok renk

Her nesnenin özel modellenmiş göründüğü bir sahne için koddan prizma + tek renk + AO yetmez. Kalıp:

- **Blender:** model betikle kurulur (bmesh prizma / halka / torna, pah, `poly_offset`); her yüzün parçası **malzeme yuvasıyla**
  işaretlenir (parça tablosu: renk + maske). Cycles AO köşeye (POINT) pişirilir, sonra yüz köşesi (CORNER) rengi = parça
  rengi × AO yazılır; **UV.x = boya maskesi**.
- **Unity:** üretici UV.x'i köşe alfasına taşır; shader `albedo = köşe rengi × lerp(1, _Color, alfa)`. Böylece **tek mesh,
  tek çizim çağrısı** ama boyanacak yüzeyler palet rengini alır; cam, metal, beyaz parça sabit kalır.
- **Maske değerleri:** 1 = malzeme rengiyle boyanır, 0,5 pastel, 0 sabit.
- **Üç değerli maske:** 1 = `_Color` (durum, takım ya da görünüm rengi), 0,5 = ikinci bir ton özelliği, 0 = sabit: tek
  malzemeyle iki ayrı tonlanan bölge. `_Emit` > 0 maske-1 kısmını kendi ışığıyla parlatır; durum değişince malzemeyi
  değiştir.
- **Rengi kameranın gördüğü yüzeye koy:** üstten bakan kamerada yan yüzdeki ince renk bandı okunmaz; üst yüzü boya ve
  yönü üstündeki kabartmayla göster.
- Sürekli salınım shader'da (nesne orijinine göre faz; Lua çağrısı yok). Ortam ışığının rengi `Material.SetColor` ile
  malzeme listesinde değişir.
- Renk başına ortak malzeme + instancing: 100 hareketli nesne ~15 instanced çizim çağrısı oldu.
- Ölçülen bir sahne: ana nesne ~1k, küçük figür ~220 üçgen, durağan zemin tek mesh ~15k; en kalabalık bölüm ~60k üçgen,
  ~90 çizim çağrısı.

## Eklemli nesne, iskeletsiz

- **Parçaları birlikte pişir, sonra ayır:** Blender betiği parçaları birlikte AO'lar (birbirine düşen gölge), ayırır, her
  parçanın orijinini eklemine taşır ve her eklemin Unity konumunu bir satırda yazar (ör. `JOINT dosya ad x y z`). Üretici
  her parçayı ayrı mesh olarak eklemdeki bir çocuk nesneye koyar; Lua kolları, bacakları, kapağı döndürür. Kemik hesabı
  yok, havuz sınırı yok; köprü maliyeti parça başına bir çağrı (duran poz bir kez kurulur). Ölçek bir çocuk nesnede
  taşınır; kadraj dışındaki karakterin yalnız konumu yazılır, animasyonu atlanır.
- **Parçası eksilen dönen nesne:** dilimler ayrı parçadır (eklem ortak). Eksilme = Lua dilimi gizler, altındaki koyu oluk
  görünür. Kök döner, dilimler dönmez (konumları zaten modeldedir).
- **Açılan kapağın ardındaki hacim:** üstündeki **bütün** sabit katmanlar delikli olmalı (çerçeve, arka plaka, raflar);
  biri kapalı kalırsa kapak açılır ama ağız kapalı görünür. Kapakla kalkmaması gereken parça kapak grubunun dışına
  konur; Lua onu aynı açıyla döndürür.
- **Metal shader:** boya maskesi kalıbı + sahte çevre yansıması (`_EnvHi/_EnvLo`, yansıma yönünün yüksekliğine göre) + nesne
  merkezli dairesel fırça izi (`_Brush`, nesne uzayı XZ yarıçapına göre `frac(sin(floor(r * F)))`) + ışık havuzu (`_Spot`).
  Fırça izi doku istemez; merkezde duran parçalar için.
- **His:** yaylı takip (ω 30, ζ 0,42; yarım adımlı Euler); sürüklerken parmağı dirençle izleyen önizleme (engelliyse
  daha dar açı); sabit açı aralığında `tick` sesi (kare başına en çok bir); ağır parçada yüklenme → hızlı hareket →
  vurup oturma eğrisi (smoothstep + sönümlü sekme).
- Ölçülen: en kalabalık bölüm ~60k üçgen / 76 çizim çağrısı; paket 1,6 MB.

## Derinliğe göre parçalanmış büyük sahne

- **Büyük durağan sahneyi parçala:** Blender betiği nesneyi ilerleme ekseni boyunca kesim noktalarından (ör.
  `[4, 16, 28, 40]` → `c0..c4`) ayrı mesh'lere böler; Unity'de her biri ayrı mesh. Kenar dekoru ~12k üçgen ama ekranda
  2–3 parça (~5k) çizilir.
- **Kadraj:** dikey ekranda kamera oyun alanının genişliğine sıkı oturur; alanın uzağındaki dekor hiç görünmez. Dekoru
  alanın hemen kenarına topla, kamerayı kenar şeridi de görünecek kadar aç.
- **Kenar dekoru yerel koordinatta:** bir kenar parçasını "kenar y = 0, dışarı +y" yerel düzende kur, tek bir yerleştirme
  işleviyle döndürüp yerine koy; mutlak koordinatla yazılan kenar yanlış yere düşer.
- **Uzun gölge:** gölge decal'i ışığın tersine uzatılıp kaydırılır; kök nesne dönmesin diye model bir çocukta döner,
  gölge kökte sabit kalır.

## Malzeme paylaşımı ve GPU instancing

- **Nesne başına malzeme pahalıdır:** 56 nesnede 334 görünür parça = 334 çizim çağrısı (instancing açınca bile 242: her
  nesnenin malzemesi ayrı). Çözüm: **palet rengi başına ortak malzeme** (`pm1..pm8`) + yanıp sönen / ipucu gösteren nesne
  için **geçici efekt malzemesi** (`fx1..fx8`, iş bitince palete döner; `Renderer.set_sharedMaterial` ile değiştir) +
  shader'da `#pragma multi_compile_instancing` + `UNITY_VERTEX_INPUT_INSTANCE_ID` / `UNITY_SETUP_INSTANCE_ID` +
  `material.enableInstancing = true` → **113 çizim çağrısı**. Saydam gölge decal'i için de instancing'li bir shader kopyası.
- Renk başına ortak malzemeyi farklı nesne türleri de paylaşsın (karakter, kırık parça, damla).
- Çok sayıda aynı model = havuz; mesh ve malzeme paylaşılır.
- **Çizim çağrısı sayısını ölç:** editörde `UnityStats` görünür renderer, batch, çizim çağrısı, instanced ve üçgen sayısını verir
  (yalnız editör). Editörde dinamik batching açık olabilir; cihazdaki player'ın ayarı bilinmiyor. Bu yüzden güvenceyi malzeme
  paylaşımı + GPU instancing ile al, dinamik batching'e güvenme.

## Kamera sığdırma ve dokunma düzlemi

- Perspektif kamera yalnız X'te eğik (≈ 70°); Lua oyun alanını ekrana sığdırır (köşeleri projeksiyonla ölçer, dikeyde
  ortalar); dokunma oyun düzlemine çevrilir.
- Uzun, kıvrılan bir nesnenin gövdesi = silindir parçalar (Y ekseninde; Lua `localScale` + `localEulerAngles`) + küre
  eklemler; renk ortak malzemede (yukarıdaki bölüm). ~1070 tutamaçla cihazda 59 fps ölçüldü.
- `TextMesh` (dünyadaki sayı, etiket) pakette çalışır: yazı tipi + `font.material`; düzlemde durması için X ekseninde
  90° yatırılır.
- Kamera uzak düzlemini sahneye göre ver: menüde büyük sahneyi uzaktan gösteriyorsan üreticide `farClipPlane`'i büyüt.

## Zemin tek dörtgen, görünüm shader'da

Izgaralı, hücreleri durum değiştiren bir zemini hücre başına nesneyle değil tek dörtgenle çiz:

- **Çalışma anı dokusu:** 64 × 64 doku (RGBA32, okunur, nokta filtre): `rgb` = hücrenin rengi, `a` = hücrenin durumu
  (birkaç basamak). İkinci bir 64 × 64 veri dokusu hücrenin türünü taşır. Karo pahı normali hücre içi konumdan, motif
  tekrarlı bir veri dokusundan (sRGB kapalı, mipmap) gelir.
- **Kabarık bölge komşu örnekle:** komşu hücre farklı durumdaysa hücrenin kenar şeridi yan yüz gibi boyanır (yükseltilmiş
  alan görünümü, geometri yok).
- İkinci dokuyu Lua'ya taşımak için aynı dokuyu taşıyan bir taşıyıcı malzeme (Unlit/Texture) ve `get_mainTexture` (cihazda
  doğrulandı); `GetTexture` denenmedi.
- **Düz yüzeyde parlama:** ışığın yere düşen yansıması kameraya gelmez (n·h ≈ 0,85 → pow(…, 90) ≈ 0). Zeminde ikinci,
  kameraya yansıyan bir parlama yönü (`_GlintDir`) + hücre başına küçük rastgele eğiklik kullan; düz sırlı yüzey ancak
  böyle cam gibi görünür.
- **Lua'dan boyama:** kuyruğu karelere yay (kare başına ≤ 160 `SetPixel`, tek `Apply`); dalga gibi etkiler
  `Material.SetFloat` ile birkaç özellikten gelir.
- **TUZAK (cihazda eflatun zemin):** shader'da `half` + `step` / `sign` / dallanma karışımı paket derlemesinde
  `Incompatible min precision type ... Expected int or uint` hatası verdi (gles3 / vulkan / metal). Editör normal
  çiziyordu; cihazda shader yok → eflatun. Çözüm: zemin shader'ı `float` ile. Yeni shader'dan sonra paket derlemesinin
  günlüğünde `Shader error in` ara; varsa paketi verme.
- Ölçülen: ~18–35k üçgen görünür, ~30–50 çizim çağrısı; cihazda 59 fps / en düşük 53; paket 1,7 MB.

## Kendi ışığını taşıyan gece sahnesi

- **Dört değerli maske:** 1 = boya (görünüm ve palet rengi); **0,75 = cephe**: pencereler geometri değil, shader'da nesne
  uzayı ızgarasıdır (yüz normaline göre yatay eksen, hücre başına hash ile yanar / söner), bina kutusu 12 üçgen kalır;
  0,5 = cam / krom / su; **0,25 = ışık parçası** (lamba, far, tabela: ışıktan bağımsız `_Emit` ile parlar). Gece
  sahnesinde görüntüyü bu son ikisi taşır.
- **Işık ızgarası shader'da:** düzenli aralıklı lambalar modele gömülüdür; ışığı shader en yakın birkaç lambadan hesaplar;
  dünya akarken Lua her kare tek bir vektör özelliği yazar. Model ve shader ızgarası aynı sabitlerden gelir (üretici ↔
  Blender betiği).
- Hareketli ışıklar (en yakın birkaç nesne) malzemeye vektör özelliği olarak yazılır; ~10 ortak malzemeyle kare başına
  ~57 köprü çağrısı ölçüldü. `SetVector` cihazda doğrulanmadı ([platform.md](platform.md)).
- **Islak zemin:** pürüz düşük (gloss 700) Blinn; dik olmayan bakışta ışıkların yansıması zemin boyunca kendiliğinden
  uzar; birikinti maskesi iri gürültüden gelir. Kuru zeminde nem 0,05 (0,25'te her yer ışık rengine boyanır). Normal
  gürültüsü küçük genlikli ve iri ölçekli olsun (ince gürültü bloklu yansıma yapar).
- **Takip kamerası (dikey ekran, dar yatay görüş):** kamera oyuncunun yanal konumunu yüksek oranla (≈ 0,8) izlesin;
  düşük oranda oyuncu kadrajdan taşar ya da kamera komşu nesnelerin içinden geçer. Önemli bir hedefe varırken kamerayı
  hedefe çevir: dar kadraj yandakini göstermez.
- Ölçülen: ~40k üçgen / ~60 çizim çağrısı (37 instanced), paket 1,6 MB / platform.

## Lua'da fizik ve çarpışma

- **Betikli hareket, başarısızlıkta gerçek fizik:** başarılı sonuç Lua'da betiklidir (her zaman temiz görünür);
  başarısızlık anında nesne Rigidbody'ye bırakılır (`isKinematic false` + hız / açısal hız rad/sn) ve gerçek fizikle
  devrilir. Fizik cihazda çalışır ama Lua çarpışma geri çağrısı almaz ([platform.md](platform.md)).
- Fizik bileşeni olmadan çarpışma Lua'da: yönlü kutu için SAT, koni için daire. Her bölümü denetle (başlangıçta ve hedef
  yerde çakışma yok).
- **Üretici ile Lua aynı sayıyı kullanır:** üretici model sınırlarından ölçüleri (boy, derinlik, üst yüzey) hesaplayıp Lua
  dosyasındaki işaretli bir veri bloğuna (ör. `-- >>> GEN DATA`) yazar.

## Görselsiz benzetimle zorluk

Gerçek zamanlı bir oyunun zorluğu oyunun içindeki görselsiz benzetimle ayarlanır (oyun derinliği [depth.md](depth.md)):

- Bir benzetim bayrağı: aynı kural işlevleri koşar, çizim / ses / gösterim atlanır; kurallar görüntüden ayrıdır (oyna
  adımı / çiz). Botlar oyunun içindedir (rastgele / temkinli / açgözlü / akıllı).
- Hedef değer, akıllı botun sonuç dağılımından istenen kazanma eğrisini tutturan değerdir → ayar tablosu; sonra bağımsız
  tohumlarla doğrula. Onlarca bölüm × birkaç bot × 16 tur Lua 5.4'te bir-iki dakika sürer.
- Dersler: (1) tehlikeler oyuncunun **görüş sınırının ötesinde** doğmalı; tepki süresi bırakmayan doğuş haksızdır.
  (2) Kuralların adil olduğunu benzetimde say: oyuncunun kaçınamayacağı kayıp 0 olmalı. (3) Botun "geçilebilir mi"
  denetimi oyuncununkiyle aynı engelleri saymalı. (4) Temizleme eşikleri yeni doğan nesneyi hemen silmesin. (5) Akıllı
  botun bitiş süreleri dar toplanır: yıldız ve ödül eşiklerini ortalamaya yüzde ekleyerek değil dağılımdan ayrı ayarla
  (ör. akıllı bitişlerin en hızlı %40'ı).

## Bütçe ve tuzaklar

- Sahnedeki toplam üçgen ≤ ~60k, model başına 0,5k–2k (hazır kit aracı ~2k, karakter ~0,7k). İskeletli model sayısını düşük
  tut (kemik hesabı CPU'da): aynı anda ≤ ~10; kalabalık için durağan pişmiş mesh + Lua'dan dönüşüm.
- **İskeletli model havuzu:** aynı dosya için mesh varlığını her seferinde yeniden yazarsan ikinci yazım ilkinin mesh'ini
  koparır. İlkini kur, kalanları `Object.Instantiate(ilk)` ile çoğalt (mesh, malzeme, animasyon paylaşılır).
  Karakterin bir parçasını ayrı boyamak (kıyafet rengi) için mesh'i köşe rengine göre iki alt mesh'e böl: gövde beyaz, kıyafet
  ayrı malzeme; Lua'nın o malzemeye ulaşması için onu taşıyan gizli bir nesneyi de tutamaç ver.
- **TUZAK (çizilmeyen mesh):** koddan mesh'i aynı varlık yoluna iki kez kaydetmek ilk mesh'i koparır; nesne etkin,
  `isVisible` true, ama hiçbir şey çizilmez. Ortak mesh'i bir kez üret, değişkende taşı.
- Seviyeli oyunda sahne = havuz: duvar kutuları (Lua aynı genişlikteki şeritleri tek kutuda birleştirir), mobilya, kapı,
  işaret. Bölüm veri tablosundan yüklenir; yükleme tek karede ~200 köprü çağrısı.
- Köşe rengi sRGB yazılır; köşe rengini okuyan shader onu doğrusala çevirir. Blender'dan AO ile gelen FBX de böyledir.
  AO'lu ya da pişmiş mesh'i köşe rengini **okumayan** bir shader'la çizersen düz renk görürsün.
- Gölge: modelin altına saydam bir gölge decal'i; hareketliyse Lua ile birlikte taşı.
- Veri dokusu (kanalı sayı olarak okunan) importer'da `sRGBTexture = false` olmalı (gama
  cihaz / doğrusal editör aynı okusun).
- iOS cihazda bu hat denenmedi.

## Gama renk uzayı

- **Cihazdaki player gama renk uzayında çalışır**, editör doğrusal. Malzeme rengi ve dokuda fark görünmez, ama shader'da elle
  yapılan sRGB → doğrusal çevrimi cihazda rengi koyultur.
- **Çalışma anında sına:** malzemeye bir `_Probe` Color özelliği koy (gri 0,5); shader'a doğrusalda 0,21, gamada 0,5 gelir:
  `gm = step(0.4, _Probe.r)`. `unity_ColorSpaceDouble` ve `UNITY_COLORSPACE_GAMMA` derleme sabitidir; paket doğrusal
  projede derlendiği için cihazda **yanlış** söyler.
- **Kendi ışıklı shader'ında hesabı her zaman doğrusal yap** (cihazda ölçüldü): `albedo × (ortam + güneş)` gibi 1'i aşan
  çarpanlar gamada rengi soldurup beyaza kaçırdı (mavi camgöbeğine, gri beyaza döndü), parlamalar sertleşti. Çözüm:
  köşe rengi her zaman `toLin`, `Color` özellikleri gamada (`gm`) `toLin`, sonuç gamada `toGam`. Cihaz editörle aynı
  göründü. Parlak boya + kenar ışığı + köşe rengi (AO) okuyan bir shader bu kalıpla cihazda doğru göründü.
