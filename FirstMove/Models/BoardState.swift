//
//  BoardState.swift
//  Gambyt
//
//  Represents the current state of the chess board
//

import Foundation

/// Represents the complete state of a chess board
class BoardState: ObservableObject, Equatable {
    /// 8x8 board array. board[file][rank] where file 0 = 'a', rank 0 = '1'
    @Published private(set) var board: [[Piece?]]
    
    /// Current player to move
    @Published private(set) var currentTurn: PieceColor
    
    /// Castling rights
    @Published private(set) var whiteCanCastleKingside: Bool
    @Published private(set) var whiteCanCastleQueenside: Bool
    @Published private(set) var blackCanCastleKingside: Bool
    @Published private(set) var blackCanCastleQueenside: Bool
    
    /// Move history for the current game
    @Published private(set) var moveHistory: [ExecutedMove]
    
    // MARK: - Initialization
    
    /// Create a new board with standard starting position
    init() {
        self.board = Array(repeating: Array(repeating: nil, count: 8), count: 8)
        self.currentTurn = .white
        self.whiteCanCastleKingside = true
        self.whiteCanCastleQueenside = true
        self.blackCanCastleKingside = true
        self.blackCanCastleQueenside = true
        self.moveHistory = []
        setupStandardPosition()
    }
    
    /// Create a copy of another board state
    init(copying other: BoardState) {
        self.board = other.board
        self.currentTurn = other.currentTurn
        self.whiteCanCastleKingside = other.whiteCanCastleKingside
        self.whiteCanCastleQueenside = other.whiteCanCastleQueenside
        self.blackCanCastleKingside = other.blackCanCastleKingside
        self.blackCanCastleQueenside = other.blackCanCastleQueenside
        self.moveHistory = other.moveHistory
    }
    
    static func == (lhs: BoardState, rhs: BoardState) -> Bool {
        lhs.board == rhs.board && lhs.currentTurn == rhs.currentTurn
    }
    
    // MARK: - Board Setup
    
    /// Set up the standard chess starting position
    private func setupStandardPosition() {
        // Clear board
        for file in 0..<8 {
            for rank in 0..<8 {
                board[file][rank] = nil
            }
        }
        
        // White pieces (rank 0 = row 1)
        board[0][0] = .whiteRook
        board[1][0] = .whiteKnight
        board[2][0] = .whiteBishop
        board[3][0] = .whiteQueen
        board[4][0] = .whiteKing
        board[5][0] = .whiteBishop
        board[6][0] = .whiteKnight
        board[7][0] = .whiteRook
        
        // White pawns (rank 1 = row 2)
        for file in 0..<8 {
            board[file][1] = .whitePawn
        }
        
        // Black pieces (rank 7 = row 8)
        board[0][7] = .blackRook
        board[1][7] = .blackKnight
        board[2][7] = .blackBishop
        board[3][7] = .blackQueen
        board[4][7] = .blackKing
        board[5][7] = .blackBishop
        board[6][7] = .blackKnight
        board[7][7] = .blackRook
        
        // Black pawns (rank 6 = row 7)
        for file in 0..<8 {
            board[file][6] = .blackPawn
        }
    }
    
    /// Reset to standard starting position
    func reset() {
        setupStandardPosition()
        currentTurn = .white
        whiteCanCastleKingside = true
        whiteCanCastleQueenside = true
        blackCanCastleKingside = true
        blackCanCastleQueenside = true
        moveHistory = []
    }
    
    // MARK: - Board Access
    
    /// Get the piece at a given square
    func piece(at square: Square) -> Piece? {
        guard square.isValid else { return nil }
        return board[square.file][square.rank]
    }
    
    /// Set a piece at a given square
    func setPiece(_ piece: Piece?, at square: Square) {
        guard square.isValid else { return }
        board[square.file][square.rank] = piece
    }
    
    /// Find all squares containing pieces of a specific type and color
    func findPieces(of type: PieceType, color: PieceColor) -> [Square] {
        var squares: [Square] = []
        for file in 0..<8 {
            for rank in 0..<8 {
                if let piece = board[file][rank],
                   piece.type == type && piece.color == color {
                    squares.append(Square(file: file, rank: rank))
                }
            }
        }
        return squares
    }
    
    /// Find the king's position for a given color
    func findKing(color: PieceColor) -> Square? {
        findPieces(of: .king, color: color).first
    }
    
    // MARK: - Move Execution
    
    /// Execute a move on the board
    func executeMove(_ move: ExecutedMove) {
        // Remove piece from origin
        setPiece(nil, at: move.from)
        
        // Handle promotion
        let pieceToPlace: Piece
        if let promotionType = move.promotionPiece {
            pieceToPlace = Piece(type: promotionType, color: move.piece.color)
        } else {
            pieceToPlace = move.piece
        }
        
        // Place piece at destination
        setPiece(pieceToPlace, at: move.to)
        
        // Handle castling rook movement
        if move.isKingsideCastle {
            let rookRank = move.piece.color == .white ? 0 : 7
            setPiece(nil, at: Square(file: 7, rank: rookRank))
            setPiece(Piece(type: .rook, color: move.piece.color), at: Square(file: 5, rank: rookRank))
        } else if move.isQueensideCastle {
            let rookRank = move.piece.color == .white ? 0 : 7
            setPiece(nil, at: Square(file: 0, rank: rookRank))
            setPiece(Piece(type: .rook, color: move.piece.color), at: Square(file: 3, rank: rookRank))
        }
        
        // Update castling rights
        updateCastlingRights(for: move)
        
        // Add to history
        moveHistory.append(move)
        
        // Switch turn
        currentTurn = currentTurn.opposite
    }
    
