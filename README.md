# Logger Room

Kişisel antrenman, günlük ve gelişim fotoğrafı takibi (SwiftUI + SwiftData, iOS 17+).
Xcode projesi/hedef adı `FitnessApp`; ana ekranda görünen ad **Logger Room**.

SwiftUI + SwiftData, iOS 17+, tamamen offline, koyu tema.

## Açma ve Çalıştırma

1. Mac'te **Xcode 16 veya üstü** ile `FitnessApp.xcodeproj` dosyasını aç.
2. *Signing & Capabilities* sekmesinde **Team** olarak kendi Apple ID'ni seç
   (gerekirse `PRODUCT_BUNDLE_IDENTIFIER` değerini değiştir: `com.tugalp.FitnessApp`).
3. Bir iPhone simülatörü (veya kendi iPhone'unu) seçip **⌘R**.

Proje, Xcode 16'nın *klasör senkronizasyonu* özelliğini kullanır: `FitnessApp/`
klasörüne eklediğin her `.swift` dosyası otomatik olarak derlemeye dahil olur,
`project.pbxproj` dosyasını elle düzenlemen gerekmez.

> Xcode 15 kullanıyorsan: Yeni bir *iOS App* projesi oluştur (Interface: SwiftUI,
> Storage: None), şablonun oluşturduğu `ContentView.swift` ve `…App.swift`
> dosyalarını sil, ardından buradaki `FitnessApp/` klasörünün içeriğini projeye sürükle.

## Klasör Yapısı

```
FitnessApp/
├── FitnessApp.xcodeproj/
└── FitnessApp/
    ├── FitnessApp.swift              @main + ModelContainer kurulumu
    ├── Models/
    │   ├── WorkoutDay.swift          @Model – tarih merkezli kök kayıt
    │   ├── ExerciseEntry.swift       @Model – hareket
    │   ├── SetEntry.swift            @Model – set
    │   ├── ExerciseDefinition.swift  @Model – kullanıcının hareket kütüphanesi
    │   ├── ProgressPhoto.swift       @Model – gelişim fotoğrafı (uygulama içinde saklanır)
    │   ├── DayOperations.swift       Journal ve fotoğraf işlemleri
    │   ├── LibraryOperations.swift   Kütüphane: bul/oluştur, yeniden adlandır, geçmiş
    │   ├── DraftModels.swift         Form taslakları (DraftExercise / DraftSet)
    │   └── WorkoutOperations.swift   Tüm SwiftData ekleme/silme işlemleri
    ├── Utilities/
    │   ├── DateHelpers.swift         Hafta hesapları (M T W T F S S) + gün filtreleme
    │   ├── Formatting.swift          "82,5" gibi girişlerin çözümlenmesi
    │   ├── Theme.swift               Renk paleti (#09090D, #16161D, #2A2A35)
    │   ├── ImageProcessing.swift     Fotoğraf küçültme + önizleme üretimi
    │   └── PreviewData.swift         Canvas önizlemeleri için örnek veri
    ├── Components/
    │   ├── WeekCalendarView.swift    Haftalık takvim şeridi + gün daireleri
    │   ├── ExerciseCardSection.swift Hareket kartı + set satırları (swipe-to-delete)
    │   ├── DraftExerciseSection.swift Hareket/set giriş formu (.decimalPad / .numberPad)
    │   ├── EmptyDayView.swift        ContentUnavailableView + "+ Antrenman Ekle"
    │   ├── WeekCalendarScaffold.swift Journal/Photo için ortak takvim iskeleti
    │   ├── PhotoGrid.swift           Fotoğraf küçük resmi + tarihe göre ızgara
    │   └── CameraPicker.swift        Kamera
    ├── Views/
    │   ├── MainTabView.swift         TabView: Photo Library · My Workouts · Journal
    │   ├── MyWorkoutsView.swift      Takvim + seçili gün, haftalık @Query
    │   ├── WorkoutDetailView.swift   Seçili günün antrenmanı
    │   ├── AddWorkoutSheet.swift     Yeni antrenman (başlık + hareketler + setler)
    │   ├── ExerciseFormSheet.swift   Hareket ekle / adını düzenle
    │   ├── SetFormSheet.swift        Set ekle / düzenle (−/+ butonlu)
    │   ├── ExercisePickerView.swift  Kütüphaneden hareket ara / seç / yeni ekle
    │   ├── ExerciseHistoryView.swift Hareket geçmişi, en iyi set, tahmini 1RM, grafik
    │   ├── JournalView.swift         Günlük not + vücut ağırlığı + kilo trendi
    │   ├── PhotoLibraryView.swift    Günün fotoğrafları + tüm fotoğraflar
    │   ├── PhotoViewer.swift         Tam ekran görüntüleme / silme
    │   ├── PhotoCompareView.swift    Önce / sonra karşılaştırma
    │   ├── SettingsView.swift        Tema: açık/koyu/sistem + vurgu rengi
    │   └── PlaceholderView.swift     (artık kullanılmıyor)
    └── Assets.xcassets/
```

## Mimari Notlar

- **Tek gün = tek `WorkoutDay`.** `date` her zaman 00:00'a normalize edilir.
  `WorkoutOperations.createWorkout` aynı güne ikinci kayıt açmaz, mevcut kayda ekler.
- **Haftalık filtreleme:** `MyWorkoutsView` seçili haftanın Pazartesi–Pazar aralığını
  tek bir `@Query` ile çeker. Bu sonuç hem takvimdeki noktaları hem de seçili günün
  içeriğini besler. Hafta değişince sorgu yeni aralıkla yeniden kurulur.
- **Sıralama:** SwiftData ilişki dizileri sırasızdır; görüntüleme `orderIndex` ve
  `setNumber` ile yapılır, silmeden sonra numaralar yeniden düzenlenir.
- **Cascade silme:** `WorkoutDay` → `ExerciseEntry` → `SetEntry`.
- **Faz 2/3 için hazır alanlar:** `WorkoutDay.journalNote`, `WorkoutDay.photoIdentifiers`.
  Journal ve Photo Library sekmeleri aynı `date` anahtarıyla bu kayda bağlanacak.

## Kullanım

- Takvim: günlere dokun, oklarla veya şeridi sağa/sola kaydırarak hafta değiştir.
  Sol üstteki **Bugün** seni bugüne döndürür.
- Set satırına dokun → düzenle · sola kaydır → sil / düzenle · daireye dokun → tamamlandı.
- Hareket başlık satırını sola kaydır → hareketi sil.
- Başlığın yanındaki **⋯** menüsü: adı düzenle, hareket ekle, antrenmanı sil.

## Hareket Kütüphanesi (v1.1)

- Uygulama hazır hareketlerle gelmez. Bir hareketi ilk kez kaydettiğinde kütüphaneye eklenir;
  sonraki antrenmanlarda "Hareket seç veya ara" ile aratıp seçersin.
- Seçilen hareketin önceki seansı gösterilir ve setler boşsa o seansın değerleriyle doldurulur.
- Yeni antrenman eklerken "Önceki antrenmanı tekrarla" ile geçmiş bir antrenmanı
  (hareketleri ve son setleriyle) tek dokunuşla kopyalayabilirsin.
- Hareket kartının başlığına dokun → o hareketin tüm geçmişi (seanslar, en ağır set,
  tahmini 1RM, ağırlık grafiği). Geçmiş ekranındaki kalem simgesi hareketi tüm kayıtlarda
  yeniden adlandırır; aynı adda başka hareket varsa ikisini birleştirir.
- Önceki sürümde girilen hareketler ilk açılışta adlarına göre kütüphaneye otomatik bağlanır.

## Journal ve Photo Library (v1.2)

- **Ortak takvim:** Seçili gün üç sekmede paylaşılır. Bir günü seçip sekme değiştirince
  aynı günün antrenmanını, notunu ve fotoğraflarını görürsün. Takvimdeki noktalar her
  sekmede o sekmenin içeriğini gösterir.
- **Journal:** Serbest not ve vücut ağırlığı; ikisi de isteğe bağlı ve bağımsız.
  Yazdıkça otomatik kaydedilir. Önceki kiloya göre fark ve son 90 günün kilo grafiği gösterilir.
- **Photo Library:** Galeriden (çoklu seçim) veya kamerayla fotoğraf ekleme. Fotoğrafların
  küçültülmüş kopyası uygulamanın içinde saklanır, galeriden silsen de kaybolmaz.
  Tüm fotoğraflar tarihe göre ızgarada; tarihe dokununca o güne gidilir.
- **Karşılaştır:** İki fotoğraf yan yana, aradaki gün sayısı ve (Journal'da girildiyse) kilo farkı.
- Antrenmanı silmek o günün notunu, kilosunu ve fotoğraflarını silmez.

## Tema ve Logo (v1.3)

- Her sekmenin sağ üstündeki dişli → **Ayarlar**: Görünüm (Sistem / Koyu / Açık) ve
  8 vurgu rengi (varsayılan: Lavanta `#6049B0`). Seçim anında uygulanır ve hatırlanır.
- Açık temada her vurgu renginin okunabilir, daha koyu bir tonu kullanılır.
- Uygulama adı **Logger Room**, ikon `Design/logo.png` (siyah zemin, beyaz biceps).

## Hedef Bölgeler (v1.4)

- Kütüphanede olmayan bir hareketi ilk kez seçtiğinde (ya da bölgesi girilmemiş eski bir
  hareketi seçtiğinde) "Bu hareket hangi bölgeyi çalıştırıyor?" sorulur. Hazır bölgeler:
  Göğüs, Sırt, Omuz, Biceps, Triceps, Bacak, Karın, Ön kol; listede olmayan bölge eklenebilir.
  Bir hareket birden fazla bölgeye bağlanabilir. Sonradan hareket geçmişi ekranından düzenlenir.
- **My Workouts** üstündeki satır en uzun süredir çalışılmayan bölgeyi gösterir; dokununca
  **Bölgeler** açılır: tüm bölgeler en uzun süredir çalışılmayandan en yeniye sıralı.
  Bölgeye dokununca o bölgenin hareketleri de aynı şekilde sıralanır.
- **Ayarlar → Hatırlatmalar:** Bir bölge eşik kadar gündür (varsayılan 7) çalışılmadıysa
  akşam 18:00'de yerel bildirim gelir. Plan, uygulamadan her çıkışta güncellenir.

## Dil ve takvim (v1.5)

- **Ayarlar → Dil:** Türkçe / English. Değişiklik anında uygulanır; tarihler, sayılar
  (82,5 / 82.5), hazır bölge ve renk adları, bildirim metni de seçili dile göre yazılır.
  Metinler `L("Türkçe", "English")` ile yazılır (`Utilities/Localization.swift`).
  Kullanıcının kendi girdiği hareket ve bölge adları çevrilmez.
- Takvimde henüz gelmemiş günler daha koyu ve sönük gösterilir; seçilebilmeye devam eder.
