# Cep Ligi — durum (26.12.2026, sürüm 0.10.7)

Godot 4.7.2, 3D, Compatibility. Kafesli sahada 4'e 4 arcade futbol. Görseller kodla üretilir; maç sesleri gerçek kayıt (`ses/`, 0.9.0); müzik `muzik/kafes.ogg` (CC0, 0.3.1), Ayarlar'dan kapatılır.

- **Tamamlanma (tahmin):** %85. 1–5. aşamalar yazıldı ve çalıştırıldı; oyun kolu denenmedi.
- **Değerlendirme:** 18.12.2026 (genel 6,2/10).
- **Son yedek:** `_yedek\mini-futbol_20261218-235921_gorsel-yenileme.zip`
- **Yayın görselleri:** `yayin-gorsel\` (7 dosya; kapak/ikon/afiş `araclar\yayin_uret.tscn` ile üretilir).

## Sesler (0.9.0, 23.12.2026)

- `ses/` 17 OGG (~430 KB), kaynak ve lisans `ses/KAYNAK.txt`. `ses.gd` içinde dizi verilen sesten her çalışta biri seçilir. Yalnız top sekmesi (`zip`) ve menü tıkı kodla üretilir.
- Seviyeler eski sentez seslerin en gür 50 ms değerine eşitlendi. Kayıtlar grafikle seçildi, kulakla dinlenmedi.

## Ara sahneler (0.8.0, 23.12.2026)

- `scripts/oyun/ara_sahne.gd` (bant, yazı, geçme; bütün Godot oyunlarında aynı dosya), `scripts/oyun/sahneler.gd` (sahneler, kupanın modeli). Giriş ilk tek kişilik maçta, final öncesi, ilk galibiyet ve ilk yenilgi birer kez; kupayı kaldırma her kupada. İki kişilik maçta ve antrenmanda açılmaz; `durum == "sahne"` iken maç ilerlemez.
- Dar ekranda sahnenin görüş açısı büyür (`_bak`).

## Pas zinciri (0.3.0, 22.12.2026)

- Rakip kapmadan art arda 3 isabetli pas (en az 3 m) topu kor yapar. Sonraki şut %15 hızlı, daha isabetli; kaleci tutamaz, yalnız çeler.
- Rakip kaparsa, kaleci alırsa ya da şut çekilirse zincir biter; 8 sn pas gelmezse bir kademe soğur.
- Gösterge: skorun iki yanında üçer nokta, ısınan ve iz bırakan top, "KOR TOP!" ve "KOR GOL!" yazıları, maç sonunda kor şut sayısı.
- Paslar artık daha sert gider (yere varış hızı 5 yerine 8,5 m/s): yapay zekâ maçlarında isabet %49'dan %64'e çıktı, pas sayısı 374'ten 523'e (12 maç). Gol ortalaması aynı kaldı (3,8).
- Pas yoldayken yön verilmezse seçili oyuncu topu kendisi karşılar.
- Yapay zekâ da zincir kurar (yaklaşık üç maçta iki kor şut) ve kor topla daha uzaktan vurur.

## Görsel yenileme (18.12.2026)

- Yön: "öğleden sonra mahalle stadı" — krem-kum beton, koyu adaçayı çim, lacivert kontur, tek vurgu limon sarısı (#ffd23f). Palet `scripts/oyun/palet.gd`.
- Kontur: `shaders/kontur.gdshader` (toon malzemesinin ikinci geçişi).
- Kontrol satırı büyüdü, koyu zemin aldı.
- Ölçüm: 60 FPS, GPU 6,7 ms, 48–53 MB, 270 çizim. Testler 34/34. Kapak/ikon/afiş ve ekran-1..4 yenilendi.
- Sürüm önerisi: **0.2.0** (README'ye "görsel yenileme: yeni palet, konturlu oyuncular, okunur kontrol satırı" notu; README ana oturumda).
- Denenmeyen: web dışa aktarımında kontur geçişi (yerelde çalışıyor), oyun kolu, kulakla ses.

## Çalıştırma

```powershell
godot --path .
```

- Testler: `godot --headless --path . --script res://tests/test_cekirdek.gd` (45/45 geçiyor; `-- test_maclar` gibi adla bölünebilir)
- Senaryolar: `-- --oto=mac` (`antrenman`, `boyut`, `iki`, `perf`); profiller: `-- --profil=siradan,acemi,... --etiket=x`

## Doğrulanan

