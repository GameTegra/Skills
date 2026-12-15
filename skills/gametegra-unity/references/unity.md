# Unity tarafı: kurulum, sahne üreticisi, tuzaklar

## Kurulum

### Unity 2022.3.62f3

Player bu sürümle derli; Unity 6 dahil başka bir sürümle üretilen paket açılmaz ya da pembe görünür.

- Unity Hub'dan **2022.3.62f3** sürümünü (changeset `96770f904ca7`) **Android Build Support** ve **iOS Build
  Support** modülleriyle kur. AssetBundle için Android SDK / NDK / JDK gerekmez.
- Başsız kurulum: Unity Hub'ı `-- --headless install --version 2022.3.62f3 --changeset 96770f904ca7 --module
  android ios` ile çağır (Hub'ın yolu işletim sistemine göre değişir).
- ~7 GB indirir. İlk açılış paketleri çözer ve içe aktarır (birkaç dakika). Lisans: Unity Hub'da oturum açılmış
  olmalı.
- Editörün yolunu bir değişkende tut (`UNITY=/yol/Unity`); başsız komutlar onu kullanır
  ([platform.md](platform.md) 10. bölüm).
- Proje: boş 3B (built-in) proje, renk uzayı **Gamma**, ek paket yok. Player'ın beklediği `LuaBehaviour` kalıbı ve
  proje düzeni [platform.md](platform.md) 2. bölümde.

### Lua 5.4, Python, Blender

- **Lua 5.4**: cihaz Lua 5.4 koşturur; oyun kurallarını aynı sürümle dene. İkilinin adı kuruluma göre `lua5.4` ya
  da `lua` olur: `-v` çıktısı 5.4 demeli (5.5 değil).
- **Python 3**: `scripts/` altındaki betikler için; `sheet.py` Pillow ister.
- **Blender**: 3. kademe modeller için başlıksız çalışır ([3d.md](3d.md)).

## Sahne üreticisi (`Assets/Editor/<Pascal>Gen.cs`)

Prefab elle değil **koddan** kurulur: bir editör betiği, menüden ya da başlıksız (`-batchmode -executeMethod`) çalışır ve her
koşuda prefab'ı, malzemelerini ve mesh varlıklarını baştan kurar. Oyunun gösterdiği her şey burada önceden kurulur,
havuzlanır, adlandırılır ve Lua'ya tutamaçla verilir. Üreticinin sırası:

1. Oyunun klasörlerini ve ortak varlıklarını hazırla (düzlem ve küp mesh'i, ortak malzemeler).
2. Kök nesneyi ve altında 3B dünya için bir `World` nesnesi kur.
3. Malzemeleri kur (ad, renk, isteğe bağlı doku; ortam ışığı, parlama gibi ayarlar shader özelliği olarak).
4. Modelleri kur; Lua'nın dokunacağı her nesneyi tutamaç olarak kaydet (ör. `car`).
5. **Havuz:** aynı nesneden önceden N tane, gizli, sıralı adlarla (ör. `d1..d20`). Lua çalışma anında yaratmaz, açar / kapar.
6. Kamera (+ AudioListener), tutamaç `cam`.
7. Sesler: `Audio/<dosya>.wav` → AudioSource, tutamaç (ör. `aHit`).
8. Canvas (tasarım çözünürlüğü [platform.md](platform.md) 6. bölüm), tutamaç `canvas`; menü, düğmeler, yazılar.
9. Sonunda kökte **tek** `LuaBehaviour` (birleştirilmiş Lua ve tutamaç listesi) ve prefab olarak kaydet. Tutamaçların biçimi, `U.*`
   nesne API'si ve paket düzeni [platform.md](platform.md)'de.

- **3B:** `MeshRenderer` + malzeme. Çok alt mesh'li model için `sharedMaterials` dizisi ver (ör. gövde + takım rengi).
  Dönel gövdeyi profil eğrisinden kur; karmaşık mesh'i köşe / üçgen dizileriyle üreticide yaz. Hazır model (FBX), malzeme,
  shader ve bütçe: [3d.md](3d.md).
- **Arayüz:** üst bilgi için üst-gergin bir kap (anchor (0,1)-(1,1)), menü ve sonuç için tam ekran kap; arkada oyun soluk
  görünsün diye yarı saydam karartma (0,70). Metin taşmaya izinli, `raycastTarget` kapalı. Düğmenin yazısını Lua'dan
  değiştirmek için yazı nesnesini ayrı tutamaç ver (`<ad>Lbl`). Görsel dil [design.md](design.md)'de.
- **Düğmeler:** cihazda uGUI olayı gelmez (`Button` çalışmaz); düğme = `Image` + `Text`, dokunmayı Lua konumdan
  sınar ([platform.md](platform.md) 7. bölüm). Lua'nın sınayacağı her düğmenin nesnesini `refs`'e koy; Lua
  `RectTransform`'unu `U.GetComponent` ile alır.
- **Doku içe aktarma:** arayüz dokuları Sprite, diğerleri mipmap'li 3B doku. Özel ayar (aniso, tekrar,
  sayı taşıyan veri dokusunda `sRGBTexture = false`) üreticide `TextureImporter` ile verilir.
- Kullanılamayanlar: TextMeshPro, Cinemachine, Post Processing; kendi MonoBehaviour'ların cihazda bir şey yapmaz
  ([platform.md](platform.md)). Dünyada sayı / yazı için `TextMesh` çalışır ([3d.md](3d.md)).

## Tuzaklar (yaşandı)

### Editör ve C#

- **Editör açıkken başlıksız komut çalışmaz:** "another Unity instance is running". Kendi açtığın editörü kapat;
  `Temp/UnityLockfile` kalırsa sil.
- `var a = …, b = …;` C#'ta derlenmez (tek `var` tek değişken).
- `.lua` için içe aktarıcı yazdıysan `AssetDatabase.GetDependencies` onu da listeler; paket içeriğini denetlerken
  bunu bekle.
- Koddan mesh'i aynı varlık yoluna iki kez kaydetmek ilkini koparır ([3d.md](3d.md)).

### Lua

- **Dosyanın aşağısında tanımlanan `local`'a yukarıdaki fonksiyondan atama global yaratır** (hata vermez, değer kaybolur):
  durum değişkenlerini kullanan ilk fonksiyondan önce tanımla.
- **Ana öbekte 200 yerel sınırı:** yardımcı grupları `local a, b; do ... a = function ... end end` bloklarına al.
- `string.gsub(s, "#", "%12")`: yerine koyma dizgisinde `%` kaçış karakteridir, "%12" yüzde metni hata verir → `"%%12"` gibi
  kaçır.
- Canvas boyutu ilk karede yanlış okunabilir (`sizeDelta` gecikir): yerleşim işlevini ilk yarım saniye her kare, sonra 30
  karede bir çağır.
- Ağır Lua (fizik benzetimi) karesi cihazda ~1 ms sürdü.

### Belirlenimcilik ve bölüm doğrulama

- **"Belirlenimci ama tekdüze değil" hareket:** rastgeleliği çalışma anında değil çizelge kurulurken, sabit tohumlu küçük bir
  LCG ile üret (`rs = (rs * 75 + 74) % 65537`: çarpım küçük kalır, sayıları double tutan bir ortam (ör. başka dilde bir
  çözücü) ile Lua 5.4 tamsayısı aynı diziyi verir; büyük çarpanlı LCG ayrışır). Desen bölümü bozarsa tohumu değiştir.
- **Köşe sıyıran görüş hattı kayan nokta hatasına duyarlı:** örneklemeli görüş hattı, tam hücre köşesinden geçen çizgide oyunda
  "kapalı", başka bir ortamda koşan çözücüde "açık" diyebilir. Bölümü doğrulayan çözücün hedefin çevresindeki noktaları da sınasın.
- **Doğrulama çözücüsü oyunla aynı kuralları koşmalı:** oyunda her karede azalan bir sayacı çözücü saymazsa plan
  çıkar ama oyunda tutmaz. En sağlamı, çözücünün oyunun kendi kural işlevlerini çağırmasıdır
  ([depth.md](depth.md)). Hızlı değişen durumda örnekleme aralığını da küçült (0,05 sn).
- **Periyotları birbirine yakın iki döngü faz kilitlenir:** beklenen geçiş penceresi dakikalarca gelmez.
  Periyotları belirgin ayır ya da oyuncuya güvenli bir bekleme yeri ver.
- Gerçek zamanlı oyunda zorluğu görselsiz benzetimle ayarla ([3d.md](3d.md)).
