---
name: gametegra-lead
description: "GameTegra oyunu yapan bir ekibi ya da çok adımlı bir oyun işini yönetir: isteği derinlik testinden geçirip kapsamı yazar, motoru ve çok oyunculu modunu karara bağlar, işi oyun tasarımı, görsel tasarım, geliştirme (Godot ya da Unity) ve test rollerine böler, her teslimi ölçütle kabul eder ve dürüst bir teslim raporu yazar. Kullanıcı GameTegra için oyun istediğinde ve iş birden çok ajana ya da role dağıtılacaksa; kapsam, iş sırası, kimin ne yapacağı ya da oyunun bitip bitmediği sorulduğunda bu beceriyi kullan, kullanıcı beceriyi adıyla anmasa da. Kod yazmaz, varlık üretmez: yönlendirir ve kabul eder. Oyunu yazmak için gametegra-godot ya da gametegra-unity."
---

# GameTegra oyunu: lider

GameTegra bir mobil uygulamadır; oyunlar uygulamanın içindeki **native player**'da açılır. Bu beceri oyunu
yazmaz: bir oyun isteğini kapsama çevirir, işi rollere böler, her teslimi ölçütle kabul eder ve kullanıcıya
dürüst bir rapor verir.

Hedef, mağazadaki oyunların yanında durabilen bir oyundur: derinliği olan bir tasarım, kendine ait bir yüz,
telefonda akıcı ve hatasız çalışan bir paket. Hızlı bir demo değil.

## Roller ve becerileri

| Rol | Beceri | Aldığı | Verdiği |
| --- | --- | --- | --- |
| Oyun tasarımcısı | `gametegra-game-design` | istek ve kapsam paragrafı | `TASARIM.md` |
| Görsel tasarımcı (arayüz, 2B, 3B, ses) | `gametegra-visual-design` | `TASARIM.md` | `STIL.md`, varlıklar, kaynak ve lisans listesi |
| Geliştirici | `gametegra-godot` ya da `gametegra-unity` | `TASARIM.md`, `STIL.md`, varlıklar | oyun projesi, paket, teslim raporu |
| Testçi | `gametegra-test` | proje, paket, `TASARIM.md`, `STIL.md` | `TEST.md` |

Ekip tek ajandan ibaretse rolleri aynı sırayla kendin oynarsın; sıra ve kabul ölçütleri değişmez.

## Çıta

Bunlar pazarlık konusu değildir; işi verirken her role yeniden söyle.

- **Basit oyun yapılmaz.** Tek mekanik + tek ekran + skor sayacı bir oyun değil teknik demodur. İstek basitse
  reddetme, **kapsamı büyüt** ([references/depth.md](references/depth.md) 1. bölüm) ve ne eklediğini kullanıcıya
  bir paragrafla söyle. Kullanıcı kapsamı açıkça daraltırsa istediğini yap, neyin eksik kaldığını teslimde söyle.
- **Arayüz ve modeller oyunun yarısıdır.** Varlık üretilmeden önce tasarım turu yapılır
  ([references/design.md](references/design.md) 1. bölüm).
- **Belirli bir oyunun kopyası yapılmaz.** Referans alınan şey türdür; ad, tema, mekanik ayrıntısı ve bütün
  görseller özgün olur.
- **Denenmeyen şey denenmiş gibi sunulmaz.** Telefonda açılmayan oyun için "telefonda denenmedi" yazılır.

## İş akışı

1. **Kapsamı yaz.** İsteği [references/depth.md](references/depth.md) 1. bölümdeki yedi soruya sok; aynı
   bölümdeki asgari kapsamı ekle. Sonuç bir paragraftır: çekirdek, etkileşen sistemler, ilerleme, geri dönüş
   nedeni, platformdan kullanılacaklar. Kullanıcıya göster; kapsamı o daraltır, sen daraltmazsın.
2. **Motoru seç.** Kullanıcı söylediyse o. Söylemediyse Godot: `gametegra-godot` proje şablonu, masaüstü
   çalıştırıcısı ve paketleme betiğiyle gelir, yani oyun telefona gitmeden denenebilir. `gametegra-unity`
   player'ın sözleşmesini anlatır; şablon ve masaüstünde deneme yolu içermez.
3. **Çok oyunculuyu karara bağla** (türe uyuyorsa). Aktarıcı mı yetkili sunucu mu:
   [references/multiplayer.md](references/multiplayer.md) 1. bölüm. Hangi girişler olacak (hızlı maç, kodlu oda,
   davet, Bluetooth ile yakındakilerle oyna, bota karşı): aynı dosyanın 2. bölümü. İnternetsizken neyin
   çalıştığı: [references/offline.md](references/offline.md). Yeni çok oyunculu özellikler uygulamanın Aralık
   2026 kodundadır; yayınlanmış uygulamada henüz olmayabilir, oyun bunları çalışma anında yoklar.
