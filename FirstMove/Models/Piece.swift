//
//  Piece.swift
//  Gambyt
//
//  Represents a chess piece with its type and color
//

import Foundation

/// Represents the color of a chess piece or player
enum PieceColor: String, Codable, CaseIterable {
    case white
    case black
    
    /// Returns the opposite color
    var opposite: PieceColor {
        self == .white ? .black : .white
    }
    
    /// Display name for UI
    var displayName: String {
        rawValue.capitalized
    }
}

/// Represents the type of a chess piece
enum PieceType: String, Codable, CaseIterable {
    case king
    case queen
    case rook
    case bishop
    case knight
    case pawn
    
    /// Standard algebraic notation letter for the piece
    /// Pawns have no letter in SAN
    var sanLetter: String {
        switch self {
        case .king: return "K"
        case .queen: return "Q"
        case .rook: return "R"
        case .bishop: return "B"
        case .knight: return "N"
        case .pawn: return ""
        }
    }
    
    /// Unicode chess symbol for white pieces
    var whiteSymbol: String {
        switch self {
        case .king: return "♔"
        case .queen: return "♕"
        case .rook: return "♖"
        case .bishop: return "♗"
        case .knight: return "♘"
        case .pawn: return "♙"
        }
    }
    
    /// Unicode chess symbol for black pieces
    var blackSymbol: String {
        switch self {
        case .king: return "♚"
        case .queen: return "♛"
        case .rook: return "♜"
        case .bishop: return "♝"
        case .knight: return "♞"
        case .pawn: return "♟"
        }
    }
}

/// Represents a chess piece on the board
struct Piece: Equatable, Hashable {
    let type: PieceType
    let color: PieceColor
    
    /// Returns the appropriate Unicode symbol for this piece
    var symbol: String {
        color == .white ? type.whiteSymbol : type.blackSymbol
    }
    
    /// Standard starting pieces for white
    static let whiteKing = Piece(type: .king, color: .white)
    static let whiteQueen = Piece(type: .queen, color: .white)
    static let whiteRook = Piece(type: .rook, color: .white)
    static let whiteBishop = Piece(type: .bishop, color: .white)
    static let whiteKnight = Piece(type: .knight, color: .white)
    static let whitePawn = Piece(type: .pawn, color: .white)
    
    /// Standard starting pieces for black
    static let blackKing = Piece(type: .king, color: .black)
    static let blackQueen = Piece(type: .queen, color: .black)
    static let blackRook = Piece(type: .rook, color: .black)
    static let blackBishop = Piece(type: .bishop, color: .black)
    static let blackKnight = Piece(type: .knight, color: .black)
    static let blackPawn = Piece(type: .pawn, color: .black)
}
