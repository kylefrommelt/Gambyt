//
//  PracticeView.swift
//  Gambyt
//
//  Drill-based practice mode for mastering openings through repetition
//

import SwiftUI

/// Drill-based practice view for learning openings through repetition
struct PracticeView: View {
    let opening: Opening
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progressStore: ProgressStore
    
    @StateObject private var boardState = BoardState()
    
    // Drill state
    @State private var currentMoveIndex = 0
    @State private var currentLine: PlayableLine?
    @State private var repCount = 0
    @State private var correctCount = 0
    @State private var mistakesThisRep = 0
    @State private var totalMistakes = 0
    
    // UI state
    @State private var feedback: DrillFeedback?
    @State private var highlightedSquares: Set<Square> = []
    @State private var lastMove: (from: Square, to: Square)?
    @State private var isAnimating = false
    @State private var showingStats = false
    @State private var isPaused = false
    
    // Settings
    @State private var autoAdvance = true
    @State private var includeUnusualMoves = true
    
    private var playerColor: PieceColor { opening.color }
    private var isPlayerTurn: Bool { boardState.currentTurn == playerColor }
    
    private var expectedMove: OpeningMove? {
        guard let line = currentLine,
              currentMoveIndex < line.moves.count else { return nil }
        return line.moves[currentMoveIndex]
    }
    
    private var isRepComplete: Bool {
        guard let line = currentLine else { return false }
        return currentMoveIndex >= line.moves.count
    }
    
