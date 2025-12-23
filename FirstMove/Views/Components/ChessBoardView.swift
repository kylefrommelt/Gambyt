//
//  ChessBoardView.swift
//  Gambyt
//
//  Interactive chess board component with drag and tap support
//

import SwiftUI

/// Interactive chess board view with tap and drag support
struct ChessBoardView: View {
    @ObservedObject var boardState: BoardState
    let playerColor: PieceColor
    let onMove: (Square, Square) -> Void
    let highlightedSquares: Set<Square>
    let lastMove: (from: Square, to: Square)?
    let isInteractive: Bool
    
    @State private var selectedSquare: Square?
    @State private var draggedPiece: (square: Square, piece: Piece)?
    @State private var dragOffset: CGSize = .zero
    @State private var dragStartLocation: CGPoint = .zero
    
    /// Whether the board should be flipped (Black's perspective)
    private var isFlipped: Bool {
        playerColor == .black
    }
    
    init(
        boardState: BoardState,
        playerColor: PieceColor,
        onMove: @escaping (Square, Square) -> Void,
        highlightedSquares: Set<Square> = [],
        lastMove: (from: Square, to: Square)? = nil,
        isInteractive: Bool = true
    ) {
        self.boardState = boardState
        self.playerColor = playerColor
        self.onMove = onMove
        self.highlightedSquares = highlightedSquares
        self.lastMove = lastMove
        self.isInteractive = isInteractive
    }
    
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let squareSize = size / 8
            
            ZStack {
                // Board with squares and pieces integrated
                boardWithPieces(squareSize: squareSize)
                
                // Dragged piece overlay (rendered on top of everything)
                if let dragged = draggedPiece {
                    draggedPieceOverlay(dragged: dragged, squareSize: squareSize, boardSize: size)
                }
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color(hex: "5a5a5a"), lineWidth: 2)
            )
            .shadow(color: Color.black.opacity(0.4), radius: 12, x: 0, y: 6)
        }
        .aspectRatio(1, contentMode: .fit)
    }
    
    // MARK: - Board with Integrated Pieces
    
    private func boardWithPieces(squareSize: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<8, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { col in
                        let square = squareForDisplay(row: row, col: col)
                        squareWithPiece(square: square, row: row, col: col, squareSize: squareSize)
                    }
                }
            }
        }
    }
    
    private func squareWithPiece(square: Square, row: Int, col: Int, squareSize: CGFloat) -> some View {
        let isLight = (square.file + square.rank) % 2 == 1
        let isSelected = selectedSquare == square
        let isHighlighted = highlightedSquares.contains(square)
        let isLastMoveSquare = lastMove?.from == square || lastMove?.to == square
        let piece = boardState.piece(at: square)
        let isDragging = draggedPiece?.square == square
        
        return ZStack {
            // Square background
            Rectangle()
                .fill(squareColor(isLight: isLight, isSelected: isSelected, isHighlighted: isHighlighted, isLastMove: isLastMoveSquare))
            
            // Coordinate labels
            coordinateLabel(square: square, size: squareSize, isLight: isLight)
            
            // Piece (if present and not being dragged)
            if let piece = piece, !isDragging {
                ChessPieceView(piece: piece, size: squareSize * 0.85)
            }
        }
        .frame(width: squareSize, height: squareSize)
        .contentShape(Rectangle())
        .onTapGesture {
            handleTap(on: square)
        }
        .gesture(
            makeDragGesture(square: square, piece: piece, squareSize: squareSize)
        )
    }
    
    private func squareColor(isLight: Bool, isSelected: Bool, isHighlighted: Bool, isLastMove: Bool) -> Color {
        if isSelected {
            return Color(hex: "7FA650") // Green selection
        } else if isHighlighted {
            return Color(hex: "E74C3C").opacity(0.7) // Red highlight
        } else if isLastMove {
            return isLight ? Color(hex: "CDD26A") : Color(hex: "AAA23A") // Yellow last move
        } else {
            // Modern board colors
            return isLight ? Color(hex: "F0D9B5") : Color(hex: "B58863")
        }
    }
    
    private func coordinateLabel(square: Square, size: CGFloat, isLight: Bool) -> some View {
        let labelColor = isLight ? Color(hex: "B58863") : Color(hex: "F0D9B5")
        let displayRow = isFlipped ? square.rank : 7 - square.rank
        let displayCol = isFlipped ? 7 - square.file : square.file
        
        return ZStack {
            // File letter on bottom row
            if displayRow == 7 {
                Text(String(Character(UnicodeScalar(97 + square.file)!)))
                    .font(.system(size: size * 0.13, weight: .bold))
                    .foregroundColor(labelColor.opacity(0.9))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(2)
            }
            
            // Rank number on left column
            if displayCol == 0 {
                Text("\(square.rank + 1)")
                    .font(.system(size: size * 0.13, weight: .bold))
                    .foregroundColor(labelColor.opacity(0.9))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(2)
            }
        }
    }
    
    // MARK: - Dragged Piece Overlay
    
    private func draggedPieceOverlay(dragged: (square: Square, piece: Piece), squareSize: CGFloat, boardSize: CGFloat) -> some View {
        ChessPieceView(piece: dragged.piece, size: squareSize * 0.95)
            .shadow(color: .black.opacity(0.5), radius: 8, x: 3, y: 6)
            .position(
                x: dragStartLocation.x + dragOffset.width,
                y: dragStartLocation.y + dragOffset.height
            )
    }
    
    // MARK: - Interaction
    
    private func handleTap(on square: Square) {
        guard isInteractive else { return }
        
        if let selected = selectedSquare {
            // Second tap - try to make move
            if selected != square {
                onMove(selected, square)
            }
            selectedSquare = nil
        } else {
            // First tap - select piece if it's the current player's piece
            if let piece = boardState.piece(at: square), piece.color == boardState.currentTurn {
                selectedSquare = square
            }
        }
    }
    
    private func makeDragGesture(square: Square, piece: Piece?, squareSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 5, coordinateSpace: .named("board"))
            .onChanged { value in
                guard isInteractive else { return }
                guard let piece = piece, piece.color == boardState.currentTurn else { return }
                
                if draggedPiece == nil {
                    draggedPiece = (square, piece)
                    selectedSquare = square
                    dragStartLocation = value.startLocation
                }
                dragOffset = value.translation
            }
            .onEnded { value in
                guard let dragged = draggedPiece else { return }
                
                // Calculate target square from drop location
                let dropX = value.startLocation.x + value.translation.width
                let dropY = value.startLocation.y + value.translation.height
                
                let targetCol = Int(dropX / squareSize)
                let targetRow = Int(dropY / squareSize)
                
                if targetCol >= 0 && targetCol < 8 && targetRow >= 0 && targetRow < 8 {
                    let targetSquare = squareForDisplay(row: targetRow, col: targetCol)
                    if targetSquare != dragged.square {
                        onMove(dragged.square, targetSquare)
                    }
                }
                
                // Reset drag state
                draggedPiece = nil
                dragOffset = .zero
                dragStartLocation = .zero
                selectedSquare = nil
            }
    }
    
    // MARK: - Helpers
    
    private func squareForDisplay(row: Int, col: Int) -> Square {
        if isFlipped {
            return Square(file: 7 - col, rank: row)
        } else {
            return Square(file: col, rank: 7 - row)
        }
    }
}

