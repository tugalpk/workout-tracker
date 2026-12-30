# Logger Room

Kişisel antrenman, günlük, vücut ölçüsü ve gelişim fotoğrafı takibi. SwiftUI + SwiftData, iOS 17+,
tamamen çevrimdışı. Xcode projesi/hedef adı `FitnessApp`; ana ekranda görünen ad **Logger Room**.

**Güncel sürüm: v1.8**

## Derleme ve Kurulum

**Mac olmadan (kullanılan yöntem):**
1. Kodu GitHub'a yükle. `main` dalına her yüklemede `.github/workflows/build-ipa.yml`
   bulutta bir Mac üzerinde imzasız `FitnessApp.ipa` üretir.
2. *Actions* → son çalışma → *Artifacts* → **FitnessApp-ipa**'yı indir.
3. Windows'ta Sideloadly ile kendi Apple ID'nle iPhone'a kur. Ücretsiz Apple ID ile
   imza 7 gün geçerlidir; aynı Apple ID ile yenilenince veriler korunur.

**Mac ile:** Xcode 16+ ile `FitnessApp.xcodeproj`'u aç, *Signing & Capabilities*'te
Team seç, ⌘R. Proje klasör senkronizasyonu kullanır: `FitnessApp/` içine eklenen her
`.swift` dosyası kendiliğinden derlemeye girer.

## Klasör Yapısı

```
FitnessApp/
├── .github/workflows/build-ipa.yml   Bulutta imzasız .ipa derlemesi
├── Design/logo.png                   Uygulama logosu (kaynak)
├── FitnessApp.xcodeproj/
└── FitnessApp/
    ├── FitnessApp.swift              @main + ModelContainer kurulumu
    ├── Models/
    │   ├── WorkoutDay.swift          @Model – gün kaydı (antrenman + günlük + kilo + ölçü + fotoğraf)
    │   ├── ExerciseEntry.swift       @Model – o günkü hareket
    │   ├── SetEntry.swift            @Model – set
    │   ├── ExerciseDefinition.swift  @Model – kullanıcının hareket kütüphanesi
    │   ├── MuscleGroup.swift         @Model – hedef bölge (hazır + kullanıcı eklediği)
    │   ├── Measurement.swift         @Model – vücut ölçüsü ve günlük değerleri
    │   ├── ProgressPhoto.swift       @Model – gelişim fotoğrafı (uygulama içinde saklanır)
    │   ├── WorkoutOperations.swift   Antrenman/hareket/set ekleme ve silme
    │   ├── LibraryOperations.swift   Kütüphane: bul/oluştur, yeniden adlandır, geçmiş
    │   ├── RecordOperations.swift    Kişisel rekorlar ve set önerisi
    │   ├── MuscleOperations.swift    Bölgeler: hazır bölgeler, durum ve sıralama
    │   ├── MeasurementOperations.swift  Ölçü ekleme, silme, günün değeri
    │   ├── ChartSource.swift         Grafiği çizilebilen veriler (ölçü, bölge, hareket, kilo)
    │   ├── ChartMath.swift           Grafik hesapları: günlük ortalama, hizalama, yakınlaştırma
    │   ├── DayOperations.swift       Journal ve fotoğraf işlemleri
    │   └── DraftModels.swift         Form taslakları
    ├── Utilities/
    │   ├── DateHelpers.swift         Hafta hesapları, gün filtreleme, tarih metinleri
    │   ├── Localization.swift        Dil seçimi, L("Türkçe", "English")
    │   ├── Theme.swift               Renkler, açık/koyu tema, vurgu rengi ayarları
    │   ├── RegionReminders.swift     Bölge hatırlatma bildirimleri
    │   ├── Formatting.swift          Sayı çözümleme ve biçimlendirme
    │   ├── ImageProcessing.swift     Fotoğraf küçültme + önizleme
    │   └── PreviewData.swift         Xcode önizlemeleri için örnek veri
    ├── Components/                   Takvim şeridi, hareket kartı, formlar, fotoğraf ızgarası…
    ├── Views/                        Sekmeler, sayfalar ve sheet'ler
    └── Assets.xcassets/              İkon ve vurgu rengi
```

## Mimari Notlar

