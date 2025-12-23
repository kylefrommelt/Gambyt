//
//  LearnView.swift
//  Gambyt
//
//  Guided learning mode that teaches openings step-by-step
//

import SwiftUI

/// Learning view that walks through an opening move by move with explanations
struct LearnView: View {
    let opening: Opening
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progressStore: ProgressStore
    
    @StateObject private var boardState = BoardState()
    @State private var currentLineIndex = 0
    @State private var currentMoveIndex = 0
    @State private var lastMove: (from: Square, to: Square)?
    @State private var showingCompletion = false
    @State private var isAnimating = false
    @State private var autoPlayEnabled = false
    @State private var autoPlayTimer: Timer?
    
    /// All lines to learn (main + variations)
    private var allLines: [PlayableLine] {
        opening.allLines
    }
    
    /// Current line being learned
    private var currentLine: PlayableLine {
        allLines[currentLineIndex]
    }
    
    /// Total moves in current line
    private var totalMoves: Int {
        currentLine.moves.count
    }
    
    /// Current move being displayed
    private var currentMove: OpeningMove? {
        guard currentMoveIndex > 0 && currentMoveIndex <= totalMoves else { return nil }
        return currentLine.moves[currentMoveIndex - 1]
    }
    
    /// Next move to be played
    private var nextMove: OpeningMove? {
        guard currentMoveIndex < totalMoves else { return nil }
        return currentLine.moves[currentMoveIndex]
    }
    
    /// Whether we're at the beginning of current line
    private var isAtStart: Bool {
        currentMoveIndex == 0
    }
    
    /// Whether current line is complete
    private var isLineComplete: Bool {
        currentMoveIndex >= totalMoves
    }
    
    /// Whether all lines are complete
    private var isAllComplete: Bool {
        currentLineIndex >= allLines.count - 1 && isLineComplete
    }
    
    /// The color whose move it is
    private var movingColor: PieceColor {
        currentMoveIndex % 2 == 0 ? .white : .black
    }
    
    /// Move number for display
    private var moveNumber: Int {
        (currentMoveIndex / 2) + 1
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundColor.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    LearnHeader(
                        openingName: opening.name,
                        lineName: currentLine.name,
                        lineIndex: currentLineIndex,
                        totalLines: allLines.count,
                        currentMove: currentMoveIndex,
                        totalMoves: totalMoves
                    )
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .frame(maxWidth: 600)
                    
                    Spacer()
                    
                    // Chess board
                    ChessBoardView(
                        boardState: boardState,
                        playerColor: opening.color,
                        onMove: { _, _ in },
                        lastMove: lastMove,
                        isInteractive: false
                    )
                    .frame(maxWidth: 500, maxHeight: 500)
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    // Explanation panel
                    LearnExplanationPanel(
                        isAtStart: isAtStart,
                        isLineComplete: isLineComplete,
                        isAllComplete: isAllComplete,
                        currentLine: currentLine,
                        currentMove: currentMove,
                        nextMove: nextMove,
                        moveNumber: moveNumber,
                        movingColor: movingColor,
                        openingDescription: opening.description,
                        fallbackPlan: opening.fallbackPlan,
                        hasMoreLines: currentLineIndex < allLines.count - 1
                    )
                    .padding(.horizontal)
                    .frame(maxWidth: 600)
                    
                    Spacer()
                    
                    // Navigation controls
                    LearnNavigationControls(
                        isAtStart: isAtStart,
                        isLineComplete: isLineComplete,
                        isAllComplete: isAllComplete,
                        isAnimating: isAnimating,
                        autoPlayEnabled: autoPlayEnabled,
                        hasMoreLines: currentLineIndex < allLines.count - 1,
                        onPrevious: goToPreviousMove,
                        onNext: goToNextMove,
                        onNextLine: goToNextLine,
                        onRestart: restart,
                        onToggleAutoPlay: toggleAutoPlay
                    )
                    .padding()
                    .frame(maxWidth: 600)
                }
                .frame(maxWidth: .infinity)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppTheme.headerBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        stopAutoPlay()
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
                
                ToolbarItem(placement: .principal) {
                    Menu {
                        ForEach(Array(allLines.enumerated()), id: \.element.id) { index, line in
                            Button {
                                selectLine(index)
                            } label: {
                                HStack {
                                    Text(line.name)
                                    if index == currentLineIndex {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text("Lines")
                                .font(.subheadline)
                                .foregroundColor(.white)
                            Image(systemName: "chevron.down")
                                .font(.caption)
                                .foregroundColor(.white)
                        }
                    }
                }
            }
            .onAppear {
                boardState.reset()
            }
            .onDisappear {
                stopAutoPlay()
            }
            .sheet(isPresented: $showingCompletion) {
                LearnCompletionView(
                    opening: opening,
                    linesLearned: currentLineIndex + 1,
                    totalLines: allLines.count,
                    onDismiss: { dismiss() },
                    onLearnAgain: { restart() }
                )
            }
        }
    }
    
