//
//  ProgressStore.swift
//  Gambyt
//
//  Service for persisting user progress using UserDefaults
//

import Foundation
import Combine

/// Model for tracking progress on a single opening
struct OpeningProgress: Codable, Equatable {
    let openingId: String
    var hasLearned: Bool
    var learnedDate: Date?
    var completionCount: Int
    var lastPracticedDate: Date?
    var bestStreak: Int
    var currentStreak: Int
    
    init(openingId: String) {
        self.openingId = openingId
        self.hasLearned = false
        self.learnedDate = nil
        self.completionCount = 0
        self.lastPracticedDate = nil
        self.bestStreak = 0
        self.currentStreak = 0
    }
    
    /// Whether this opening has been completed at least once
    var isCompleted: Bool {
        completionCount > 0
    }
    
    /// Returns a score for spaced repetition (future feature)
    /// Lower score = needs more practice
    var practiceScore: Double {
        guard let lastDate = lastPracticedDate else { return 0 }
        let daysSinceLastPractice = Calendar.current.dateComponents([.day], from: lastDate, to: Date()).day ?? 0
        let baseScore = Double(completionCount) * 10.0
        let decayFactor = max(0, 1.0 - Double(daysSinceLastPractice) / 30.0)
        return baseScore * decayFactor
    }
}

/// Service responsible for persisting and retrieving user progress
final class ProgressStore: ObservableObject {
    
    /// Published dictionary of opening ID to progress
    @Published private(set) var progressMap: [String: OpeningProgress] = [:]
    
    /// UserDefaults key for storing progress
    private let storageKey = "com.firstmove.progress"
    
    /// UserDefaults instance (injectable for testing)
    private let defaults: UserDefaults
    
    // MARK: - Initialization
    
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadProgress()
    }
    
    // MARK: - Public API
    
    /// Get progress for a specific opening
    func progress(for openingId: String) -> OpeningProgress {
        if let existing = progressMap[openingId] {
            return existing
        }
        return OpeningProgress(openingId: openingId)
    }
    
    /// Record that an opening has been learned
    func recordLearned(_ openingId: String) {
        var progress = progress(for: openingId)
        if !progress.hasLearned {
            progress.hasLearned = true
            progress.learnedDate = Date()
            progressMap[openingId] = progress
            saveProgress()
        }
    }
    
    /// Check if an opening has been learned
    func hasLearned(_ openingId: String) -> Bool {
        progress(for: openingId).hasLearned
    }
    
    /// Record a completion of an opening practice
    func recordCompletion(for openingId: String, perfectRun: Bool = false) {
        var progress = progress(for: openingId)
        progress.completionCount += 1
        progress.lastPracticedDate = Date()
        
        // Also mark as learned if they completed practice
        if !progress.hasLearned {
            progress.hasLearned = true
            progress.learnedDate = Date()
        }
        
        if perfectRun {
            progress.currentStreak += 1
            progress.bestStreak = max(progress.bestStreak, progress.currentStreak)
        } else {
            progress.currentStreak = 0
        }
        
        progressMap[openingId] = progress
        saveProgress()
    }
    
    /// Check if an opening has been completed (practiced at least once)
    func isCompleted(_ openingId: String) -> Bool {
        progress(for: openingId).isCompleted
    }
    
    /// Get completion count for an opening
    func completionCount(for openingId: String) -> Int {
        progress(for: openingId).completionCount
    }
    
    /// Get last practiced date for an opening
    func lastPracticed(_ openingId: String) -> Date? {
        progress(for: openingId).lastPracticedDate
    }
    
    /// Get all completed opening IDs
    func completedOpeningIds() -> Set<String> {
        Set(progressMap.filter { $0.value.isCompleted }.keys)
    }
    
    /// Get all learned opening IDs
    func learnedOpeningIds() -> Set<String> {
        Set(progressMap.filter { $0.value.hasLearned }.keys)
    }
    
    /// Get total completions across all openings
    func totalCompletions() -> Int {
        progressMap.values.reduce(0) { $0 + $1.completionCount }
    }
    
    /// Get total learned count
    func totalLearned() -> Int {
        progressMap.values.filter { $0.hasLearned }.count
    }
    
    /// Reset progress for a specific opening
    func resetProgress(for openingId: String) {
        progressMap.removeValue(forKey: openingId)
        saveProgress()
    }
    
    /// Reset all progress
    func resetAllProgress() {
        progressMap.removeAll()
        saveProgress()
    }
    
    // MARK: - Persistence
    
    /// Load progress from UserDefaults
    private func loadProgress() {
        guard let data = defaults.data(forKey: storageKey) else { return }
        
        do {
            let decoded = try JSONDecoder().decode([String: OpeningProgress].self, from: data)
            progressMap = decoded
        } catch {
            print("Failed to decode progress: \(error)")
        }
    }
    
    /// Save progress to UserDefaults
    private func saveProgress() {
        do {
            let data = try JSONEncoder().encode(progressMap)
            defaults.set(data, forKey: storageKey)
        } catch {
            print("Failed to encode progress: \(error)")
        }
    }
}

// MARK: - Progress Statistics Extension

extension ProgressStore {
    
    /// Get openings sorted by need for practice (for spaced repetition)
    func openingsSortedByPracticeNeed(from openingIds: [String]) -> [String] {
        openingIds.sorted { id1, id2 in
            let score1 = progress(for: id1).practiceScore
            let score2 = progress(for: id2).practiceScore
            return score1 < score2 // Lower score = needs more practice
        }
    }
    
    /// Get formatted string for last practiced
    func formattedLastPracticed(_ openingId: String) -> String {
        guard let date = lastPracticed(openingId) else {
            return "Never practiced"
        }
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return "Last practiced \(formatter.localizedString(for: date, relativeTo: Date()))"
    }
    
    /// Get formatted string for learned date
    func formattedLearnedDate(_ openingId: String) -> String {
        guard let date = progress(for: openingId).learnedDate else {
            return "Not yet learned"
        }
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return "Learned \(formatter.localizedString(for: date, relativeTo: Date()))"
    }
}
