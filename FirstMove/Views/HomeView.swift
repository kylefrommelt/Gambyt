//
//  HomeView.swift
//  Gambyt
//
//  Combined home screen with color picker and opening list
//

import SwiftUI

/// Main home screen combining color selection and opening list
struct HomeView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @State private var selectedColor: PieceColor = .white
    @State private var openings: [Opening] = []
    @State private var errorMessage: String?
    
    var body: some View {
        ZStack {
            // Dark background
            AppTheme.backgroundColor.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header with app title and color picker
                headerSection
                
                // Opening list
                if let error = errorMessage {
                    Spacer()
                    ErrorView(message: error) {
                        loadOpenings()
                    }
                    Spacer()
                } else if openings.isEmpty {
                    Spacer()
                    ProgressView("Loading openings...")
                        .tint(.white)
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            // Progress summary
                            ColorProgressSummary(openings: openings)
                            
                            // Opening cards
                            ForEach(openings) { opening in
                                NavigationLink {
                                    OpeningDetailView(opening: opening)
                                } label: {
                                    OpeningRow(opening: opening)
                                }
                            }
                        }
                        .padding()
                        .frame(maxWidth: 700)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .onAppear {
            loadOpenings()
        }
        .onChange(of: selectedColor) { _, _ in
            loadOpenings()
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            // App title row
            HStack {
                HStack(spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.accentColor)
                    
                    Text("Gambyt")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                // Stats badge
                if progressStore.totalLearned() > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .foregroundColor(.orange)
                        Text("\(progressStore.totalCompletions())")
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.cardBackground)
                    .cornerRadius(20)
                }
            }
            
            // Color picker
            ColorPicker(selectedColor: $selectedColor)
        }
        .padding()
        .background(AppTheme.headerBackground)
    }
    
    // MARK: - Data Loading
    
    private func loadOpenings() {
        do {
            openings = try OpeningLoader.shared.loadOpenings(for: selectedColor)
                .filter { !$0.isPremium }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - App Theme

struct AppTheme {
    static let backgroundColor = Color(hex: "0f0f1a")
    static let headerBackground = Color(hex: "1a1a2e")
    static let cardBackground = Color(hex: "252540")
    static let accentColor = Color(hex: "7B68EE") // Medium slate blue
    static let greenAccent = Color(hex: "4CAF50")
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.7)
}

// MARK: - Color Picker

struct ColorPicker: View {
    @Binding var selectedColor: PieceColor
    
    var body: some View {
        HStack(spacing: 12) {
            ColorPickerButton(
                color: .white,
                isSelected: selectedColor == .white,
                action: { selectedColor = .white }
            )
            
            ColorPickerButton(
                color: .black,
                isSelected: selectedColor == .black,
                action: { selectedColor = .black }
            )
        }
    }
}

struct ColorPickerButton: View {
    let color: PieceColor
    let isSelected: Bool
    let action: () -> Void
    
    private var buttonBackground: Color {
        if isSelected {
            return AppTheme.accentColor.opacity(0.2)
        } else {
            return AppTheme.cardBackground
        }
    }
    
    private var borderColor: Color {
        if isSelected {
            return AppTheme.accentColor
        } else {
            return Color.white.opacity(0.1)
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                // Chess piece icon
                ZStack {
                    Circle()
                        .fill(color == .white ? Color.white : Color(hex: "2a2a2a"))
                        .frame(width: 36, height: 36)
                    
                    Text(color == .white ? "♔" : "♚")
                        .font(.title3)
                        .foregroundColor(color == .white ? .black : .white)
                }
                
                Text("\(color.displayName)")
                    .font(.subheadline)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(buttonBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Progress Summary

struct ColorProgressSummary: View {
    let openings: [Opening]
    @EnvironmentObject private var progressStore: ProgressStore
    
    private var learnedCount: Int {
        openings.filter { progressStore.hasLearned($0.id) }.count
    }
    
    private var practicedCount: Int {
        openings.filter { progressStore.isCompleted($0.id) }.count
    }
    
    var body: some View {
        if learnedCount > 0 || practicedCount > 0 {
            HStack(spacing: 0) {
                // Learned progress
                ProgressItem(
                    icon: "book.fill",
                    iconColor: .blue,
                    current: learnedCount,
                    total: openings.count,
                    label: "Learned"
                )
                
                Rectangle()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 1, height: 40)
                
                // Practiced progress
                ProgressItem(
                    icon: "checkmark.circle.fill",
                    iconColor: AppTheme.greenAccent,
                    current: practicedCount,
                    total: openings.count,
                    label: "Practiced"
                )
            }
            .padding(.vertical, 16)
            .background(AppTheme.cardBackground)
            .cornerRadius(12)
        }
    }
}

private struct ProgressItem: View {
    let icon: String
    let iconColor: Color
    let current: Int
    let total: Int
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                Text("\(current)/\(total)")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            Text(label)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Opening Row

struct OpeningRow: View {
    let opening: Opening
    
    @EnvironmentObject private var progressStore: ProgressStore
    
    private var hasLearned: Bool {
        progressStore.hasLearned(opening.id)
    }
    
    private var isCompleted: Bool {
        progressStore.isCompleted(opening.id)
    }
    
    private var completionCount: Int {
        progressStore.completionCount(for: opening.id)
    }
    
    var body: some View {
        HStack(spacing: 14) {
            // Status indicator
            ZStack {
                Circle()
                    .fill(statusBackgroundColor)
                    .frame(width: 46, height: 46)
                
                statusIcon
            }
            
            // Opening info
            VStack(alignment: .leading, spacing: 4) {
                Text(opening.name)
                    .font(.headline)
                    .foregroundColor(.white)
                
                Text(opening.description)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(2)
                
                // Status badges
                HStack(spacing: 8) {
                    Label("\(opening.mainLine.moves.count) moves", systemImage: "arrow.right.circle")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    if hasLearned && !isCompleted {
                        StatusBadge(text: "Learned", color: .blue)
                    } else if isCompleted {
                        StatusBadge(text: "Practiced \(completionCount)×", color: AppTheme.greenAccent)
                    } else {
                        StatusBadge(text: "New", color: .orange)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .contentShape(Rectangle())
    }
    
    private var statusBackgroundColor: Color {
        if isCompleted {
            return AppTheme.greenAccent.opacity(0.2)
        } else if hasLearned {
            return Color.blue.opacity(0.2)
        } else {
            return Color.white.opacity(0.05)
        }
    }
    
    @ViewBuilder
    private var statusIcon: some View {
        if isCompleted {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundColor(AppTheme.greenAccent)
        } else if hasLearned {
            Image(systemName: "book.fill")
                .font(.title2)
                .foregroundColor(.blue)
        } else {
            Image(systemName: "circle")
                .font(.title2)
                .foregroundColor(Color.white.opacity(0.3))
        }
    }
}

/// Small status badge
struct StatusBadge: View {
    let text: String
    let color: Color
    
    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.2))
            .foregroundColor(color)
            .cornerRadius(6)
    }
}

/// Error view with retry button
struct ErrorView: View {
    let message: String
    let retryAction: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundColor(.orange)
            
            Text("Something went wrong")
                .font(.headline)
                .foregroundColor(.white)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
            
            Button("Try Again", action: retryAction)
                .buttonStyle(.bordered)
                .tint(AppTheme.accentColor)
        }
        .padding()
    }
}

#Preview {
    NavigationStack {
        HomeView()
            .environmentObject(ProgressStore())
    }
}
