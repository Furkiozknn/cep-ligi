# Cep Ligi — değerlendirme (18.12.2026)

Puanlar ve "geride/denk/ileride" yargıdır; skor, şut, kare süresi, bellek ve hata sayıları ölçümdür.
Profil simülasyonu: `scripts\profil.gd` (insan yerine ayarlı yapay zekâ, 3x hız), ham veri `araclar\profil\*_ilk.json` / `*_son.json`.
Profil başına 1–5 maç oynandığı için skorlar gürültülüdür.

## Referanslar (bellekten, oynanmadı, doğrulanmadı)

Sensible Soccer, Nintendo World Cup, Super Arcade Football, Rematch.

| Ölçüt | Durum |
|---|---|
| Mekanik | Denk: pas, ara pası, aşırtma, şarjlı şut, vole/röveşata, kayarak müdahale, oyuncu değiştirme |
| Grafik | Denk (toon 3B + kontur, tek palet; retro rakiplerden ileride, Rematch'ten geride) |
| Arayüz | Denk |
| İlerleme | Geride (yalnız 3 turluk kupa, rakiplerde lig/kariyer var) |
| Zorluk | Denk: 3 seviye; zor, kolayı 8 maçta 32-0 yendi; bot insan son ölçümde zorda 7 maçın 2'sini kazandı |
| Tutma | Geride |
| Tekrar | Denk (otomatik gol tekrarı) |
| İçerik | Geride (4 takım, 1 stadyum) |
| Ücretsizlik | İleride (kilit, mağaza, reklam yok) |
| Performans | İleride: dahili grafikte sabit 60 FPS, GPU 9,1 ms, 55 MB |

Üstün olunabilecek yer: aynı klavyede 2 kişi aynı takımda + zayıf donanımda akıcılık. Bunun üstüne ilerleme eksiği kapatıldı (aşağıda 1).

## Profiller (ilk → son, puan /10: genel-eğlence-kolaylık-ilerleme-tekrar)

| Profil | İlk → son (ölçüm) | Puan | En büyük sorun → öneri |
|---|---|---|---|
| Sıradan | 1-0 G → 2-1 G (orta) | 7-7-7-5-6 | Şut her şeyi çözüyor, 18 şuta 3 pas → pas ödülü |
| Acemi | 2-1 G → 0-1 M (kolay) | 6-6-5-4-5 | Topsuz şut = kayma; 29 boş tuş → ilk maçta kısa rehber |
| Hırslı | zor 1G 2M → 1G 2M, kupa yarı finalde elendi | 7-7-6-6-6 | Kupa sonrası hedef yok → sezon/sıralama |
| Hikâye | anlatı 0 → kupa, 2 tur anlatısı | 4→6-6-7-3→5-5 | Anlatı 3 cümle → maç arası yorum |
| Kâşif | 10 seçenek bulundu, gizli içerik 0 → aynı | 6-6-7-4-5 | Saklı şey yok → gizli şut/kostüm |
| Çok harcayan | 3 maç 2G → 2G, harcanacak şey 0 | 6-6-7-4-5 | 6 dakikada her şey görülüyor → daha çok takım/stadyum |
| İdareli | 0-1 M → 3-0 G, kilit/reklam 0 | 7-7-7-5-6 | Sorun yok; içerik az |
| Yayıncı | 960×540 gece 2-1 → 3-0, tekrar var | 6-7-7-4-5 | Paylaşma/klip yok → tekrar kaydı |

**Genel: 6,2/10.** (Gerçek insan testi yok; botlar eğlenceyi ölçemez.)

## Düzeltilenler (önem sırasıyla)

1. Uzun vadeli hedef ve anlatı yoktu → **Cep Kupası**: 3 tur (kolay→orta→zor), her tur farklı rakip ve kısa hikâye, kayıtlı ilerleme, kupa sayısı, en iyi tur. Doğrulandı: hikâye ve hırslı profilleri 2'şer tur oynadı, kayıt ve sonuç ekranı çalıştı. Kısmen (içerik hâlâ az).
2. Türkçe klavyede 2. oyuncu tuşları "End / Slash/Down / BackSlash/PageDown" görünüyordu → Num tuşları çevrilmiyor, karakter tuşları harfle; ipucu satırı kısaldı ("Num 1 Num 2 Num 3 Num 5"). Ekranda doğrulandı.
3. (Değerlendirme öncesi) Zor kaleci 11 m köşe şutlarının %91'ini kurtarıyordu → atlayış menzili 0,9→0,7, hız 4,2, tepki 0,2: %76. 34/34 test geçti.

Sağlamlık (ilk ve son aynı): 5 bozuk kayıt türü hatasız, 8 hızlı maç seçimi tek maç açtı, 20 duraklatma yağmuru sorunsuz, 4 pencere boyutu (640×360–1600×900) çalıştı, 4 maçta bellek 54,6→54,8 MB, düğüm 325→323. Hata çıktısı boş.

## 2b. Varsayımsal harcama

Oyunda harcama yok, eklenmedi. Para olsaydı satabileceği: kupada "devam hakkı" (elenince turu tekrar oyna, güç sayılır),
"takım güçlendirme" (takım arkadaşları zor seviyede oynar, güç satar), forma/top görünümü (yalnız görünüm).
Üç düzey aynı becerili botla (sıradan) ayrı ayrı oynatıldı, 7'şer kupa maçı (`araclar\profil\harcama_*.json`):

| Ölçüm | Bedava | Az (1 devam) | Bol (sınırsız devam + güçlendirme) |
|---|---|---|---|
| İlk yarı finale | 1. maç | 1. maç | 1. maç |
| İlk kupa | yok (7 maçta) | 4. maç, 6,8 oyun dk | 3. maç, 4,5 oyun dk |
| Elenme / alınan devam | 2 / 0 | 2 / 1 | 2 / 2 |
| En uzun ilerlemesiz | 3 maç | 3 maç | 4 maç (kupadan sonra) |
| Takıldığı yer | final (zor), elenince 3 tur geri | aynı, devamla aşıldı | kupadan sonra yeni hedef yok |

Ölçüme dayanan: bedavanın duvarı finalde elenip çeyrek finale dönmek; alım isteği o anda doğuyor. Bol harcayan da
finali bir kez 0-4 kaybetti (beceri hâlâ önemli) ve kupadan sonra hedefsiz kaldı. Yargı: bu alım anı tasarım kusuru
(anlamsız tekrar), makul kısayol değil.

Düzeltme: her kupada yarı final ya da finalde **bir bedava "turu yeniden oyna" hakkı**. Yeniden ölçüm (bedava, son):
hak 2 kupa denemesinde de kullanıldı, finaller 0-1, 1-6, 1-4 kaybedildi; 7 maçta yine kupa yok. Duvar artık geri
düşmekten çok beceri duvarı (zor final). Bol harcayanın tüketmesine karşı uzun hedef eklenmedi (çözülmedi).
Gerçek insanın gerçek parayla davranışı test edilemedi.

## Çözülmemiş / öneri

- Pas az kullanılıyor (şut daha kârlı). Acemi için topsuz şut tuşunun kayma olması kafa karıştırıyor.
- Sıradan beceride zor final çoğu kez kaybediliyor; kupadan sonra yeni hedef yok.
- İçerik: 4 takım, 1 stadyum, sezon/lig yok. Paylaşma/klip yok. Gizli içerik yok.

## Yapılamayan testler

Gerçek insan eğlencesi ve zorluk algısı, oyun kolu, ses (kulakla), gerçek para (oyunda yok), rakip oyunları oynamak.

## Görsel yenileme (18.12.2026, gece)

- Rakip ve yorum incelemesi: `REKABET.md`. Threads referansı açılamadı.
- Tek palet (`scripts/oyun/palet.gd`), lacivert kontur geçişi (oyuncu, top, direk), sıcak güneş + soğuk toon gölge, sınırlı seyirci paleti, gökkuşağı panolar kaldırıldı.
- Alt kontrol satırı 17→19 punto, koyu zeminli (önce soluk ve küçüktü).
- Çizgi/çim kontrastı 2,8–3,6 → 3,5–4,2. FPS 60 kaldı (GPU 8,3 → 6,7 ms, çizim 163 → 270).
- Oynanış dosyalarına dokunulmadı; testler 34/34.
