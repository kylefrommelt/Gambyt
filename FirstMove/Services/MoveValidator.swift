//
//  MoveValidator.swift
//  Gambyt
//
//  Lightweight chess rules engine for move validation
//

import Foundation

/// Service responsible for validating chess moves and parsing SAN notation
final class MoveValidator {
    
    /// Shared singleton instance
    static let shared = MoveValidator()
    
    private init() {}
    
    // MARK: - SAN Parsing
    
    /// Parse a SAN move string and find the corresponding executed move
    /// - Parameters:
    ///   - san: Standard algebraic notation move (e.g., "e4", "Nf3", "O-O")
    ///   - board: Current board state
    /// - Returns: ExecutedMove if valid, nil if invalid
    func parseMove(san: String, board: BoardState) -> ExecutedMove? {
        let color = board.currentTurn
        var sanClean = san.trimmingCharacters(in: .whitespaces)
        
        // Remove check/checkmate symbols
        sanClean = sanClean.replacingOccurrences(of: "+", with: "")
        sanClean = sanClean.replacingOccurrences(of: "#", with: "")
        
        // Handle castling
        if sanClean == "O-O" || sanClean == "0-0" {
            return parseCastling(kingside: true, color: color, board: board)
        }
        if sanClean == "O-O-O" || sanClean == "0-0-0" {
            return parseCastling(kingside: false, color: color, board: board)
        }
        
        // Parse regular move
        return parseRegularMove(san: sanClean, color: color, board: board)
    }
    
    /// Parse a castling move
    private func parseCastling(kingside: Bool, color: PieceColor, board: BoardState) -> ExecutedMove? {
        let rank = color == .white ? 0 : 7
        let kingFrom = Square(file: 4, rank: rank)
        
        // Verify king is present
        guard let king = board.piece(at: kingFrom), king.type == .king, king.color == color else {
            return nil
        }
        
        // Check castling rights
        if kingside {
            guard (color == .white ? board.whiteCanCastleKingside : board.blackCanCastleKingside) else {
                return nil
            }
        } else {
            guard (color == .white ? board.whiteCanCastleQueenside : board.blackCanCastleQueenside) else {
                return nil
            }
        }
        
        // Check path is clear
        if kingside {
            // f and g files must be empty
            if board.piece(at: Square(file: 5, rank: rank)) != nil ||
               board.piece(at: Square(file: 6, rank: rank)) != nil {
                return nil
            }
            // Rook must be present
            guard let rook = board.piece(at: Square(file: 7, rank: rank)),
                  rook.type == .rook, rook.color == color else {
                return nil
            }
        } else {
            // b, c, d files must be empty
            if board.piece(at: Square(file: 1, rank: rank)) != nil ||
               board.piece(at: Square(file: 2, rank: rank)) != nil ||
               board.piece(at: Square(file: 3, rank: rank)) != nil {
                return nil
            }
            // Rook must be present
            guard let rook = board.piece(at: Square(file: 0, rank: rank)),
                  rook.type == .rook, rook.color == color else {
                return nil
            }
        }
        
        // Check king doesn't pass through check
        let checkSquares = kingside ? [4, 5, 6] : [4, 3, 2]
        for file in checkSquares {
            if board.isSquareAttacked(Square(file: file, rank: rank), by: color.opposite) {
                return nil
            }
        }
        
        let kingTo = Square(file: kingside ? 6 : 2, rank: rank)
        return ExecutedMove(
            piece: king,
            from: kingFrom,
            to: kingTo,
            isKingsideCastle: kingside,
            isQueensideCastle: !kingside
        )
    }
    
