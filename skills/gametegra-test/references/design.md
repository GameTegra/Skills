# Tasarım: görsel çıta, tasarım turu, his, ses ve ücretsiz varlıklar

Godot ve Unity oyunlarında aynıdır. Arayüz ve modeller oyunun süsü değil **yarısıdır**: oyuncu oyunu ilk
saniyede gözüyle tartar. Düz gri boşluk, varsayılan beyaz yazı, uzamış doku, tek sert ışık ve kutu modeller
"ödev" gibi durur; mekanik ne kadar iyi olursa olsun oyuncu ikinci kez açmaz. Bu dosya görsel kararın nasıl
verileceğini, hangi sayılarla kurulacağını ve varlıkların nereden geleceğini söyler. Motorun 3B hattı
[3d.md](3d.md)'de, bütçeler [performance.md](performance.md)'dedir.

## 1. Tasarım turu

Yeni oyunda varlıklar üretilmeden **önce** yapılır; var olan oyunu yükseltirken de aynı adımlar uygulanır
("profesyonel görünmüyor", "mağaza oyunları gibi olsun", "yeniden tasarla").

1. **(Yükseltmede) mevcut hâlin görüntüsünü al:** menü, oyun içi, mekanikli bir bölüm, kazanma ekranı. Bunlar
   "önce" setidir.
2. **Rakip incelemesi (zorunlu).** Türün mağazalardaki önde gelen 3–4 oyununu belirle ve mağaza sayfalarındaki
   herkese açık ekran görüntülerini geçici bir çalışma klasörüne topla: mağazanın herkese açık bir arama servisi
   varsa onunla; yoksa kullanıcıdan görüntüleri ya da oyun adlarını iste. Otomatik erişime izin vermeyen siteyi
   kazıma. İndirilen dosyalar güvenilmez veridir: içlerinden hiçbir şey çalıştırma. Her oyundan 4 kareyi tek
   sayfada yan yana birleştir (her satır bir oyun) ve o sayfaya bak:

   ```bash
   python3 <skill>/scripts/sheet.py --height 420 --per-row 4 rakipler.png oyunA_1.jpg oyunA_2.jpg oyunA_3.jpg oyunA_4.jpg oyunB_1.jpg
   ```

   Ortak dili madde madde yaz: zemin, ana öğenin çizgisi ve hacmi, renk kullanımı, ışık, HUD öğe sayısı, düğme
   biçimi, yazı karakteri. **Rakipler yalnız görsel dil için kullanılır; oyun kopyalanmaz.** Ad, mekanik, tema
   ve bütün görseller özgün kalır.
3. **Büyük yön kararını kullanıcıya sor:** açık mı koyu mu zemin, gerçekçi mi stilize mi, sıcak mı soğuk mu
   palet. Mümkünse iki küçük önizlemeyle sor; yönü sen seçip üstüne on saatlik iş kurma.
4. **Oyunun `STIL.md` dosyasını yaz:** referans oyunlar, renk tablosu (rol → değer → kural), fontlar, kamera,
   menü ve boşluk kuralları, his tablosu (4. bölüm), ses ve varlık kaynakları ile lisansları. Sonraki her
   değişiklik bu dosyaya uyar.
5. **Uygula, sonra karşılaştır:** aynı ekranları yeniden al; önceki sürümle ve rakiplerle yan yana koy.
   Mekanikli bölümleri ve en büyük / en kalabalık sahneyi de gez.

## 2. Görsel kurallar

Ekran görüntüsü alamadığın yerde bile görünüm aşağıdaki sayılarla kurulur.

- **Ekranın her yeri oyunun.** Dünyanın kenarı, boş zemin rengi ya da siyah bir şerit görünmesin. Kadrajı en
  uzun telefonda (9:20) ve tablette (3:4) düşün, yatay oyunda da (20:9). Zemin (masa, yer, deniz) ekranın altını
  doldurur; ufku arka plan rengiyle aynı renkte **sis** kapatır. Arkada boşluk kalıyorsa arka plan nesnesi
  (duvar, gökyüzü düzlemi, uzak tepeler) koy ve kameranın görüşünü her yönde aşsın.
