//
//  Move.swift
//  Gambyt
//
//  Represents a chess move with standard algebraic notation support
//

import Foundation

/// Represents a square on the chessboard
struct Square: Equatable, Hashable, CustomStringConvertible {
    /// File (column) from 0-7, where 0 = 'a' and 7 = 'h'
    let file: Int
    /// Rank (row) from 0-7, where 0 = rank 1 and 7 = rank 8
    let rank: Int
    
    /// Check if the square is valid (within board bounds)
    var isValid: Bool {
        file >= 0 && file < 8 && rank >= 0 && rank < 8
    }
    
    /// Standard algebraic notation for the square (e.g., "e4")
    var description: String {
        guard isValid else { return "invalid" }
        let fileChar = Character(UnicodeScalar(97 + file)!) // 'a' = 97
        return "\(fileChar)\(rank + 1)"
    }
    
    /// Create a square from algebraic notation (e.g., "e4")
    init?(notation: String) {
        guard notation.count == 2 else { return nil }
        let chars = Array(notation.lowercased())
        guard let fileChar = chars[0].asciiValue,
              let rankChar = chars[1].wholeNumberValue else { return nil }
        
        let file = Int(fileChar) - 97 // 'a' = 97
        let rank = rankChar - 1
        
        guard file >= 0 && file < 8 && rank >= 0 && rank < 8 else { return nil }
        
        self.file = file
        self.rank = rank
    }
    
    /// Create a square from file and rank indices
    init(file: Int, rank: Int) {
        self.file = file
        self.rank = rank
    }
    
    /// Check if square is same color as another (for bishop movement validation)
    func isSameColor(as other: Square) -> Bool {
        (file + rank) % 2 == (other.file + other.rank) % 2
    }
}

/// Represents a move in the opening line from JSON
struct OpeningMove: Codable, Identifiable {
    let id: UUID
    /// Standard algebraic notation (e.g., "e4", "Nf3", "O-O")
    let san: String
    /// Short explanation of why this move is played
    let explanation: String
    
    enum CodingKeys: String, CodingKey {
        case san, explanation
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.san = try container.decode(String.self, forKey: .san)
        self.explanation = try container.decode(String.self, forKey: .explanation)
    }
    
    init(san: String, explanation: String) {
        self.id = UUID()
        self.san = san
        self.explanation = explanation
    }
}

/// Represents an executed move on the board
struct ExecutedMove: Equatable {
    let piece: Piece
    let from: Square
    let to: Square
    let capturedPiece: Piece?
    let isKingsideCastle: Bool
    let isQueensideCastle: Bool
    let promotionPiece: PieceType?
    
    init(piece: Piece, from: Square, to: Square, capturedPiece: Piece? = nil,
         isKingsideCastle: Bool = false, isQueensideCastle: Bool = false,
         promotionPiece: PieceType? = nil) {
        self.piece = piece
        self.from = from
        self.to = to
        self.capturedPiece = capturedPiece
        self.isKingsideCastle = isKingsideCastle
        self.isQueensideCastle = isQueensideCastle
        self.promotionPiece = promotionPiece
    }
    
    /// Generate SAN notation for this move
    func toSAN(boardBeforeMove: BoardState) -> String {
        // Handle castling
        if isKingsideCastle { return "O-O" }
        if isQueensideCastle { return "O-O-O" }
        
        var san = ""
        
        // Add piece letter (not for pawns)
        if piece.type != .pawn {
            san += piece.type.sanLetter
        }
        
        // Check for disambiguation (multiple pieces of same type can reach the square)
        if piece.type != .pawn {
            let sameTypePieces = boardBeforeMove.findPieces(of: piece.type, color: piece.color)
            let otherPiecesThatCanReach = sameTypePieces.filter { square in
                square != from && boardBeforeMove.canPieceReach(from: square, to: to, piece: piece)
            }
            
            if !otherPiecesThatCanReach.isEmpty {
                let sameFile = otherPiecesThatCanReach.contains { $0.file == from.file }
                let sameRank = otherPiecesThatCanReach.contains { $0.rank == from.rank }
                
                if !sameFile {
                    san += String(from.description.first!)
                } else if !sameRank {
                    san += String(from.description.last!)
                } else {
                    san += from.description
                }
            }
        }
        
        // Add capture notation
        if capturedPiece != nil {
            if piece.type == .pawn {
                san += String(from.description.first!) // Add file for pawn captures
            }
            san += "x"
        }
        
        // Add destination square
        san += to.description
        
        // Add promotion
        if let promo = promotionPiece {
            san += "=\(promo.sanLetter)"
        }
        
        return san
    }
}
