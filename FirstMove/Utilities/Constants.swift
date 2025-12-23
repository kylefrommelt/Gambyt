//
//  Constants.swift
//  Gambyt
//
//  App-wide constants and configuration
//

import Foundation

/// App-wide constants
enum Constants {
    
    /// App information
    enum App {
        static let name = "Gambyt"
        static let version = "1.1.0"
        static let bundleId = "com.kylefrommelt.FirstMove"
    }
    
    /// Storage keys for UserDefaults
    enum StorageKeys {
        static let progress = "com.firstmove.progress"
        static let settings = "com.firstmove.settings"
        static let onboardingComplete = "com.firstmove.onboarding"
    }
    
    /// Chess board configuration
    enum Board {
        static let size = 8
        static let squareCount = 64
        
        /// Starting FEN position
        static let startingFEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
    }
    
    /// Animation durations
    enum Animation {
        static let moveDuration: Double = 0.3
        static let feedbackDelay: Double = 0.8
        static let opponentMoveDelay: Double = 0.8
    }
    
    /// Feature flags for future features
    enum Features {
        /// Whether premium content is available (future)
        static let premiumEnabled = false
        
        /// Whether spaced repetition is enabled (future)
        static let spacedRepetitionEnabled = false
        
        /// Whether alternate lines are shown (future)
        static let alternateLinesEnabled = false
    }
}

// MARK: - JSON Schema Documentation

/*
 Openings.json Schema Documentation
 ==================================
 
 The Openings.json file contains all chess opening data for the app.
 
 Root Object:
 {
   "version": "1.0.0",                    // Schema version for future migrations
   "openings": [Opening]                  // Array of Opening objects
 }
 
 Opening Object:
 {
   "id": "italian-game",                  // Unique identifier (kebab-case)
   "name": "Italian Game",                // Display name
   "color": "white",                      // "white" or "black"
   "description": "...",                  // Brief description (1-2 sentences)
   "goals": ["Goal 1", "Goal 2"],         // Key strategic goals
   "mainLine": [OpeningMove],             // Array of moves in the main line
   "isPremium": false,                    // Reserved for paid content
   "alternateLines": [AlternateLine]      // Optional alternate variations
 }
 
 OpeningMove Object:
 {
   "san": "e4",                           // Standard Algebraic Notation
   "explanation": "..."                   // 1 sentence explanation
 }
 
 AlternateLine Object (for future use):
 {
   "id": "giuoco-piano",                  // Unique identifier
   "name": "Giuoco Piano",                // Display name
   "startAfterMove": 4,                   // Move number where this branches
   "moves": [OpeningMove],                // Moves in this variation
   "isPremium": true                      // Whether this requires premium
 }
 
 Move Notation Standards:
 - Use Standard Algebraic Notation (SAN)
 - Piece letters: K, Q, R, B, N (no letter for pawns)
 - Captures: "x" (e.g., "Nxe5", "exd5")
 - Castling: "O-O" (kingside), "O-O-O" (queenside)
 - Promotion: "e8=Q"
 - Check: "+" (optional in this app)
 - Checkmate: "#" (optional in this app)
 
 Example moves:
 - "e4" - pawn to e4
 - "Nf3" - knight to f3
 - "Bb5" - bishop to b5
 - "O-O" - kingside castle
 - "exd5" - pawn on e-file captures on d5
 - "Nxc6" - knight captures on c6
 
 Extension Points:
 1. Add "isPremium: true" to openings for paid content
 2. Add "alternateLines" for deeper theory
 3. Add "difficulty" field for sorting
 4. Add "eco" field for ECO classification
 5. Add "frequency" field for spaced repetition weighting
 */