    private var accuracy: Double {
        guard repCount > 0 else { return 0 }
        let totalMoves = repCount * (currentLine?.moves.count ?? 8) / 2
        guard totalMoves > 0 else { return 0 }
        return Double(totalMoves - totalMistakes) / Double(totalMoves) * 100
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundColor.ignoresSafeArea()
                
                GeometryReader { geometry in
                    let isIPad = geometry.size.width > 700
                    
                    VStack(spacing: 16) {
                        // Stats header
                        DrillStatsHeader(
                            repCount: repCount,
                            accuracy: accuracy,
                            currentMove: currentMoveIndex,
                            totalMoves: currentLine?.moves.count ?? 0,
                            lineName: currentLine?.name ?? "Loading..."
                        )
                        .padding(.horizontal)
                        .frame(maxWidth: 600)
                        
                        Spacer()
                        
                        // Chess board
                        ChessBoardView(
                            boardState: boardState,
                            playerColor: playerColor,
                            onMove: handlePlayerMove,
                            highlightedSquares: highlightedSquares,
                            lastMove: lastMove,
                            isInteractive: isPlayerTurn && !isAnimating && !isRepComplete && !isPaused
                        )
                        .frame(maxWidth: isIPad ? 500 : .infinity, maxHeight: isIPad ? 500 : .infinity)
                        .padding(.horizontal)
                        
                        Spacer()
                        
                        // Feedback panel
                        DrillFeedbackPanel(
                            feedback: feedback,
                            isPlayerTurn: isPlayerTurn,
                            isComplete: isRepComplete,
                            playerColor: playerColor,
                            onNextRep: startNewRep
                        )
                        .padding(.horizontal)
                        .frame(maxWidth: 600)
                        
                        // Quick actions
                        DrillControls(
                            isPaused: $isPaused,
                            onRestart: startNewRep,
                            onShowStats: { showingStats = true }
                        )
                        .padding(.horizontal)
                        .frame(maxWidth: 600)
                        .padding(.bottom)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppTheme.headerBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        saveProgress()
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
                
                ToolbarItem(placement: .principal) {
                    Text(opening.name)
                        .font(.headline)
                        .foregroundColor(.white)
                }
                
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Toggle("Auto-advance", isOn: $autoAdvance)
                        Toggle("Include unusual moves", isOn: $includeUnusualMoves)
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundColor(.white)
                    }
                }
            }
            .onAppear {
                startNewRep()
            }
            .sheet(isPresented: $showingStats) {
                DrillStatsSheet(
                    opening: opening,
                    repCount: repCount,
                    correctCount: correctCount,
                    totalMistakes: totalMistakes,
                    accuracy: accuracy,
                    onDismiss: { showingStats = false },
                    onContinue: { 
                        showingStats = false
                        startNewRep()
                    }
                )
            }
        }
    }
    
    // MARK: - Drill Logic
    
    private func startNewRep() {
        boardState.reset()
        currentMoveIndex = 0
        mistakesThisRep = 0
        feedback = nil
        highlightedSquares = []
        lastMove = nil
        isPaused = false
        
        // Pick a random line (weighted towards common ones if not including unusual)
        currentLine = pickRandomLine()
        
        // If player is Black, opponent moves first
        if playerColor == .black {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                makeOpponentMove()
            }
        } else {
            feedback = .prompt("Your move! Play the opening.")
        }
    }
    
    private func pickRandomLine() -> PlayableLine {
        let lines = opening.allLines
        
        if includeUnusualMoves {
            // Equal chance for all lines
            return lines.randomElement() ?? lines[0]
        } else {
            // Weight towards main line and common variations
            let weights: [Double] = lines.map { line in
                if line.isMainLine { return 3.0 }
                // Check frequency in variations
                if let variation = opening.variations.first(where: { $0.id == line.id }) {
                    switch variation.frequency {
                    case "Very Common": return 2.5
                    case "Common": return 2.0
                    case "Uncommon": return 0.5
                    default: return 1.0
                    }
                }
                return 1.0
            }
            
            let totalWeight = weights.reduce(0, +)
            var random = Double.random(in: 0..<totalWeight)
            
            for (index, weight) in weights.enumerated() {
                random -= weight
                if random < 0 {
                    return lines[index]
                }
            }
            
            return lines[0]
        }
    }
    
    private func handlePlayerMove(from: Square, to: Square) {
        guard isPlayerTurn && !isAnimating else { return }
        guard let expectedSAN = expectedMove?.san else { return }
        guard let piece = boardState.piece(at: from) else { return }
        
        // Validate the move is legal
        guard let move = MoveValidator.shared.validateMove(
            from: from,
            to: to,
            piece: piece,
            board: boardState
        ) else {
            feedback = .incorrect("Illegal move", nil)
            shakeHighlight(squares: [from])
            return
        }
        
        // Check if it matches expected move
        if MoveValidator.shared.doesMoveMatch(move, expectedSAN: expectedSAN, board: boardState) {
            executeCorrectMove(move)
        } else {
            handleIncorrectMove(move, expectedSAN: expectedSAN)
        }
    }
    
    private func executeCorrectMove(_ move: ExecutedMove) {
        isAnimating = true
        
        withAnimation(.easeInOut(duration: 0.3)) {
            boardState.executeMove(move)
            lastMove = (from: move.from, to: move.to)
            highlightedSquares = []
        }
        
        let explanation = expectedMove?.explanation ?? ""
        feedback = .correct("Good!", explanation)
        
        currentMoveIndex += 1
        
        // Check if rep is complete
        if isRepComplete {
            completeRep()
            return
        }
        
        // Opponent's turn
        if !isPlayerTurn {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                makeOpponentMove()
            }
        } else {
            isAnimating = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                feedback = .prompt("Keep going!")
            }
        }
    }
    
    private func handleIncorrectMove(_ attemptedMove: ExecutedMove, expectedSAN: String) {
        mistakesThisRep += 1
        totalMistakes += 1
        
        // Show what the correct move was
        if let expectedParsed = MoveValidator.shared.parseMove(san: expectedSAN, board: boardState) {
            let hint = expectedMove?.explanation ?? ""
            feedback = .incorrect("Try \(expectedSAN)", hint)
            highlightedSquares = [expectedParsed.from, expectedParsed.to]
        } else {
            feedback = .incorrect("Not quite right", "Try again!")
        }
        
        // Clear highlight after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            highlightedSquares = []
            feedback = .prompt("Try again!")
        }
    }
    
    private func makeOpponentMove() {
        guard !isPlayerTurn && !isRepComplete else {
            isAnimating = false
            return
        }
        
        guard let moveData = expectedMove,
              let move = MoveValidator.shared.parseMove(san: moveData.san, board: boardState) else {
            isAnimating = false
            return
        }
        
        isAnimating = true
        
        // Show what opponent played
        feedback = .opponent(moveData.san, moveData.explanation)
        
        withAnimation(.easeInOut(duration: 0.3)) {
            boardState.executeMove(move)
            lastMove = (from: move.from, to: move.to)
        }
        
        currentMoveIndex += 1
        
        if isRepComplete {
            completeRep()
            return
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            isAnimating = false
            feedback = .prompt("Your turn!")
        }
    }
    
    private func completeRep() {
        repCount += 1
        if mistakesThisRep == 0 {
            correctCount += 1
        }
        
        isAnimating = false
        
        let afterTip = currentLine?.afterOpening ?? ""
        feedback = .complete(mistakesThisRep == 0, afterTip)
        
        // Auto-advance to next rep
        if autoAdvance {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                if !isPaused {
                    startNewRep()
                }
            }
        }
    }
    
    private func saveProgress() {
        if repCount > 0 {
            progressStore.recordCompletion(for: opening.id, perfectRun: correctCount > 0)
        }
    }
    
    private func shakeHighlight(squares: Set<Square>) {
        highlightedSquares = squares
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            highlightedSquares = []
        }
    }
}

