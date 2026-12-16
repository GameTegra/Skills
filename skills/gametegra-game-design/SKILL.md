---
name: gametegra-game-design
description: "GameTegra oyununun tasarımını yapar: fikri derinlik testinden geçirir, basit fikri büyütür, etkileşen sistemleri, oyuncunun kararlarını, ekran akışını, meta katmanı (altın, seviye, görev, sandık, mağaza, sıralama), reklam yerlerini, zorluk hedeflerini ve çok oyunculu modunu (hızlı maç, kodlu oda, davet, Bluetooth ile yakın oyun, internetsiz oynama) sayılarıyla karara bağlar ve geliştiricinin uygulayacağı TASARIM.md dosyasını yazar. Kullanıcı GameTegra oyunu için fikir, mekanik, bölüm, ekonomi, ilerleme ya da zorluk konuştuğunda; bir oyun sıkıcı, kolay ya da tekdüze bulunduğunda bu beceriyi kullan, kullanıcı beceriyi adıyla anmasa da. Kod yazmaz, görsel üretmez. Oyunu yazmak için gametegra-godot ya da gametegra-unity."
---

# GameTegra oyunu: oyun tasarımı

GameTegra bir mobil uygulamadır; oyunlar uygulamanın içindeki **native player**'da açılır. Bu beceri oyunun
kâğıt üstündeki tasarımını yapar: ne oynandığını, oyuncunun neye karar verdiğini, neden geri döndüğünü ve
bunların sayılarını. Kod yazmaz, görsel üretmez; çıktısı geliştiricinin ve görsel tasarımcının uygulayacağı
`TASARIM.md` dosyasıdır.

## Çıta

- **Basit oyun tasarlanmaz.** Tek mekanik + tek ekran + skor sayacı bir oyun değil teknik demodur. İstek
  basitse reddetme, **kapsamı büyüt** ([references/depth.md](references/depth.md) 1. bölüm) ve ne eklediğini
  bir paragrafla söyle. Kullanıcı kapsamı açıkça daraltırsa istediğini tasarla, neyin eksik kaldığını yaz.
- **Derinlik oyuncunun kararından gelir**, içerik yığınından değil: bedeli olan seçim, önizlenen sonuç,
  düşünen rakip, birden çok geçerli strateji ([references/depth.md](references/depth.md) 8. bölüm).
- **Belirli bir oyunun kopyası tasarlanmaz.** Referans alınan şey türdür; ad, tema ve mekanik ayrıntısı özgün
  olur.
- **Platformda olmayan özellik tasarlanmaz.** Kayıt, sıralama, reklam, satın alma, sensör, çok oyunculu,
  sohbet: her birinin ne verdiği [references/sdk.md](references/sdk.md) içindedir. Orada yoksa yoktur.
- **Zorluk tahmin edilmez, ölçülür.** Hedefi sen sayıyla koyarsın, benzetim tabloyu verir
  ([references/depth.md](references/depth.md) 9. bölüm).

## İş akışı

1. **Fikri teste sok.** [references/depth.md](references/depth.md) 1. bölümdeki yedi sorunun her birine bu
   oyundaki karşılığını yaz. Geçmeyen soru varsa aynı bölümdeki büyütme kalıplarıyla kapsamı büyüt. Asgari
   kapsamı (menü, eğitim, duraklatma, sonuç, kayıt, iki dil, ilerleme ekseni, geri dönüş nedeni, sıralama,
   ödüllü reklam) tasarımın içine al.
2. **Çekirdek döngüyü ve kararları yaz.** Oyuncu her hamlede ya da birkaç saniyede neyi seçiyor, neyi feda
   ediyor, sonucu nasıl önizliyor ([references/depth.md](references/depth.md) 8. bölüm). "Doğru anda bas" tek
   başına karar değildir.
3. **Sistemleri ve ilerlemeyi kur.** En az iki sistem birbirinin değerini değiştirsin. Mekaniklerin açılma
   sırasını, bölüm ya da lig yapısını ve uzun hedefi yaz. Meta katman (altın, seviye, görevler, sandık, mağaza,
   sıralama) hazır kurallarla gelir: [references/depth.md](references/depth.md) 4. bölüm. Sayıları oyununun
   temposuna göre ayarla ve **tek ayar tablosunda** topla.
4. **Ekran akışını yaz.** Akış ve her ekranın içeriği [references/depth.md](references/depth.md) 3. bölümde
   hazırdır; sen oyuna özel olanı doldurursun: HUD'daki en çok dört öğe, eğitimin iki üç satırı, devam
   teklifinin ne verdiği, sonuç ekranının başlıkları. Yerleşim kuralları 7. bölümdedir.
5. **Reklam, kayıt, dil.** Reklam yalnız oyuncunun bastığı ödüllü düğmelerde olur; şans sonucu yeniden
   denettirilmez ([references/depth.md](references/depth.md) 5. bölüm). Neyin kaydedildiğini ve hangi iki dilin
   olduğunu yaz (6. bölüm). Oyun internetsizken de oynanır: neyin çalışıp neyin çalışmadığı
   [references/offline.md](references/offline.md) içindedir.