    // MARK: - Navigation Actions
    
    private func selectLine(_ index: Int) {
        stopAutoPlay()
        currentLineIndex = index
        boardState.reset()
        currentMoveIndex = 0
        lastMove = nil
    }
    
    private func goToNextMove() {
        guard !isAnimating && !isLineComplete else { return }
        guard let moveData = nextMove else { return }
        
        guard let move = MoveValidator.shared.parseMove(san: moveData.san, board: boardState) else {
            print("Failed to parse move: \(moveData.san)")
            return
        }
        
        isAnimating = true
        
        withAnimation(.easeInOut(duration: 0.4)) {
            boardState.executeMove(move)
            lastMove = (from: move.from, to: move.to)
            currentMoveIndex += 1
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isAnimating = false
            
            if isAllComplete {
                stopAutoPlay()
                progressStore.recordLearned(opening.id)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showingCompletion = true
                }
            }
        }
    }
    
    private func goToPreviousMove() {
        guard !isAnimating && !isAtStart else { return }
        stopAutoPlay()
        
        let targetIndex = currentMoveIndex - 1
        isAnimating = true
        
        withAnimation(.easeInOut(duration: 0.3)) {
            boardState.reset()
            currentMoveIndex = 0
            lastMove = nil
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            replayMoves(upTo: targetIndex)
        }
    }
    
    private func goToNextLine() {
        guard currentLineIndex < allLines.count - 1 else { return }
        stopAutoPlay()
        currentLineIndex += 1
        boardState.reset()
        currentMoveIndex = 0
        lastMove = nil
    }
    
    private func replayMoves(upTo targetIndex: Int) {
        guard targetIndex > 0 else {
            isAnimating = false
            return
        }
        
        for i in 0..<targetIndex {
            let moveData = currentLine.moves[i]
            if let move = MoveValidator.shared.parseMove(san: moveData.san, board: boardState) {
                boardState.executeMove(move)
                if i == targetIndex - 1 {
                    lastMove = (from: move.from, to: move.to)
                }
            }
        }
        
        currentMoveIndex = targetIndex
        isAnimating = false
    }
    
    private func restart() {
        stopAutoPlay()
        showingCompletion = false
        currentLineIndex = 0
        
        withAnimation(.easeInOut(duration: 0.3)) {
            boardState.reset()
            currentMoveIndex = 0
            lastMove = nil
        }
    }
    
    private func toggleAutoPlay() {
        if autoPlayEnabled {
            stopAutoPlay()
        } else {
            startAutoPlay()
        }
    }
    
    private func startAutoPlay() {
        autoPlayEnabled = true
        autoPlayTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            if !isLineComplete && !isAnimating {
                goToNextMove()
            } else if isLineComplete {
                stopAutoPlay()
            }
        }
    }
    
    private func stopAutoPlay() {
        autoPlayEnabled = false
        autoPlayTimer?.invalidate()
        autoPlayTimer = nil
    }
}

// MARK: - Subviews

private struct LearnHeader: View {
    let openingName: String
    let lineName: String
    let lineIndex: Int
    let totalLines: Int
    let currentMove: Int
    let totalMoves: Int
    
    private var progress: Double {
        guard totalMoves > 0 else { return 0 }
        return Double(currentMove) / Double(totalMoves)
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(openingName)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(lineName)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Line \(lineIndex + 1)/\(totalLines)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    Text("Move \(currentMove)/\(totalMoves)")
                        .font(.subheadline)
                        .foregroundColor(.white)
                }
            }
            
            ProgressView(value: progress)
                .tint(AppTheme.accentColor)
        }
    }
}

private struct LearnExplanationPanel: View {
    let isAtStart: Bool
    let isLineComplete: Bool
    let isAllComplete: Bool
    let currentLine: PlayableLine
    let currentMove: OpeningMove?
    let nextMove: OpeningMove?
    let moveNumber: Int
    let movingColor: PieceColor
    let openingDescription: String
    let fallbackPlan: String
    let hasMoreLines: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isAtStart {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label(currentLine.isMainLine ? "Main Line" : "Variation", 
                              systemImage: currentLine.isMainLine ? "star.fill" : "arrow.triangle.branch")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(currentLine.isMainLine ? .yellow : AppTheme.accentColor)
                    }
                    
