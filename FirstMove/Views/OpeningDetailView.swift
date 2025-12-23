//
//  OpeningDetailView.swift
//  Gambyt
//
//  Detail view for a chess opening with description and goals
//

import SwiftUI

/// Shows detailed information about an opening before practice
struct OpeningDetailView: View {
    let opening: Opening
    
    @EnvironmentObject private var progressStore: ProgressStore
    @State private var showingLearn = false
    @State private var showingPractice = false
    
    var body: some View {
        ZStack {
            AppTheme.backgroundColor.ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header with completion status
                    HeaderSection(opening: opening)
                    
                    // Description
                    DescriptionSection(description: opening.description)
                    
                    // Goals
                    GoalsSection(goals: opening.goals)
                    
                    // Lines preview
                    LinesPreviewSection(opening: opening)
                    
                    // Fallback plan
                    FallbackPlanSection(fallbackPlan: opening.fallbackPlan)
                    
                    // Progress stats
                    StatsSection(opening: opening)
                    
                    // Action buttons
                    ActionButtonsSection(
                        opening: opening,
                        showingLearn: $showingLearn,
                        showingPractice: $showingPractice
                    )
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(opening.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(AppTheme.headerBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .fullScreenCover(isPresented: $showingLearn) {
            LearnView(opening: opening)
        }
        .fullScreenCover(isPresented: $showingPractice) {
            PracticeView(opening: opening)
        }
    }
}

// MARK: - Subviews

private struct HeaderSection: View {
    let opening: Opening
    @EnvironmentObject private var progressStore: ProgressStore
    
    private var hasLearned: Bool {
        progressStore.hasLearned(opening.id)
    }
    
    private var isCompleted: Bool {
        progressStore.isCompleted(opening.id)
    }
    
    var body: some View {
        HStack {
            // Color badge
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(opening.color == .white ? Color.white : Color(hex: "2a2a2a"))
                        .frame(width: 30, height: 30)
                    Text(opening.color == .white ? "♔" : "♚")
                        .font(.subheadline)
                        .foregroundColor(opening.color == .white ? .black : .white)
                }
                Text(opening.color.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(AppTheme.cardBackground)
            .cornerRadius(10)
            
            Spacer()
            
            // Status badges
            HStack(spacing: 8) {
                if hasLearned {
                    Label("Learned", systemImage: "book.fill")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                if isCompleted {
                    Label("Practiced", systemImage: "checkmark.seal.fill")
                        .font(.caption)
                        .foregroundColor(AppTheme.greenAccent)
                }
            }
        }
    }
}

private struct DescriptionSection: View {
    let description: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("About this opening")
                .font(.headline)
                .foregroundColor(.white)
            
            Text(description)
                .font(.body)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

private struct GoalsSection: View {
    let goals: [String]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Key Goals")
                .font(.headline)
                .foregroundColor(.white)
            
            VStack(alignment: .leading, spacing: 10) {
                ForEach(goals, id: \.self) { goal in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "target")
                            .foregroundColor(AppTheme.accentColor)
                            .frame(width: 20)
                        
                        Text(goal)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBackground)
            .cornerRadius(12)
        }
    }
}

private struct LinesPreviewSection: View {
    let opening: Opening
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Lines to Learn")
                    .font(.headline)
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(opening.allLines.count) total")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            VStack(spacing: 8) {
                // Main line
                LinePreviewRow(
                    line: opening.allLines[0],
                    isMain: true
                )
                
                // Variations
                ForEach(opening.variations) { variation in
                    LinePreviewRow(
                        name: variation.name,
                        moveCount: variation.moves.count,
                        frequency: variation.frequency,
                        isMain: false
                    )
                }
            }
        }
    }
}

private struct LinePreviewRow: View {
    var line: PlayableLine? = nil
    var name: String = ""
    var moveCount: Int = 0
    var frequency: String = ""
    let isMain: Bool
    
    init(line: PlayableLine, isMain: Bool) {
        self.line = line
        self.name = line.name
        self.moveCount = line.moves.count
        self.isMain = isMain
    }
    