// MARK: - Stylized Chess Piece View

struct ChessPieceView: View {
    let piece: Piece
    let size: CGFloat
    
    private let isWhite: Bool
    
    init(piece: Piece, size: CGFloat) {
        self.piece = piece
        self.size = size
        self.isWhite = piece.color == .white
    }
    
    var body: some View {
        ZStack {
            // For white pieces: dark outline behind for contrast
            if isWhite {
                Text(pieceCharacter)
                    .font(.system(size: size * 0.85))
                    .foregroundColor(Color(hex: "2C2C2C"))
                    .offset(x: 0.5, y: 0.5)
            }
            
            // Drop shadow
            Text(pieceCharacter)
                .font(.system(size: size * 0.85))
                .foregroundColor(.black.opacity(isWhite ? 0.2 : 0.4))
                .offset(x: 1, y: 2)
            
            // Main piece
            Text(pieceCharacter)
                .font(.system(size: size * 0.85))
                .foregroundStyle(
                    LinearGradient(
                        colors: isWhite
                            ? [Color(hex: "FFFFFF"), Color(hex: "F5F5F5"), Color(hex: "E0E0E0")]
                            : [Color(hex: "3D3D3D"), Color(hex: "2A2A2A"), Color(hex: "1A1A1A")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            // Inner highlight for 3D effect
            if isWhite {
                Text(pieceCharacter)
                    .font(.system(size: size * 0.85))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.white.opacity(0.8), Color.clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .blendMode(.overlay)
            }
        }
        .frame(width: size, height: size)
    }
    
    private var pieceCharacter: String {
        // Use FILLED Unicode symbols for ALL pieces (consistent look)
        // These are the "black" Unicode symbols but we color them ourselves
        switch piece.type {
        case .king: return "♚"
        case .queen: return "♛"
        case .rook: return "♜"
        case .bishop: return "♝"
        case .knight: return "♞"
        case .pawn: return "♟︎"
        }
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color(hex: "1a1a2e").ignoresSafeArea()
        VStack {
            ChessBoardView(
                boardState: BoardState(),
                playerColor: .white,
                onMove: { from, to in
                    print("Move: \(from) -> \(to)")
                }
            )
            .padding()
        }
    }
}
