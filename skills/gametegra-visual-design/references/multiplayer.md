# Çok oyunculu: oda, hızlı maç, davet, akış, Bluetooth

Godot ve Unity oyunlarında aynıdır. İmzalar [sdk.md](sdk.md) 15. ve 16. bölümde; burada platformun nasıl
davrandığı ve doğru çalışan bir oyunun ne yapması gerektiği yazar.

Sürüm: "her zaman bir oda veren" hızlı maç, oda daveti, Bluetooth oyunu ve yetkili oda uygulamanın Aralık
2026 kodundadır; yayınlanmış uygulamada henüz olmayabilir (eski uygulamayı nasıl ayırt edeceğin ilgili
bölümlerde yazar). İki gerçek telefonda ve iki ayrı hesapla denemeden "çalışıyor" deme.

## İçindekiler

1. [Önce karar: aktarıcı mı, yetkili sunucu mu](#1-önce-karar-aktarıcı-mı-yetkili-sunucu-mu)
2. [Oyuncunun gördüğü akış](#2-oyuncunun-gördüğü-akış)
3. [Oda çağrıları](#3-oda-çağrıları)
4. [Hızlı maçın yeni hali](#4-hızlı-maçın-yeni-hali)
5. [Akış: bağlanma, veri, sistem olayları](#5-akış-bağlanma-veri-sistem-olayları)
6. [Güvenilir mesaj, kadro, birlikte başlama](#6-güvenilir-mesaj-kadro-birlikte-başlama)
7. [Kodla oda](#7-kodla-oda)
8. [Oda daveti](#8-oda-daveti)
9. [Yakındakilerle oyna (Bluetooth)](#9-yakındakilerle-oyna-bluetooth)
10. [Hızlı şerit: gerçek zamanlı durum](#10-hızlı-şerit-gerçek-zamanlı-durum)
11. [Yetkili oda: telefon tarafı](#11-yetkili-oda-telefon-tarafı)
12. [Deneme ve kabul](#12-deneme-ve-kabul)

## 1. Önce karar: aktarıcı mı, yetkili sunucu mu

- **Aktarıcı** (varsayılan). Telefonlar birbirine mesaj aktarır; oyunun durumunda otorite oda sahibinin
  telefonudur. Yeter: arkadaşla oynanan, gizli bilgisi olmayan, skoru tabloya gitmeyen ya da hilenin kimseye
  zarar vermediği oyunlar (kelime yarışı, sırayla tahta oyunu, birlikte bulmaca).
- **Yetkili sunucu.** Kurallar paketin `meta/server/` klasöründeki betikte, sunucuda çalışır; telefon girdiyi
  yollar, sunucunun durumunu çizer. Seç:
  - **gizli bilgi** varsa (el, deste, gizli rol, sis): aktarıcıda oda sahibinin telefonu her şeyi bilir;
  - **skor tabloya** gidiyorsa ya da kazanmanın bir değeri varsa: aktarıcıda oda sahibi hile yapabilir;
  - oda sahibinin düşmesi maçı bitirmemeliyse: yetkili odada ev sahibi yoktur, kopan geri gelir;
  - gerçek zamanlı ve üçten çok oyunculu oyunda tek telefonun herkesi taşıması ağır geliyorsa.

İki mod oyuncuya aynı görünür (menü, lobi, başlat, hata ekranı). Bluetooth oyunu yalnız aktarıcı oyunda vardır.
Sunucu betiğinin nasıl yazılacağı bu paketin konusu değildir; 11. bölüm yalnız telefonun gördüğünü anlatır.

## 2. Oyuncunun gördüğü akış

Çok oyunculu oyunun ekranları oyundan oyuna değişmez; eksik bırakma, yeniden icat etme.

1. **Menüde ayrı seçenekler**, her biri bir düğme: **Hızlı maç** (rastgele rakip), **Oda kur** (4 haneli kod
   ekranda görünür), **Odaya katıl** (kod girilir), **Bota karşı** (ya da tek kişilik). `miniapp.yaml`'da
   `multiplayer.nearby: true` ise ayrıca **Yakındakilerle oyna**. Bot ayrı bir seçimdir: sayaç dolunca ya da
   eşleşme olmayınca sessizce bota geçme.
2. **Lobi:** durum başlığı ("Oda kuruluyor…", "Oyuncu aranıyor…", "Oda kodu: 4821", "Oda sahibinin başlatması
   bekleniyor"), oyuncu listesi (ad, "sen", "oda sahibi", kaç kişi / en çok kaç), oda sahibine **Başlat**
   (en az kişi sayısı tamamsa), hızlı maçta kendiliğinden başlamaya kalan süre, **İptal**. Teknik ayrıntı
   (hata kodu, sayaç dökümü) lobiye değil teşhis günlüğüne gider.
3. **Hata ekranı:** nedeni ve ne yapılacağını yazar ("Oda dolu", "Kod bulunamadı", "Bağlantı koptu"); altında
   "Tekrar dene" ve "Bota karşı oyna". Boş ya da donmuş bir ekranda bekletme.
4. **Maç:** herkes ortak başlatma mesajıyla **aynı anda** başlar; kimse kendi düğmesiyle kendi maçını açmaz.
   Koltuk 0 oda sahibidir; kimin başlayacağını ve tarafları koltuktan seç.
5. **Kopma:** rakip 7 sn sessizse "uzakta" de; 25 sn sessizse ya da çıktıysa "ayrıldı" de ve koltuğunu bota
   devret ya da maçı bitir. Oda sahibi düşerse sıradaki koltuk sahipliği devralır ve durumun tamamını yollar.
6. **Bitiş:** herkes kendi sonucunu görür, oyun akışı kapatılır; menüye dönünce de kapatılır.
7. **Odada reklam yok.** Tam ekran reklam (ödüllü de) oda bağlantısını koparır: lobi, arama ve maç boyunca
   reklamlı düğme gösterme, ara reklam isteme.

Hızlı maçta oyuncunun gördüğü: basınca "Oyuncu aranıyor…", hemen ardından bir odadadır; bekleyen biri varsa
onun yanında, yoksa kendi odasında tek başına "Rakip bekleniyor". Bulunan oda o arada dolmuş, başlamış ya da
kapanmışsa oyuncu hata **görmez**, arama sürer. Hızlı maçta "Oda dolu" hiç görünmez; ağ hatasında
"Bağlanılamadı" ve "Tekrar dene" görünür. Kodla dolu ya da oynanan odaya giren ise hemen "Oda dolu" görür.

Sıra tabanlı oyunda hamle süresi koy (ör. 20 sn; dolunca oda sahibi o oyuncunun yerine oynar, son 10 sn'de
sayaç göster). Duraklatma ve mağaza penceresi açıkken maç durmaz.

## 3. Oda çağrıları

```lua
Multiplayer.createRoom({ gameMode = "standard", maxPlayers = 4, isPublic = false }, cb)  -- cb(ok, { match_id })
Multiplayer.joinRoom({ match_id = id }, cb)       -- odaya kimliğiyle bakar, KATILMAZ; yoksa cb(false, ...)
Multiplayer.quickMatch({ gameMode = "standard", maxPlayers = 4 }, cb)   -- cb(true, { match_id, label })
```

- `createRoom`'da `isPublic` verilmezse oda özeldir; özel oda hızlı maça hiç çıkmaz.
- Hiçbir oda çağrısı katılmaz. Odaya **akışı açınca** girilir (5. bölüm).
- Ağ hatası `cb(false, { error = "<metin>" })` gelir, `code` yoktur.

Sunucunun reddi (`cb(false, ...)`; hızlı maçta gövde `{ error, code }`, oda kurmada yalnız hata metni gelebilir):

| `code` | Oyuncuya |
| --- | --- |
| `MAX_PLAYERS_REQUIRED` | (kod hatası) `maxPlayers` zorunlu ve en az 2 |
| `INVALID_GAME_MODE` | (kod hatası) `gameMode` `^[A-Za-z0-9_-]{1,64}$` olmalı |
| `UPDATE_REQUIRED` | "Oyunun yeni sürümü var, güncelle." |
| `MATCH_SERVICE_UNAVAILABLE` | "Maç servisi şu an kullanılamıyor." + Tekrar dene |
| `GAME_NOT_ALLOWED` | "Bu oyun şu an oynanamıyor." |

## 4. Hızlı maçın yeni hali

`quickMatch` **her zaman bir oda verir**: aynı oyun, aynı `gameMode` ve aynı `maxPlayers` ile açılmış, içinde
1..N-1 kişi olan açık odaların **en eskisini**; yoksa sunucu açık bir oda açar ve onu verir. "Maç bulunamadı"
cevabı yoktur; oyun hızlı maç için **oda kurmaz ve `joinRoom` çağırmaz**, dönen odaya doğrudan akış açar.

Bundan çıkan kural: oda bir **buluşma yeridir**, maç değildir. Aynı anda arayan iki oyuncuya sunucu iki ayrı
oda açabilir (yeni oda aramaya yaklaşık 1 sn geç girer); biri ötekinin odasına geçmelidir. Bulunan oda o arada
dolabilir ya da kapanabilir. Doğru istemci şunları yapar:

1. **İlk arama.** `quickMatch({ gameMode, maxPlayers [, exclude] })` → dönen `match_id`'ye akış aç. Lobide
   herkes kendini duyurur (6. bölüm) ve kimin olduğunu görür.
2. **Tek başına bekliyorsan yeniden sor.** Lobiye girdikten 2 sn sonra, ardından 8 sn'de bir
   `quickMatch({ gameMode, maxPlayers, currentMatchId = benimOdam [, exclude] })`. `currentMatchId` verilince
   sunucu oda **açmaz**: ya senden eski bir odayı ya da kendi odanı döndürür.
3. **Daha eski oda döndüyse geç.** Eski akışı kapatmadan hedefe **ikinci** bir akış aç (yeni akış adıyla).
   Katılım doğrulanınca (`stream.started`) eski odana son kez bak: biri gelmişse geçişten vazgeç ve ikinci akışı
   kapat; gelmemişse eski akışı kapat (bilerek ayrılma: boş oda o an kapanır) ve yeni odada ancak ondan sonra
   kendini duyur. İkinci akışın katılımı için en çok 10 sn bekle.
4. **Reddedilirsen dışla ve yeniden ara.** Katılım reddi (5. bölüm) gelirse o odayı `exclude` listesine yaz ve
   1. adımı yinele. `exclude`, seni **son 30 sn içinde** reddeden **son 3 odanın** kimliğidir (dizi). Dizin
   yaklaşık 1 sn geride kaldığı için az önce reddeden oda hemen geri verilmesin diye vardır; yarım dakika sonra
   hâlâ açık görünen oda girilebilirdir. **Boşken hiç gönderme:** boş Lua tablosu köprüden nesne olarak geçer.
5. **Ağ hatası ret değildir.** `quickMatch`'in ağ hatasında oda `exclude`'a yazılmaz, oda açtırılmaz; oyuncuya
   "Bağlanılamadı" ve "Tekrar dene" göster.
6. **Başlama.** Oda dolunca hemen; değilse en az başlama sayısı kadar oyuncu olduktan 60 sn sonra kendiliğinden
   (lobide kalan süreyi göster); oda sahibi beklemeden **Başlat** ile başlatabilir.
7. **Başlarken odayı kapat.** Oda sahibi op `9001`, gövde `{}` yollar: sunucu odayı hızlı maça kapatır (oyuncu
   ayrılsa da kapalı kalır) ve mesajı kimseye dağıtmaz. Bunu atlarsan geç gelen oyuncu başlamış maça düşer.

```lua
-- dışlananlar: son 30 sn içinde reddeden son 3 oda
local dislananlar = {}                                    -- { { m = kimlik, t = zaman } }

local function disla(matchId)
  dislananlar[#dislananlar + 1] = { m = matchId, t = Clock.now() }
  while #dislananlar > 3 do table.remove(dislananlar, 1) end
end

local function hizliMacIstegi(mod, enCok, benimOdam)
  local istek, liste = { gameMode = mod, maxPlayers = enCok, currentMatchId = benimOdam }, {}
  for i = #dislananlar, 1, -1 do
    if Clock.now() - dislananlar[i].t > 30 then table.remove(dislananlar, i) end
  end
  for i = 1, #dislananlar do liste[i] = dislananlar[i].m end
  if #liste > 0 then istek.exclude = liste end            -- boş tablo ASLA gönderilmez
  return istek
end
```

Oda sahibi: odayı kuran; kuran yoksa (sunucunun açtığı odada buluşma) kimliği en büyük olan. Koltuklar: oda
sahibi 0, ötekiler kimlik sırasıyla. Bu kuralı her telefon aynı girdiden aynı sonucu çıkaracak biçimde yaz.

## 5. Akış: bağlanma, veri, sistem olayları

```lua
local akisNo = 0
local function baglan(matchId)
  akisNo = akisNo + 1
  local m = Multiplayer.connectGame("ornek-" .. akisNo, { match_id = matchId })   -- her bağlantıda YENİ ad
  m:on("stream.started", function() odadayim(matchId) end)
  m:on("data", function(p) gelen(p) end)
  m:on("error", function(e)
    local mesaj = type(e) == "table" and (e.message or e.error) or tostring(e)
    if mesaj == "join_refused" then reddedildim(matchId) else baglantiHatasi(mesaj) end
  end)
  return m
end
```

- Tutamaç hemen döner; kurulum hatası `error` olayıyla gelir. `end` ya da `error`'dan sonra akış kapanmıştır.
- **Her bağlantıda yeni akış adı kullan.** Aynı adla ikinci bağlantı açılırsa gönderilen veri kaybolur.
- **Önce dinle, sonra gönder:** `sendData` açık bir akış ister.
- Uygulamaya dönüşte akış kendiliğinden yeniden bağlanır; `visibility` olayı gelir.

**Gönderme ve gelen veri.**

```lua
Multiplayer.sendData({ stream = akisAdi, data = { match_id = matchId, op_code = 1, data = "g=ornek|t=hamle|x=3" } }, cb)
```

Gövdeyi kısa bir **metin** olarak yolla ve başına oyununun imzasını koy. Gelen yük `{ match_id, op_code, data }`
biçimindedir; metin gövde `data = { raw = "<base64>" }` olarak teslim edilir. **Gönderen kendi verisini de alır**
(yankı). Aynı kanaldan sistem olayları da gelir; imzayı taşımayan her şeyi yok say:

```lua
local B64 = {}
do
  local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  for i = 1, #abc do B64[abc:byte(i)] = i - 1 end
end

local function b64coz(s)
  local out, acc, bit = {}, 0, 0
  for i = 1, #s do
    local v = B64[s:byte(i)]
    if v then                                   -- '=' ve satır sonu atlanır
      acc, bit = acc * 64 + v, bit + 6
      if bit >= 8 then
        bit = bit - 8
        out[#out + 1] = string.char(acc >> bit)
        acc = acc & ((1 << bit) - 1)
      end
    end
  end
  return table.concat(out)
end

local IMZA = "g=ornek|"
local function satir(p)                         -- oyunun mesajıysa gövdesi, değilse nil
  local d = type(p) == "table" and p.data
  if type(d) == "table" and type(d.raw) == "string" then d = b64coz(d.raw) end
  if type(d) == "string" and d:sub(1, #IMZA) == IMZA then return d:sub(#IMZA + 1) end
end
```

**Sistem olayları** (`data` olayında, `op_code` ile):

| `op_code` | Gövde | Anlamı |
| --- | --- | --- |
| 99 | `{ event = "presence_changed", joins, leaves, player_count }` | Oyuncu girdi / çıktı. `joins` ve `leaves` elemanı `{ user_id, session_id, username }` |
| 97 | `{ event = "reconnecting" }` | Uygulamanın soketi yeniden bağlanıyor |
| 98 | `{ event = "reconnected", attempt }` | Yeniden bağlandı |

- `player_count` **hesap başınadır**: aynı hesapla açılmış iki telefon 1 sayılır. Denemeyi iki ayrı hesapla yap.
- Her yeniden bağlanmada karşı tarafa aynı `user_id` ile yeni bir katılma düşer: yeni oyuncu sayma.

**Katılım reddi.** Maç oyuncu almazsa (oda dolu, kapanmış, oynanıyor) uygulama akışı `error` olayıyla
`{ message = "join_refused" }` kapatır: ilk girişte `stream.started` gelmez, yeniden bağlanırken op 98 gelmez.
`error`'a gelen değer tablo ya da metin olabilir; türüne bak. **Yalnız `join_refused` ret sayılır**; başka hata
(ağ, zaman aşımı) ret değildir.

**Ayrılmış op kodları.** `9000–9099` platformundur: sunucu bunları kimseye iletmez, oyun mesajı bu aralığı
kullanmaz. `9001` "maç başladı"dır (4. bölüm, 7. adım).

**Ayrılma.** Akışı durdurmak (`m:stop()`, `Multiplayer.stopStream`) ve oyun ekranının kapanması odadan
**bilerek** ayrılmaktır: son oyuncu böyle ayrılırsa oda o an kapanır. Bağlantı koparsa (arka plan, ağ) oda
120 sn kalır. Odasında tek başına bekleyen oyuncu iptal ederse akışı hemen durdur: kodu bilen arkadaşı boş
odada beklemesin.

**Sınırlar.** Tek mesaj 256 KB'ı geçemez (Bluetooth masasında 16 380 bayt; 9. bölüm). Gerçek zamanlı oyunda
durumu saniyede en çok 10 kez yolla; daha sık durum için 10. bölüm.

## 6. Güvenilir mesaj, kadro, birlikte başlama

Platform mesajı odadaki herkese aktarır ama oyunun kurallarını, kadroyu ve sırayı bilmez. Bunlar oyunun ağ
katmanının işidir; aşağıdakiler telefonda öğrenilmiş zorunluluklardır.

- **`sendData`'nın `ok`'u teslim kanıtı değildir.** Soket sessizce kapanmış olabilir ve gönderim yine başarılı
  görünür. Varması gereken her mesaja sıra numarası koy, karşıdan onay bekle, onaylanmayanı yeniden gönder
  (ör. 2,5 sn'de bir); alan taraf sıra numarasıyla çift geleni eler ve sırayı korur.
- **Yankı bekçisi.** Kendi gönderdiğin sana da geldiği için yankı, bağlantının sağlık göstergesidir. Başkasının
  odasına girdikten sonra 6 sn içinde kendi yankın gelmezse odada değilsindir: bunu ret say (4. bölüm, 4. adım).
  Süreyi akış açıldıktan (`stream.started`) sonra başlat.
- **Canlılık.** Her oyuncu 2 sn'de bir kısa bir "buradayım" yollar. 7 sn sessiz → uzakta; 25 sn sessiz ya da
  veda mesajı → ayrıldı. Menüye dönen oyuncu hemen veda yollar; ötekiler 25 sn beklemez.
- **Kadro ve koltuk.** Lobide herkes kendini duyurur ("hi": kimlik, ad); oda sahibi başlatırken kadroyu ve
  koltukları tek mesajla dağıtır ("go"), herkes o mesajla başlar. Boş koltuğa bot koyacaksan botu oda sahibi oynatır.
- **Adlar.** Her telefon **kendi** adını bulur ve söyler; başkasının adını tahmin etme. Sıra: kayıtlı ad
  (`Storage`) → skor tablosundaki kendi kaydı (`Leaderboard.top` `owner_records`, onay istemez) → odada tekken
  gelen kendi katılma kaydı → `User.info` (onay ister; cihaz başına bir kez dene) → "Oyuncu" + sayı. Adı tel
  üstünde güvenli karakterlere çevir.
- **Tek otorite.** Durumda son sözü oda sahibi söyler. Sıra tabanlı oyunda hamle herkese gider, oda sahibi
  geçerliliğini denetler; sıra atlaması ya da uymayan hamle gören istemci durumun tamamını ister, oda sahibi yollar.
- **Rastgelelik.** Ortak tohumu oda sahibi dağıtır (`Rand.seed`) ya da dağıtımı kendisi yapıp sonucu yollar.
- **Oda sahibi devri.** Oda sahibi 4 sn susarsa oyunu duraklat ve "X saniye sonra devam" göster; 12 sn'de sıradaki
  koltuk devralır ve durumun tamamını yollar.
- **Geri dönüş.** Maç başlayınca oda kimliğini ve kendi kimliğini `Storage`'a yaz. Düşen ya da çıkan oyuncu
  5 dk içinde aynı odaya yeniden akış açıp "geri döndüm" der; kadrodakiler durumu yollar, koltuğu bottan geri
  alınır. Menüde "Masana geri dön?" diye sor. Kurulmuş ama başlamamış kodlu oda için de aynı kaydı tut.
- **Köprü sağlığı.** Açılışta 6 sn içinde hiçbir host cevabı gelmezse çok oyunculu ekranında "Platform yanıt
  vermiyor: uygulamayı tamamen kapatıp yeniden aç" de; oyuncuyu sonsuz "bağlanıyor"da bekletme.
- **Tel biçimi.** `k=v|k=v` gibi düz bir biçim yeter; değerlerde yalnız harf, rakam ve `_ . , : -` kullan.

## 7. Kodla oda

Platform oda için uzun bir `match_id` verir; 4 haneli kod oyunun kendi rehberidir. Rehber olarak oyuna özel,
kalıcı ve gizli bir sohbet odası kullan ([sdk.md](sdk.md) 16. bölüm):

1. Açılışta `Chat.joinRoomChat("<oyun>-kodlar", true, true)` ile rehber odasına gir ve oturum boyunca açık tut.
2. **Oda kur:** `createRoom({ gameMode, maxPlayers, isPublic = false })` → rastgele 4 haneli kod seç → rehbere
   imzalı bir mesajla `kod → match_id` yaz → kodu ekranda göster → odaya akış aç.
3. **Odaya katıl:** rehberin geçmişinden (`getHistory`, yeniden eskiye) o kodun en yeni kaydını bul →
   `joinRoom({ match_id })` ile odanın hâlâ durduğuna bak → akış aç. Kayıt yoksa "Kod bulunamadı"; katılım
   reddedilirse "Oda dolu".
4. Kodlu oda özeldir, hızlı maça çıkmaz. Oda sahibi **Başlat**'a basınca maç başlar.

İnternetsiz telefonda rehber okunamaz: kod araması cevapsız kalabilir. Aramaya zaman aşımı ve "Vazgeç" koy.

## 8. Oda daveti

Kodlu odanın lobisinde oyuncu "Davet et"e basar; uygulama oyunun üstünde **kendi** sayfasını açar (arkadaş
seçme, davet gönderme, bağlantı kopyalama). Arkadaşı davetteki "Katıl"a basınca oyun açılır ve o odaya
**kendiliğinden** girer: kimse kod yazmaz. Ayrı bir host metodu yoktur; davet `joinRoom`'un üç biçimidir:

| Çağrı | Cevap | Ne zaman |
| --- | --- | --- |
| `joinRoom({ invite = "pending" }, cb)` | `{ invites = true }` ya da `{ invites = true, invite = { matchId, code } }` | "Bu oyun bir oda için mi açıldı?" Bekleyen daveti **tüketir**. `matchId` boş metinse yalnız kod vardır |
| `joinRoom({ invite = "supported" }, cb)` | `{ invites = true }` | Uygulama daveti biliyor mu? Hiçbir şey tüketmez |
| `joinRoom({ invite = "send", matchId = id, code = "4821" }, cb)` | `{ invites = true, opened = true }` ya da `{ invites = true, opened = false, reason }` | Arkadaş seçme sayfasını açar; oyuncuyu beklemez |

`reason`: `not_in_room`, `not_private`, `near`, `busy`. Cevapta `invites = true` yoksa (eski uygulama hata
verir, oyuncu onayı reddetti) uygulama daveti bilmiyordur: "Davet et" gösterme, o açılışta bir daha sorma.

Kurallar:

- **Bekleyen daveti üç anda sor:** host gerçekten cevap verir olunca (açılış), oyun arka plandan her döndüğünde
  (`visibility` `true`) ve oyuncu bir odadan kendi isteğiyle ayrıldıktan hemen sonra. Odada, aramada ya da
  maçtayken `pending` sorma (daveti boşa tüketirsin); o sırada yalnız `supported` sor.
- **Lobiyi yalnız durumdan çiz.** Oda oyuncu hiçbir şeye basmadan gelebilir. Bu yüzden açılışta kendiliğinden oda
  kurma, hızlı maç başlatma: menüyü göster, oyuncuyu bekle. Davetle girerken başlıkta "Davetle katılıyorsun…" yaz.
- Davetin odası kapanmışsa "Oda kapanmış" de ve "Tekrar dene" yerine "Yeni oda kur" ver; doluysa ya da maç
  başlamışsa "Oda dolu".
- **"Davet et"i yalnız** uygulama daveti bildiğini söyledikten sonra ve kodlu odanın lobisindeyken göster;
  yoksa gizle (soluk düğme değil). Odadaki herkese görünür. Hızlı maçta, Bluetooth masasında ve maç başladıktan
  sonra gösterme.
- Kendi arkadaş listeni kurma, oyuncudan arkadaşının adını isteme, oda kimliğini ya da kodunu taşıyan bir
  bağlantı kurma: arkadaşları ve bağlantıyı uygulama gösterir, oyun hiç görmez.

## 9. Yakındakilerle oyna (Bluetooth)

Telefonlar **internetsiz**, Bluetooth ile birbirini bulur: en çok **4 oyuncu**, aynı odada ya da aynı otobüste.
Masayı açan telefon aktarıcıdır; maç sunucuya hiç uğramaz. Yalnız **aktarıcı** oyunda vardır.

**Ne zaman sunulur.** `miniapp.yaml`'da `multiplayer.nearby: true` varsa lobide ayrı, her zaman görünen bir
**"Yakındakilerle oyna"** düğmesi olur; "Oda kur" ve "Odaya katıl"a da aynı seçeneği ver. Alan yoksa düğme de yok.

**Yalnız oyuncu seçince başlar.** Uygulama telefonun "çevrimdışı" kararına bakarak kendiliğinden Bluetooth'a
geçmez (o karar yanılabilir); `nearby` taşımayan çağrı her zaman sunucuya gider ve internet gerçekten yoksa ağ
hatası alır. Sen de kendiliğinden yakına geçen bir yol yazma. Ağ hatası ekranında "Tekrar dene"nin yanına
"Yakındakilerle oyna" koy ve kısa bir cümle yaz: "İnternete bağlanılamadı. Yakındaki arkadaşlarınla Bluetooth
üzerinden oynayabilirsin."

**Çağrılar.** O maçın **her** oda çağrısı (bekleyenin yeniden sorması dahil) `nearby = true` taşır:

```lua
Multiplayer.quickMatch({ gameMode = "standard", maxPlayers = 4, nearby = true }, cb)
-- cb(true, { match_id = "yakin-…", success = true, nearby = true }): yakındaki uygun masa; yoksa bu telefon masa açar

Multiplayer.createRoom({ gameMode = "standard", maxPlayers = 4, nearby = true, code = "4821" }, cb)
-- kodu OYUN seçer: dört hane, 1000–9999. cb(true, { match_id, success = true, nearby = true, code })

Multiplayer.joinRoom({ code = "4821", nearby = true }, cb)
-- yalnız bulur: cb(true, { match_id, success = true, nearby = true }); katılma yine akışı açınca olur
```

- Cevapta `nearby == true` varsa o maç yakın masadır; yoksa çağrı sunucuya gitmiştir (Bluetooth oyununu
  bilmeyen uygulama): odayı yakın masa sayma.
- Yakın hızlı maç da bekleyen oyuncunun yeniden sormasını bekler (4. bölüm, 2. adım; `currentMatchId` ve
  `exclude` aynı): aynı anda masa açan iki telefondan biri birkaç saniye içinde ötekine geçer.
- Yakın kodlu oda sohbet rehberi kullanmaz: kod masanın yayınındadır. `code_taken` gelirse yeni kod seç
  (en çok 3 kez).
- İki telefonda oyunun **aynı sürümü** olmalıdır; farklı sürümler birbirinin masasını görmez.
- Bir yakın oda çağrısı en geç 6,5 sn'de cevaplanır; akışın açılması 6 sn sürebilir. Bu sürede "Yakındaki
  oyuncular aranıyor." göster.

| `error` | Anlamı | Oyuncuya |
| --- | --- | --- |
| `bt_off` | Bluetooth kapalı (uygulama kendi uyarısını da gösterir) | "Bluetooth kapalı: aç ve yeniden dene." + Tekrar dene |
| `bt_denied` | Bluetooth izni yok ya da henüz verilmedi | "Yakındakilerle oynamak için Bluetooth izni ver ve yeniden dene." + Tekrar dene |
| `nearby_failed` | Yakın masa kurulamadı / aranamadı | "Bağlanılamadı." + Tekrar dene |
| `nearby_unsupported` | Bu istek yakın masada karşılanamaz (kodsuz kodlu oda, geçersiz kod) | "Bu oyun şu an yakındakilerle oynanamıyor." |
| `not_found` | O kodla yakında masa yok | "Kod bulunamadı." |
| `code_taken` | Kod yakında kullanılıyor | (gösterme; yeni kod seç) |

`bt_off` ve `bt_denied` oturumu bitirir: kendiliğinden yeniden deneme, "Tekrar dene" yeni bir çağrı yapsın.

**Sunucudan farkları.**

- Akış olayları aynıdır: `stream.started`, op 99 / 97 / 98, `join_refused`, yankı, op 9001.
- **Masa, onu açan telefona bağlıdır.** O telefon ayrılır ya da menzilden çıkarsa masa birkaç saniye içinde
  kapanabilir. Oyunun oda sahibi masanın telefonu olmayabilir; masa kapanınca oyuncuya söyle.
- Kopan oyuncu Bluetooth'la yeniden bağlanmaya çalışır; bu "ayrıldı" süresinden uzun sürebilir. Uzun maçta kopanı
  bota devret ya da maçı bitir.
- Katılma kaydındaki `user_id` başka oyuncular için masanın o bağlantıya verdiği geçici kimliktir ve her girişte
  değişir; kalıcı veri için kullanma. Havada hesap bilgisi dolaşmaz, yalnız görünen ad.
- Bir mesaj tel üstünde (kendi zarfınla birlikte) en çok **16 380 bayt**; büyüğü gönderilmez. Büyük durumu parça
  parça yolla.
- **Geri dönüş yok:** yakın masa telefonuyla birlikte biter; yakın maç için geri dönüş kaydı tutma.
- **Skor tabloya yazılmaz.** Yakın maçtan sonra skor yazma çağrıları `{ success = true, skipped = "nearby" }`
  döner. Oyuncuya "Yakın maçlar tabloya girmez" de; tabloyu yakın maçın sonucuyla güncellenmiş gibi gösterme.
- Davet yoktur (`reason = "near"`); yetkili oda yoktur.

## 10. Hızlı şerit: gerçek zamanlı durum

Yerine yenisi geçen küçük durum içindir: konum, nişan, sanal kol; saniyede en çok 30. Varması gereken her şey
(hamle, atış, skor, maçın sonu) güvenilir yoldan gider.

```lua
Multiplayer.sendData({ stream = akisAdi,
  data = { match_id = matchId, op_code = 11, data = "g=ornek|x=312|y=88", fast = true } })
```

- Her oyuncunun her op kodunda ötekilere **en yeni** değer ulaşır; aradakiler atlanabilir, aynı değer yeniden
  gelebilir, güvenilir mesajlara göre sırası yoktur. Bluetooth masasında gönderene yankısı gelmez.
- Durum başına ayrı bir op kodu ayır (ör. 11 konum, 12 nişan; en çok dört). Mesaj en çok **160 bayt**, bir
  oyuncunun bütün hızlı durumları birlikte en çok **480 bayt**: kısa anahtar, tam sayı. Aşan mesajı gönderme.
- Aynı op için 33 ms'de en çok bir değer yolla, değişmeyen değeri yeniden yollama, yarım saniyede bir tazele
  (geri dönen oyuncu duran değeri alsın).
- Alan tarafta rakibi son iki değer arasında yumuşat (ara değerleme); kendi oyuncunu girdiyle hemen oynat
  (tahmin), gelen değerle yavaşça düzelt.
- Bluetooth masasında ayrı bir şeritte gider. Sunucu yolunda aynı çağrı sıradan, sırayla aktarılan bir mesajdır
  (daha hızlı değildir).

## 11. Yetkili oda: telefon tarafı

Yayındaki sürümün paketinde `meta/server/` varsa oda yetkilidir: kuralları sunucudaki betik çalıştırır.

- Uygulama `createRoom`, `quickMatch` ve `joinRoom` isteklerine telefondaki oyun sürümünü kendisi ekler; sürüm
  eskiyse `UPDATE_REQUIRED` gelir (3. bölümdeki tablo).
- Odaya girerken uygulama sunucuyla el sıkışır (op `9010–9019` oyuna hiç gelmez). Kabulde `stream.started`,
  sonra op 99 gelir. Reddedilirse `error`: `update_required` ("güncelle"), `seat_moved` (aynı hesap başka
  cihazda), `handshake_timeout` (sunucu cevap vermedi) ya da `join_refused`.
- Oda dolunca, açık odada en az oyuncu sayısından 8 sn sonra ya da oda sahibinin başlatmasıyla maç başlar;
  başlatan sunucudur.

| `op_code` | Yön | Anlamı |
| --- | --- | --- |
| 9020 | telefon → sunucu | "hazırım" `{ name }`; akış açılınca ve her yeniden bağlanmada (durum gelene dek 2 sn'de bir) |
| 9021 | sunucu → telefon | durum ve kadro (lobi, koltuklar, başlama) |
| 9022 | telefon → sunucu | oda sahibinin "başlat"ı |
| 9030 | telefon → sunucu | girdi |
| 9031 | sunucu → telefon | görünüm `{ r, n, s }` |
| 9032 | sunucu → telefon | betiğin mesajı |
| 9033 | sunucu → telefon | bitiş `{ reason, scores }` (`finished`, `abandoned`, `server_error`, `limit`) |
| 9040 | telefon → sunucu | yoklama (2 sn'de bir, başka bir şey gitmiyorsa) |

- Görünümü yalnız yeniyse uygula: `r` (kurtarma numarası) büyükse ya da `r` aynı ve `n` (adım) büyükse. Servis
  yeniden başlarsa `r` artar, `n` geri gidebilir.
- Telefondan telefona mesaj, ev sahibi devri, ortak tohum ve geri dönüş kaydı bu modda yoktur. Kimlik koltuktur
  ve hesaba bağlıdır. Kopan oyuncu uygulama yeniden bağlanınca kendiliğinden döner ve tam durumu alır.
- 8 sn içinde hiç durum gelmezse (oda yetkili değil ya da betik yok) "Sunucuya bağlanılamadı" de. Lobide 12,
  maçta 20 sn hiçbir şey gelmezse bağlantıyı kopmuş say.

## 12. Deneme ve kabul

Yeni çok oyunculu oyunda, oyun oturana kadar menüde, lobide ve oyun içinde bir **günlük düğmesi** tut: tam
ekran, sayfalı, zaman damgalı son 160 satır; başlıkta sürüm ve koltuk. Gelen ilk birkaç ham olayı olduğu gibi
günlüğe yaz. Cihazda başka hata ayıklama yolun yoktur. Yayından önce kaldır.

İki gerçek telefonda, iki ayrı hesapla bak:

- [ ] Menüde ayrı seçenekler; lobi durumdan çiziliyor; hata ekranı nedeni yazıyor.
- [ ] Hızlı maç: iki telefon aynı anda basınca birkaç saniyede aynı odada; biri sonradan basınca bekleyenin odasında.
- [ ] Dolu / başlamış odaya düşen oyuncu hata görmeden aramayı sürdürüyor; başlamış maça geç gelen düşmüyor.
- [ ] İkisi aynı kadro ve koltuklarla aynı anda başladı; birinin hamlesi ötekinde göründü.
- [ ] Biri ayrılınca öteki bunu gördü; oda sahibi ayrılınca maç sürdü ya da düzgün bitti.
- [ ] Uygulama arka plana gidip dönünce maç sürüyor; kapatıp açınca "Masana geri dön?" çıkıyor.
- [ ] Kodla oda: kod görünüyor, öteki telefon kodla giriyor, yanlış kodda "Kod bulunamadı".
- [ ] Davet (varsa): "Davet et" yalnız kodlu lobide; davetle açılan oyun kendiliğinden lobiye giriyor.
- [ ] `multiplayer.nearby: true` ise: internet kapalıyken iki telefon Bluetooth'la buluşuyor; `bt_off` ve
      `bt_denied` ekranları; maç sonunda "Yakın maçlar tabloya girmez".
- [ ] Odadayken hiçbir reklam istenmiyor.

Telefonda iki hesapla denenmemiş her maddeyi teslimde açıkça "telefonda denenmedi" diye yaz.