- **Tek gün = tek `WorkoutDay`.** `date` her zaman 00:00'a normalize edilir. Antrenman,
  günlük notu, kilo ve fotoğraflar bu kayıtta birleşir; gün tamamen boşalınca kayıt silinir.
- **Ortak takvim:** Seçili gün `MainTabView`'da tutulur ve üç sekmeye paylaştırılır.
  Her sekme seçili haftayı tek bir `@Query` ile çeker.
- **Hareket kütüphanesi:** Her `ExerciseEntry` bir `ExerciseDefinition`'a bağlıdır;
  geçmiş, önceki seans ve bölge takibi bu bağlantı üzerinden hesaplanır.
- **Grafikler:** Hepsi `ZoomableChart` ile çizilir; yalnızca tarih ekseni yakınlaşır.
  Birden fazla seri varsa her biri kendi ortalamasına göre hizalanır (`ChartMath.levelled`).
- **Sıralama:** SwiftData ilişki dizileri sırasızdır; görüntüleme `orderIndex` ve
  `setNumber` ile yapılır.
- **Tema ve dil:** `ThemeSettings` (`@Observable`) vurgu rengini, açık/koyu tercihini ve
  dili tutar; değişince ekranlar kendiliğinden yeniden çizilir.

## Kullanım

- **Takvim:** Güne dokun; oklarla ya da şeridi kaydırarak hafta değiştir. Geri gidince
  haftanın Pazar'ı, ileri gidince Pazartesi'si, bu haftaya gelince bugün seçilir. **Bugün**
  seni bugüne döndürür. Henüz gelmemiş günler koyu görünür ama seçilebilir.
- **Antrenman:** Gün görüntüleme modunda açılır. Eklemek, düzenlemek ya da silmek için
  başlığın yanındaki **Düzenle**'ye dokun; bitince **Bitti**.
- **Hareket geçmişi:** Hareket kartının başlığına dokun.
- **Bölgeler:** My Workouts'un üstündeki satıra dokun.
- **Ölçüler:** Günlük'te kilonun altında. Notu bir kez yaz, her gün görünür. Grafik, bağlı
  bölgeler ve kayıtlar için ölçünün adına dokun.
- **Grafikler:** İki parmakla yatayda yakınlaştır, yana kaydır, değer için basılı tut.
  Karşılaştırma Günlük'te ölçülerin altında ve Bölgeler ekranında.
- **Ayarlar:** Sağ üstteki dişli: dil, görünüm, vurgu rengi, hatırlatmalar.

## Sürüm Notları

### v1.8
**Yeni**
- **Vücut ölçüleri:** Günlük'te kilonun altında. Biceps, Bel, Göğüs, Üst bacak ve Kalça hazır
  geliyor; kendi ölçünü ekleyebilir, istemediğini silebilirsin.
- Her ölçünün altında bir kez yazılan, sürekli görünen soluk bir not var (örn. antrenmandan sonra).
- Ölçüye bölge bağlanabiliyor (örn. Biceps ölçüsüne Biceps ve Triceps). Bağlı bölgelerin
  grafiği ölçünün grafiğiyle üst üste çiziliyor, istenen çizgi kapatılabiliyor.
- **Grafik karşılaştırma:** Ölçü, bölge, hareket ve vücut ağırlığından 5 taneye kadarı farklı
  renklerle üst üste konabiliyor. Her çizgi kendi ortalamasına göre aynı yüksekliğe
  hizalanıyor; gerçek değerler grafiğin altında yazıyor.
- Antrenman grafiklerinde set hacmi / ağırlık ve set seçimi (tüm setler, 1. set, 2. set…).
- Bölge ekranlarında artık grafik var.

**Değişiklikler**
- Bütün grafikler iki parmakla yalnızca yatayda yakınlaşıyor ve yana kaydırılabiliyor;
  yükseklikleri değişmiyor. Basılı tutunca o günün değeri görünüyor.
- Kilo grafiği son 90 günle sınırlı değil; geriye kaydırınca tüm kayıtlar görünüyor.

### v1.7.1
**Değişiklikler**
- Hafta değiştirince artık haftanın aynı günü seçilmiyor: geri gidince Pazar, ileri
  gidince Pazartesi, bu haftaya gelince her zaman bugün seçiliyor.