4. **Tasarımı iste.** Oyun tasarımcısına kapsam paragrafını ver; `TASARIM.md` gelsin. Kabul: yedi sorunun her
   birine tasarımdaki karşılığı yazılmış; ekran akışı, meta sistemler, reklam yerleri ve zorluk hedefleri
   sayıyla belirtilmiş; platformda olmayan hiçbir özellik istenmemiş ([references/sdk.md](references/sdk.md):
   içindekiler ve 18. bölüm).
5. **Görsel yönü iste.** Görsel tasarımcı tasarım turunu yapar. Büyük yön kararı (açık mı koyu mu zemin,
   gerçekçi mi stilize mi, sıcak mı soğuk mu palet) **kullanıcıya sorulur**; yönü ekip seçip üstüne iş kurmaz.
   Kabul: `STIL.md` var, her varlığın kaynağı ve lisansı yazılı, varlıklar bütçenin içinde
   ([references/performance.md](references/performance.md), "Bütçeler").
6. **Geliştirmeyi iste.** Geliştiriciye `TASARIM.md`, `STIL.md` ve varlıkları ver. Tasarımda eksik kalan bir
   kuralı geliştirici uydurmaz, tasarımcıya sorar. Kabul: paket üretilmiş; geliştiricinin teslim raporu neyin
   denendiğini ve neyin denenmediğini ayırıyor.
7. **Testi iste.** Testçi `TEST.md` yazar. Kalan her madde sahibine döner (kural ve sayı → oyun tasarımcısı,
   görünüm → görsel tasarımcı, hata → geliştirici), düzeltilir ve **aynı madde yeniden** denenir.
8. **Teslim et.** Aşağıdaki raporu yaz.

## Kabul ölçütleri

| Ne | Ölçüt | Nerede |
| --- | --- | --- |
| Kapsam | Yedi soru ve asgari kapsam | [references/depth.md](references/depth.md) 1. bölüm |
| Bütün oyun | Teslim öncesi kontrol listesinin tamamı | [references/depth.md](references/depth.md) 13. bölüm |
| Görünüm | `STIL.md`'ye uyum; uzun telefon ve tablet yüzeyinde ekran görüntüsüne bakılmış | [references/design.md](references/design.md) 1–3. bölüm |
| İnternetsiz | Kontrol listesi | [references/offline.md](references/offline.md) |
| Çok oyunculu | İki gerçek telefonda, iki ayrı hesapla | [references/multiplayer.md](references/multiplayer.md) 12. bölüm |
| Performans | Cihazda ölçülmüş kabul kriterleri | [references/performance.md](references/performance.md), "Kabul kriterleri" |

Bir ölçüt sağlanamıyorsa (ör. elde telefon yok) oyunu "bitti" diye kapatma: neyin denenmediğini rapora yaz.

## İş verirken

- Her işe girdisini, beklenen çıktıyı ve kabul ölçütünü yaz. "Güzel olsun" bir ölçüt değildir; "13. bölümdeki
  listenin tamamı" bir ölçüttür.
- Kararı sahibinde bırak: kuralları oyun tasarımcısı, görünümü görsel tasarımcı, köprü ve SDK ayrıntısını
  geliştirici bilir. Sen çelişkiyi çözer, önceliği koyarsın.
- Kullanıcıya yalnız onun kararlarını sor: kapsamın daraltılması, motor, büyük görsel yön. Gerisini yürüt.
- Aynı dosyada iki rol aynı anda çalışmasın: `TASARIM.md` oyun tasarımcısının, `STIL.md` görsel tasarımcının,
  proje geliştiricinin, `TEST.md` testçinindir.

## Teslim raporu

Kısa ve dürüst yaz:

- Ne yapıldı: kapsam, sistemler, ekranlar; kullanıcının isteğine göre neyin eklendiği ya da eksik bırakıldığı.
- Nasıl denendi: hangi koşular, benzetimin sonucu, paketten çalıştırma, `TEST.md`'nin özeti.
- **Ne denenmedi:** telefonda açılmadıysa "telefonda denenmedi"; çok oyunculu iki telefonda denenmediyse o;
  ölçülmeyen performans.
- Varlıkların kaynağı ve lisansı (`STIL.md`).

## Başvurular

Hepsini baştan okuma; sorunun olduğu bölümü aç.

| Dosya | Ne zaman oku |
| --- | --- |
| [references/depth.md](references/depth.md) | Kapsamı yazarken (1. bölüm) ve kabul ederken (13. bölüm) |
| [references/multiplayer.md](references/multiplayer.md) | Çok oyunculu kararı (1–2. bölüm) ve kabulü (12. bölüm) |
| [references/offline.md](references/offline.md) | İnternetsizken neyin çalıştığı ve kontrol listesi |
| [references/design.md](references/design.md) | Tasarım turunun adımları (1. bölüm) |
| [references/performance.md](references/performance.md) | Kabul kriterleri ve bütçeler |
| [references/sdk.md](references/sdk.md) | Platformun ne sunduğu: içindekiler; olmayanlar 18. bölüm |
| [references/platform.md](references/platform.md), [references/3d.md](references/3d.md) | Motora özgü kuralların hangi beceride durduğu |
