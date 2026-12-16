# Player kuralları: oyunu yazan becerilerde

Bu beceri kod yazdırmaz. Player'ın köprü, ekran, dokunma ve paket kuralları bu yüzden burada değil, oyunu yazan
becerilerdedir:

| Motor | Beceri | Dosyalar |
| --- | --- | --- |
| Godot 4.6.1 | `gametegra-godot` | `references/platform.md`, `references/godot.md` |
| Unity 2022.3 | `gametegra-unity` | `references/platform.md`, `references/unity.md` |

Bu becerideki bir başvuru `platform.md` dediğinde o dosyalardan motoruna uyanı kastedilir. Rolün için bilmen
gereken kadarı iki motorda da aynıdır:

- Oyun, uygulamanın içindeki **native player**'da açılır; mantığı Lua 5.4 ile yazılır.
- Player kapalı bir ortamdır: oyun yalnız player'ın açtığı köprüyü ve SDK'yı kullanır; çalışma anında kaynak
  yüklenmez. Görünen ve duyulan her şey pakette hazır durur.
- Tek bir `Update` 0,5 saniyeyi aşarsa player oyunu kapatır; ağır iş karelere bölünür.
- Güvenli alan ve uygulamanın menü düğmesinin köşesi boş bırakılır ([sdk.md](sdk.md) 5. bölüm).

Bir ad, imza ya da sınır gerekiyorsa tahmin etme: geliştiriciye sor ya da motorun becerisini aç.