### v1.7
**Yeni**
- **Kişisel rekorlar:** Bir harekette şimdiye kadarki en yüksek ağırlığı ya da tek setteki
  en yüksek hacmi (ağırlık × tekrar) geçince ekranın üstünde kupalı bir bildirim çıkıyor.
  Eşitlemek rekor sayılmıyor; bir hareketin ilk seti yalnızca başlangıç değeri oluyor.
- Günlük'te not ya da kilo yazarken klavyenin üstünde **Bitti** butonu çıkıyor; klavyeyi kapatıyor.
- Antrenman ekranında her setin yanında o setin toplam ağırlığı yazıyor (örn. 250 kg).

**Değişiklikler**
- Yeni set artık son setin değerleriyle dolu gelmiyor. En yüksek ağırlık ve o ağırlıktaki
  en çok tekrar soluk renkte öneriliyor. Tekrarı girilmeyen set kaydedilmiyor;
  "Öneriyi kullan" öneriyi tek dokunuşla alanlara yazıyor.

### v1.6
**Yeni**
- Antrenman artık görüntüleme modunda açılıyor: "Set Ekle", "Hareket Ekle", hareket
  menüleri ve kaydırarak silme yalnızca **Düzenle**'ye basınca görünüyor.
- İçinde hareket olmayan bir antrenmanda, Düzenle'ye dokunarak eklenebileceğini söyleyen
  kısa bir not çıkıyor.

**Değişiklikler**
- Setlerdeki "tamamlandı" işareti kaldırıldı; girilen her set yapılmış sayılıyor.
  Hareket kartında artık yalnızca set sayısı yazıyor.
- Türkçe'de takvimdeki gün kısaltmaları tek harf oldu: P S Ç P C C P.

### v1.5
**Yeni**
- **Hedef bölgeler:** Yeni bir hareket ilk kez seçildiğinde hangi bölgeyi çalıştırdığı
  soruluyor. Hazır bölgeler Göğüs, Sırt, Omuz, Biceps, Triceps, Bacak, Karın ve Ön kol;
  listede olmayan bölge eklenebiliyor, bir hareket birden fazla bölgeye bağlanabiliyor.
- **Bölge takibi:** My Workouts'un üstünde en uzun süredir çalışılmayan bölge gösteriliyor.
  Bölgeler ekranında tüm bölgeler ve her bölgenin hareketleri, en uzun süredir
  yapılmayandan en yeniye sıralı.
- **Hatırlatmalar:** Bir bölge eşik kadar gündür (varsayılan 7) çalışılmadıysa akşam
  18:00'de bildirim geliyor. Ayarlar'dan açılıp kapatılıyor.
- **Dil seçimi:** Türkçe / English, anında geçiş. Tarihler, sayılar, hazır bölge ve renk
  adları da seçili dile göre yazılıyor.
- Takvimde henüz gelmemiş günler daha koyu ve sönük gösteriliyor.

### v1.3
**Yeni**
- Tema ayarları: Sistem / Koyu / Açık görünüm ve 8 vurgu rengi (varsayılan Lavanta).
- Uygulamanın adı **Logger Room** oldu; yeni biceps logosu.

### v1.2
**Yeni**
- **Journal:** Serbest not ve vücut ağırlığı, birbirinden bağımsız ve otomatik kaydediliyor;
  kilo farkı ve son 90 günün kilo grafiği.
- **Photo Library:** Galeriden ya da kamerayla fotoğraf ekleme, tarihe göre ızgara,
  tam ekran görüntüleme, önce/sonra karşılaştırma.
- Üç sekme ortak takvimi paylaşıyor.

**Düzeltmeler**
- Fotoğraf ızgarasındaki derleme hatası giderildi.

### v1.1
**Yeni**
- Hareket kütüphanesi: bir kez girilen hareket sonraki antrenmanlarda aranıp seçiliyor.
- Önceki seansın setleri yeni sete otomatik dolduruluyor.
- Hareket geçmişi ekranı: seanslar, en ağır set, tahmini 1RM, ağırlık grafiği.
- "Önceki antrenmanı tekrarla" ile geçmiş bir antrenmanı tek dokunuşla kopyalama.

### v1.0
- İlk sürüm: haftalık takvim, antrenman / hareket / set ekleme, düzenleme ve silme.
