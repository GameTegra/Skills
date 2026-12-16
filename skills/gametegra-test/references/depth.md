# Derinlik: basit oyundan kaçınmak ve oyunu "oyun yapan" katman

Godot ve Unity oyunlarında aynıdır. Bu dosya bir oyunun **mekaniğini** değil, mekaniği oyuna çeviren her şeyi
tarif eder: fikrin taşıması gereken derinlik, ekran akışı, oyuncuyu geri getiren sistemler, platform
servislerinin doğru kullanımı ve zorluğun ölçülmesi. Bu katman olmadan çıkan şey oyun değil teknik demodur.

## İçindekiler

1. [Çıta: basit oyun yapılmaz](#1-çıta-basit-oyun-yapılmaz)
2. [Mimari: üç katman](#2-mimari-üç-katman)
3. [Ekran akışı](#3-ekran-akışı)
4. [Meta sistemler ve formüller](#4-meta-sistemler-ve-formüller)
5. [Reklam kuralları](#5-reklam-kuralları)
6. [Kayıt ve dil](#6-kayıt-ve-dil)
7. [Yerleşim](#7-yerleşim)
8. [Derinlik oyuncunun kararından gelir](#8-derinlik-oyuncunun-kararından-gelir)
9. [Zorluğu ölç, tahmin etme](#9-zorluğu-ölç-tahmin-etme)
10. [Analitik olayları](#10-analitik-olayları)
11. [Teşhis paneli](#11-teşhis-paneli)
12. [Meta kit iskeleti](#12-meta-kit-iskeleti)
13. [Teslim öncesi kontrol listesi](#13-teslim-öncesi-kontrol-listesi)

## 1. Çıta: basit oyun yapılmaz

"Basit oyun" şudur: tek mekanik, tek ekran, bir skor sayacı ve "tekrar oyna". Üç dakikada tükenir, oyuncunun
dönmesi için bir neden yoktur. Bu skill ile çıkan oyun bundan fazlasıdır. Fikri kabul etmeden önce aşağıdaki
teste sok; geçmiyorsa mekaniği değil **kapsamı** büyüt.

| Soru | Geçer not |
| --- | --- |
| Oyuncu her hamlede / her birkaç saniyede **bedeli olan bir seçim** yapıyor mu? | Evet: iki iyi seçenek arasında kalıyor. Yalnız zamanlama (doğru anda bas) yetmez |
| **Etkileşen en az iki sistem** var mı? | Hareket + kaynak, kart + konum, inşa + savunma, risk + ödül çarpanı gibi; biri ötekinin değerini değiştiriyor |
| Onuncu oturum birinciden **farklı** mı? | Açılan mekanikler, bölüm haritası, lig / kat, yeni rakipler; en az 30 dakikalık elle ya da üreticiyle hazırlanmış içerik |
| Karşısında **direnç** var mı? | Zorluk kademeli yapay zekâ rakip ya da ölçülmüş bölüm zorluğu (9. bölüm) |
| Oyuncuyu **geri getiren** ne? | Görevler, sandık, seviye, mağaza, sıralama (4. bölüm) |
| Platformu **kullanıyor mu?** | Kayıt, sıralama, ödüllü reklam, dil; türe uyuyorsa çok oyunculu (hızlı maç, kodlu oda, Bluetooth) |
| **Kendine ait bir yüzü** var mı? | Kendi teması, üç ekranı (başlangıç, oyun, sonuç), his katmanı ([design.md](design.md)) |

İstek basit bir oyunsa (ör. "zıplayan top yap") reddetme, **büyüt**: aynı çekirdeği yukarıdaki testten geçecek
hale getiren kapsamı bir paragrafla öner ve onu yap. Büyütmenin kalıpları:

| Çıplak fikir | Derin sürümü |
| --- | --- |
| Tek tuşla refleks | Yol / şerit seçimi, toplanan kaynakla tur içi güçlendirme, risk alana çarpan, bölge bölge açılan engel türleri |
| Eşleştirme / bulmaca | Hedefli bölümler, engel ve özel taş türleri, hamle bütçesi, çözücüyle kanıtlanmış bölüm haritası |
| Kart / masa oyunu | Kademeli yapay zekâ rakipler, lig ilerlemesi, hamle önizlemesi, çok oyunculu oda |
| Atış / nişan | Kaynak yönetimi (cephane, enerji), düşman davranış türleri, dalgalar arası yükseltme seçimi, patron bölümleri |
| Koşu / sürüş | Rota kararı, araç / karakter yükseltmeleri, görev zinciri, zaman / yakıt / hasar üçgeni |
| Simülasyon / inşa | Üretim zinciri, sınırlı alan, olaylar, uzun hedefler ve prestij döngüsü |

Kullanıcı kapsamı açıkça daraltırsa ("yalnız çekirdeği istiyorum") istediğini yap; ama neyin eksik kaldığını
teslimde bir satırla söyle. Belirli bir oyunun kopyası yapılmaz: referans alınan oyun türdür; ad, mekanik
ayrıntısı, tema ve görseller özgün olur.

**Asgari kapsam** (her oyunda): menü + eğitim + oyun + duraklatma + sonuç ekranı; kalıcı kayıt; iki dil; ses;
his katmanı; en az bir ilerleme ekseni (bölümler ya da seviye / lig); görevler ya da eşdeğer bir geri dönüş
nedeni; sıralama; ödüllü reklamla bağlanan en az bir ödül; ölçülmüş zorluk; cihazda ölçülmüş performans.

## 2. Mimari: üç katman

```
┌──────────────────────────────────────────────────────────────┐
│ OYUN (mekanik)   tahta, fizik, kurallar, yapay zekâ, HUD      │  oyuna özel
├──────────────────────────────────────────────────────────────┤
│ META KİT         akış, menü, pencereler, ekonomi, görev,      │  her oyunda aynı kod,
│                  sandık, mağaza, sıralama, sonuç, kayıt, dil   │  bir ayar tablosuyla bağlanır
├──────────────────────────────────────────────────────────────┤
│ PLATFORM ADAPTÖRÜ  reklam, skor tablosu, analitik, depolama,  │  SDK'ya dokunan tek yer
│                    dil, titreşim                               │
└──────────────────────────────────────────────────────────────┘
```

- Meta kit oyunu bilmez; oyun meta kiti birkaç çağrıyla kullanır: `init(ayar)`, `play()`, `stat(ad, değer)`,
  `gameOver(sonuç)`, `press(x, y) -> bool`, `blocking() -> bool`, `update(dt)`.
- Kit oyuna **olay** gönderir: `play`, `retry`, `home`, `revive`, `pause`, `resume`, `next`, `level(n)`,
  `skin(i)`, `sound(on)`, `lang(l)`.
- Bir kez yaz, sonraki oyunlarında aynı dosyayı kullan; her oyun yalnız ayar tablosunu doldurur.
- Platform adaptörü SDK çağrılarını ([sdk.md](sdk.md)) tek dosyada toplar: `ready`, `levelStart`, `gameOver`,
  `load` / `save`, `submitScore` / `topScores`, `showRewarded`, `report`, `language`, `haptic`. Masaüstü denemesi
  için adaptörün sahte sürümü olur: reklam her zaman başarılı, skor tablosu sabit liste, dil parametreyle değişir.

## 3. Ekran akışı

```
Açılış ──> MENÜ ──OYNA──> [ilk kez] NASIL OYNANIR ──> OYUN (HUD + duraklat)
             ^                                           │ kaybetti / süre bitti
             │                                           v
             │                        DEVAM ET? (5 sn sayaç, ödüllü reklam, oyun başına 1 kez)
             │                             │ reklam izlendi ──> OYUNA DÖN (+can / +süre)
             │                             │ hayır / süre doldu
             │                             v
             └──── ANA MENÜ <──── SONUÇ (skor, rekor, +altın, XP çubuğu, görev ilerlemesi,
                                         2 KAT ALTIN [reklam], TEKRAR OYNA)
                                         └─> seviye atladıysa SEVİYE ödül penceresi (kuyrukla)
Menü dokundaki pencereler: GÖREVLER · MAĞAZA · SIRALAMA · HEDİYE · SES
```

Durum makinesi iki değişkenle tutulur: **mod** (`menu | play | offer | results`) ve üstteki **pencere**
(`none | missions | shop | board | reward | tutorial | pause`). Dokunma sırası:

```
onTap(x, y):
  if kit.press(x, y): return            // pencere, dok, teklif, sonuç, duraklat düğmesi
  if kit.blocking(): return             // pencere / teklif / sonuç açık, reklam bekleniyor
  game.onTap(x, y)                      // ancak şimdi oyunun kendi dokunması
update(dt):
  kit.update(dt)                        // tween, geri sayım, bildirim süresi
  if paused or kit.blocking(): return
  game.update(dt)
```

- **Menü:** üstte oyun adı, altta büyük **OYNA**, onun altında beşli dok (Görevler, Mağaza, Sıralama, Hediye,
  Ses). Üst çubukta altın, seviye rozeti ve XP çubuğu. **Menünün arkasında oyun sahnesi canlı görünür**:
  oyuncu ne oynayacağını isimden değil sahneden anlar. Boş başlayan oyun menüde örnek bir düzen gösterir.
- **Bildirim noktaları:** alınacak görev ödülü → Görevler'de nokta; sandık dolu → Hediye'de nokta ve hafif
  sallanan ikon. Oyuncuyu menüde dokunmaya çeken şey budur.
- **Eğitim:** ilk OYNA'da bir kez "Nasıl oynanır?" (2–3 kısa satır ve "Anladım"); kayıtta işaretlenir. Yeni
  mekanik, ilk çıktığı bölümde kendi tanıtım kartıyla gelir.
- **HUD:** en fazla 3–4 öğe (skor, süre / can, hedef) ve duraklat düğmesi.
- **Duraklatma:** Devam, Ses, Ana menü. Oyun zamanı, animasyonlar ve döngü sesleri durur. Uygulama arka plana
  geçince (`visibility` `false`) kendiliğinden duraklat.
- **Devam teklifi:** yalnız anlamlı bir devam varsa (+10 sn, +1 can). 5 sn geri sayım; ilk 0,3 sn dokunma yok
  sayılır (yanlışlıkla basma); oyun başına bir kez; süre dolunca kendiliğinden sonuca geçer.
- **Sonuç:** başlık (Kazandın / Süre doldu / Oyun bitti), skor ya da üç yıldız, "En iyi x" ya da "Yeni rekor!"
  (konfetiyle), altın sayarak artar, XP çubuğu dolar, üç görevin bu oyundaki ilerlemesi, **2 kat altın**
  (reklam), **Tekrar oyna** (bölümlü oyunda **Sonraki bölüm**), ana menü. Animasyon bitmeden düğmeler çalışmaz.
- **Ödül penceresi:** seviye atlama ve sandık için ortak: başlık, miktar, **Al** ve **2 kat al** (reklam).
  Birden çok ödül aynı anda gelirse **kuyruğa** alınır, sırayla açılır.
- **Bölüm haritası** (bölümlü oyun): 20'lik sayfalar; kilitli / açık / yıldızlı hücreler; son açılan vurgulu.

## 4. Meta sistemler ve formüller

Sayılar başlangıç değeridir; oyununun temposuna göre ayarla, ama hepsini tek ayar tablosunda tut.

| Sistem | Kural |
| --- | --- |
| Altın | Sonsuz oyunda `skor × coinRate` (+ oyuna özel bonus); bölümlü oyunda yıldıza göre sabit. Her oyunda en az 1. Altın / amber rengi **yalnız** para ve yıldız için |
| XP / seviye | Oyun başına `8 + skor × xpRate`. Seviye `l → l+1` için `60 + 45·l + 3·l²` XP. Her seviyede `40 + 15·l` altınlık ödül penceresi |
| Görevler | Havuzdan sırayla **üç aktif** görev. Tür: `sum` (toplam: "50 kez zıpla") ya da `best` (tek oyunda: "Tek oyunda 20 puan"). Kademeli hedefler (`5, 8, 12, 16`); alınan görev bir üst kademeyle geri gelir, liste bitince hedef %50 artarak sürer. Ödül `taban + 15·(kademe−1)`. En az bir görev oyuna özel bir istatistiğe bağlı olsun (kombo, zincir, yakalanan taş) |
| Hediye sandığı | Her 3 oyunda bir dolar; açınca `40–90 + 6·seviye` altın, 5'e yuvarlı |
| Mağaza | Altı görünüm: biri bedava, biri seviye kilitli (ör. 5), kalanlar 120 / 200 / 320 / 450. Kartta durum: Seçili / Seç / fiyat / "Seviye 5 ile açılır". Yetersiz altında bildirim ve "ret" sesi |
| Sıralama | Pencere açılınca önce en iyi skoru gönder (sıra güncel olsun), sonra ilk 10'u çek. Oyuncu **her zaman** görünür: ilk 10'daysa satırı vurgulu, değilse 11. satırda kendi sırasıyla. Bölümlü oyunda gönderilen değer toplam yıldız |
| İstatistik | Oyun sırasında `stat("combo", 7, "max")`, `stat("jumps", 1)`; `score`, `runs`, `wins`, `stars` kendiliğinden. Görevler yalnız bunlardan beslenir; oyun görevi bilmez |

Oyun sonu sırası (kit yapar, oyun ayrıca çağırmaz):

```
gameOver(o):                              // o = {score | stars, win, title, canRevive, offerText, coins?, xp?}
  if o.canRevive and not revivedThisRun and rewardedAdsEnabled: open OFFER; return
  finishRun(o); open RESULTS
finishRun(o):
  stat("score", o.score, "max"); stat("runs", 1); if o.win: stat("wins", 1)
  coins = max(1, o.coins ?? floor(o.score * coinRate) + bonus(run))
  record = o.score > save.best and save.runs > 0
  save.best = max(save.best, o.score)
  save.xp += o.xp ?? (8 + o.score * xpRate); while save.xp >= need(save.lvl): level up, queue reward
  for m in save.missions: m.progress = (m.type == "best") ? max(m.progress, run[m.stat]) : m.progress + run[m.stat]
  save.runs += 1; save.chest = min(chestRuns, save.chest + 1); save.coins += coins
  persist(save)
  platform.gameOver(o.score); platform.report("run_end", {...}); platform.submitScore(lbScore())
```

## 5. Reklam kuralları

- **Oyun ara reklam istemez.** Reklam yalnız oyuncu bir ödül için düğmeye basınca gelir: Devam et, 2 kat altın,
  2 kat al, oyuna özel ipucu / güçlendirme. Ara reklam oyuncuyu kaçırır; ödüllü reklam isteyerek izlenir.
  Oyunun açılışındaki reklamı uygulama kendisi yönetir.
- **Şans yeniden denettirilmez:** zar, kart çekme, dağıtım gibi şans sonuçlarına "tekrar at" (reklamlı da olsa)
  konmaz; herkes iyi sonuç gelene kadar bekler, oyun anlamını yitirir. Reklam ödülü sonucu satın aldırmaz.
- Her reklam çağrısı bir `adKey` taşır ve ödül yalnız `status == "completed"` iken verilir ([sdk.md](sdk.md) 8. bölüm).
- Reklam beklenirken düğmede "Yükleniyor…", bütün dokunmalar kitte kalır, **60 sn zaman aşımı**. Başarısızsa
  "Reklam şu an hazır değil". Reklam kapanınca oyunu ve sesleri doğru durumdan sürdür.
- Çok oyunculu odadayken reklamlı düğme gösterme ([multiplayer.md](multiplayer.md) 2. bölüm).
- Her reklamı analitiğe yaz: `ad_rewarded { place, ok }`.

## 6. Kayıt ve dil

**Kayıt.** Tek meta kaydı (altın, xp, seviye, en iyi, oyun sayısı, sandık, görünüm, sahip olunanlar, ses,
eğitim, görevler, dil) ve oyuna özel ilerleme için ikinci bir kayıt; ikisinde de sürüm alanı (`v`).
**Kayıt okunmadan yazılmaz** ve açılış kayıt cevabına bağlanmaz: sıranın tamamı ve kodu
[offline.md](offline.md)'dedir. Her önemli değişiklikte (oyun sonu, satın alma, ödül alma, ayar) hemen kaydet.

**Dil.**

- Metinleri kaynak dilde yaz, bir `tr(s)` işlevi çevirsin; sözlükte yoksa kaynak kalır.
- Sayılı metinler şablonla: "Hediye için 2 oyun daha oyna" → anahtar "Hediye için # oyun daha oyna" → çeviride
  `#` yerine sayılar sırayla geri konur. Birleştirilmiş cümle yazma.
- Açılışta **uygulama dili** (`User.getLanguage` → `appLanguage`; cihaz dili değil). Menüdeki dil düğmesi elle
  değiştirir ve kayda yazar: elle seçim platformu ezer. Platform cevap vermezse son bilinen dille aç.
- Dil değişince sahnedeki bütün sabit yazıları tek bir `staticTexts()` işleviyle yeniden yaz. Deneme: İngilizce
  aç, gez; kaynak dilde kalan her metin eksiktir. Uzun İngilizce metnin düğmeye sığdığına ekran görüntüsüyle bak.

## 7. Yerleşim

- Arayüzü kısa kenar 720 birim olacak şekilde ölçekle; uzun kenar cihazdan gelir (1280 … 1640). Sabit piksel yok.
- Güvenli alan üstten, alttan ve yanlardan düşülür ve **oturum içinde değişir** ([sdk.md](sdk.md) 5. bölüm).
  Platformun menü düğmesinin köşesine hiçbir şey koyma ([platform.md](platform.md)).
- Menü: alt ~380 birim dok, OYNA onun üstünde, başlık üstte. Oyun içi: duraklat ve HUD üst şeritte, platform
  düğmesinin karşı köşesinden başlayarak.
- Çok satırlı başlık = satır başına ayrı etiket (satır aralığı cihazda farklı çıkabiliyor).
- Anlık yazıları ("Seri x3", "Kusursuz!") HUD'a bağla, "boş görünen" sabit bir yere değil: uzun ekranda oyun
  alanı o boşluğu kaplar. Oyun alanının üst sınırı ile yazı aynı `topInset` değerine bağlı olsun.
- Önce dikeyi tasarla; yatayı destekliyorsan ikisinde de ekran görüntüsü al.

## 8. Derinlik oyuncunun kararından gelir

- **Oyuncu seçer, oyun kendiliğinden oynamaz:** seç → hedefe koy; uygun hedefler vurgulanır. "Basınca kendi
  gidiyor" ve "yalnız gaza basılıyor" hissi veren tasarım derin değildir. Dokunulacak ve durulacak yerler net
  işaretlenir.
- **Hamlenin sonucunu önizle:** seçince etkisini göster (ulaşılacak kareler, alınacak puan, açılacak yol).
  Bilgiyle verilen karar derinliktir; kör atış şanstır.
- **Rakip düşünür:** yapay zekâ rakibin en az üç kademesi olsun (rastgele hata yapan, açgözlü, ileriye bakan)
  ve kademe ilerlemeyle açılsın. Rakibin hamlesini oyuncunun izleyebileceği hızda oynat.
- **Mekanikleri yavaş aç:** bölümlü oyunda tanıtım kartlı yeni mekanikler (ör. 8., 14., 20. bölüm), sonra
  karışık ritim (zor / çok zor / nefes bölümü). Bölümler görsel ve mekanik olarak ayrışsın; "hepsi birbirine
  benziyor" en sık şikâyettir.
- **Birden çok geçerli strateji bırak:** her bölümü tek doğru sırayla çözdüren tasarım bulmacadır, oyun
  değildir. Risk alana daha çok ödül, güvenli oynayana daha az.
- **Uzun hedef koy:** lig / kat ilerlemesi, toplanan set, açılan bölge. Oyuncu oturumu kapatırken bir sonrakinde
  ne yapacağını bilmeli.

## 9. Zorluğu ölç, tahmin etme

"Çok kolay" ve "bölümler ardışık zorlaşmıyor" en sık gelen geri bildirimdir ve his ile düzeltilemez.

- Oyunun kurallarını **görselsiz** koşturan bir `simulate(level, policy)` yaz (Lua ya da Python; kuralların
  aynısı). Rastgele, açgözlü ve akıllı oyuncu politikalarıyla bölüm başına yüzlerce koşu yap; kazanma oranını
  tabloya dök.
- Hedef: yaklaşık 10. bölümden sonra rastgele oyuncu çoğunlukla kaybeder, akıllı oyuncu kazanır.
- Bulmacada her bölümün çözülebilirliğini bir çözücüyle (BFS vb.) **kanıtla**; kanıtlanamayan bölüm üretilmez.
- Bölüm üreticisine sayısal bir zorluk ölçüsü koy, hedef bir eğri tanımla (sürekli artan + her 5. bölüm zor,
  her 10. bölüm çok zor + ardından nefes bölümü) ve onarlı ortalamaların arttığını yayından önce yazdır.
  Üretici adayları bu ölçüye göre seçsin.
- Gerçek zamanlı oyunda hedef değerleri (süre, hız, düşman sayısı) benzetimle **kalibre et**.
- Tohumlu rastgelelik kullan (`Rand.seed`): aynı bölüm her cihazda aynı çıkar, hata yeniden üretilebilir.

## 10. Analitik olayları

| Olay | Alanlar |
| --- | --- |
| `run_start` | lvl, runs |
| `run_end` | score, coins, lvl, win |
| `level_up` | lvl |
| `ad_rewarded` | place (revive / double / gift / hint), ok |
| `shop_buy` | item, price |
| `mission_claim` | id, tier |
| `tutorial_done` | — |

`Game.ready / level / over` kendi olaylarını yollar; yukarıdakiler `Analytics.report` ile gider.

## 11. Teşhis paneli

Cihazda günlük okunamayabilir. Deneme sürümünde menüde gizli bir **Teşhis** düğmesi tut: sayfalı günlük ekranı,
**SDK denemesi** (oyunun kullandığı her platform çağrısını çağırır; cevabı, gecikmesini, 6 sn'de cevap yoksa
onu yazar) ve yakalanmamış hatayı ekrana basan bir sarmalayıcı. Performans satırı da buradadır
([performance.md](performance.md)). Platformun belgeyle uyuşmayan davranışlarını not al. Yayından önce kapat.

## 12. Meta kit iskeleti

```
class Meta:
  cfg; save; loaded = false; mode = "menu"; modal = none; run = {}; revived = false; busy = false; rewardQueue = []

  init(cfg):
    this.cfg = cfg; save = defaults(); fixMissions(); menu()
    platform.language(l => if save.lang == auto: setLang(l))
    platform.load(cfg.saveKey, (ok, s) => {                 // açılışı bekletmez
      if not ok: retry later; return                        // okunamadı: YAZMA (offline.md)
      earned = save.coins; if s: save = decode(s); save.coins += earned
      loaded = true; fixMissions(); persist(); refresh(); emit("skin", save.skin) })

  persist(): if loaded: platform.save(cfg.saveKey, encode(save))

  menu(): mode = "menu"; revived = false; showPreview(true); refresh()
  play(): run = {}; showPreview(false); if save.tut == 0: open("tutorial"); mode = "play"; report("run_start")
  stat(k, v = 1, how = "sum"): run[k] = how == "max" ? max(run[k], v) : how == "set" ? v : run[k] + v
  gameOver(o): ... (4. bölüm)

  rewarded(label, onOk):
    if busy: return; busy = true; setText(label, "YÜKLENİYOR...")
    platform.showRewarded(label, ok => { busy = false; restoreText(label); report("ad_rewarded", {label, ok})
                                          ok ? onOk() : toast("Reklam şu an hazır değil") })   // 60 sn zaman aşımı

  reward(amount, title):                          // seviye / sandık
    if modal != none: rewardQueue.push(...); return
    open("reward") ...  AL -> addCoins(a); 2 KAT AL -> rewarded(..., () => addCoins(2a))
  closeModal(): modal = none; if rewardQueue: reward(rewardQueue.shift())

  press(x, y) -> bool:                            // true = dokunma kitin
    if busy: return true
    if modal: handleModal(x, y); return true
    switch mode:
      menu:    OYNA -> emit("play"); dok -> pencere aç / sandık / ses; else false
      play:    duraklat -> emit("pause"); open("pause"); else false
      offer:   if offerT < 0.3: return true; DEVAM -> rewarded(() => { revived = true; mode = "play"; emit("revive") })
               HAYIR -> finishRun; showResults; return true
      results: 2 KAT -> rewarded(addCoins(res.coins)); TEKRAR -> emit("retry"); MENÜ -> emit("home"); menu(); return true
  blocking(): modal != none or mode in (offer, results) or busy
  update(dt): tweens; toast timer; if mode == offer: countdown 5 s -> declineOffer()
```

Sözde koddur: Lua'ya çevirirken her işlevi tek dosyada, global olmayan bir tabloda topla ve oyunla yalnız
`Events` üzerinden konuştur.

## 13. Teslim öncesi kontrol listesi

- [ ] Fikir 1. bölümdeki testten geçti; asgari kapsamın tamamı var.
- [ ] Menü: oyun adı, OYNA, beşli dok, arkada canlı oyun sahnesi; platform düğmesinin alanı boş.
- [ ] İlk oyunda eğitim penceresi; yeni mekanik kendi tanıtım kartıyla.
- [ ] HUD en çok 4 öğe ve duraklat; arka plana geçince kendiliğinden duraklatma.
- [ ] Oyun sonu: devam teklifi (anlamlıysa, bir kez), sonuç ekranı, rekor konfetisi, 2 kat altın.
- [ ] Üç aktif görev oyunun istatistiklerine bağlı (en az biri oyuna özel).
- [ ] Hediye sandığı, mağaza, seviye ödülü; ödüller kuyrukla.
- [ ] Sıralama: oyuncu her zaman görünür.
- [ ] Yalnız ödüllü reklam, yalnız düğmeyle; şans sonucu yeniden denettirilmiyor; 60 sn zaman aşımı.
- [ ] Kayıt okunmadan yazılmıyor; kapatıp açınca altın / seviye / görünüm duruyor; internetsiz açılıp oynanıyor.
- [ ] İki dil; dil değişince bütün metinler değişiyor.
- [ ] Rakip yapay zekânın kademeleri var ya da bölüm zorluğu benzetimle ölçüldü; çözülebilirlik kanıtlı.
- [ ] Kendi teması, stil dosyası ve his tablosu var ([design.md](design.md)).
- [ ] Cihazda performans kabul sınırlarının içinde ([performance.md](performance.md)); teşhis paneli yayında kapalı.
- [ ] Analitik olayları gidiyor.
