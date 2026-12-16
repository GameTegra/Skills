# İnternetsiz oynama

Godot ve Unity oyunlarında aynıdır. Telefona inmiş bir oyun **internet yokken de açılır**: uçakta, metroda,
şebekenin çekmediği yerde. O anda platformun sunucuya giden her servisi susar. Oyunun işi, bu durumda
oynanabilir kalmak ve internet geri geldiğinde oyuncunun ilerlemesini bozmamaktır.

Aşağıdaki davranışlar uygulamanın Aralık 2026 kodundan okundu; süreler ve hata metinleri telefondan telefona
ölçülmedi. Kendi oyununda uçak kipinde dene ve gördüğünü yaz.

## Ne çalışır, ne çalışmaz

| İnternetsizken | Durum |
| --- | --- |
| Oyunun açılması, sahne, `Update`, `Touch`, `Timer`, `Events`, `Rand`, `Json`, ses | Çalışır |
| `Game.info.safeArea`, `safeArea` / `visibility` olayları, `User.getId` | Çalışır (cihazda çözülür) |
| `Storage.get` / `Storage.set` | **Başarısız.** Kayıt sunucudadır, telefonda kopyası yoktur |
| `Leaderboard.*`, `Analytics.*`, `Game.ready / over / level`'in analitiği | Başarısız (oyun akışını etkilemez) |
| `Ads.show` | Reklam gelmez (`noFill` ya da `error`); uygulamanın açılış reklamı da gösterilmez |
| `Purchase.pay`, `Net.*` | Başarısız |
| `Multiplayer` (sunucu yolu), `Chat` | Ağ hatası |
| Bluetooth oyunu (`nearby = true`) | **Çalışır**: internetsiz çok oyunculu tek yoldur ([multiplayer.md](multiplayer.md) 9. bölüm) |

Başarısız çağrı `cb(false, ...)` ile döner ya da host 20 sn cevap vermezse zaman aşımı hatası gelir
([sdk.md](sdk.md) 1. bölüm). Hiçbir çağrının cevabına **oyunun açılışını bağlama.**

## Kayıt: ilerlemeyi silmeyen sıra

En pahalı hata şudur: oyun açılır, kayıt okunamaz, oyun varsayılan (boş) kayıtla devam eder, oyuncu bir el
oynar, oyun bu boş kaydı yazar, o sırada internet gelmiştir ve yazma başarılı olur. Oyuncunun sunucudaki bütün
ilerlemesi silinir. `Storage.get` bu yüzden iki durumu ayırır:

| Cevap | Anlamı | Yap |
| --- | --- | --- |
| `cb(true, "…")` | Kayıt okundu | Kaydı al |
| `cb(true, nil)` | Bu anahtar **hiç yazılmamış** (yeni oyuncu) | Varsayılan kayıtla başla; yazabilirsin |
| `cb(false, nil)` | **Okunamadı** (internet yok, sunucu hatası, zaman aşımı) | Yazma. Yeniden dene |

Kural: **kayıt bir kez başarıyla okunmadan hiçbir şey yazılmaz.**

```lua
local kayit = varsayilanKayit()      -- menü bununla HEMEN açılır
local okundu = false                 -- true olmadan Storage.set çağrılmaz
local kazanilan = 0                  -- okuma gelene dek bu oturumda kazanılan

local function kaydet()
  if okundu then Storage.set("kayit", Json.encode(kayit)) end
end

local function oku(deneme)
  Storage.get("kayit", function(ok, v)
    if not ok then                                         -- okunamadı: yazma, yeniden dene
      Timer.after(math.min(30, 3 * deneme), function() oku(deneme + 1) end)
      return
    end
    if v and v ~= "" then
      local iyi, t = pcall(Json.decode, v)
      if iyi and type(t) == "table" then kayit = t end     -- bozuk kayıt oyunu kapatmasın
    end
    kayit.altin = (kayit.altin or 0) + kazanilan           -- arada kazanılanı ekle
    kazanilan, okundu = 0, true
    kaydet(); arayuzuYenile()
  end)
end

function Start()
  menuyuAc()
  oku(1)
end
```