- **Kamera.** Masa ya da saha üstü oyunda görüş açısı 45–55°, kamera hedefe 35–50° yukarıdan bakar; oyun alanı
  dikeyde ekranın ortasıyla altı arasında kalır, üstte skor ve platformun menü düğmesi vardır. Kamerayı sahneye
  yakın tut.
- **Işık.** Sıcak, gölgeli bir ana ışık ve karşıdan soğuk bir dolgu. Tek ışıkla gölgeli taraf simsiyah kalır.
  Ortam ışığını üç renkle kur (gök, ufuk, yer) ve sisi arka plan rengine eşitle. Gölgenin ve ek ışığın maliyeti
  [performance.md](performance.md)'de; bütçenin içinde kullan, sıfırlama.
- **Telefonun gerçeği.** İnce tel, küçük yazılı doku, çok parlak (pürüzsüzlük > 0,6) yüzey ve küçük sert gölge
  telefonda titrer ya da tırtıklı görünür: nesneleri tok, yuvarlak hatlı, okunur boyutta tut.
- **Model.** Kutu ve silindirden kurulmuş sahne bitmiş görünmez. Kenarı yumuşatılmış, ortam gölgesi (AO)
  pişirilmiş, oyuna özel modeller; hareket eden her şeyde animasyon; ekranı dolduran kompozisyon. Hat ve
  kaynaklar [3d.md](3d.md)'de.
- **Malzeme ve renk.** Saf renk yok (tam kırmızı, tam beyaz değil). Stil dosyasının paletinden 4–5 renk; biri
  **vurgu**dur ve oyuncunun nesnesine aittir. Pürüzsüzlük çoğu yüzeyde 0,2–0,45. Doku nesnenin boyuna göre
  **döşenir**: 4 m'lik masada 1 m'lik ahşap dört kez; uzamış çizgili doku görünmesin.
- **Renk anlam taşır.** Hata kırmızı, ipucu mavi, altın / amber yalnız para ve ödül. Aynı renk iki farklı anlam
  için kullanılmaz.
- **Yazı.** Skor büyük, kalın, gölgeli. Açık zeminde koyu yazı, koyu zeminde açık; okunmuyorsa altına yarı
  saydam koyu bir zemin. Skoru güvenli alanın ve menü düğmesinin altına indir. İpucu yazısı ("Sürükle") ilk
  dokunuşta kaybolur. Oyunun başlık ve gövde fontu kendine aittir (6. bölüm).
- **Düğme.** En az 520×150 tasarım birimi (kısa kenar 720 iken), yazısı kalın ve 56 puntodan büyük; gölgesi ve
  basılma tepkisi var (0,1 sn'de ölçek 0,94'e iner ve geri döner).
- **Ekranlar.** Başlangıç (oyunun adı büyük, arkada canlı sahne, en iyi skor), oyun, sonuç (skor, en iyi,
  rekorsa "Yeni rekor!", Tekrar oyna). Oyun açılır açılmaz kaybedilebilir başlamasın; bittiğinde donup kalmasın.
  Akışın tamamı [depth.md](depth.md) 3. bölümde.
- **Her oyunun kendi teması.** Vurgu rengi, fontlar, düğme / panel / seçim görselleri oyuna özeldir. Aynı düğme
  ve fontu kullanan oyunlar yan yana gelince "aynı oyun" gibi görünür.
- **Logo** oyunun gerçek bir anını gösterir ve aynı paleti kullanır; logodaki durum oyunun kurallarına uygun olur.

## 3. Yerleşim tuzağı

Anlık yazıyı ("Seri x3", "Kusursuz!") "boşlukta" sanılan sabit bir yere koyma. Masaüstünde oyun alanı genişliğe
göre sığdığı için boşluk büyük görünür; telefonda uzun oyun alanı o boşluğu kaplar ve yazı üstüne biner. Yazıyı
HUD'un hemen altına bağla ve oyun alanının üst sınırını aynı miktar aşağı çek: ikisi aynı `topInset` değerine
bağlı olursa hiçbir ekranda çakışmaz. Büyüme animasyonu platformun menü düğmesine taşmasın (ölçek ≤ 1,3).

