import Foundation
import SwiftData

/// Gün kaydı (`WorkoutDay`) üzerindeki Journal ve fotoğraf işlemleri.
/// Bir gün kaydı ilk içerik eklendiğinde oluşur, tüm içerik silinince kendiliğinden kalkar.
enum DayOperations {

    static func day(on date: Date, in context: ModelContext) -> WorkoutDay? {
        WorkoutOperations.workout(on: date, in: context)
    }

    static func findOrCreateDay(on date: Date, in context: ModelContext) -> WorkoutDay {
        if let existing = day(on: date, in: context) {
            return existing
        }
        let day = WorkoutDay(date: date)
        context.insert(day)
        return day
    }

    /// Kayıtta hiçbir içerik kalmadıysa siler.
    static func removeIfEmpty(_ day: WorkoutDay, in context: ModelContext) {
        if day.isEmptyRecord {
            context.delete(day)
        }
    }

    // MARK: - Journal

    /// Notu ve kiloyu birbirinden bağımsız günceller. İkisi de boşsa ve günde başka içerik
    /// yoksa kayıt oluşturulmaz / silinir.
    static func updateJournal(on date: Date, note: String, bodyWeight: Double?, in context: ModelContext) {
        let cleanNote = note.trimmed.isEmpty ? "" : note

        if let day = day(on: date, in: context) {
            guard day.journalNote != cleanNote || day.bodyWeight != bodyWeight else { return }
            day.journalNote = cleanNote
            day.bodyWeight = bodyWeight
            removeIfEmpty(day, in: context)
        } else {
            guard !cleanNote.isEmpty || bodyWeight != nil else { return }
            let day = findOrCreateDay(on: date, in: context)
            day.journalNote = cleanNote
            day.bodyWeight = bodyWeight
        }
        WorkoutOperations.save(context)
    }

    // MARK: - Fotoğraflar

    static func addPhoto(imageData: Data, thumbnailData: Data, on date: Date, in context: ModelContext) {
        let day = findOrCreateDay(on: date, in: context)
        let photo = ProgressPhoto(imageData: imageData, thumbnailData: thumbnailData)
        context.insert(photo)
        day.photos.append(photo)
        WorkoutOperations.save(context)
    }

    static func delete(_ photo: ProgressPhoto, in context: ModelContext) {
        let day = photo.day
        day?.photos.removeAll { $0.persistentModelID == photo.persistentModelID }
        context.delete(photo)
        if let day { removeIfEmpty(day, in: context) }
        WorkoutOperations.save(context)
    }
}
