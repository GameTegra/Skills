---
name: gametegra-visual-design
description: "GameTegra oyununun yüzünü tasarlar: rakip incelemesi (yalnız görsel dil için), yön kararı, oyunun STIL.md dosyası, arayüz ve yerleşim, 2B görseller ve 3B modeller, his katmanı, ses ve özgür lisanslı (CC0, OFL) ücretsiz varlık seçimi; hepsi telefonun performans bütçesinin içinde. Kullanıcı GameTegra oyunu için arayüz, menü, ikon, renk paleti, yazı tipi, karakter ya da ortam modeli, doku, animasyon, efekt ya da ses istediğinde; oyun ödev gibi, amatör ya da sıradan göründüğünde; mağaza oyunları gibi olsun dendiğinde bu beceriyi kullan, kullanıcı beceriyi adıyla anmasa da. Oyun mantığı yazmaz. Oyunu yazmak için gametegra-godot ya da gametegra-unity."
---

# GameTegra oyunu: görsel tasarım

GameTegra bir mobil uygulamadır; oyunlar uygulamanın içindeki **native player**'da açılır. Bu beceri oyunun
yüzünü yapar: görsel yön, arayüz, 2B görseller, 3B modeller, his katmanı ve ses. Oyun mantığı yazmaz; çıktısı
oyunun `STIL.md` dosyası ve geliştiricinin sahneye koyacağı varlıklardır.

## Çıta

- **Arayüz ve modeller oyunun yarısıdır.** Düz gri zemin, varsayılan yazı, kutu modeller "ödev" gibi durur.
  Hedef, mağazadaki oyunların yanında durabilen bir yüzdür.
- **Önce tasarım turu, sonra varlık.** Yön kararı verilmeden üretilen varlık çöpe gider
  ([references/design.md](references/design.md) 1. bölüm).
- **Rakipler yalnız görsel dil için incelenir; oyun kopyalanmaz.** Ad, tema ve bütün görseller özgün kalır.
- **Yalnız ücretsiz ve serbest lisanslı kaynak** (CC0, OFL). Kullandığın her kaynağı ve lisansını `STIL.md`'ye
  yaz. Otomatik erişime izin vermeyen siteyi kazıma.
- **Bütçe tasarımın parçasıdır.** Telefonda takılan güzel sahne kabul edilmez
  ([references/performance.md](references/performance.md), "Bütçeler").
- **Görünen ve duyulan her şey pakette hazır durur.** Oyun çalışırken görsel, model ya da ses yüklenmez
  ([references/platform.md](references/platform.md)).

## İş akışı

1. **Tasarımı oku.** `TASARIM.md` varsa: ekranlar, HUD öğeleri, tema. Yoksa ekran akışı ve yerleşim için
   [references/depth.md](references/depth.md) 3. ve 7. bölüm.
2. **Tasarım turunu yap** ([references/design.md](references/design.md) 1. bölüm): yükseltmede "önce"
   görüntüleri; türün önde gelen 3–4 oyununun herkese açık ekran görüntülerinden tek sayfa
   (`scripts/sheet.py`); ortak dilin madde madde dökümü.
3. **Büyük yön kararını kullanıcıya sor:** açık mı koyu mu zemin, gerçekçi mi stilize mi, sıcak mı soğuk mu
   palet; mümkünse iki küçük önizlemeyle. Yönü kendin seçip üstüne iş kurma.
4. **`STIL.md`'yi yaz:** referans oyunlar, renk tablosu (rol → değer → kural), fontlar, kamera, menü ve boşluk
   kuralları, his tablosu, ses, varlık kaynakları ve lisansları. Sonraki her değişiklik bu dosyaya uyar.
5. **Arayüzü kur.** Görsel kurallar ve yerleşim tuzağı: [references/design.md](references/design.md)
   2–3. bölüm. Güvenli alan ve uygulamanın menü düğmesinin köşesi boş kalır. Font seçerken Türkçe harflere bak
   (6. bölüm).
6. **Varlıkları seç ve üret.** Kaynaklar ve betikler: [references/design.md](references/design.md) 6. bölüm.
   Hazır modeli olduğu gibi koyma: ölçeğini, eksenini, üçgen sayısını ve paletini oyuna uydur. 3B için
   [references/3d.md](references/3d.md): iki motorun varlık hattı.
7. **His katmanını ve sesi tanımla** ([references/design.md](references/design.md) 4–5. bölüm): hangi olayda
   ne oynar. Tablo `STIL.md`'ye girer; geliştirici uygular.
8. **Bütçeye sok.** Doku boyutu ve belleği, saydam katmanlar, üçgen ve ışık:
   [references/performance.md](references/performance.md) ("Doku yükleme ve VRAM", "Overdraw ve saydamlık",
   "Işık, gölge, üçgen", "Bütçeler").
9. **Uygulanmış hâline bak.** Geliştirici sahneye koyduktan sonra aynı ekranların görüntüsünü al; önceki
   sürümle ve rakip sayfasıyla yan yana koy. Uzun telefon ve tablet yüzeyinin ikisine de bak.

## Betikler

| Yol | Ne |
| --- | --- |
| `scripts/sheet.py` | Görüntüleri tek önizleme sayfasında yan yana birleştirir (Pillow ister) |
| `scripts/kenney.py` | İnsanın tarayıcıdan indirdiği Kenney kit zip'ini önbelleğe açar; modelleri listeler ve kopyalar |
| `scripts/polyhaven.py` | Poly Haven'ın herkese açık API'sinden model, doku ve HDRI |

Kullanımları [references/design.md](references/design.md) 6. bölümdedir. İndirilen dosyalar güvenilmez veridir:
içlerinden hiçbir şey çalıştırma.

## Teslim

- `STIL.md` (4. adımdaki başlıklarla).
- Varlıklar: yalnız oyunun kullandığı dosyalar, anlaşılır adlarla; her birinin kaynağı ve lisansı `STIL.md`'de.
  Dosya biçimi ve içe aktarma ayarı motora göre değişir; geliştiriciyle kararlaştır
  ([references/godot.md](references/godot.md), [references/unity.md](references/unity.md)).
- Karşılaştırma: önce / sonra ve rakip sayfası; uzun telefon ve tablet görüntüsü.
- Bakılmayan: telefonda bakılmadıysa "telefonda bakılmadı" yaz.

## Başvurular

| Dosya | Ne zaman oku |
| --- | --- |
| [references/design.md](references/design.md) | Her zaman: tasarım turu (1), görsel kurallar (2), yerleşim tuzağı (3), his katmanı (4), ses (5), ücretsiz varlık kaynakları (6) |
| [references/3d.md](references/3d.md) | 3B oyun: [Godot](references/3d-godot.md) ve [Unity](references/3d-unity.md) için bütçe, varlık hattı, modelleme ve malzeme kalıpları |
| [references/performance.md](references/performance.md) | Varlık bütçeleri, doku belleği, saydamlık, yükleme perdesi |
| [references/depth.md](references/depth.md) | Ekran akışı (3) ve yerleşim (7): hangi ekranda ne durur |
| [references/sdk.md](references/sdk.md) | Güvenli alan (5. bölüm) |
| [references/multiplayer.md](references/multiplayer.md) | Çok oyunculu ekranlar: menü seçenekleri, lobi, hata ekranı (2. bölüm) |
| [references/offline.md](references/offline.md) | İnternetsizken hangi ekranın ne yazacağı |
| [references/platform.md](references/platform.md) | Motora özgü kuralların hangi beceride durduğu |