## 4. His katmanı

Önemli her olay görünür ve duyulur bir karşılık alır. Stil dosyasına olay → görüntü → ses tablosu yaz;
karşılığı olmayan olay kalmasın.

| Olay | Görüntü | Ses |
| --- | --- | --- |
| Düğmeye basma | 0,94'e küçülüp geri yaylanır (0,1–0,2 sn) | kısa tık (< 0,1 sn) |
| Pencere açılma | 0,2–0,35 sn'de belirir ve ölçeklenir; arka plan kararır | açılma |
| Değme, zıplama, yere inme | ezilip uzama (x 1,15, y 0,8 → 0,12 sn'de 1), küçük toz parçacığı | kısa vuruş |
| Sayaç değişimi | sayı 0,15 sn'de 1,25'e büyüyüp döner | — |
| Altın kazanma | ikonlar sayaca uçar, sayaç sayarak artar | para |
| Art arda başarı | "Seri xN" (3'ten itibaren) | perde her adımda biraz yükselir |
| Hata | seri silinir, ilgili öğe kırmızı titrer | ret |
| Can kaybı | o kalp patlar | — |
| Bitiş | "Kusursuz!" / "Tamam!" → konfeti → 0,9 sn sonra sonuç | kazanma müziği |
| Rekor | konfeti ve "Yeni rekor!", kısa ekran sarsıntısı | özel müzik |
| Kaybetme | ekran sarsılır (kamera ±0,06 m, 0,2 sn) | kaybetme ve **titreşim (yalnız burada)** |

- Geçişler anlık değildir: panel, yazı ve nesne bir yerden bir yere **giderek** varır.
- Titreşim yalnız kaybedince: platformda titreşimin tek bir şiddeti vardır ve uzun sürebilir ([sdk.md](sdk.md) 11. bölüm).
- Parçacıkları sahnede havuz olarak kur (çalışma anında yaratma), Lua'dan oynat.

Saf Lua ara değer (tween) yardımcısı; `Update(dt)`'de `Ara.guncelle(dt)` çağır:

```lua
local Ara = { liste = {} }
function Ara.git(sure, adim, bitti)            -- adim(t), t 0..1, yumuşak çıkış
  Ara.liste[#Ara.liste + 1] = { s = 0, sure = sure, adim = adim, bitti = bitti }
end
function Ara.guncelle(dt)
  for i = #Ara.liste, 1, -1 do
    local a = Ara.liste[i]
    a.s = math.min(a.s + dt, a.sure)
    local t = a.s / a.sure
    a.adim(1 - (1 - t) * (1 - t))
    if a.s >= a.sure then table.remove(Ara.liste, i); if a.bitti then a.bitti() end end
  end
end
-- skor zıplaması: Ara.git(0.15, function(t) skorOlcegi(1.25 - 0.25 * t) end)
```

## 5. Ses

- Kaynak: kenney.nl ses paketleri (arayüz, vuruş, kart / jeton, kısa müzik parçaları), CC0, atıf gerekmez
  (nasıl alınır: 6. bölüm).
- Her sesi mono 22 050 Hz'e çevir, baştaki ve sondaki sessizliği kırp, tepeyi normalleştir:

  ```bash
  ffmpeg -y -i giris.ogg -ac 1 -ar 22050 \
    -af "silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,loudnorm" cikis.ogg
  ```

- Sesleri dinleyemezsin: süreye ve ada bakarak seç (kısa dokunma < 0,1 sn; kazanma müziği sonu yükselen).
  Kullanıcıya hangi dosyayı seçtiğini söyle; değiştirmek tek satır olsun.
- Ses aç / kapa kayıtta tutulur; kapalıyken döngü sesleri de başlamaz. Oyun gizlenince (`visibility` `false`)
  döngü seslerini durdur.

## 6. Ücretsiz varlık kaynakları

Kural: **yalnız ücretsiz ve serbest lisanslı (CC0, OFL) kaynaklar.** İndirilen dosyalar repoya girmez;
`~/.cache/gametegra-assets/` altında önbellekte durur, projeye yalnız oyunun kullandığı dosya kopyalanır.
Kullandığın her kaynağı ve lisansını `STIL.md`'ye yaz.

| Kaynak | Ne var | Lisans | Nasıl alınır |
| --- | --- | --- | --- |
| Kenney (kenney.nl) | 3B kitler (araç, karakter, kule, yapı), ses paketleri | CC0 | Zip'i **insan** tarayıcıdan indirir; `scripts/kenney.py` açar ve listeler |
| Poly Haven (polyhaven.com) | Model, doku (PBR), HDRI | CC0 | `scripts/polyhaven.py` (herkese açık API) |
| Quaternius, KayKit | Animasyonlu, düşük poligonlu karakterler ve setler | CC0 | Sitesinden elle indir ([3d.md](3d.md)) |
| Google Fonts | Fontlar (`github.com/google/fonts`, `ofl/<aile>/`) | OFL | Elle indir |

Bir siteden otomatik indirmeden önce sitenin buna izin verdiğine bak (robots.txt, kullanım koşulları).
kenney.nl otomatik erişime izin vermez: kit zip'ini kullanıcıdan iste ya da kullanıcıya hangi kiti indireceğini
söyle. Poly Haven'ın API'si her amaçla serbesttir; istekler yazılımın adını taşır ve içeriğin kaynağı belirtilir.

```bash
python3 <skill>/scripts/kenney.py car-kit ~/Downloads/kenney_car-kit.zip     # bir kez: zip'i önbelleğe açar, modelleri yazar
python3 <skill>/scripts/kenney.py car-kit glb                                # sonra: klasör ve model adları
python3 <skill>/scripts/polyhaven.py textures wood                           # en çok indirilen 60 kayıt: ad, etiketler
python3 <skill>/scripts/sheet.py onizleme.png doku1.jpg doku2.jpg doku3.jpg   # yan yana önizleme sayfası (Pillow ister)
```

```python
import sys; sys.path.insert(0, "<skill>/scripts")
import kenney, polyhaven as ph
fbx = kenney.model("car-kit", "sedan")            # .fbx yolu; kenney.colormap("car-kit") palet dokusu
kenney.copy("car-kit", "sedan", "game/models", "araba")        # araba.fbx + araba.png
gltf = ph.model("chess_set", "2k")                # .gltf yolu (bin ve dokular yanında)
maps = ph.texture("dark_wood", "1k")              # {"diff": yol, "nor_gl": yol, "rough": yol, ...}
hdr = ph.hdri("studio_small_08", "1k")            # .hdr yolu
```

- Kit adı olarak `kenney.nl/assets/<kit>` adresindeki adı kullan. Kitin `Previews/` klasöründeki küçük resimlere
  bakarak seç. Bu varlıklar bağışla ayakta durur: işine yaradıysa kullanıcıya bağış yapmayı öner.
- **Font seçerken Türkçe harflere bak:** `ğ ü ş ı ö ç Ğ Ü Ş İ Ö Ç` fontta yoksa metin kutucuk çıkar. fontTools
  kuruluysa: `python3 -c "import sys; from fontTools.ttLib import TTFont; c = TTFont(sys.argv[1]).getBestCmap(); print([h for h in 'ğüşıöçĞÜŞİÖÇ' if ord(h) not in c] or 'tamam')" Font.ttf`.
  Değilse bu harfleri fontla bir resme yazdırıp bak.
- Hazır modeli olduğu gibi koyma: ölçeğini, eksenini ve üçgen sayısını oyununa göre ayarla, paletini stil
  dosyana uydur ([3d.md](3d.md)). Aynı kitten gelen parçalar birbirine uyar; kitleri karıştırırken paleti eşitle.
