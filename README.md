# FitnessApp — Faz 1 (MVP)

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
    │   ├── LibraryOperations.swift   Kütüphane: bul/oluştur, yeniden adlandır, geçmiş
    │   ├── DraftModels.swift         Form taslakları (DraftExercise / DraftSet)
    │   └── WorkoutOperations.swift   Tüm SwiftData ekleme/silme işlemleri
    ├── Utilities/
    │   ├── DateHelpers.swift         Hafta hesapları (M T W T F S S) + gün filtreleme
    │   ├── Formatting.swift          "82,5" gibi girişlerin çözümlenmesi
    │   ├── Theme.swift               Renk paleti (#09090D, #16161D, #2A2A35)
    │   └── PreviewData.swift         Canvas önizlemeleri için örnek veri
    ├── Components/
    │   ├── WeekCalendarView.swift    Haftalık takvim şeridi + gün daireleri
    │   ├── ExerciseCardSection.swift Hareket kartı + set satırları (swipe-to-delete)
    │   ├── DraftExerciseSection.swift Hareket/set giriş formu (.decimalPad / .numberPad)
    │   └── EmptyDayView.swift        ContentUnavailableView + "+ Antrenman Ekle"
    ├── Views/
    │   ├── MainTabView.swift         TabView: Photo Library · My Workouts · Journal
    │   ├── MyWorkoutsView.swift      Takvim + seçili gün, haftalık @Query
    │   ├── WorkoutDetailView.swift   Seçili günün antrenmanı
    │   ├── AddWorkoutSheet.swift     Yeni antrenman (başlık + hareketler + setler)
    │   ├── ExerciseFormSheet.swift   Hareket ekle / adını düzenle
    │   ├── SetFormSheet.swift        Set ekle / düzenle (−/+ butonlu)
    │   ├── ExercisePickerView.swift  Kütüphaneden hareket ara / seç / yeni ekle
    │   ├── ExerciseHistoryView.swift Hareket geçmişi, en iyi set, tahmini 1RM, grafik
    │   └── PlaceholderView.swift     "Yakında Eklenecek" ekranı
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
