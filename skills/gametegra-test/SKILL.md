---
name: gametegra-test
description: "GameTegra oyununu teslimden önce dener ve kabul eder ya da geri çevirir: derinlik ve asgari kapsam listesi, masaüstü çalıştırıcısı koşuları (tam tur, internetsiz, uygulama cevap vermiyor, arka plana gitme, reklam ve izin reddi, ikinci dil, uzun telefon ve tablet yüzeyi), kayıt ve internetsiz oynama, çok oyunculu kabul listesi (hızlı maç, kodlu oda, davet, Bluetooth), performans kapısı ve paket denetimi; neyin geçtiğini, neyin kaldığını ve neyin denenmediğini ayıran TEST.md raporunu yazar. Kullanıcı bir GameTegra oyununu test etmek, incelemek, hata aramak, yayına hazır mı diye bakmak istediğinde ya da bir düzeltmenin tuttuğunu doğrulamak istediğinde bu beceriyi kullan, kullanıcı beceriyi adıyla anmasa da. Hatayı düzeltmez: bulur ve kanıtıyla bildirir."
---

# GameTegra oyunu: test

GameTegra bir mobil uygulamadır; oyunlar uygulamanın içindeki **native player**'da açılır. Bu beceri bir oyunu
teslimden önce dener: bulur, kanıtlar, bildirir. Hatayı düzeltmez ve tasarımı değiştirmez; çıktısı neyin
geçtiğini, neyin kaldığını ve neyin **denenmediğini** ayıran `TEST.md` dosyasıdır.

## İlkeler

- **"Çalışıyor" bir kanıt değildir.** Geliştiricinin raporunu oku ama koşuları kendin yap; kanıt çıktı satırı,
  ekran görüntüsü ya da tablodur.
- **Godot oyununda köprü telefonda hata vermez.** Yanlış ad ya da boş tutamaç sessizce `nil` döner, oyun yanlış
  değerle sürer. Masaüstü çalıştırıcısı aynı durumda **durur**: oradaki her hata ve uyarı telefonda sessizce
  bozulacak bir yerdir.
- **Çalıştırıcı player'ın taklididir.** Mantığı ve köprü kurallarını dener, telefonu denemez; SDK cevapları
  taklittir. Masaüstü ölçümü doldurma hızını, shader derlemesini ve ısınmayı göstermez
  ([references/performance.md](references/performance.md), "Ölçüm"). Masaüstünde geçen oyun telefonda geçmiş
  sayılmaz.
- **Denemediğini yaz.** Elinde telefon ya da ikinci hesap yoksa madde "DENENMEDİ"dir, "GEÇTİ" değil.
- **Her bulgu yeniden üretilebilir olsun:** adımlar, beklenen, görülen, kanıt.
- **Düzeltmeden sonra aynı maddeyi yeniden dene**; koşuların tamamını da bir kez daha yap.

## İş akışı

1. **Girdileri topla:** proje, paket, `TASARIM.md`, `STIL.md`, geliştiricinin teslim raporu. Eksik olanı rapora
   yaz; tasarım belgesi yoksa ölçüt başvurulardaki listelerdir.
2. **Kapsam.** [references/depth.md](references/depth.md) 1. bölümdeki yedi soruyu ve asgari kapsamı oyunun
   kendisinde ara, belgede değil: menü, eğitim, duraklatma, sonuç, kayıt, iki dil, ilerleme, geri dönüş nedeni,
   sıralama, ödüllü reklam. Sonra 13. bölümdeki listeyi madde madde gez.
3. **Masaüstü koşuları (Godot).** Proje klasöründe; hepsi hatasız ve uyarısız bitmeli:

   ```sh
   godot --headless --path . -- --quit=20 --tap=1:0.5:0.5 ...        # tam bir oyun turu (kendi dokunuşların)
   godot --headless --path . -- --quit=20 --offline ...              # internet yok
   godot --headless --path . -- --quit=20 --host-dead ...            # uygulama cevap vermiyor
   godot --headless --path . -- --quit=20 --hide=5:3 --ads-fail --consent-deny --lang-en ...
   godot --path . -- --size=1080x2400 --shot=3:"$PWD/uzun.png" --quit=4      # sonra aç ve bak
   godot --path . -- --size=1536x2048 --shot=3:"$PWD/tablet.png" --quit=4
   ```

   Hata ve uyarı satırları `ERROR:` / `WARNING:` ile başlar; çıkıştaki `[DEV] max Update` ve `[DEV] perf`
   satırları özettir. Dokunuşları oyunun bir turunu baştan sona oynatacak şekilde kendin yaz. Bayrakların
   tamamı ve taklidin kapsamı `gametegra-godot` becerisindedir (`references/godot.md` 2. ve 3. bölüm).
   Ekran görüntülerini **aç ve bak**: taşan yazı, üst üste binen öğe, güvenli alana giren düğme, uygulamanın
   menü düğmesinin köşesi.