- Modlar: bilgisayara karşı, Cep Kupası (3 tur, kayıtlı, yarı final/finalde bir yeniden oynama hakkı), 2 kişi karşı karşıya, 2 kişi aynı takım, antrenman, duraklatma, maç sonu istatistikleri.
- Pas, ara pası, aşırtma, şarjlı şut, vole/röveşata, kayma, kaleci; altın gol; gol sonrası ağır çekim ve tekrar.
- Yapay zekâ 3 seviye: orta-orta 12 maçta 3,8 gol/maç; zor-kolay 32-0; zor kaleci köşe şutlarının %76'sını kurtarıyor.
- 60 FPS sabit (dikey eşitleme kapalı + 60 sınır; açıkken bu makinede 30'a kilitleniyordu), GPU 9,1 ms, ~55 MB.
- 960×540, 640×360, 1600×900 pencerede çalışıyor; gece modu; bozuk kayıt, hızlı tıklama, pencere değişimi sağlam.

## Bilinen eksik

- Oyun kolu denenmedi (kod var). Ses kulakla dinlenmedi.
- İçerik az (4 takım, 1 stadyum); paylaşma yok.

## Dokunmatik (v0.4.0, 22.12.2026)
- `dokunmatik.gd` dokunuşu klavye tuşuna çevirir; düğmeler `ana.gd`/`main.gd` içindeki `_dokun_duzen` ile seçilir. Üretilen tuşlar `ekran_tusu` meta işareti taşır (cihaz no değiştirilirse InputMap eşleşmez).
- 844x390 ve dik ekran benzetiminde denendi; gerçek telefonda denenmedi.

## Dil, ses, paylaşma (v0.5.0, 22.12.2026)
- dokunmatik.gd ile aynı klasördeki `ortak.gd`, `dil.gd`, `ceviri.gd`. Kodda Türkçe metin anahtardır; yeni metin ekleyince `ceviri` tablosuna İngilizcesi de eklenir (`#` sayı, `{}` herhangi metin, sıra aynı kalmalı).
- Çevrilmemiş metinler: `godot --path . -- --dil=en` kapanırken `EKSIK` satırı yazar.

## v0.6.0 (22.12.2026)
- Üç yeni stadyum: Kar Yaylası (top uzun kayar), Sahil (kumda çabuk durur) ve Çatı Katı (çok seker); sırayla ya da Ayarlar'dan seçerek. Ayrıca telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- Stadyumlar: `Saha.STADLAR` (görünüm) ve `Mac.ZEMINLER` (top davranışı) aynı sırada. Ayar `stad`: -1 sırayla. Kupa turları `KUPA_STAD`. Ölçüm (`test_stadyumlar`, 8'er bot maçı): 3,6-3,9 gol/maç; dördünde de 57-58 kare/sn. Görüntü: `-- --oto=stad`.
- Dokunmatikte ayrı metin: çeviri tablosunda `DOKUNMA`. Paylaşma düğmesi tıklanarak denendi.

## v0.6.1 (22.12.2026)
- Kupa ekranında tarayıcıda boş kutu çıkan işaret düzeltildi; maç sonunda paylaş düğmesi kontrol satırıyla çakışmıyor.

## v0.6.2 (22.12.2026)
- Tablette akıcılık: oyuncular tek ağda birleşti, görünmeyen gökyüzü yansıması kapatıldı. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.

## v0.7.0 (23.12.2026)
- Stadyuma göre top: Mahalle ve Kar Yaylası'nda futbol, Sahil'de voleybol, Çatı Katı'nda basketbol topu. Davranışı değişmedi. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.

## v0.7.1 (23.12.2026)
- Tek kişide ok tuşları da koşturur.

## v0.8.0 (23.12.2026)
- Kısa ara sahneler: mahalle sahasından kupaya giriş, final öncesi ve kupanın iki sonu. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.

## v0.10.0 (23.12.2026): market

