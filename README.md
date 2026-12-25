# Cep Ligi

*English:* free browser game, [play it here](https://furkiozknn.github.io/cep-ligi/). The menu has a Türkçe/English button.

**Oyna / Play:** https://furkiozknn.github.io/cep-ligi/ · [itch.io](https://furkiozknn.itch.io/cep-ligi)

Kafesli sahada 4'e 4 arcade futbol. Pas ver, ara pası at, aşırt, şutu basılı tutup güçlendir; top duvardan
seker, oyun durmaz. Bilgisayara karşı, üç turluk Cep Kupası, iki kişilik modlar ve antrenman var. Godot 4.7 ile
yapıldı; görseller ve ses efektlerinin çoğu kodla üretilir; müzik ve toplar hazırdır (CC0).

A 4-a-side arcade football game in a walled cage pitch, made with Godot 4.7: pass, through-ball, lob and charge
your shot; three passes in a row set the ball ablaze for a harder strike; the ball bounces off the walls and play never stops. Versus AI, a three-round cup, two local
two-player modes and practice.

![Cep Ligi](yayin-gorsel/ekran-2.png)

## Kontroller

| Eylem | 1. oyuncu | 2. oyuncu | Oyun kolu |
|---|---|---|---|
| Hareket | W A S D (tek kişide oklar da olur) | Ok tuşları | Sol çubuk |
| Koş | Shift | Numpad 0 ya da / | RB / RT |
| Pas | J | Numpad 1 ya da , | A |
| Şut (basılı tut = güçlü) | K | Numpad 2 ya da . | B |
| Ara pası | L | Numpad 3 ya da M | Y |
| Aşırtma | I | Numpad 5 ya da ; | X |
| Duraklat | Esc | Esc | Start |

Top rakipteyken şut tuşu kayarak müdahale, pas tuşu oyuncu değiştirir. Havadaki topa şut vole ya da röveşata olur.

## Özellikler

- Elle yazılmış top fiziği: sürtünme, sekme, direk, duvar, ağ
- **Pas zinciri:** rakip kapmadan art arda üç pas topu kor yapar; sonraki şut daha sert gider ve kaleci onu tutamaz
- Üç zorlukta yapay zekâ, dört takım, gece modu
- Cep Kupası (kayıtlı), altın gol, gol sonrası ağır çekim tekrar, maç sonu istatistikleri
- İki kişi karşı karşıya ya da aynı takımda (aynı klavye)
- Market: maçlardan ve golden gelen jetonla alınan ürünler, dört kademede: Standart, Nadir, Altın ve yalnız başarıyla açılan Efsane; seviye kilidi ve alım sınırı var. Karşılıklı iki kişilik maçta yalnız görünüş ürünleri kalır

## Çalıştırma

Godot 4.7 ile projeyi aç ya da:

```
godot --path .
```

Testler:

```
godot --headless --path . --script res://tests/test_cekirdek.gd
```

## Bilinen eksikler

Prototip. Oyun kolu gerçek cihazla denenmedi; tek stadyum ve dört takım var. Ayrıntı: [DURUM.md](DURUM.md).

## Sürüm

- `v0.1.0`: ilk oynanabilir prototip ve tarayıcı (web) sürümü.
- `v0.2.0`: görsel yenileme. Yeni renk paleti (tek dosyada), konturlu oyuncular, top ve direkler, sadeleşen tribün, koyu zeminli okunur kontrol satırı.
- `v0.3.0`: pas zinciri ve kor top.
- `v0.3.1`: müzik ve müzik ayarı.
- `v0.4.0`: telefon ve tablette ekran tuşları (yön çubuğu, düğmeler, duraklatma).
- `v0.5.0`: İngilizce arayüz (menüdeki düğme), genel ses seviyesi ve oyun sonunda skor paylaşma.
- `v0.5.1`: itch.io tam ekran düğmesi sağ alttaki ses ve paylaş düğmelerini örtmüyor.
- `v0.6.0`: üç yeni stadyum: Kar Yaylası (top uzun kayar), Sahil (kumda çabuk durur) ve Çatı Katı (çok seker); sırayla ya da Ayarlar'dan seçerek. Ayrıca telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- `v0.6.1`: kupa ekranında tarayıcıda boş kutu çıkan işaret düzeltildi; maç sonunda paylaş düğmesi kontrol satırıyla çakışmıyor.
- `v0.6.2`: tablette akıcılık: oyuncular tek ağda birleşti, görünmeyen gökyüzü yansıması kapatıldı. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.
- `v0.7.0`: stadyuma göre top: Mahalle ve Kar Yaylası'nda futbol, Sahil'de voleybol, Çatı Katı'nda basketbol topu. Davranışı değişmedi. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.
- `v0.7.1`: tek kişide ok tuşları da koşturur.
- `v0.8.0`: kısa ara sahneler: mahalle sahasından kupaya giriş, final öncesi ve kupanın iki sonu. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.
- `v0.9.0`: gerçek ses kayıtları: tribün uğultusu ve gol coşkusu, hakem düdüğü (maç sonunda uzun), topa vuruş, file, direk ve kayma.
- `v0.10.0`: market açıldı: 20 ürün, seviye kilidi ve alım sınırı var, maçlardan kazanılan jetonla alınır. Ürünler Standart, Nadir, Altın ve Efsane; Efsane parayla alınmaz, başarıyla açılır. Kor fitili, mıknatıs tabanlık, vole defteri, karpuz ve disko top, konfeti, kıvılcım fıskiyesi, taç ve altın forma bu oyuna özel. Eski maçların seviyene sayılır. Tarayıcıda kayıt artık sayfa kapanınca silinmiyor.
- `v0.10.1`: ilk yenilgide maçın iki kez sayılması düzeltildi. Hiç tuşa basılmadan biten maç jeton vermez. Android uygulaması hazırlandı.
- `v0.10.2`: hiç oynanmayan maç artık gerçekten jeton vermez; v0.10.1'de oyuncunun pasa kendiliğinden koşması oynamak sayılıyordu.
- `v0.10.3`: yeni oyuncu Kolay zorlukta başlar (Ayarlar'dan değişir). Yenilgi ekranı sıradaki ürüne kaç jeton kaldığını yazar ve bir kademe kolayda maç önerir. Alınmış ürün, sıradaki kademesi kapalı diye "Kilitli" görünmez.
- `v0.10.4`: telefonda menüler iki sütun oldu, düğmeler büyüdü ve aralandı. Kontroller sayfası dokunmatik tuşları anlatır; oyun kolu ve Esc yazmaz. Maç sonu ve kupa yazıları büyüdü.
- `v0.10.5`: golden hemen sonra maçı yeniden başlatınca eski maçın gol tekrarı artık oynamaz. Telefonda Ayarlar, Kontroller ve Kupa ekranında geri tuşu sayfadan çıkarmaz, menüye döndürür. İngilizce kupa ekranında Türkçe kalan yazılar çevrildi, Çınarlar takımının İngilizce adı SYCAMORES oldu.
- `v0.10.6`: şut tuşu, top sizdeyken ya da pas yoldayken oyuncuyu artık yere yatırmaz, top gelince vurur. Telefonda düğmeler top rakipteyken Kay ve Değiştir yazar. İlk maçta takımın adı ve hangi kaleye oynadığın yazar, oyuncunun üstünde SEN görünür. Gol yazısı okunacak kadar kalır, gol tekrarı kısaldı.
- `v0.10.7`: ilk açılış çok kısaldı: deneme bilgisayarında 58 saniyeden 9 saniyeye, tablette 22 saniyeden 17 saniyeye indi. İlk maça basınca gelen donma da kısaldı, tablette maç daha akıcı. Görüntü ve kurallar aynı.

## Lisans

Kod MIT. Bkz. [LICENSE](LICENSE).

Müzik: "Sketchbook 2024-08-01", Abstraction (Tallbeard Studios), [FREE Music Loop Bundle](https://tallbeard.itch.io/music-loop-bundle), CC0. Ayrıntı: `muzik/KAYNAK.txt`.

Toplar: Loafbrr, [Balls](https://loafbrr.itch.io/balls), CC0. Ayrıntı: `top/KAYNAK.txt`.

Sesler (ayrıntı `ses/KAYNAK.txt`): tribün [Free Crowd Cheering Sounds](https://gregor-quendel.itch.io/free-crowd-cheering-sounds), Gregor Quendel, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); düdük ve seyirci tepkisi Work With Sounds (Konrad Gutkowski, Torsten Nilsson), Wikimedia Commons, CC BY 4.0; top, file ve kayma [400 Sounds Pack](https://ci.itch.io/400-sounds-pack), Ci, CC0; direk Anthousai, Freesound, CC0. Kayıtlar kesildi ve seviyeleri eşitlendi.