4. **Unity oyununda** masaüstü çalıştırıcısı yoktur: kuralları `lua5.4` ile bilgisayarda koştur, görüntüye
   telefonda bak (`gametegra-unity` becerisi, `references/platform.md` 11. bölüm). Telefon yoksa görüntünün
   tamamı "DENENMEDİ"dir.
5. **Kurallar ve zorluk.** Benzetimi yeniden koştur; kazanma oranı tablosunu `TASARIM.md`'deki hedefle
   karşılaştır ([references/depth.md](references/depth.md) 9. bölüm). Bulmacada her bölümün çözülebilirlik
   kanıtını iste. Tablo yoksa bu bir bulgudur.
6. **Kayıt ve internetsiz oynama.** [references/offline.md](references/offline.md), "Kontrol listesi". En ağır
   hata kaydın okunmadan üstüne yazılmasıdır: oyuncunun ilerlemesi silinir.
7. **Reklam ve dil.** Reklam yalnız oyuncunun bastığı ödüllü düğmede; ödül yalnız tamamlanan reklamda; reklam
   gelmeyince oyun kilitlenmiyor; şans sonucu yeniden denettirilmiyor
   ([references/depth.md](references/depth.md) 5. bölüm). İkinci dilde bütün ekranları gez: kaynak dilde kalan
   her metin bir bulgudur (6. bölüm).
8. **Görünüm.** `STIL.md`'ye uyum; görsel kurallar ve yerleşim ([references/design.md](references/design.md)
   2–3. bölüm); his katmanı ve ses tablodaki gibi mi (4–5. bölüm).
9. **Çok oyunculu (varsa).** Masaüstünde iki pencere (`--name`, `--store`), `--net-loss`, `--sock-dead`; yakın
   oyunda `--bt-off`, `--bt-denied`, `--nearby-failed`; davette `--invite`. Kabul listesi iki gerçek telefonda,
   iki ayrı hesapla gezilir: [references/multiplayer.md](references/multiplayer.md) 12. bölüm.
10. **Performans.** Masaüstü çıktısındaki `max Update` ve `perf` satırı ilk süzgeçtir; kapı cihazdaki ekran
    raporudur ([references/performance.md](references/performance.md), "Ölçüm" ve "Kabul kriterleri").
11. **Paket (Godot).** `tools/build.sh` paketi denetler; denetimden geçmezse çıkış kodu 1 verir. Paketin
    kendisini çalıştırıcıda `--pck` ile aç: projede çalışan oyunun paketten de çalıştığını gör.
12. **`TEST.md`'yi yaz.**

## `TEST.md`

```text
# Test raporu: <oyun>, <tarih>, <paket adı>

Sonuç: GEÇTİ | KALDI | EKSİK

## Denenenler
| Madde | Nasıl denendi | Sonuç | Kanıt |
| Tam tur, masaüstü | --quit=20 --tap=... | GEÇTİ | çıktıda hata ve uyarı yok |

## Bulgular
1. [Engel] Kısa başlık. Adımlar: ... Beklenen: ... Görülen: ... Kanıt: ... Sahibi: geliştirme

## Denenmeyenler
- Telefonda açılmadı: ...
```

- **Engel:** oyun açılmıyor, kapanıyor, donuyor; ilerleme siliniyor; ödül verilmiyor ya da iki kez veriliyor.
- **Ciddi:** bir ekran ya da sistem çalışmıyor; kontrol listesinden bir madde eksik; performans kabul sınırının
  dışında.
- **Küçük:** görünüm, metin, his.

"Sahibi" bulgunun kime döneceğidir: kural ve sayı → oyun tasarımı; görünüm ve varlık → görsel tasarım; hata →
geliştirme. Bir tek Engel ya da Ciddi bulgu varsa sonuç KALDI'dır. Bulgu yok ama denenmeyen madde varsa sonuç
GEÇTİ olamaz, EKSİK olur.

## Başvurular

| Dosya | Ne zaman oku |
| --- | --- |
| [references/depth.md](references/depth.md) | Kapsam (1), reklam (5), kayıt ve dil (6), zorluk ölçümü (9), teslim öncesi kontrol listesi (13) |
| [references/offline.md](references/offline.md) | İnternetsizken neyin çalıştığı, kayıt sırası, kontrol listesi |
| [references/multiplayer.md](references/multiplayer.md) | Oyuncunun görmesi gereken akış (2) ve kabul listesi (12) |
| [references/performance.md](references/performance.md) | Ölçüm, kabul kriterleri, bütçeler |
| [references/design.md](references/design.md) | Görsel kurallar (2), yerleşim tuzağı (3), his (4), ses (5) |
| [references/sdk.md](references/sdk.md) | Bir çağrının ne döndürmesi gerektiğine bakarken: ortak hatalar (1. bölüm) ve ilgili modül |
| [references/platform.md](references/platform.md), [references/3d.md](references/3d.md) | Motora özgü kuralların hangi beceride durduğu |