// MARK: - Drill Feedback

enum DrillFeedback {
    case prompt(String)
    case correct(String, String)
    case incorrect(String, String?)
    case opponent(String, String)
    case complete(Bool, String)
    
    var title: String {
        switch self {
        case .prompt(let msg): return msg
        case .correct(let msg, _): return msg
        case .incorrect(let msg, _): return msg
        case .opponent(let move, _): return "Opponent: \(move)"
        case .complete(let perfect, _): return perfect ? "Perfect!" : "Rep Complete!"
        }
    }
    
    var subtitle: String? {
        switch self {
        case .prompt: return nil
        case .correct(_, let hint): return hint.isEmpty ? nil : hint
        case .incorrect(_, let hint): return hint
        case .opponent(_, let explanation): return explanation
        case .complete(_, let tip): return tip.isEmpty ? nil : tip
        }
    }
    
    var color: Color {
        switch self {
        case .prompt: return AppTheme.textSecondary
        case .correct: return AppTheme.greenAccent
        case .incorrect: return Color(hex: "E74C3C")
        case .opponent: return AppTheme.accentColor
        case .complete(let perfect, _): return perfect ? .yellow : AppTheme.greenAccent
        }
    }
    
    var icon: String {
        switch self {
        case .prompt: return "hand.tap"
        case .correct: return "checkmark.circle.fill"
        case .incorrect: return "xmark.circle.fill"
        case .opponent: return "person.fill"
        case .complete(let perfect, _): return perfect ? "star.fill" : "checkmark.seal.fill"
        }
    }
}

// MARK: - Subviews

struct DrillStatsHeader: View {
    let repCount: Int
    let accuracy: Double
    let currentMove: Int
    let totalMoves: Int
    let lineName: String
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                // Rep counter
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.orange)
                    Text("\(repCount)")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Text("reps")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                Spacer()
                
                // Current line
                Text(lineName)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(1)
                
                Spacer()
                
                // Accuracy
                HStack(spacing: 6) {
                    Image(systemName: "target")
                        .foregroundColor(accuracy >= 80 ? AppTheme.greenAccent : accuracy >= 50 ? .yellow : .red)
                    Text("\(Int(accuracy))%")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
            }
            
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 6)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppTheme.accentColor)
                        .frame(width: totalMoves > 0 ? geo.size.width * CGFloat(currentMove) / CGFloat(totalMoves) : 0, height: 6)
                }
            }
            .frame(height: 6)
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
    }
}

