# GameTegra Skills

GameTegra uygulamasında çalışan oyunları yapay zekâ ajanlarıyla yapmak için altı beceri (skill). Tek bir ajan
oyunu baştan sona yapabilir (geliştirici becerisi yeter); bir ekipte her role kendi becerisi verilir.

| Rol | Beceri | Ne yapar |
| --- | --- | --- |
| Lider | [`skills/gametegra-lead`](skills/gametegra-lead/SKILL.md) | Kapsamı yazar, motoru ve çok oyunculu modunu karara bağlar, işi rollere böler, teslimleri ölçütle kabul eder |
| Oyun tasarımcısı | [`skills/gametegra-game-design`](skills/gametegra-game-design/SKILL.md) | Derinlik testi, sistemler, ekran akışı, meta katman, zorluk hedefleri; çıktısı `TASARIM.md` |
| Görsel tasarımcı | [`skills/gametegra-visual-design`](skills/gametegra-visual-design/SKILL.md) | Tasarım turu, arayüz, 2B ve 3B varlıklar, his, ses, ücretsiz varlık kaynakları; çıktısı `STIL.md` ve varlıklar |
| Geliştirici (Godot) | [`skills/gametegra-godot`](skills/gametegra-godot/SKILL.md) | Godot 4.6.1 sahnesi + Lua 5.4 mantığı, `.pck` paketi. Proje şablonu, masaüstü çalıştırıcısı ve paketleme betiği içindedir |
| Geliştirici (Unity) | [`skills/gametegra-unity`](skills/gametegra-unity/SKILL.md) | Unity 2022.3 prefab'ı + Lua 5.4 mantığı, AssetBundle paketi. Player'ın beklediği sözleşmeyi ve 3B varlık hattını anlatır; şablon ve çalıştırıcı içermez |
| Testçi | [`skills/gametegra-test`](skills/gametegra-test/SKILL.md) | Koşular, kabul listeleri, performans kapısı, paket denetimi; çıktısı `TEST.md` |

İki geliştirici becerisi bir oyunu tek başına fikirden pakete götürür: derinliği olan bir tasarım, özgün bir
görsel dil, platform SDK'sının doğru kullanımı, çok oyunculu ve internetsiz oynama, deneme ve paketleme. Öteki
dört beceri aynı işi bir ekibin rollerine böler.

## Dizin yapısı

```
skills/
  gametegra-lead/            SKILL.md  references/  scripts/
  gametegra-game-design/     SKILL.md  references/  scripts/
  gametegra-visual-design/   SKILL.md  references/  scripts/
  gametegra-godot/           SKILL.md  references/  scripts/  template/
  gametegra-unity/           SKILL.md  references/  scripts/
  gametegra-test/            SKILL.md  references/  scripts/
tools/                       deponun kendi denetimi
```

Her beceri kendi klasöründe tamdır ve tek başına verilebilir: klasörün kökünde `SKILL.md`, yanında başvuruları
ve betikleri. Bir becerinin içindeki hiçbir bağlantı klasörün dışına çıkmaz.

- Ortak başvurular (`sdk.md`, `multiplayer.md`, `offline.md`, `depth.md`, `design.md`, `performance.md`) ve
  varlık betikleri altı klasörde de **aynı kopya** olarak durur. Rol becerilerinin `SKILL.md` dosyası o rolün
  hangi bölümleri okuyacağını söyler.
- Motora özgü kurallar (`platform.md`, `godot.md`, `unity.md`, `3d.md`) yalnız geliştirici becerilerindedir. Rol
  becerilerinde onların yerinde hangi beceriye bakılacağını söyleyen kısa bir dosya durur; görsel tasarım
  becerisi iki motorun 3B başvurusunu da taşır.

## Kurulum

Bir beceriyi ajanının beceri klasörüne kopyala ya da bağla. Claude Code için:

```sh
git clone https://github.com/GameTegra/Skills.git
cp -R Skills/skills/gametegra-godot ~/.claude/skills/        # kişisel; proje için: <proje>/.claude/skills/
cp -R Skills/skills/gametegra-unity ~/.claude/skills/
```

Sonra ajana oyunu anlat ("GameTegra için iki kişilik bir kart oyunu yap" gibi); beceri kendiliğinden devreye girer.

Bir ekipte her ajana yalnız kendi rolünün klasörünü ver:

| Ajan | Verilecek beceri |
| --- | --- |
| Lider | `gametegra-lead` |
| Oyun tasarımcısı | `gametegra-game-design` |
| Arayüz, 2B ve 3B tasarımcıları | `gametegra-visual-design` |
| Geliştirici | `gametegra-godot` ya da `gametegra-unity` |
| Testçi | `gametegra-test`; masaüstü çalıştırıcısının bayrakları için ayrıca `gametegra-godot` |

Klasör biçimi (`SKILL.md` + yanındaki dosyalar) beceri okuyan öteki araçlarla da aynıdır: depoyu ya da tek bir
klasörü içe aktarman yeter.

## Gerekenler

| Araç | Ne için |
| --- | --- |
| Godot **4.6.1** | Godot becerisi: çalıştırıcı ve paket. Başka sürüm reddedilir |
| Unity **2022.3.62f3** (Android ve iOS modülleri) | Unity becerisi |
| Lua 5.4 (`lua5.4`) | Oyun kurallarını ve benzetimleri bilgisayarda koşturmak |
| Python 3 | Yardımcı betikler; önizleme sayfası ve ses / görsel üretimi için `Pillow`, `numpy` |

Godot becerisinin masaüstü çalıştırıcısı üçüncü taraf bir eklenti kullanır: Lua GDExtension 0.8.2 (MIT).
`scripts/new_game.sh` onu yayın sayfasından indirir ve sha256 özetini denetler; elindeki kopyayı
`LUA_ADDON=/yol/addons/lua-gdextension` ile de verebilirsin. Eklenti bu depoda ve oyun paketinde yer almaz.

## Bilinmesi gerekenler

- Becerilerdeki player kuralları uygulamanın **Aralık 2026** kodundan okundu; Godot köprüsünün kuralları ayrıca
  player'ın masaüstünde çalıştırılan kopyasında ölçüldü (telefonda değil). Player değiştikçe kurallar da değişir.
- Yeni çok oyunculu özellikler (her zaman oda veren hızlı maç, oda daveti, Bluetooth ile yakın oyun, yetkili
  oda) uygulamanın Aralık 2026 kodundadır; yayınlanmış uygulamada henüz olmayabilir.
- Masaüstü çalıştırıcısı player'ın **taklididir**: mantığı ve köprü kurallarını dener, telefonu denemez.
  Kapsamı `skills/gametegra-godot/references/godot.md` 3. bölümde yazar.
- Varlık betikleri yalnız özgür lisanslı kaynaklara gider ve sitelerin otomatik erişim kurallarına uyar.

## Depoyu denetlemek

```sh
tools/check.sh        # Lua sözdizimi, SDK taklidinin testleri, becerilerin biçimi, ortak kopyaların eşliği, bağlantılar
```