- Menüde ve maç sonunda **Market** (`scripts/oyun/market.gd` ortak bileşen; ürünler, eşikler, kazanç ve resimler `scripts/oyun/urunler.gd`). Kayıt `kayit.json` içinde `market` = para, puan, al, sec, gor.
- **Para: jeton.** Galibiyet 6/9/13 (rakibin zorluğu), beraberlik 3/4/6, yenilgi 2, gol başına 1 (en çok 5), kupayı almak +15, karşılıklı iki kişilik maç 3.
- **Seviye puanı:** galibiyet 20/25/30, beraberlik 10, yenilgi 6, gol 2, kupa 50. Eski kayıttaki maçlar ve kupalar ilk açılışta puana çevrilir.
- Güçler `Mac.takviye[0]` ile işler: yalnız bilgisayara karşı, kupa, aynı takımda iki kişi ve antrenmanda. Karşılıklı maçta boş kalır; top, kutlama ve giysi yalnız görünüştür.
- Limonata, pudra ve avans maç başında birer tane harcanır (`market.kullan(id, 1)`); duraklatıp yeniden başlatınca geri istenmez. Uzatma levhası ve ek tur bileti yalnız işe yaradığında harcanır.
- Web'de `use_custom_user_dir.web=false`: tarayıcıda kayıt sayfa yenilenince siliniyordu.
- Deneme: `-- --oto=market` (`--dil=en` ile de). `--oto` denemeleri artık `user://oto.json`'a yazar, oyuncunun kaydına dokunmaz.
- **Kademe:** ürünün `kd` alanı (yok: Standart, `n` Nadir, `a` Altın, `e` Efsane). Efsane parayla alınmaz, `Urunler.basari()` doğruysa parasız açılır: disko topu zor rakibi yenince, kupa tacı Cep Kupası'nı kazanınca.
- Denge (bot orta, 24'er maç, galibiyet-yenilgi): ürünsüz ortaya karşı 11-13, zora karşı 1-23; birkaç ürünle 16-8 ve 5-19; bütün kalıcılar, limonata ve pudrayla 22-2 ve 14-10. Zor rakip her şey alınınca da yeniyor.

## v0.10.1 (23.12.2026): maç sayımı düzeltmesi ve Android
- Karakter testinin iki bulgusu düzeltildi: ilk yenilgi ara sahnesi maçı "oyun" durumunda bırakıyor, maç yeniden bitip ikinci kez yazılıyordu; hiç oynanmayan maç 2 jeton veriyordu (`_oynadi`).
- Android: `ortak.gd` geri tuşu (ana menüde çıkar, başka yerde Esc), arkaya atılınca duraklatma, paylaşma menüsü, "Görüntü" ayarı, gizlilik metni. Paket betiği `D:\Claude Code\android\godot-yap.py` (`--dene` hızlı deneme APK'sı); izin yok, satış kodu yok. Kullanılmayan dosya bulunmadı.
- Paket adı `io.github.furkiozknn.cepligi`. Uygulamada iki kişilik seçenekler ve Çıkış yok.
- Telefon düzeltmeleri (altı oyunda ortak): geri ve ses tuşları klavye sayılmaz (`klavye()`; yoksa ekran düğmeleri kalkıyordu), kaynaklar penceresini açan dokunuş onu kapatmaz.
- Galaxy Tab A7: maçta 51-52 kare/sn (menü 45); "Hafif" görüntü kazandırmıyor, sınır çizim çağrıları. İlk açılış kurulumdan sonra bir kez uzun sürer, sonrakiler 2-4 sn.

## v0.10.2 (23.12.2026): oynanmayan maç
- v0.10.1'deki düzeltme eksikti: `_oynadi`, `_pas_karsila` komuta hareket yazdıktan sonra bakıyordu. Takım arkadaşının pasına kendiliğinden koşan oyuncu "oynadı" sayılıyor, tuşsuz maç yine 2 jeton veriyordu. Denetim yardımdan önceye alındı.

## v0.10.3 (23.12.2026): karakter testinin önerileri
- `ayar["zorluk"]` varsayılanı 0 (Kolay); kayıtlı oyuncunun seçimi değişmez.
- Yenilgide `_hedef()`: seviyesi açılmış ürünlerden jetonu en yakın olanı yazar. "Kolay'da Dene" / "Orta'da Dene" (`kolaylas`) zorluğu bir kademe indirip yeni maç açar; kupada ve Kolay'da çıkmaz.
- Ana menü paneli 16 piksel daraldı: sağ üstteki dil düğmesi panele değiyordu.
- Ortak `market.gd`: alınmış üründe sıradaki kademe seviyeye takılıysa kart sönmez, düğme "Alındı" yazar.

## İlk dakika (25.12.2026, v0.10.6 ile yayında)
- Şut tuşu yalnız top rakipteyken ve 5 m içindeyken kaydırır (`Girdi.rakipte`, `KAYMA_MENZIL`). Top bizdeyken ya da pas yoldayken basılan şut 0,7 sn bekler, rakip yarıda top gelince çekilir (`erken`). Şut'a sürekli basan denemede yerde geçen süre %35'ten %16'ya indi. Bilgisayarın oynayışı değişmedi.
- Dokunmatikte düğmeler top rakipteyken "Kay" ve "Değiştir" yazar.
- Büyük yazılar (`arayuz.olay`) istenen süre kadar kalır: `set_parallel` beklemeyi de paralel yapıyor, hepsi yarım saniyede sönüyordu. Yazılar yukarı alındı, ortadaki oyuncuyu örtmüyor.
- İlk stadyumda maç başında takımın adı ve hangi kaleye oynadığın yazar; tek kişide oyuncunun üstünde "SEN" yazar.
- Gol tekrarında yalnız golün kendisi ağır çekim (golden santraya 9,7 yerine 8,1 sn); tekrar yazısının altında nasıl geçileceği yazar.

## v0.10.4 (24.12.2026): telefon menüsü
- `arayuz.parmak` (`ortak.dokunma`): menü 836 birim geniş, düğmeler ikişer dizilir, 72 birim (36 dp), aralarında 10-12 birim. "geri" ve düğme sayısı tekse ilk düğme tam satırdır (`menu_goster`). Uzun yazı `_yarim()` ile küçülür. Klavye ve oyun kolu düzeni aynı.
- `parmak_sec()` düzen değişince menüyü yeniden kurar, gizliyse gizli bırakır; basılı düğme varken beklenir.
- Kontroller: telefonda oyun kolu ve "Esc / Start" satırı yerine "Sağ üstteki II oyunu durdurur." (`ceviri.gd` DOKUNMA); Android'de ikinci oyuncu satırı yok.
- Test: `test_parmak_menu`.

## v0.10.5 (25.12.2026)
- Golden hemen sonra maçı yeniden başlatınca eski maçın gol tekrarı artık oynamaz. Telefonda Ayarlar, Kontroller ve Kupa ekranında geri tuşu sayfadan çıkarmaz, menüye döndürür. İngilizce kupa ekranında Türkçe kalan yazılar çevrildi, Çınarlar takımının İngilizce adı SYCAMORES oldu.

## v0.10.6 (25.12.2026)
- Şut tuşu, top sizdeyken ya da pas yoldayken oyuncuyu artık yere yatırmaz, top gelince vurur. Telefonda düğmeler top rakipteyken Kay ve Değiştir yazar. İlk maçta takımın adı ve hangi kaleye oynadığın yazar, oyuncunun üstünde SEN görünür. Gol yazısı okunacak kadar kalır, gol tekrarı kısaldı.

## İlk açılış (v0.10.7)

- İlk açılış 57-59 sn'den 9 sn'ye indi (temiz Chrome, geliştirme bilgisayarı, üçer ölçüm). Kayıtlı açılış değişmedi (3-4 sn). İlk maça basınca gelen 9 sn'lik donma 1,5 sn oldu.
- Neden: Godot 4.7, ışıklı her malzeme için hiç çizilmeyen dört hazır program derliyor; alan ışığı kodu yüzünden ikisi 4-5 sn sürüyor. Oyunda 14 ağır program vardı (12 açılışta, 2 ilk maçta), hiç kalmadı.
- Çözüm: malzemeler `unshaded`; güneşi ve ortam ışığını `shaders/isik.gdshaderinc` hesaplar, değerleri `saha.gd` içinde `gece_ayarla()` verir. Projektör başlığı `shaders/lamba.gdshader`. Motorun kendi malzemesi için `project.godot`: en çok 2 ışık, köşe başına ışık.
- Yeni malzeme bu dosyayı kullanmalı: ışıklı bir `StandardMaterial3D` hem açılışı uzatır hem köşe başına ışıkla farklı görünür. Sonradan eklenen lamba (Omni, Spot) bu malzemeleri aydınlatmaz.
- Görüntü 0.10.6 ile aynı: dondurulmuş 38 karede (dört stat, gündüz ve gece, kupa, kaleci, telefon boyu) fark en çok 1/255. Kare başına ekran kartı süresi aynı (14 ms). Testler 99/99.
- Tablette (Galaxy Tab A7, Chrome) eskisiyle aynı adımlarla denendi: ilk açılış 22,5 → 17,5 sn, sonraki 20 → 12,5 sn (birer ölçüm); sekiz donmuş karede fark en çok 2/255, hata yok. Maç hızı kıyaslanamadı: ölçüm anında yenide gol tekrarı, eskide oyun vardı (49 ve 36 kare).
- Denenmedi: gerçek telefon, Firefox, Safari.

## v0.10.7 (26.12.2026)
- İlk açılış çok kısaldı: deneme bilgisayarında 58 saniyeden 9 saniyeye, tablette 22 saniyeden 17 saniyeye indi. İlk maça basınca gelen donma da kısaldı. Görüntü ve kurallar aynı.