    /// Parse a regular (non-castling) move
    private func parseRegularMove(san: String, color: PieceColor, board: BoardState) -> ExecutedMove? {
        var san = san
        var promotionPiece: PieceType?
        
        // Check for promotion
        if san.contains("=") {
            let parts = san.split(separator: "=")
            if parts.count == 2 {
                san = String(parts[0])
                let promoPart = String(parts[1])
                promotionPiece = pieceTypeFromLetter(promoPart)
            }
        }
        
        // Determine piece type
        var pieceType: PieceType = .pawn
        var sanIndex = san.startIndex
        
        if let first = san.first, first.isUppercase {
            pieceType = pieceTypeFromLetter(String(first)) ?? .pawn
            if pieceType != .pawn {
                sanIndex = san.index(after: sanIndex)
            }
        }
        
        // Check for capture
        let isCapture = san.contains("x")
        san = san.replacingOccurrences(of: "x", with: "")
        
        // Get remaining string after piece letter
        let remaining = String(san[sanIndex...])
        
        // Parse destination square (last 2 characters)
        guard remaining.count >= 2 else { return nil }
        let destString = String(remaining.suffix(2))
        guard let destination = Square(notation: destString) else { return nil }
        
        // Parse disambiguation (characters before destination)
        var disambigFile: Int?
        var disambigRank: Int?
        
        if remaining.count > 2 {
            let disambig = String(remaining.dropLast(2))
            for char in disambig {
                if char.isLetter, let ascii = char.lowercased().first?.asciiValue {
                    disambigFile = Int(ascii) - 97
                } else if char.isNumber, let rank = char.wholeNumberValue {
                    disambigRank = rank - 1
                }
            }
        }
        
        // Find the piece that makes this move
        let piece = Piece(type: pieceType, color: color)
        let candidates = board.findPieces(of: pieceType, color: color)
        
        var validMoves: [(from: Square, move: ExecutedMove)] = []
        
        for fromSquare in candidates {
            // Apply disambiguation
            if let df = disambigFile, fromSquare.file != df { continue }
            if let dr = disambigRank, fromSquare.rank != dr { continue }
            
            // Check if move is legal
            if let move = validateMove(from: fromSquare, to: destination, piece: piece, board: board, promotionPiece: promotionPiece) {
                // Verify capture matches
                let hasCapture = move.capturedPiece != nil
                if isCapture == hasCapture || (pieceType == .pawn && isCapture) {
                    validMoves.append((fromSquare, move))
                }
            }
        }
        
        // Should have exactly one valid move
        if validMoves.count == 1 {
            return validMoves[0].move
        }
        
        return nil
    }
    
    /// Convert a letter to piece type
    private func pieceTypeFromLetter(_ letter: String) -> PieceType? {
        switch letter.uppercased() {
        case "K": return .king
        case "Q": return .queen
        case "R": return .rook
        case "B": return .bishop
        case "N": return .knight
        default: return nil
        }
    }
    
    // MARK: - Move Validation
    
    /// Validate a move from one square to another
    /// - Parameters:
    ///   - from: Source square
    ///   - to: Destination square
    ///   - piece: The piece being moved
    ///   - board: Current board state
    ///   - promotionPiece: Piece type to promote to (for pawn promotion)
    /// - Returns: ExecutedMove if valid, nil if invalid
    func validateMove(from: Square, to: Square, piece: Piece, board: BoardState, promotionPiece: PieceType? = nil) -> ExecutedMove? {
        guard from.isValid && to.isValid else { return nil }
        guard from != to else { return nil }
        
        // Verify piece is at source
        guard let sourcePiece = board.piece(at: from), sourcePiece == piece else { return nil }
        
        // Check destination isn't occupied by same color
        if let destPiece = board.piece(at: to), destPiece.color == piece.color {
            return nil
        }
        
        // Validate based on piece type
        let isValidMove: Bool
        switch piece.type {
        case .pawn:
            isValidMove = isValidPawnMove(from: from, to: to, piece: piece, board: board)
        case .knight:
            isValidMove = isValidKnightMove(from: from, to: to)
        case .bishop:
            isValidMove = isValidBishopMove(from: from, to: to, board: board)
        case .rook:
            isValidMove = isValidRookMove(from: from, to: to, board: board)
        case .queen:
            isValidMove = isValidQueenMove(from: from, to: to, board: board)
        case .king:
            isValidMove = isValidKingMove(from: from, to: to, board: board)
        }
        
        guard isValidMove else { return nil }
        
        // Create the move
        let capturedPiece = board.piece(at: to)
        
        // Handle promotion
        var promo = promotionPiece
        if piece.type == .pawn {
            let promotionRank = piece.color == .white ? 7 : 0
            if to.rank == promotionRank {
                promo = promo ?? .queen // Default to queen promotion
            }
        }
        
        let move = ExecutedMove(
            piece: piece,
            from: from,
            to: to,
            capturedPiece: capturedPiece,
            promotionPiece: promo
        )
        
        // Check that this move doesn't leave own king in check
        let testBoard = BoardState(copying: board)
        testBoard.executeMove(move)
        if testBoard.isInCheck(color: piece.color) {
            return nil
        }
        
        return move
    }
    
