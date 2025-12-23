# FirstMove - Chess Openings Trainer

A beginner-friendly iOS app that teaches chess openings through guided, interactive practice.

## Features

- **8 Classic Openings**: Learn the most important openings for both White and Black
- **Guided Practice**: Interactive chessboard that guides you through each move
- **Real-Time Feedback**: Get explanations for correct moves and hints for mistakes
- **Progress Tracking**: Track your completion and practice streaks
- **Fully Offline**: No internet required, no subscriptions, completely free

## Opening Library

### White Openings
1. **Italian Game** - Classic opening targeting the f7 pawn
2. **Ruy López** - Strategic masterpiece from the 16th century  
3. **Queen's Gambit** - Control the center with d4 and c4
4. **London System** - Solid, reliable system for any level

### Black Defenses
1. **Scandinavian Defense** - Immediately challenge White's center
2. **Caro-Kann Defense** - Rock-solid pawn structure
3. **French Defense** - Strategic pawn chain battles
4. **Sicilian Defense** - The fighting choice against 1.e4

## Getting Started

### Requirements
- macOS with Xcode 15.0 or later
- iOS 17.0+ (iPhone or iPad)

### Installation

1. Open Xcode
2. Open the project file:
   ```
   /Users/kylefrommelt/Desktop/FirstMove/FirstMove.xcodeproj
   ```
3. Select your target device (iPhone simulator or physical device)
4. Press `Cmd + R` to build and run

### First Launch

1. Choose your color (White or Black)
2. Select an opening to learn
3. Read the description and goals
4. Tap "Start Practice"
5. Play the correct moves on the chessboard
6. Get feedback and explanations as you learn

## Architecture

### Project Structure

```
FirstMove/
├── App/
│   └── FirstMoveApp.swift          # App entry point
├── Models/
│   ├── Piece.swift                 # Chess piece types and colors
│   ├── Move.swift                  # Move representations and SAN parsing
│   ├── BoardState.swift            # Chessboard state management
│   └── Opening.swift               # Opening data models
├── Services/
│   ├── OpeningLoader.swift         # JSON data loading
│   ├── MoveValidator.swift         # Chess rules engine
│   └── ProgressStore.swift         # UserDefaults persistence
├── Views/
│   ├── ColorSelectionView.swift    # Home screen
│   ├── OpeningListView.swift       # Opening list
│   ├── OpeningDetailView.swift     # Opening details
│   ├── PracticeView.swift          # Main practice screen
│   └── Components/
│       └── ChessBoardView.swift    # Interactive chessboard
├── Resources/
│   └── Openings.json               # Opening database
└── Utilities/
    └── Constants.swift             # App constants
```

### Design Decisions

1. **SwiftUI Only**: Modern, declarative UI framework for clean code
2. **No External Dependencies**: Zero third-party libraries for simplicity
3. **Local Storage**: UserDefaults for lightweight progress tracking
4. **JSON Data**: All opening data in a single JSON file for easy updates
5. **Singleton Services**: Simple service pattern for data access

### Chess Engine

The app includes a lightweight chess rules engine that:
- Validates legal piece movement
- Handles castling (kingside and queenside)
- Supports pawn promotion (auto-promotes to queen)
- Parses Standard Algebraic Notation (SAN)
- Does NOT evaluate positions or calculate best moves

### Data Format

Opening data is stored in `Openings.json` using this schema:

```json
{
  "version": "1.0.0",
  "openings": [
    {
      "id": "opening-id",
      "name": "Opening Name",
      "color": "white",
      "description": "Brief description",
      "goals": ["Goal 1", "Goal 2"],
      "mainLine": [
        {
          "san": "e4",
          "explanation": "Move explanation"
        }
      ],
      "isPremium": false,
      "alternateLines": []
    }
  ]
}
```

## Extensibility

The architecture supports future features:

### Premium Content
Set `isPremium: true` on openings to gate them behind payment.

### Deeper Theory
Add variations to the `alternateLines` array:

```json
{
  "id": "variation-id",
  "name": "Variation Name",
  "startAfterMove": 4,
  "moves": [...],
  "isPremium": true
}
```

### Spaced Repetition
The `ProgressStore` already tracks:
- Completion count
- Last practiced date
- Practice streaks
- A `practiceScore` for prioritizing review

### Additional Openings
Simply add new entries to `Openings.json` - no code changes needed.

## Technical Notes

### Move Validation
- Moves are validated against the expected opening line only
- Illegal moves are rejected with visual feedback
- Wrong (but legal) moves show the correct square highlighted

### Board Interaction
- **Tap-to-move**: Tap piece, tap destination
- **Drag-to-move**: Drag piece to destination
- Board flips automatically when playing Black

### Progress Persistence
- Saved to UserDefaults under `com.firstmove.progress`
- Survives app restarts
- Can be reset in code via `ProgressStore.resetAllProgress()`

## Contributing

To add a new opening:

1. Open `FirstMove/Resources/Openings.json`
2. Add a new opening object following the schema
3. Ensure moves use correct Standard Algebraic Notation
4. Test the opening in the app

## License

This project is provided for educational purposes.

## Credits

Opening theory based on established chess literature and historical games.