    /// Update castling rights based on a move
    private func updateCastlingRights(for move: ExecutedMove) {
        // King moves remove all castling rights for that color
        if move.piece.type == .king {
            if move.piece.color == .white {
                whiteCanCastleKingside = false
                whiteCanCastleQueenside = false
            } else {
                blackCanCastleKingside = false
                blackCanCastleQueenside = false
            }
        }
        
        // Rook moves remove castling rights for that side
        if move.piece.type == .rook {
            if move.piece.color == .white {
                if move.from == Square(file: 0, rank: 0) { whiteCanCastleQueenside = false }
                if move.from == Square(file: 7, rank: 0) { whiteCanCastleKingside = false }
            } else {
                if move.from == Square(file: 0, rank: 7) { blackCanCastleQueenside = false }
                if move.from == Square(file: 7, rank: 7) { blackCanCastleKingside = false }
            }
        }
        
        // Capturing a rook also removes castling rights
        if let captured = move.capturedPiece, captured.type == .rook {
            if move.to == Square(file: 0, rank: 0) { whiteCanCastleQueenside = false }
            if move.to == Square(file: 7, rank: 0) { whiteCanCastleKingside = false }
            if move.to == Square(file: 0, rank: 7) { blackCanCastleQueenside = false }
            if move.to == Square(file: 7, rank: 7) { blackCanCastleKingside = false }
        }
    }
    
    // MARK: - Move Validation Helpers
    
    /// Check if a piece can reach a square (used for SAN disambiguation)
    func canPieceReach(from: Square, to: Square, piece: Piece) -> Bool {
        // Basic reachability check without full legality
        guard from.isValid && to.isValid else { return false }
        
        let fileDiff = abs(to.file - from.file)
        let rankDiff = abs(to.rank - from.rank)
        
        switch piece.type {
        case .knight:
            return (fileDiff == 2 && rankDiff == 1) || (fileDiff == 1 && rankDiff == 2)
        case .bishop:
            return fileDiff == rankDiff && isPathClear(from: from, to: to)
        case .rook:
            return (fileDiff == 0 || rankDiff == 0) && isPathClear(from: from, to: to)
        case .queen:
            return (fileDiff == rankDiff || fileDiff == 0 || rankDiff == 0) && isPathClear(from: from, to: to)
        case .king:
            return fileDiff <= 1 && rankDiff <= 1
        case .pawn:
            return true // Pawn moves are context-specific
        }
    }
    
    /// Check if path between two squares is clear (for sliding pieces)
    func isPathClear(from: Square, to: Square) -> Bool {
        let fileDir = (to.file - from.file).signum()
        let rankDir = (to.rank - from.rank).signum()
        
        var current = Square(file: from.file + fileDir, rank: from.rank + rankDir)
        
        while current != to {
            if piece(at: current) != nil {
                return false
            }
            current = Square(file: current.file + fileDir, rank: current.rank + rankDir)
        }
        
        return true
    }
    
    /// Check if a square is attacked by the opponent
    func isSquareAttacked(_ square: Square, by attackerColor: PieceColor) -> Bool {
        // Check knight attacks
        let knightOffsets = [(-2,-1),(-2,1),(-1,-2),(-1,2),(1,-2),(1,2),(2,-1),(2,1)]
        for (df, dr) in knightOffsets {
            let attackSquare = Square(file: square.file + df, rank: square.rank + dr)
            if let piece = piece(at: attackSquare),
               piece.color == attackerColor && piece.type == .knight {
                return true
            }
        }
        
        // Check diagonal attacks (bishop, queen, pawn, king)
        let diagonals = [(-1,-1),(-1,1),(1,-1),(1,1)]
        for (df, dr) in diagonals {
            var dist = 1
            while true {
                let attackSquare = Square(file: square.file + df * dist, rank: square.rank + dr * dist)
                guard attackSquare.isValid else { break }
                
                if let piece = piece(at: attackSquare) {
                    if piece.color == attackerColor {
                        if piece.type == .bishop || piece.type == .queen {
                            return true
                        }
                        if piece.type == .king && dist == 1 {
                            return true
                        }
                        // Pawn attacks
                        if piece.type == .pawn && dist == 1 {
                            let pawnAttackDir = attackerColor == .white ? 1 : -1
                            if dr == pawnAttackDir {
                                return true
                            }
                        }
                    }
                    break
                }
                dist += 1
            }
        }
        
        // Check straight attacks (rook, queen, king)
        let straights = [(-1,0),(1,0),(0,-1),(0,1)]
        for (df, dr) in straights {
            var dist = 1
            while true {
                let attackSquare = Square(file: square.file + df * dist, rank: square.rank + dr * dist)
                guard attackSquare.isValid else { break }
                
                if let piece = piece(at: attackSquare) {
                    if piece.color == attackerColor {
                        if piece.type == .rook || piece.type == .queen {
                            return true
                        }
                        if piece.type == .king && dist == 1 {
                            return true
                        }
                    }
                    break
                }
                dist += 1
            }
        }
        
        return false
    }
    
    /// Check if the current player's king is in check
    func isInCheck(color: PieceColor) -> Bool {
        guard let kingSquare = findKing(color: color) else { return false }
        return isSquareAttacked(kingSquare, by: color.opposite)
    }
}