    // MARK: - Piece Movement Validation
    
    private func isValidPawnMove(from: Square, to: Square, piece: Piece, board: BoardState) -> Bool {
        let direction = piece.color == .white ? 1 : -1
        let startRank = piece.color == .white ? 1 : 6
        
        let fileDiff = to.file - from.file
        let rankDiff = to.rank - from.rank
        
        // Single push
        if fileDiff == 0 && rankDiff == direction {
            return board.piece(at: to) == nil
        }
        
        // Double push from starting position
        if fileDiff == 0 && rankDiff == 2 * direction && from.rank == startRank {
            let intermediate = Square(file: from.file, rank: from.rank + direction)
            return board.piece(at: intermediate) == nil && board.piece(at: to) == nil
        }
        
        // Capture
        if abs(fileDiff) == 1 && rankDiff == direction {
            return board.piece(at: to) != nil
        }
        
        return false
    }
    
    private func isValidKnightMove(from: Square, to: Square) -> Bool {
        let fileDiff = abs(to.file - from.file)
        let rankDiff = abs(to.rank - from.rank)
        return (fileDiff == 2 && rankDiff == 1) || (fileDiff == 1 && rankDiff == 2)
    }
    
    private func isValidBishopMove(from: Square, to: Square, board: BoardState) -> Bool {
        let fileDiff = abs(to.file - from.file)
        let rankDiff = abs(to.rank - from.rank)
        
        guard fileDiff == rankDiff else { return false }
        return board.isPathClear(from: from, to: to)
    }
    
    private func isValidRookMove(from: Square, to: Square, board: BoardState) -> Bool {
        let fileDiff = abs(to.file - from.file)
        let rankDiff = abs(to.rank - from.rank)
        
        guard fileDiff == 0 || rankDiff == 0 else { return false }
        return board.isPathClear(from: from, to: to)
    }
    
    private func isValidQueenMove(from: Square, to: Square, board: BoardState) -> Bool {
        return isValidBishopMove(from: from, to: to, board: board) ||
               isValidRookMove(from: from, to: to, board: board)
    }
    
    private func isValidKingMove(from: Square, to: Square, board: BoardState) -> Bool {
        let fileDiff = abs(to.file - from.file)
        let rankDiff = abs(to.rank - from.rank)
        return fileDiff <= 1 && rankDiff <= 1
    }
    
    // MARK: - Move Comparison
    
    /// Check if a user's move matches the expected opening move
    /// - Parameters:
    ///   - userMove: The move made by the user
    ///   - expectedSAN: The expected move in SAN notation
    ///   - board: The board state before the move
    /// - Returns: true if the moves match
    func doesMoveMatch(_ userMove: ExecutedMove, expectedSAN: String, board: BoardState) -> Bool {
        // Parse the expected move
        guard let expectedMove = parseMove(san: expectedSAN, board: board) else {
            return false
        }
        
        // Compare moves
        return userMove.from == expectedMove.from &&
               userMove.to == expectedMove.to &&
               userMove.piece == expectedMove.piece &&
               userMove.isKingsideCastle == expectedMove.isKingsideCastle &&
               userMove.isQueensideCastle == expectedMove.isQueensideCastle
    }
    
    /// Get all legal moves for the current player
    func getLegalMoves(for board: BoardState) -> [ExecutedMove] {
        var moves: [ExecutedMove] = []
        let color = board.currentTurn
        
        for file in 0..<8 {
            for rank in 0..<8 {
                let fromSquare = Square(file: file, rank: rank)
                guard let piece = board.piece(at: fromSquare), piece.color == color else { continue }
                
                // Try all possible destinations
                for destFile in 0..<8 {
                    for destRank in 0..<8 {
                        let toSquare = Square(file: destFile, rank: destRank)
                        if let move = validateMove(from: fromSquare, to: toSquare, piece: piece, board: board) {
                            moves.append(move)
                        }
                    }
                }
            }
        }
        
        // Add castling moves
        if let castleKingside = parseCastling(kingside: true, color: color, board: board) {
            moves.append(castleKingside)
        }
        if let castleQueenside = parseCastling(kingside: false, color: color, board: board) {
            moves.append(castleQueenside)
        }
        
        return moves
    }
}