struct DrillFeedbackPanel: View {
    let feedback: DrillFeedback?
    let isPlayerTurn: Bool
    let isComplete: Bool
    let playerColor: PieceColor
    let onNextRep: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            if let fb = feedback {
                HStack(spacing: 12) {
                    Image(systemName: fb.icon)
                        .foregroundColor(fb.color)
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(fb.title)
                            .font(.headline)
                            .foregroundColor(fb.color == AppTheme.textSecondary ? .white : fb.color)
                        
                        if let subtitle = fb.subtitle {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(3)
                        }
                    }
                    
                    Spacer()
                }
                
                if isComplete {
                    Button(action: onNextRep) {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Next Rep")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.accentColor)
                        .cornerRadius(10)
                    }
                }
            } else {
                HStack {
                    Image(systemName: isPlayerTurn ? "hand.tap" : "hourglass")
                        .foregroundColor(AppTheme.textSecondary)
                    Text(isPlayerTurn ? "Your turn (\(playerColor.displayName))" : "Opponent's turn...")
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                }
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .animation(.easeInOut(duration: 0.3), value: feedback?.title)
    }
}

struct DrillControls: View {
    @Binding var isPaused: Bool
    let onRestart: () -> Void
    let onShowStats: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: onRestart) {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Restart")
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(AppTheme.cardBackground)
                .cornerRadius(10)
            }
            
            Button(action: { isPaused.toggle() }) {
                HStack {
                    Image(systemName: isPaused ? "play.fill" : "pause.fill")
                    Text(isPaused ? "Resume" : "Pause")
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(isPaused ? AppTheme.greenAccent : AppTheme.cardBackground)
                .cornerRadius(10)
            }
            
            Spacer()
            
            Button(action: onShowStats) {
                HStack {
                    Image(systemName: "chart.bar.fill")
                    Text("Stats")
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(AppTheme.cardBackground)
                .cornerRadius(10)
            }
        }
    }
}

struct DrillStatsSheet: View {
    let opening: Opening
    let repCount: Int
    let correctCount: Int
    let totalMistakes: Int
    let accuracy: Double
    let onDismiss: () -> Void
    let onContinue: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            AppTheme.backgroundColor.ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 50))
                        .foregroundColor(AppTheme.accentColor)
                    
                    Text("Drill Stats")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text(opening.name)
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                }
                
                // Stats grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    StatCard(title: "Reps", value: "\(repCount)", icon: "flame.fill", color: .orange)
                    StatCard(title: "Perfect", value: "\(correctCount)", icon: "star.fill", color: .yellow)
                    StatCard(title: "Accuracy", value: "\(Int(accuracy))%", icon: "target", color: accuracy >= 80 ? AppTheme.greenAccent : .orange)
                    StatCard(title: "Mistakes", value: "\(totalMistakes)", icon: "xmark.circle", color: totalMistakes == 0 ? AppTheme.greenAccent : .red)
                }
                .padding(.horizontal)
                
                // Lines practiced
                VStack(alignment: .leading, spacing: 8) {
                    Text("Lines Available")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    ForEach(opening.allLines) { line in
                        HStack {
                            Image(systemName: line.isMainLine ? "star.fill" : "arrow.triangle.branch")
                                .foregroundColor(line.isMainLine ? .yellow : AppTheme.accentColor)
                                .font(.caption)
                            Text(line.name)
                                .font(.subheadline)
                                .foregroundColor(.white)
                            Spacer()
                        }
                    }
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
                
                // Buttons
                VStack(spacing: 12) {
                    Button(action: {
                        dismiss()
                        onContinue()
                    }) {
                        HStack {
                            Image(systemName: "flame.fill")
                            Text("Keep Drilling")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.accentColor)
                        .cornerRadius(12)
                    }
                    
                    Button(action: {
                        dismiss()
                        onDismiss()
                    }) {
                        Text("Done")
                            .font(.headline)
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

private struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
    }
}

#Preview {
    PracticeView(opening: Opening.preview)
        .environmentObject(ProgressStore())
}