6. **Çok oyunculu (türe uyuyorsa).** Önce karar: aktarıcı mı yetkili sunucu mu
   ([references/multiplayer.md](references/multiplayer.md) 1. bölüm; gizli bilgi ya da tabloya giden skor
   varsa yetkili sunucu; Bluetooth ile yakın oyun yalnız aktarıcı oyunda vardır). Oyuncunun gördüğü akış her
   oyunda aynıdır, yeniden icat etme (2. bölüm): hızlı maç, oda kur, odaya katıl, bota karşı, varsa
   yakındakilerle oyna. Sen oyuna özel olanı yazarsın: kişi sayısı, koltuğa göre taraflar, hamle süresi, kopan
   oyuncunun yerine ne olduğu. Hızlı maç 4., davet 8., Bluetooth 9. bölümdedir. Yeni çok oyunculu özellikler
   uygulamanın Aralık 2026 kodundadır; yayınlanmış uygulamada henüz olmayabilir.
7. **Zorluk hedeflerini koy.** Ölçülecek tabloyu sen tanımlarsın: hangi oyuncu politikaları, bölüm başına
   hedef kazanma oranı, eğrinin biçimi, bulmacada çözülebilirlik kanıtı
   ([references/depth.md](references/depth.md) 9. bölüm). Benzetimi geliştirici koşturur; tablo hedefi
   tutmuyorsa sayıları sen değiştirirsin.
8. **Analitik olaylarını listele** ([references/depth.md](references/depth.md) 10. bölüm).
9. **`TASARIM.md`'yi yaz**, aşağıdaki denetimi yap, teslim et.

## `TASARIM.md`

Geliştirici bu dosyadan başka bir şeye bakmadan kuralları yazabilmeli. Başlıklar:

1. **Özet:** tür, çekirdek, bir oturumun süresi, oyunu ayıran şey (bir paragraf).
2. **Derinlik testi:** yedi soru ve bu oyundaki karşılıkları.
3. **Çekirdek döngü ve kararlar:** oyuncunun seçimi, bedeli, önizlemesi.
4. **Sistemler:** her sistemin kuralı ve ötekileri nasıl etkilediği; sayılarla.
5. **İlerleme ve içerik:** mekaniklerin açılma sırası, bölüm ya da lig yapısı, ilk 30 dakikada oyuncunun
   gördükleri.
6. **Ekranlar:** oyuna özel HUD, eğitim metni, devam teklifi, sonuç başlıkları.
7. **Meta ayar tablosu:** altın, XP, görev havuzu, sandık, mağaza, sıralamaya giden değer.
8. **Reklam yerleri** ve her birinin ödülü.
9. **Kayıt alanları ve diller.**
10. **Çok oyunculu** (varsa): mod, girişler, kişi sayısı, koltuklar, hamle süresi, kopma.
11. **Zorluk hedefleri:** ölçülecek tablo.
12. **Analitik olayları.**
13. **Kapsam dışı ve açık sorular.**

## Teslimden önce

- [ ] Yedi sorunun hepsinin karşılığı var; "evet" değil, nasıl olduğu yazıyor.
- [ ] Her sayı bir tabloda; metnin içinde dağınık sayı yok.
- [ ] Hiçbir kural "duruma göre" ya da "uygun şekilde" demiyor: geliştirici tahmin etmek zorunda kalmıyor.
- [ ] Platformda olmayan hiçbir şey istenmiyor ([references/sdk.md](references/sdk.md)).
- [ ] Reklam kuralları ve "odada reklam yok" kuralı çiğnenmiyor.
- [ ] Oyun internetsiz açılıp oynanabiliyor; internetsizken çalışmayan ekranlar ne yazacağını biliyor.
- [ ] Zorluk hedefi ölçülebilir bir tablo olarak tanımlı.

## Başvurular

| Dosya | Ne zaman oku |
| --- | --- |
| [references/depth.md](references/depth.md) | Her zaman: çıta (1), ekran akışı (3), meta sistemler (4), reklam (5), kayıt ve dil (6), yerleşim (7), kararlar (8), zorluk (9), analitik (10) |
| [references/sdk.md](references/sdk.md) | Bir özelliğin platformda olup olmadığına bakarken: içindekiler; olmayanlar 18. bölüm |
| [references/multiplayer.md](references/multiplayer.md) | Çok oyunculu oyunda: karar (1), oyuncunun gördüğü akış (2), hızlı maç (4), davet (8), Bluetooth (9) |
| [references/offline.md](references/offline.md) | İnternetsizken neyin çalıştığı |
| [references/design.md](references/design.md) | Görsel tasarımcıyla konuşurken: tasarım turu (1), his katmanı (4) |
| [references/performance.md](references/performance.md) | Kalabalık sahne ya da çok nesne tasarlarken: "Bütçeler" |
| [references/platform.md](references/platform.md), [references/3d.md](references/3d.md) | Motora özgü kuralların hangi beceride durduğu |
