# Player kuralları: Unity oyunu GameTegra'da nasıl çalışır

Uygulamanın içindeki native Unity player'ının oyuna koyduğu kurallar. Editörde her şey çalışır görünse de
telefonda geçerli olan bunlardır. Unity tarafındaki kurulum ve sahne üreticisi [unity.md](unity.md)'de, platform
çağrıları [sdk.md](sdk.md)'dedir.

Sürüm ve kanıt: kurallar player'ın Aralık 2026 kaynağından okundu; "cihazda ölçüldü" denenler Ekim 2026'da bir
Android telefonda ölçüldü. iOS cihazda ölçülmedi. Player değiştikçe kurallar da değişir: kuşkuda kalırsan küçük
bir deneme oyunuyla telefonda ölç, tahmin etme (11. bölümdeki teşhis paneli bunun içindir).

## İçindekiler

1. [Model](#1-model)
2. [Proje: player'ın beklediği sözleşme](#2-proje-playerın-beklediği-sözleşme)
3. [Prefab ve tutamaçlar](#3-prefab-ve-tutamaçlar)
4. [Lua: yaşam döngüsü ve kapanma kuralları](#4-lua-yaşam-döngüsü-ve-kapanma-kuralları)
5. [U köprüsü](#5-u-köprüsü)
6. [Ekran ve arayüz](#6-ekran-ve-arayüz)
7. [Dokunmayı sahneye çevirmek](#7-dokunmayı-sahneye-çevirmek)
8. [Güvenli alan, dp, menü düğmesi](#8-güvenli-alan-dp-menü-düğmesi)
9. [miniapp.yaml](#9-miniappyaml)
10. [Paket](#10-paket)
11. [Denemek](#11-denemek)
12. [Sık hatalar](#12-sık-hatalar)

## 1. Model

- Player oyunun **AssetBundle**'ını yükler ve içindeki giriş prefab'ını (`runtime.entry`) sahneye koyar. Motor
  **Unity 2022.3** (2022.3.62f3), yerleşik (built-in) çizim hattı, **gama** renk uzayı. Başka sürümle üretilen
  paket açılmaz ya da pembe görünür.
- **Telefonda oyunun C#'ı çalışmaz.** Bundle kod taşımaz, yalnız varlık taşır; player'da derlenmiş olanın dışında
  kod yoktur. Prefab'a koyduğun kendi `MonoBehaviour`'un telefonda "Missing Script" olur ve hiçbir şey yapmaz.
  C# yalnız **editörde**, sahneyi kurmak ve paketlemek için yazılır.
- **Oyunun mantığı Lua 5.4'tür.** Prefab'ın kökündeki `LuaBehaviour` bileşeni bir Lua metnini çalıştırır; Lua
  sahnedeki nesneleri `U.*` köprüsüyle sürer, platformu SDK ile kullanır ([sdk.md](sdk.md); SDK iki motorda aynı
  Lua'dır).
- Oyun kendi sahnesinin dışına çıkamaz: player'ın nesnelerine, dosyaya, ağa, cihaz bilgisine doğrudan erişemez
  (5. bölüm). Çalışma anında kaynak yüklenmez (`Resources`, bundle yükleme yok): görünen her şey prefab'da hazır
  durur; Lua gösterir, gizler, taşır, yazar.
- **Bu depoda Unity için masaüstü çalıştırıcısı yok** (Godot becerisinde var). Kurallar saf Lua'da `lua5.4` ile,
  görüntü telefonda denenir (11. bölüm).

## 2. Proje: player'ın beklediği sözleşme

Bu depoda hazır bir Unity şablonu yoktur; projeyi Unity 2022.3.62f3 ile boş 3B (built-in) proje olarak açar ve şu
üç parçayı kendin kurarsın. Hepsi küçüktür, ama adları ve alanları player'ınkiyle **birebir** olmalıdır.

**a) `LuaBehaviour` kalıbı.** Bundle bileşeni sınıf adıyla (kök ad alanı, `Assembly-CSharp`) ve alan adlarıyla
anar; telefonda player'ın kendi `LuaBehaviour`'u bu alanları okur ve metni çalıştırır. Editörde yalnız veriyi
taşıyan bir kalıp yeter:

```csharp
// Assets/Player/LuaBehaviour.cs — ad alanı yok, asmdef'e koyma, adları değiştirme
using System;
using System.Collections.Generic;
using UnityEngine;

[Serializable] public class LuaRef { public string name; public GameObject target; }

public class LuaBehaviour : MonoBehaviour
{
    public TextAsset script;                              // oyunun Lua'sı (tek metin)
    public List<LuaRef> refs = new List<LuaRef>();        // Lua'ya adla verilen nesneler
}
```

Kalıbın `.meta` kimliği (GUID) önemli değildir: cihazda farklı kimlikle üretilen paket çalıştı (ölçüldü). Kalıp
editörde oyunu **çalıştırmaz**; Play'e basınca Lua koşmaz.

**b) Lua'yı `TextAsset` yapmak.** Unity `.lua` uzantısını tanımaz. Ya paketleme adımın birleştirilmiş Lua'yı
`.txt` uzantısıyla yazar (ör. `Assets/Game/Generated/game.lua.txt`), ya da `.lua` için küçük bir
`ScriptedImporter` yazarsın (metni okuyup `TextAsset` üretir).

**c) Sahne üreticisi ve paketleyici** (`Assets/Editor/`): prefab'ı koddan kuran, köküne `LuaBehaviour`'u koyan
ve bundle'ı üreten editör betiği. Üreticiyi [unity.md](unity.md), paketin biçimini 10. bölüm anlatır.

Proje ayarları: renk uzayı **Gamma**, yerleşik çizim hattı (URP / HDRP yok), ek paket yok (`com.unity.ugui` ve
Unity'nin modülleri yeter). Önerilen düzen:

| Yol | Ne |
| --- | --- |
| `Assets/Editor/` | sahne üreticin ve paketleyicin (C#, yalnız editör) |
| `Assets/Player/LuaBehaviour.cs` | yukarıdaki kalıp |
| `Assets/Game/Lua/*.lua` | oyunun Lua'sı |
| `Assets/Game/Models/`, `Textures/`, `Audio/` | varlıklar (FBX, png, wav / ogg) |
| `Assets/Game/Generated/` | birleştirilmiş Lua, prefab: üretilir, elle düzenlenmez |
| `miniapp.yaml` | paketin bildirimi (9. bölüm) |

## 3. Prefab ve tutamaçlar

- Paket **tek** prefab taşır; adı `runtime.entry`'dir (ör. `Main`). Kökünde **tek** `LuaBehaviour` bulunur.
- **İki `LuaBehaviour` iki ayrı Lua makinesidir**: her biri kendi ortamını ve kendi SDK kopyasını alır, `Events`
  aralarında geçmez. Oyunu birden çok Lua dosyasına bölmek istersen dosyaları paketlemede tek metinde birleştir
  (4. bölüm); ikinci bileşen ekleme.
- `refs` listesindeki her satır Lua'da `refs.<ad>` olur ve bir **GameObject tutamacıdır** (sayı). `self` kök
  nesnenin tutamacıdır. Listede olmayan ad `nil`'dir. Lua'nın sık dokunduğu her nesneyi `refs`'e koy; seyrek
  olanı adıyla bul: `U.Transform.Find(kokT, "Dunya/Kapi")`.
- Kendi kameranı prefab'a koy (`Camera` + `AudioListener`): cihazda oyunun kamerası kullanılır (ölçüldü; oyun
  açıkken kamera sayısı 1). Prefab'da kamera yoksa player'ın kendi kamerası çizer (kaynaktan okundu).
- **Sahne ayarları prefab'a girmez.** Ortam ışığı, sis, gökyüzü editördeki sahnenin ayarıdır; telefonda
  player'ın sahnesi geçerlidir. Bunları Lua `Start`'ta kur (5. bölüm `RenderSettings`).
- **Prefab'a konamayanlar:** kendi `MonoBehaviour`'ların; TextMeshPro, Cinemachine, Post Processing (player'da
  yok). `Button`, `ScrollRect`, `InputField` gibi olayla çalışan uGUI parçalarının **olayı Lua'ya ulaşmaz**
  (tıklama geri çağrısı yoktur): düğmeyi dokunma konumuyla kendin ayırırsın (7. bölüm). Pakete kendi
  `EventSystem`'ini koymak denenmedi; koyma. Unity'nin öteki bileşenleri serbesttir:
  `MeshRenderer`, `SkinnedMeshRenderer`, `Animation`, `Animator`, `ParticleSystem`, `LineRenderer`,
  `TrailRenderer`, `AudioSource`, `Light`, `Rigidbody`, çarpıştırıcılar, `Canvas`, `CanvasScaler`, `Image`,
  `Text`, `TextMesh`, `SpriteRenderer`.
- Varlıklar (doku, ses, malzeme, font, mesh) prefab'dan başvurulduğu için bundle'a kendiliğinden girer.
  Başvurulmayan varlık pakete girmez ve Lua onu adıyla yükleyemez.
- 3B modeli FBX olarak getir (projede glTF içe aktarıcısı yok). Ayrıntı [3d.md](3d.md).

## 4. Lua: yaşam döngüsü ve kapanma kuralları

```lua
local skorYazi, gemiT
local skor = 0

function Awake() end                 -- metin yüklenince, Start'tan önce (Godot player'ında Awake çağrılmaz)
function Start()                     -- bir kez
  skorYazi = U.GetComponent(refs.skor, "Text")
  gemiT = U.GetComponent(refs.gemi, "Transform")
  Events.on("touchstart", function(t) skor = skor + 1; U.Text.set_text(skorYazi, Str(skor)) end)
  Game.ready()
end
function Update(dt)                  -- her kare
  dt = math.min(dt, 0.05)            -- duraklamadan dönüşte büyük dt gelmesin
  local p = U.Transform.get_localPosition(gemiT)
  U.Transform.set_localPosition(gemiT, { x = p.x + 3 * dt, y = p.y, z = p.z })
end
function OnDestroy() end             -- kapanırken
```

- **Açık kitaplıklar** (cihazda ölçüldü): `string`, `table` (`unpack`, `pack`, `move` dahil), `math` (`pow` yok),
  `coroutine`, `utf8`, `pcall`, `print`. `utf8` Godot player'ında **yoktur**: iki motorda da çalışacak ortak Lua
  onu kullanmasın.
- **Kapalı (`nil`)**: `require`, `load`, `loadstring`, `dofile`, `loadfile`, `os`, `io`, `debug`, `package`,
  `collectgarbage`, `CS`, `xlua`. Zaman için `Clock`, rastgele için `Rand`, kayıt için `Storage`
  ([sdk.md](sdk.md)).
- **Oyunu kapatan hatalar:** metnin üst düzeyinde (yüklenirken) ya da `Awake` / `Start` / `Update` / `OnDestroy`
  içinde yakalanmamış hata; bu dört işlevden birinin tek çağrıda **0,5 saniyeyi** aşması (`frame budget
  exceeded`); bir host cevabının geri çağrısındaki hata. `nil` olan bir köprü üyesini çağırmak da böyle bir
  hatadır.
- **Yalnız günlüğe yazılan hatalar:** `Events.on` dinleyicisi, `Timer` ve `Game.run` gövdesi; oyun sürer. Süre
  bekçisi yalnız dört yaşam işlevini izler: dinleyicide ya da zamanlayıcıda sonsuz döngü telefonu dondurur. Ağır
  işi `Game.run(function() ... Wait(0) ... end)` ile karelere böl.
- Sayıyı ekrana `Str(n)` ile yaz (`tostring(2.0)` "2.0" verir).
- Günlük (`print`, `Log.*`) cihazda logcat'e **düşmez** (ölçüldü): hata ayıklama ekrandan yapılır (11. bölüm).

### Birden çok dosya, tek metin

Player'da `require` yoktur; dosyaları paketleme adımın **kaynak olarak** birleştirir. Her dosyaya kendi ortamını
ver ki `local` olmayan adlar birbirine karışmasın, yaşam işlevlerini sırayla çağır:

```lua
-- paketleyicinin yazdığı metnin biçimi (dosyalar ada göre sıralı)
local __parts = {}
do local _ENV = setmetatable({}, { __index = _ENV }); __parts[#__parts + 1] = _ENV
  -- >>> 10-kurallar.lua
  -- ... dosyanın içeriği ...
end
do local _ENV = setmetatable({}, { __index = _ENV }); __parts[#__parts + 1] = _ENV
  -- >>> 20-main.lua
  -- ... dosyanın içeriği ...
end
local function __call(ad, ...)
  for _, p in ipairs(__parts) do local f = rawget(p, ad); if f then f(...) end end
end
function Awake() __call("Awake") end
function Start() __call("Start") end
function Update(dt) __call("Update", dt) end
function OnDestroy() __call("OnDestroy") end
```

- Dosyalar birbirini `Events.emit` / `Events.on` ile ya da bilerek paylaşılan bir global tabloyla (`_G.Kurallar =
  ...`) görür; SDK hepsinde ortaktır.
- Telefondaki hata satırı **birleştirilmiş metnin** satırıdır: her dosyanın başına koyduğun `-- >>> ad` satırı
  asıl dosyaya çevirmeni sağlar.
- Bir öbekte en çok 200 `local` olur: büyük dosyada yardımcıları `do ... end` bloklarına al.

## 5. U köprüsü

Kök global `U`'dur. Biçim: `U.<Tip>.<üye>(tutamaç, ...)`; tip adı düzdür (`U.Text`, `U.RectTransform`; `U.UI`
diye bir ara ad yok).

### Tutamaç ve bileşen

- `refs.ad` bir **GameObject** tutamacıdır. Bileşenin üyesi GameObject tutamacıyla çağrılırsa player **hata
  vermez, hiçbir şey yapmaz** ve `nil` döner. Önce bileşeni al, sakla:

```lua
local yazi = U.GetComponent(refs.skor, "Text")           -- kısa tip adı; yoksa nil
local t    = U.GetComponent(refs.gemi, "Transform")
local ses  = U.GetComponentInChildren(refs.kok, "AudioSource")
U.GameObject.SetActive(refs.panel, false)                -- göster / gizle: GameObject tutamacıyla
```

- Bir üye, **tanımlandığı taban tipin** adıyla çağrılır: `Text`'in rengi `U.Graphic.set_color(yazi, ...)`,
  nesnenin adı `U.Object.get_name(h)`, çizim sırası `U.Renderer.set_sortingOrder(r, 5)`, bileşenden nesnesine
  `U.Component.get_gameObject(c)`. Aynı üye türeyen tipin adıyla (`U.GameObject.get_name`,
  `U.SpriteRenderer.set_sortingOrder`) listede yoktur.
- Tutamaçları `Start`'ta bir kez al; her kare `GetComponent` çağırma (köprü çağrısı ücretsiz değildir,
  [performance.md](performance.md)).
- **Sahiplik:** oyunun sahnesi dışındaki bir nesnenin tutamacı Lua'ya geçmez (`nil`). `U.GameObject.Find`,
  `U.Object.FindObjectsOfType`, `U.Object.DontDestroyOnLoad` kapalıdır.

### Özellik, metot, yapı

- **Özellikler** `get_<ad>` / `set_<ad>`: `U.Transform.get_position(t)`, `U.Image.set_fillAmount(i, 0.5)`,
  `U.SpriteRenderer.set_flipX(s, true)`. Öteki üyeler metottur: `U.Transform.Rotate(t, 0, 0, 90 * dt)`,
  `U.AudioSource.Play(a)`, `U.Animator.SetTrigger(an, "zipla")`, `U.ParticleSystem.Play(p)`.
- **Statikler tutamaçsız:** `U.Time.get_deltaTime()`, `U.Mathf.Lerp(a, b, t)`, `U.Random.Range(a, b)`,
  `U.Camera.get_main()`.
- **Yapılar tablodur:** Vector `{ x =, y =, z = }`, Color `{ r =, g =, b =, a = }`, Rect `{ x, y, width, height }`,
  Quaternion `{ x, y, z, w }`; `get_*` de tablo döndürür. Dönen tabloyu değiştirmek nesneyi değiştirmez: oku,
  değiştir, **geri yaz**.
- `Vector3`, `Quaternion`, `Color` tipleri köprüde **yoktur** (`Vector3.Lerp`, `Quaternion.Euler` çağrılamaz):
  ara değeri Lua'da kendin hesapla, dönüşü `set_localEulerAngles` ile ver.
- Yeni nesne: `U.Object.Instantiate(refs.kalip)` çalışır, `U.Object.Destroy(h)` siler; ama havuz daha ucuz ve
  öngörülebilirdir (nesneyi prefab'da N tane kur, Lua açıp kapasın).

### Açık tiplerin her üyesi bağlı değildir

Player'ın bağladığı üyeler sabit bir listedir (540 tip); listede olmayan üye `nil`'dir ve çağırmak oyunu
kapatır. Tam liste platformun API tanım dosyasındadır; **bu depoda yoktur**. Aşağıdakiler o listeyle
karşılaştırılarak yazıldı; burada olmayan bir üyeyi kullanmadan önce varlığını sına (`if U.Tip and U.Tip.uye
then`) ve telefonda teşhis paneliyle doğrula.

| Tip | Doğrulanan üyeler |
| --- | --- |
| `GameObject` | `SetActive`, `get_activeSelf`, `get_transform` |
| `Transform` | `get/set_position`, `get/set_localPosition`, `get/set_localScale`, `get_lossyScale`, `get/set_rotation`, `get_eulerAngles`, `set_eulerAngles`, `set_localEulerAngles`, `get_forward`, `Rotate`, `Translate`, `LookAt`, `Find`, `GetChild`, `get_childCount`, `get_parent`, `SetParent` |
| `RectTransform` | `get_rect`, `get/set_anchoredPosition`, `get/set_sizeDelta`, `set_anchorMin`, `set_pivot` |
| `Text`, `TextMesh` | `get/set_text`, `Text.set_fontSize`, `TextMesh.set_color` |
| `Graphic`, `Image`, `RawImage` | `Graphic.get/set_color`, `Image.set_fillAmount`, `Image.get/set_sprite`, `RawImage.set_texture` |
| `SpriteRenderer` | `set_sprite`, `set_color`, `set_flipX` |
| `Renderer` | `set_enabled`, `get_isVisible`, `get_bounds`, `get/set_sharedMaterial`, `get_material`, `set_material`, `set_sortingOrder` |
| `Material` | `get/set_color`, `SetColor`, `GetColor`, `SetFloat`, `SetVector`, `SetTexture`, `get/set_mainTexture`, `set_mainTextureOffset` |
| `Shader` | `SetGlobalFloat`, `SetGlobalColor`, `SetGlobalVector`, `SetGlobalTexture` |
| `Texture2D` | `SetPixel`, `GetPixel`, `Apply` |
| `Camera` | `get_main`, `ScreenToWorldPoint`, `WorldToScreenPoint`, `ScreenPointToRay`, `get/set_fieldOfView`, `get/set_orthographicSize`, `set_backgroundColor`, `set_farClipPlane`, `get_aspect`, `get_pixelWidth`, `get_pixelHeight` |
| `Light` | `set_intensity`, `set_color` |
| `AudioSource`, `AudioListener` | `Play`, `Stop`, `PlayOneShot`, `set_volume`, `set_pitch`, `set_loop`, `get_isPlaying`; `AudioListener.get/set_volume` |
| `Animation`, `Animator` | `Animation.Play`, `CrossFade`, `Stop`, `get_isPlaying`; `Animator.SetTrigger`, `SetBool`, `SetFloat`, `Play`, `CrossFade` |
| `ParticleSystem`, `LineRenderer`, `TrailRenderer` | `Play`, `Stop`, `Emit`; `set_positionCount`, `SetPosition`; `Clear` |
| `Rigidbody` | `get/set_velocity`, `set_angularVelocity`, `AddForce`, `AddTorque`, `set_isKinematic`, `get_position`, `MovePosition` |
| `Rigidbody2D`, `CharacterController` | `get/set_velocity`, `AddForce`; `Move`, `get_isGrounded` |
| `Physics`, `Physics2D` | `Raycast`, `SphereCast`, `OverlapSphere`, `CheckSphere`, `set_gravity`; `Raycast`, `OverlapPoint`, `OverlapCircle` |
| `RenderSettings` | `set_ambientMode`, `set_ambientLight`, `set_ambientSkyColor`, `set_fog`, `set_fogMode`, `set_fogColor`, `set_fogStartDistance`, `set_fogEndDistance` |
| `QualitySettings` | `set_shadowDistance`, `set_antiAliasing` |
| `Time`, `Mathf`, `Random` | `get_deltaTime`, `get_time`, `get_unscaledDeltaTime`; `Lerp`, `Clamp`, `SmoothDamp`, `PerlinNoise`; `Range`, `get_value` |
| `Object`, `Component` | `Instantiate`, `Destroy`, `get_name`; `get_gameObject`, `get_transform` |

Listede **olmadığı** görülenler: `U.Time.get_timeScale` / `set_timeScale` (duraklatmayı kendi durum değişkeninle
yap), `U.QualitySettings.get_vSyncCount`.

### Kapalı tipler

`nil` olanlar: `Screen` (yüzeyi 6. bölümdeki gibi tuvalden oku), `Application`, `Resources`, `AssetBundle`,
`PlayerPrefs` (kayıt `Storage`'dır), `Debug` (`print` kullan), `SystemInfo`, `SceneManager`, `GUI`,
`AndroidJavaObject`, `Canvas`, `CanvasGroup`, `RectTransformUtility`; izin isteyen yetenekler `LocationService`,
`Compass`, `WebCamTexture`, `Microphone` (kamera, konum ve sensör için SDK'nın `Device` ve `Sensors` çağrıları
vardır). Dokunma için `Touch` kullan (7. bölüm).

### Malzeme, ışık, sis

- **Malzemeye erişilir** (Godot player'ından farkı): renk ve görünüm değişimi için ayrı nesne şart değildir.
  `get_sharedMaterial` ile alınan malzemeyi değiştirmek onu kullanan **her** nesneyi değiştirir; bu, tek
  çağrıyla çok nesneyi boyamanın yoludur ([3d.md](3d.md)).
- Ortam ışığı ve sis `Start`'ta:

```lua
U.RenderSettings.set_ambientMode(1)                                  -- 1: üç renk (gök, ufuk, yer)
U.RenderSettings.set_ambientSkyColor({ r = 0.62, g = 0.70, b = 0.85, a = 1 })
U.RenderSettings.set_fog(true)
U.RenderSettings.set_fogMode(1)                                      -- 1: doğrusal
U.RenderSettings.set_fogColor(ZEMIN)                                 -- kameranın arka plan rengi
U.RenderSettings.set_fogStartDistance(12)
U.RenderSettings.set_fogEndDistance(35)
```

- Player **gama** renk uzayındadır (cihazda ölçüldü): malzeme rengi ve doku editördekiyle aynı görünür;
  shader'da elle sRGB çevrimi yapma ([3d.md](3d.md) "Gama renk uzayı").

### Fizik ve çarpışma

Fizik telefonda çalışır (Unity'nin kendisi), ama **Lua'ya çarpışma olayı gelmez** (`OnCollisionEnter`,
`OnTriggerEnter` yok). Olayı her karede kendin anla:

- hızın yönü değişti mi (`U.Rigidbody.get_velocity`: önceki karede `y < 0`, şimdi `y >= 0`),
- konum eşiği ya da kısa bir ışın: `U.Physics.Raycast(konum, { x = 0, y = -1, z = 0 }, 0.2)` (`true` / `false`),
- alan sorgusu: `U.Physics2D.OverlapPoint({ x =, y = })` çarpıştırıcının tutamacını döndürür.

Hızı `set_velocity`, itmeyi `AddForce` ile ver. Kuralları fiziğe bağlı bir oyunda sonucu Lua'da hesaplamak
(betikli hareket, başarısızlıkta gerçek fiziğe bırakmak) daha öngörülebilirdir ([3d.md](3d.md)); çok oyunculuda
fizik iki telefonda aynı sonucu vermez ([multiplayer.md](multiplayer.md)).

## 6. Ekran ve arayüz

- Player oyunu telefonun **bütün yüzeyinde** gösterir (1080×2400 gibi; en-boy oranı telefondan telefona
  değişir, tablet 3:4'e yaklaşır).
- Arayüz `Screen Space - Overlay` bir `Canvas` + `CanvasScaler` ile kurulur (cihazda çalışır). Tasarım
  çözünürlüğünü seç (ör. dikeyde 1080×1920, `Scale With Screen Size`, eşleşme 0,5) ve öğeleri kenarlara
  **çapala** (anchor); ortaya sabit konumla dizersen kısa telefonda taşar, uzun telefonda ortada kalır.
- `U.Screen` kapalıdır. Yüzeyin piksel boyutu tuvalden okunur:

```lua
local tuvalRT                                              -- Start'ta: U.GetComponent(refs.tuval, "RectTransform")
local function ekran()                                     -- yüzey, piksel
  local r, s = U.RectTransform.get_rect(tuvalRT), U.Transform.get_lossyScale(tuvalRT)
  return r.width * s.x, r.height * s.y
end
```

- Tuvalin boyutu **ilk karede yanlış okunabilir**: yerleşim işlevini ilk yarım saniye her kare, sonra seyrek
  (ör. 30 karede bir) ve `safeArea` olayında çağır.
- 2B dünya ortografik kameradadır: `orthographicSize` yüksekliği sabitler, genişlik telefona göre değişir; oyun
  alanını yüksekliğe göre tasarla, yanlara taşan kısım boş zemin olsun. 3B'de dar ve geniş yüzeyde kadrajı
  ayrı ayrı denetle ([3d.md](3d.md) "Kamera sığdırma").
- **Yön** paketin bildirimindedir (9. bölüm). `auto` oyunda dönünce `safeArea` olayı gelir: `ekran()`'dan
  `w > h`'ye bakıp yerleşimi ve kameranın görüşünü yeniden ver.
- **Yatay oyun dik yüzeyde** (kaynaktan okundu, cihazda denenmedi): `orientation: "landscape"` oyun, yüzey
  dikken (ör. akıştaki kartta) player tarafından çeyrek tur döndürülerek çizilir. Oyun hep **yatay** bir ekran
  görür; dokunma ve güvenli alan da döndürülmüş gelir, arayüz öğesinin dünya konumu yine oyunun ekran
  pikselidir (7. bölümdeki isabet hesabı değişmez). Oyunun bunun için bir şey yapması gerekmez.
- Telefonun çizim kalitesi düşüktür (tek piksel ışığı, sert gölge, kenar yumuşatma yok): ince tel, küçük yazılı
  doku ve çok parlak yüzey titrer. Görsel dil [design.md](design.md), bütçe [performance.md](performance.md).

## 7. Dokunmayı sahneye çevirmek

Dokunma uzayı yüzeyin 0..1'idir, **köken sol alt** (y yukarı artar): Unity'nin ekran pikseliyle aynı yön.
Parmak tablosu ve olaylar [sdk.md](sdk.md)'dedir. Düğme olayı yoktur; düğmeyi konumla ayır:

```lua
local function icinde(rt, px, py)          -- overlay tuvalde öğenin dünya konumu ekran pikselidir
  local p, s, r = U.Transform.get_position(rt), U.Transform.get_lossyScale(rt), U.RectTransform.get_rect(rt)
  local x0, y0 = p.x + r.x * s.x, p.y + r.y * s.y
  return px >= x0 and px <= x0 + r.width * s.x and py >= y0 and py <= y0 + r.height * s.y
end

Events.on("touchstart", function(t)
  local w, h = ekran()
  if oynaAcik and icinde(oynaRT, t.x * w, t.y * h) then oyna() return end   -- arayüz önce bakar
  local d = U.Camera.ScreenToWorldPoint(kamera, { x = t.x * w, y = t.y * h, z = 10 })   -- 2B dünyada nokta
  oyunaDokun(d.x, d.y)
end)
```

- Görünmeyen düğmeye isabet sayma: görünürlüğü kendi durum değişkeninle tut (`oynaAcik`), köprüden sorma.
- Düğme en az 88×88 tasarım birimi; basınca kısa bir küçülme ve ses ver ([design.md](design.md)).
- Basılı tutma ve sürükleme: basılıyken konum her kare `Touch.pos()`'tan okunur (bırakılınca `nil`); basışta
  neyin sürüklendiğini kaydet, `touchend`'de bırak.
- 3B'de dokunmayı zemine çevirmek: `U.Camera.ScreenPointToRay` ile ışını al ve düzlemle kesişimi Lua'da
  hesapla ya da kamera sabitse parametrelerinden doğrudan hesapla.
- Sanal kol gerekiyorsa prefab'da gizli bir `Kol` ve `Topuz` kur; parmağı `id` ile izle, topuzu
  `set_anchoredPosition` ile taşı. Dokun / kaydır ile oynanan oyuna kol koyma.

## 8. Güvenli alan, dp, menü düğmesi

- `Game.info.safeArea` = `{top, bottom, left, right}`, birimi **dp** (mantıksal piksel). Oturum içinde değişir
  (akış kartı ↔ tam ekran, dönme): `safeArea` olayında yeniden oku, bir kez okuyup saklama.
- Lua telefonun dp / piksel oranını okuyamaz. Yaklaşık çeviri: kısa kenar ~400 dp sayılır.

```lua
local function dp(v)                                       -- dp → tuvalin tasarım birimi
  local w, h = ekran()
  return v * math.min(w, h) / 400 / U.Transform.get_lossyScale(tuvalRT).x
end
-- üstteki skor: çentiğin ve menü düğmesinin altı (üst-orta çapalı öğe)
U.RectTransform.set_anchoredPosition(skorRT, { x = 0, y = -(dp(Game.info.safeArea.top + 74) + 100) })
```

- **Menü düğmesi.** Tam ekranda uygulama oyunun üstüne 90×40 dp'lik bir hap çizer (menü ve kapat).
  `top-right`'ta sağdan 10 dp, üstten `safeArea.top + 26` dp. Güvenli alana dahil değildir: o köşede kendi
  düğmeni, sayacını koyma; **sağdan 110 dp × üstten `safeArea.top + 74` dp** boş kalsın.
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
  name: unity
  engine: "2022.3"
  api: 2
  entry: Main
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
| `menuButton.position` | `top-right` (varsayılan), `top-left`, `bottom-right`, `bottom-left` |
| `menuButton.opacity`, `.color` | 0–1; `"#RRGGBB"`, **tırnakla** |
| `runtime.kind`, `.name` | `native`, `unity` (küçük harf) |
| `runtime.engine` | `"2022.3"`, tırnakla; uygulama yalnız bunu kabul eder |
| `runtime.api` | `2` (SDK v2) |
| `runtime.entry` | Prefab'ın adı (`Main`) |
| `multiplayer.nearby` | `true` / `false` (YAML boolean, tırnaksız). `true`: oyun "Yakındakilerle oyna"yı sunar ([multiplayer.md](multiplayer.md)) |
| `env` | Düz metin ayarlar; `App.getEnv` ile okunur. Sır koyma |
| `network.hosts` | Oyunun kendi sunucusunun alan adları; `Net` yalnız bunlara gider ve platformun onayını ister ([sdk.md](sdk.md)) |

- **Yön kilitler.** `portrait` oyun telefon yan yatsa da dik kalır; `landscape` hep yatay açılır; `auto`
  telefonla döner (dik ve iki yatay, ters dik yok). Yatay oyunda tuvalin tasarım çözünürlüğünü çevir
  (1920×1080); `auto` oyunda iki yerleşimi de yaz.
- **Türler sıkıdır.** `enabled: "true"` (metin) ya da `menuButton: false` yazılırsa dosyanın tamamı okunamaz ve
  oyun açılmaz. Tırnaksız `#RRGGBB` YAML yorumudur.
- Yazma: `runtime.extensions`, `runtime.fallback`, `externalRuntime`.

## 10. Paket

```
miniapp.yaml
bundles/android/game            (+ game.manifest)
bundles/ios/game                (+ game.manifest)
```

- Player `bundles/<platform>/` içindeki **`.manifest` olmayan tek dosyayı** yükler: platform başına bir bundle.
  Unity'nin çıktı klasörüyle aynı adı taşıyan liste bundle'ı (`android`, `ios` adlı dosya) zip'e girerse yükleme
  reddedilir (ölçüldü): onu ve boş klasörleri pakete koyma.
- Bir platformun bundle'ı yapılamıyorsa (ör. iOS modülü kurulu değil) çalışan platformla paketle ve bunu açıkça
  söyle; en az biri gerekir. Hiçbiri yapılamadıysa paket yoktur.
- Yetkili sunuculu oyunda sunucu betiği bundle'a değil paketin `meta/server/` klasörüne girer
  ([multiplayer.md](multiplayer.md)).

Paketleyicin (editör betiği) sırayla şunu yapar; biri tutmazsa çıkış kodu 1 ile durur:

1. `Assets/Game/Lua/*.lua` dosyalarını ada göre sıralayıp 4. bölümdeki biçimde tek metinde birleştirir.
2. Sahne üreticini çalıştırır; köke `LuaBehaviour`'u koyar (`script` = birleştirilmiş metin, `refs` = üreticinin
   kaydettiği nesneler) ve prefab'ı kaydeder.
3. **Denetler:** prefab'da kendi `MonoBehaviour`'un yok (kalıp dışında), tek `LuaBehaviour` var, `refs`'in her
   hedefi prefab'ın içinde, prefab'ın adı `runtime.entry` ile aynı, kamera var.
4. Her platform için tek varlıklı bir bundle üretir (`BuildPipeline.BuildAssetBundles`, hedef `Android` ve
   `iOS`, LZ4: `ChunkBasedCompression`) ve dosyayı `bundles/<platform>/game` olarak koyar.
5. Derleme günlüğünde `Shader error in` arar: varsa o shader telefonda eflatun çizer, paketi verme
   ([3d.md](3d.md)).

```sh
"$UNITY" -batchmode -nographics -quit -projectPath "$PWD" -executeMethod Packer.Build -logFile build.log
echo "çıkış $?"          # 0 değilse: grep -nE 'error CS|Shader error in' build.log
```

`Packer.Build` kendi betiğinin sınıf ve metot adıdır. Editör açıkken başlıksız komut çalışmaz
([unity.md](unity.md) "Tuzaklar"). Bundle için Android SDK / NDK gerekmez; Unity'nin Android ve iOS derleme
modülleri kurulu olmalıdır.

## 11. Denemek

- **Kurallar saf Lua'da.** Oyunun kurallarını (durum, hamle, puan, bot, bölüm üretimi) `U.*` ve SDK çağırmayan
  dosyalarda tut; bunları `lua5.4` ile bilgisayarda dene ve benzetimle ayarla ([depth.md](depth.md)). Görüntü
  katmanı kuralları yalnız okur.
- **Görüntü telefonda.** Editördeki kalıp Lua'yı çalıştırmaz; prefab'ın kurulduğunu ve varlıkların pakete
  girdiğini paketleyicinin denetimi, oyunun kendisini telefon gösterir. Telefonda açmadıysan sonucu "telefonda
  denenmedi" diye söyle; denenmiş gibi sunma.
- **Teşhis paneli.** Günlük cihazda okunamadığı için oyunda gizli bir yazı alanı tut (ör. köşeye üç dokunuşla
  açılan): son hata, kare süresi, SDK cevapları ve köprü sınamaları oraya yazılsın.

```lua
local function varMi(tip, uye) return U[tip] ~= nil and U[tip][uye] ~= nil end
local satirlar = {}
for _, k in ipairs({ "Transform.LookAt", "Material.SetVector", "Physics.SphereCast" }) do
  local tip, uye = k:match("^(%w+)%.(%w+)$")
  satirlar[#satirlar + 1] = k .. (varMi(tip, uye) and " var" or " YOK")
end
U.Text.set_text(teshisYazi, table.concat(satirlar, "\n"))
```

- Host cevabını bekleyen her yer için varsayılan değerle başla: onay penceresi açıkken kayıt ve skor cevapları
  saniyelerce gecikebilir (cihazda 21 sn ölçüldü) ve oyun o sırada duraklar ([sdk.md](sdk.md)).

## 12. Sık hatalar

| Belirti | Neden |
| --- | --- |
| Oyun hiç açılmıyor | `runtime.entry` prefab'ın adı değil; `bundles/<platform>/` altında birden çok dosya ya da Unity'nin liste bundle'ı; `miniapp.yaml`'da tür hatası |
| Nesneler pembe / eflatun | Paket başka Unity sürümüyle üretildi ya da shader pakette derlenemedi (`Shader error in`; `half` tuzağı, [3d.md](3d.md)) |
| Çağrı hiçbir şey yapmıyor, `nil` dönüyor | Bileşenin üyesi GameObject tutamacıyla çağrıldı; önce `U.GetComponent` |
| Oyun açılır açılmaz kapanıyor | `nil` olan bir köprü üyesi ya da kapalı bir global çağrıldı; yükleme ya da `Start` 0,5 saniyeyi aştı |
| Nesne sahnede ama davranmıyor ("Missing Script") | Prefab'da kendi `MonoBehaviour`'un var |
| Düğme basılmıyor | uGUI olayı Lua'ya ulaşmaz; düğmeyi dokunma konumuyla sına (7. bölüm) |
| Işık, sis, gökyüzü editördeki gibi değil | Sahne ayarı prefab'a girmez; Lua `Start`'ta `U.RenderSettings` ile kur |
| Renkler soluk ya da fazla koyu | Proje doğrusal renk uzayında ya da shader'da elle sRGB çevrimi var; player gamadır |
| İkinci Lua dosyası olayı duymuyor | Dosyalar iki ayrı `LuaBehaviour`'da; tek metinde birleştir |
| Rengi değiştirdim, bütün nesneler değişti | `get_sharedMaterial` paylaşılan malzemeyi verir; ayrı görünmesi gerekenlere ayrı malzeme kur |
| Arayüz ilk karede yanlış yerde | Tuvalin boyutu gecikir; yerleşimi ilk yarım saniye her kare çağır |
| Skor menü düğmesinin altında kalıyor | Menü düğmesi güvenli alana dahil değil (8. bölüm) |
| Yapıyı değiştirdim, nesne değişmedi | `get_*` kopya tablo döndürür; değiştirip `set_*` ile geri yaz |
| Hata satırı dosyamda yok | Satır birleştirilmiş metnindir; `-- >>> ad` başlıklarından çevir |
