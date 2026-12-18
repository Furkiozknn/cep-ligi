# Cep Ligi — durum (18.12.2026)

Godot 4.7.2, 3D, Compatibility. Kafesli sahada 4'e 4 arcade futbol. Görsel ve ses kodla üretilir.

- **Tamamlanma (tahmin):** %85. 1–5. aşamalar yazıldı ve çalıştırıldı; oyun kolu denenmedi.
- **Değerlendirme:** 18.12.2026, `DEGERLENDIRME.md` (genel 6,2/10).
- **Son yedek:** `_yedek\mini-futbol_20261218-235921_gorsel-yenileme.zip`
- **Yayın görselleri:** `yayin-gorsel\` (7 dosya; kapak/ikon/afiş `araclar\yayin_uret.tscn` ile üretilir).

## Görsel yenileme (18.12.2026)

- Yön: "öğleden sonra mahalle stadı" — krem-kum beton, koyu adaçayı çim, lacivert kontur, tek vurgu limon sarısı (#ffd23f). Palet `scripts/oyun/palet.gd`, ayrıntı `REKABET.md`.
- Kontur: `shaders/kontur.gdshader` (toon malzemesinin ikinci geçişi).
- Kontrol satırı büyüdü, koyu zemin aldı.
- Ölçüm: 60 FPS, GPU 6,7 ms, 48–53 MB, 270 çizim. Testler 34/34. Kapak/ikon/afiş ve ekran-1..4 yenilendi.
- Sürüm önerisi: **0.2.0** (README'ye "görsel yenileme: yeni palet, konturlu oyuncular, okunur kontrol satırı" notu; README ana oturumda).
- Denenmeyen: web dışa aktarımında kontur geçişi (yerelde çalışıyor), oyun kolu, kulakla ses.

## Çalıştırma

```powershell
godot --path "D:\Claude Code\oyunlar\mini-futbol"
```

- Testler: `godot --headless --path . --script res://tests/test_cekirdek.gd` (34/34 geçiyor)
- Senaryolar: `-- --oto=mac` (`antrenman`, `boyut`, `iki`, `perf`); profiller: `-- --profil=siradan,acemi,... --etiket=x`

## Doğrulanan

- Modlar: bilgisayara karşı, Cep Kupası (3 tur, kayıtlı, yarı final/finalde bir yeniden oynama hakkı), 2 kişi karşı karşıya, 2 kişi aynı takım, antrenman, duraklatma, maç sonu istatistikleri.
- Pas, ara pası, aşırtma, şarjlı şut, vole/röveşata, kayma, kaleci; altın gol; gol sonrası ağır çekim ve tekrar.
- Yapay zekâ 3 seviye: orta-orta 12 maçta 3,8 gol/maç; zor-kolay 32-0; zor kaleci köşe şutlarının %76'sını kurtarıyor.
- 60 FPS sabit (dikey eşitleme kapalı + 60 sınır; açıkken bu makinede 30'a kilitleniyordu), GPU 9,1 ms, ~55 MB.
- 960×540, 640×360, 1600×900 pencerede çalışıyor; gece modu; bozuk kayıt, hızlı tıklama, pencere değişimi sağlam.

## Bilinen eksik

- Oyun kolu denenmedi (kod var). Ses kulakla dinlenmedi.
- Pas az kullanılıyor; içerik az (4 takım, 1 stadyum); paylaşma yok.