    init(name: String, moveCount: Int, frequency: String, isMain: Bool) {
        self.name = name
        self.moveCount = moveCount
        self.frequency = frequency
        self.isMain = isMain
    }
    
    var body: some View {
        HStack {
            HStack(spacing: 10) {
                Image(systemName: isMain ? "star.fill" : "arrow.triangle.branch")
                    .foregroundColor(isMain ? .yellow : AppTheme.accentColor)
                    .font(.caption)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.subheadline)
                        .fontWeight(isMain ? .semibold : .regular)
                        .foregroundColor(.white)
                    
                    HStack(spacing: 8) {
                        Text("\(moveCount) moves")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        if !frequency.isEmpty {
                            Text("•")
                                .foregroundColor(AppTheme.textSecondary)
                            Text(frequency)
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }
            }
            
            Spacer()
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(10)
    }
}

private struct FallbackPlanSection: View {
    let fallbackPlan: String
    
    var body: some View {
        if !fallbackPlan.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "lightbulb.fill")
                        .foregroundColor(.yellow)
                    Text("If Opponent Plays Unexpectedly")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                
                Text(fallbackPlan)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.yellow.opacity(0.1))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.yellow.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

private struct StatsSection: View {
    let opening: Opening
    @EnvironmentObject private var progressStore: ProgressStore
    
    private var completionCount: Int {
        progressStore.completionCount(for: opening.id)
    }
    
    private var hasLearned: Bool {
        progressStore.hasLearned(opening.id)
    }
    
    var body: some View {
        if hasLearned || completionCount > 0 {
            VStack(alignment: .leading, spacing: 12) {
                Text("Your Progress")
                    .font(.headline)
                    .foregroundColor(.white)
                
                HStack(spacing: 20) {
                    if hasLearned {
                        StatItem(
                            icon: "book.fill",
                            iconColor: .blue,
                            value: "✓",
                            label: "Learned"
                        )
                    }
                    
                    if completionCount > 0 {
                        StatItem(
                            icon: "figure.strengthtraining.traditional",
                            iconColor: AppTheme.greenAccent,
                            value: "\(completionCount)",
                            label: "Practices"
                        )
                        
                        StatItem(
                            icon: "flame.fill",
                            iconColor: .orange,
                            value: "\(progressStore.progress(for: opening.id).bestStreak)",
                            label: "Best Streak"
                        )
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                
                if completionCount > 0 {
                    Text(progressStore.formattedLastPracticed(opening.id))
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                } else if hasLearned {
                    Text(progressStore.formattedLearnedDate(opening.id))
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
    }
}

private struct StatItem: View {
    let icon: String
    let iconColor: Color
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                    .font(.caption)
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            Text(label)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

private struct ActionButtonsSection: View {
    let opening: Opening
    @Binding var showingLearn: Bool
    @Binding var showingPractice: Bool
    @EnvironmentObject private var progressStore: ProgressStore
    
    private var hasLearned: Bool {
        progressStore.hasLearned(opening.id)
    }
    
    private var isCompleted: Bool {
        progressStore.isCompleted(opening.id)
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Learn button
            Button {
                showingLearn = true
            } label: {
                HStack {
                    Image(systemName: hasLearned ? "book.fill" : "book")
                    Text(hasLearned ? "Review All Lines" : "Learn Opening")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(hasLearned ? AppTheme.cardBackground : AppTheme.accentColor)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            // Practice button
            Button {
                showingPractice = true
            } label: {
                HStack {
                    Image(systemName: "play.fill")
                    Text(isCompleted ? "Practice Again" : "Start Practice")
                    if opening.allLines.count > 1 {
                        Text("(\(opening.allLines.count) lines)")
                            .font(.caption)
                            .opacity(0.8)
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppTheme.greenAccent)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            // Recommendation
            if !hasLearned {
                HStack {
                    Image(systemName: "lightbulb.fill")
                        .foregroundColor(.yellow)
                    Text("Learn the \(opening.allLines.count) lines first, then practice!")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                .padding(.top, 4)
            }
        }
        .padding(.top, 8)
    }
}

#Preview {
    NavigationStack {
        OpeningDetailView(opening: Opening.preview)
            .environmentObject(ProgressStore())
    }
}
