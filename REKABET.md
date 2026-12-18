# Cep Ligi — rekabet incelemesi (18.12.2026)

## Referans
- Ana oturumun verdiği Threads gönderisi: **açılamadı** (giriş sayfası). Aramada da bulunamadı.

## Rakipler (sayfası okunanlar)
| Oyun | Yer | Puan / yorum | Fiyat | Yerel çok oyunculu |
|---|---|---|---|---|
| REMATCH | Steam | %70 olumlu, 18.456 yorum | 14,99 USD | yok |
| Golazo! | Steam | %79, 199 yorum | 8,99 USD | 4 kişi |
| Super Soccer Blast | Steam | %71, 136 yorum | 7,99 USD | var |
| Sociable Soccer Champions | Steam | %53, 13 yorum | 7,99 USD | var |
| WhatAPlay Soccer | itch | — | ücretsiz | aynı klavye 2 kişi |
| Super League Football | itch | 5,0/5, 4 oy | ücretsiz | — |
| Bullitt League, Mini Football Online | itch | — | ücretsiz | çevrim içi |

CrazyGames ve Poki taranmadı. Görseller yalnız sayfa metninden değerlendirildi (görüntü indirilmedi).

## Yorum analizi
- **Övülen:** kolay arcade oynanış, belirgin görsel stil, arkadaşla kısa maç.
- **Şikâyet:** yapay zekâ ve takım arkadaşı davranışı, oyuncu değiştirme ve kontrol hissi, hata ve cila eksikliği.
  - REMATCH yorumu: "Every time they fix one exploit, they introduce two new ones".
- **İstenen:** kayıt ve devam, kariyer modu, anlatım ve ses ayarları, kişiselleştirme.

## Kendi oynayışım (canlı web sürümü, Chrome, gerçek tuş olayları)
- 10 sn'den kısa sürede açılıyor; menüden maça tek tık. Kontroller ekranı anlaşılır.
- Alt kontrol satırı küçük ve soluk.
- Araç yalnız tuşa tek basış gönderebildi; basılı tutarak hareket edilemedi, kontrol zayıf kaldı.
- Rakip ~0:45'te gol attı; tekrar ("TEKRAR") oynadı; duraklatma menüsü çalışıyor.
- Görünüm: sıradan parlak yeşil saha, rastgele renkli gökkuşağı panolar, kalabalık ve gürültülü tribün.

## 4b. Görsel analiz (önce)
- **Palet:** doymuş yeşil çim (#3d8c38 civarı), mavi-gri gök, 5 renkli panolar, gökkuşağı seyirci. Tek bir yön yok; panolar oyuncu formalarıyla yarışıyor.
- **Kontrast:** beyaz çizgi/çim 2,8–3,6; oyuncular küçük ve konturları yok, uzak kamerada kırmızı-turuncu pano ile karışıyor.
- **Kalite:** toon ışık var ama gölge tonu nötr; oyuncular düz renk kapsüller.
- **Efekt:** ağ sallanması, ağır çekim, tekrar, seyirci zıplaması iyi.
- **Akış:** 0:00 menü → 0:01 santra → 0:45 ilk gol + tekrar → 3:00 sonuç. İlk 5 dk: 1–2 maç, hepsi anlaşılır. 15. dk: Cep Kupası ilerlemesi tek hedef; yeni görsel bir şey yok.

## Fark tablosu
| Tür | Madde |
|---|---|
| Ekle | kalın konturlu toon oyuncular; tek yönlü palet; okunur kontrol satırı |
| Çıkar | gökkuşağı panolar; rastgele renkli seyirci |
| Düzelt | çim/çizgi kontrastı; seçili oyuncu vurgusunun tek renge bağlanması |
| Üstün olabileceğimiz | ücretsiz, kurulumsuz, tarayıcıda; aynı klavyede 2 kişi; zayıf donanımda 60 FPS; Türkçe |

**İlk 5:** (1) okunur kontrol satırı ✔, (2) tek palet + kontur ✔, (3) panolar sadeleşti ✔, (4) dokunmatik/oyun kolu testi — bekliyor, (5) anlatım/ses ayar ayrımı — bekliyor.

## 6b. Görsel yön
**"Öğleden sonra mahalle stadı":** sıcak krem-kum beton tribünler, koyu adaçayı çim, soğuk lavanta gölgeli toon ışık, lacivert kontur; tek vurgu limon sarısı. Diğer oyunların (neon gece, gün batımı mor, pastel turkuaz, kumsal, bej kâğıt) hiçbirine benzemez.

| Ad | Hex | Kullanım |
|---|---|---|
| KREM | #f4ecd8 | çizgi, ana yazı |
| KUM | #d9c7a3 | beton |
| LACIVERT | #1f2b47 | kontur, panel |
| DENIZ | #3d6e9e | pano, çatı |
| MERCAN | #e0614a | ikinci pano |
| ÇİM | #3f7d45 / #4a8a4e | saha şeritleri |
| **VURGU** | **#ffd23f** | seçili oyuncu, başlık, gol, şut çubuğu |

Hepsi `scripts/oyun/palet.gd` içinde; saha, seyirci, arayüz ve yayın görselleri buradan okur.

**Kontrast (sonra):** KREM/panel 14,5 · VURGU/panel 11,9 · SOLUK/panel 11,3 · KREM/düğme 9,6 · çizgi/çim 3,5–4,2 (önce 2,8–3,6).

**FPS (1280×720, `--oto=perf`, aynı makine):** önce 60 FPS, %95 16,7 ms, GPU 8,3 ms, 163 çizim · sonra 60 FPS, %95 16,7 ms, GPU 6,7 ms, 270 çizim (kontur ikinci geçişi). Maç turu: 60 FPS, en kötü kare 146 ms (ilk saniye derleme).

Oynanış ve denge değişmedi (yalnız görsel dosyalar ve renkler).