                    Text(currentLine.name)
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(currentLine.description)
                        .font(.body)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Text("Tap **Next** to see the moves.")
                        .font(.callout)
                        .foregroundColor(AppTheme.textSecondary)
                }
            } else if isLineComplete {
                VStack(alignment: .leading, spacing: 8) {
                    Label(isAllComplete ? "All Lines Complete!" : "Line Complete!", 
                          systemImage: "checkmark.circle.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.greenAccent)
                    
                    // Show the "What to do next" guidance
                    if !currentLine.afterOpening.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: "arrow.right.circle.fill")
                                    .foregroundColor(.orange)
                                Text("What to do next:")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                            }
                            
                            Text(currentLine.afterOpening)
                                .font(.callout)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding(.top, 4)
                    }
                    
                    if !isAllComplete && hasMoreLines {
                        Text("Ready to learn the next variation?")
                            .font(.callout)
                            .foregroundColor(AppTheme.accentColor)
                            .padding(.top, 4)
                    }
                }
            } else if let move = currentMove {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(moveNumber). ")
                            .font(.headline)
                            .foregroundColor(AppTheme.textSecondary)
                        +
                        Text(movingColor == .white ? "" : "...")
                            .font(.headline)
                            .foregroundColor(AppTheme.textSecondary)
                        +
                        Text(move.san)
                            .font(.system(.headline, design: .monospaced))
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            Circle()
                                .fill(movingColor == .white ? Color.white : Color(hex: "2a2a2a"))
                                .frame(width: 16, height: 16)
                            Text(movingColor.displayName)
                                .font(.caption)
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppTheme.cardBackground)
                        .cornerRadius(8)
                    }
                    
                    Text(move.explanation)
                        .font(.body)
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

private struct LearnNavigationControls: View {
    let isAtStart: Bool
    let isLineComplete: Bool
    let isAllComplete: Bool
    let isAnimating: Bool
    let autoPlayEnabled: Bool
    let hasMoreLines: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onNextLine: () -> Void
    let onRestart: () -> Void
    let onToggleAutoPlay: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Previous button
            Button(action: onPrevious) {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(AppTheme.cardBackground)
                    .cornerRadius(12)
            }
            .disabled(isAtStart || isAnimating)
            .opacity(isAtStart ? 0.4 : 1)
            
            // Main action button
            if isAllComplete {
                Button(action: onRestart) {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Start Over")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(AppTheme.accentColor)
                    .cornerRadius(12)
                }
            } else if isLineComplete && hasMoreLines {
                Button(action: onNextLine) {
                    HStack {
                        Image(systemName: "arrow.right.circle")
                        Text("Next Line")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(AppTheme.greenAccent)
                    .cornerRadius(12)
                }
            } else {
                Button(action: onNext) {
                    HStack {
                        Image(systemName: "chevron.right")
                        Text("Next")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(AppTheme.accentColor)
                    .cornerRadius(12)
                }
                .disabled(isAnimating || isLineComplete)
            }
            
            // Auto-play toggle
            Button(action: onToggleAutoPlay) {
                Image(systemName: autoPlayEnabled ? "pause.fill" : "play.fill")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(autoPlayEnabled ? Color.orange : AppTheme.cardBackground)
                    .cornerRadius(12)
            }
            .disabled(isLineComplete || isAnimating)
            .opacity(isLineComplete ? 0.4 : 1)
        }
    }
}

private struct LearnCompletionView: View {
    let opening: Opening
    let linesLearned: Int
    let totalLines: Int
    let onDismiss: () -> Void
    let onLearnAgain: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            AppTheme.backgroundColor.ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                Image(systemName: "graduationcap.fill")
                    .font(.system(size: 70))
                    .foregroundColor(AppTheme.accentColor)
                
                VStack(spacing: 8) {
                    Text("Lesson Complete!")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("You learned \(linesLearned) line\(linesLearned == 1 ? "" : "s") of the \(opening.name)")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Lines Covered:")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    ForEach(opening.allLines.prefix(linesLearned)) { line in
                        HStack(spacing: 8) {
                            Image(systemName: line.isMainLine ? "star.fill" : "checkmark.circle.fill")
                                .foregroundColor(line.isMainLine ? .yellow : AppTheme.greenAccent)
                            Text(line.name)
                                .font(.subheadline)
                                .foregroundColor(.white)
                        }
                    }
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
                
                VStack(spacing: 12) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Start Practice", systemImage: "play.fill")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.greenAccent)
                            .cornerRadius(12)
                    }
                    
                    Button {
                        dismiss()
                        onLearnAgain()
                    } label: {
                        Label("Learn Again", systemImage: "arrow.counterclockwise")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.cardBackground)
                            .cornerRadius(12)
                    }
                    
                    Button {
                        dismiss()
                        onDismiss()
                    } label: {
                        Text("Back to Openings")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding()
        }
    }
}

#Preview {
    LearnView(opening: Opening.preview)
        .environmentObject(ProgressStore())
}