- Okuma gelmeden oyuncu oynayabilir; kazandığını bellekte tut ve okuma gelince **birleştir** (en iyi skorda
  büyüğü al, altına ekle). Okuma gelmeden kazanılan, oyun kapanırsa kaybolur: bunu oyuncuya dürüstçe söyle
  ("Çevrimdışısın: ilerleme internet gelince kaydedilecek").
- Uygulama arka plandan dönünce (`visibility` `true`) okunmamış kaydı hemen yeniden dene.
- `Storage.set`'in cevabına da bak: `ok = false` ise değişikliği "kaydedilmedi" diye işaretle ve sonraki
  fırsatta yeniden yaz. Her önemli değişiklikte kaydet (oyun sonu, satın alma, ödül); kapanışa güvenme.
- Kaydı tek anahtarda tek metin olarak tut ve içine bir sürüm alanı (`v`) koy; biçim değişirse göç et.

## Oyunu internetsiz oynanır kurmak

- **Çekirdek döngü host'suz çalışsın.** Tek kişilik kip ya da bota karşı oyun, hiçbir host cevabı olmadan baştan
  sona oynanabilmelidir. Bölümler, botlar ve zorluk paketin içindedir; sunucudan içerik bekleyen oyun internetsiz
  açılamaz.
- **Reklama bağlı ödülün internetsiz karşılığı olsun.** "Devam et" ve "2 kat" düğmeleri reklam gelmeyince
  çalışmaz. Reklam cevabı `completed` değilse "Reklam şu an hazır değil" de ve oyunu doğru durumdan sürdür;
  oyuncuyu ödül ekranında kilitleme.
- **Skor tablosu penceresi boş kalmasın.** Okunamadıysa "Sıralama için internet gerekiyor" yaz ve oyuncunun
  kendi en iyi skorunu yerel kayıttan göster. İnternet gelince en iyi skoru yeniden gönder: tablo "en iyisi
  kalır" kuralıyla çalıştığı için yinelemek zarar vermez.
- **Çok oyunculu menüsü yol göstersin.** Ağ hatasında "Bağlanılamadı", "Tekrar dene", "Bota karşı oyna" ve
  (`multiplayer.nearby: true` ise) "Yakındakilerle oyna" göster.
- **Dil.** Dil cevabı gelmezse son bilinen dille aç; hiç bilinmiyorsa oyunun varsayılan diliyle.
- **Analitiği sıraya alma, önemseme.** Kaybolan analitik olayı oyuncuyu ilgilendirmez; cevabını bekleme.

## `App.hasInternetConnection` ne işe yarar

```lua
App.hasInternetConnection(function(ok, d)
  cevrimdisi = ok and d and d.hasInternetConnection == false
end)
```

Bu, uygulamanın kendi sunucusuna yaptığı yoklamanın sonucudur: aralıklı ölçülür ve **yanılabilir** (bağlantı
az önce geldiyse ya da gittiyse eski değeri verir). Küçük bir "çevrimdışı" rozeti göstermek ya da bir düğmenin
metnini seçmek için kullan. Bir çağrıyı yapıp yapmamaya bununla karar verme: çağrıyı yap, başarısızlığı karşıla.
Uygulamanın kendisi de bu karara bakarak Bluetooth oyununa geçmez.

## Kontrol listesi

- [ ] Uçak kipinde oyun açılıyor, menü geliyor, bir tur baştan sona oynanıyor.
- [ ] Uçak kipinde açılıp bir tur oynandıktan sonra internet açılıyor: eski ilerleme (altın, seviye, en iyi
      skor) **duruyor**, yeni kazanılan ekleniyor.
- [ ] Reklamlı düğmeler internetsizken oyunu kilitlemiyor.
- [ ] Sıralama ve çok oyunculu ekranları internetsizken neden çalışmadığını yazıyor.
- [ ] `multiplayer.nearby: true` ise iki telefon uçak kipinde (Bluetooth açık) buluşup maçı bitiriyor.
