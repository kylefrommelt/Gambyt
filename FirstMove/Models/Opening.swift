//
//  Opening.swift
//  Gambyt
//
//  Model for chess openings loaded from JSON
//

import Foundation

/// Represents a complete chess opening with its theory and variations
struct Opening: Codable, Identifiable {
    let id: String
    let name: String
    let color: PieceColor
    let description: String
    let goals: [String]
    let mainLine: OpeningLine
    let variations: [OpeningVariation]
    let fallbackPlan: String
    /// Reserved for future paid content
    let isPremium: Bool
    
    enum CodingKeys: String, CodingKey {
        case id, name, color, description, goals, mainLine, variations, fallbackPlan, isPremium
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        
        // Decode color from string
        let colorString = try container.decode(String.self, forKey: .color)
        guard let pieceColor = PieceColor(rawValue: colorString.lowercased()) else {
            throw DecodingError.dataCorruptedError(forKey: .color, in: container, debugDescription: "Invalid color: \(colorString)")
        }
        self.color = pieceColor
        
        self.description = try container.decode(String.self, forKey: .description)
        self.goals = try container.decode([String].self, forKey: .goals)
        self.mainLine = try container.decode(OpeningLine.self, forKey: .mainLine)
        self.variations = try container.decodeIfPresent([OpeningVariation].self, forKey: .variations) ?? []
        self.fallbackPlan = try container.decodeIfPresent(String.self, forKey: .fallbackPlan) ?? ""
        self.isPremium = try container.decodeIfPresent(Bool.self, forKey: .isPremium) ?? false
    }
    
    /// Get all playable lines (main + variations)
    var allLines: [PlayableLine] {
        var lines: [PlayableLine] = [
            PlayableLine(
                id: "main",
                name: mainLine.name,
                description: mainLine.description,
                moves: mainLine.moves,
                afterOpening: mainLine.afterOpening,
                isMainLine: true
            )
        ]
        
        for variation in variations {
            lines.append(PlayableLine(
                id: variation.id,
                name: variation.name,
                description: variation.description,
                moves: variation.moves,
                afterOpening: variation.afterOpening,
                isMainLine: false
            ))
        }
        
        return lines
    }
    
    /// Get a random line for practice
    func randomLine() -> PlayableLine {
        allLines.randomElement() ?? allLines[0]
    }
    
    /// Total move count in main line
    var mainLineMoveCount: Int {
        mainLine.moves.count
    }
}

/// Represents the main line of an opening
struct OpeningLine: Codable {
    let name: String
    let description: String
    let moves: [OpeningMove]
    let afterOpening: String
    
    enum CodingKeys: String, CodingKey {
        case name, description, moves, afterOpening
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decode(String.self, forKey: .name)
        self.description = try container.decode(String.self, forKey: .description)
        self.moves = try container.decode([OpeningMove].self, forKey: .moves)
        self.afterOpening = try container.decodeIfPresent(String.self, forKey: .afterOpening) ?? ""
    }
    
    init(name: String, description: String, moves: [OpeningMove], afterOpening: String = "") {
        self.name = name
        self.description = description
        self.moves = moves
        self.afterOpening = afterOpening
    }
}

/// Represents a variation/alternate line in an opening
struct OpeningVariation: Codable, Identifiable {
    let id: String
    let name: String
    let description: String
    let frequency: String
    let branchPoint: Int
    let opponentMove: String
    let moves: [OpeningMove]
    let afterOpening: String
    
    enum CodingKeys: String, CodingKey {
        case id, name, description, frequency, branchPoint, opponentMove, moves, afterOpening
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        self.description = try container.decode(String.self, forKey: .description)
        self.frequency = try container.decodeIfPresent(String.self, forKey: .frequency) ?? ""
        self.branchPoint = try container.decodeIfPresent(Int.self, forKey: .branchPoint) ?? 0
        self.opponentMove = try container.decodeIfPresent(String.self, forKey: .opponentMove) ?? ""
        self.moves = try container.decode([OpeningMove].self, forKey: .moves)
        self.afterOpening = try container.decodeIfPresent(String.self, forKey: .afterOpening) ?? ""
    }
    
    init(id: String, name: String, description: String, frequency: String, branchPoint: Int, 
         opponentMove: String, moves: [OpeningMove], afterOpening: String = "") {
        self.id = id
        self.name = name
        self.description = description
        self.frequency = frequency
        self.branchPoint = branchPoint
        self.opponentMove = opponentMove
        self.moves = moves
        self.afterOpening = afterOpening
    }
}

/// A unified structure for any playable line (main or variation)
struct PlayableLine: Identifiable {
    let id: String
    let name: String
    let description: String
    let moves: [OpeningMove]
    let afterOpening: String
    let isMainLine: Bool
}

/// Container for the openings JSON file
struct OpeningsData: Codable {
    let version: String
    let openings: [Opening]
}

// MARK: - Preview Helper

extension Opening {
    static var preview: Opening {
        let mainLine = OpeningLine(
            name: "Giuoco Piano",
            description: "The classical Italian Game",
            moves: [
                OpeningMove(san: "e4", explanation: "Control the center."),
                OpeningMove(san: "e5", explanation: "Black mirrors."),
                OpeningMove(san: "Nf3", explanation: "Attack e5."),
                OpeningMove(san: "Nc6", explanation: "Defend e5."),
                OpeningMove(san: "Bc4", explanation: "Italian bishop."),
                OpeningMove(san: "Bc5", explanation: "Black develops.")
            ],
            afterOpening: "Castle kingside, then prepare d4 to open the center. Look for tactics involving the f7 pawn."
        )
        
        let variation = OpeningVariation(
            id: "two-knights",
            name: "Two Knights Defense",
            description: "Black plays Nf6 instead",
            frequency: "Very Common",
            branchPoint: 5,
            opponentMove: "Nf6",
            moves: [
                OpeningMove(san: "e4", explanation: "Control the center."),
                OpeningMove(san: "e5", explanation: "Black mirrors."),
                OpeningMove(san: "Nf3", explanation: "Attack e5."),
                OpeningMove(san: "Nc6", explanation: "Defend e5."),
                OpeningMove(san: "Bc4", explanation: "Italian bishop."),
                OpeningMove(san: "Nf6", explanation: "Two Knights!")
            ],
            afterOpening: "If you played Ng5, continue with tactical threats. Otherwise castle and prepare central play."
        )
        
        return Opening(
            id: "preview",
            name: "Italian Game",
            color: .white,
            description: "A classical opening targeting f7.",
            goals: ["Control the center", "Develop pieces", "Castle kingside"],
            mainLine: mainLine,
            variations: [variation],
            fallbackPlan: "Develop naturally with d4, Nc3, O-O.",
            isPremium: false
        )
    }
    
    init(id: String, name: String, color: PieceColor, description: String, goals: [String], 
         mainLine: OpeningLine, variations: [OpeningVariation], fallbackPlan: String, isPremium: Bool) {
        self.id = id
        self.name = name
        self.color = color
        self.description = description
        self.goals = goals
        self.mainLine = mainLine
        self.variations = variations
        self.fallbackPlan = fallbackPlan
        self.isPremium = isPremium
    }
}
