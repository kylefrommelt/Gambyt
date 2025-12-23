//
//  OpeningLoader.swift
//  Gambyt
//
//  Service for loading opening data from bundled JSON
//

import Foundation

/// Service responsible for loading chess opening data from bundled JSON files
final class OpeningLoader {
    
    /// Shared singleton instance
    static let shared = OpeningLoader()
    
    /// Cache of loaded openings
    private var cachedOpenings: [Opening]?
    
    private init() {}
    
    // MARK: - Public API
    
    /// Load all openings from the bundled JSON file
    /// - Returns: Array of Opening objects
    /// - Throws: OpeningLoaderError if loading fails
    func loadOpenings() throws -> [Opening] {
        // Return cached if available
        if let cached = cachedOpenings {
            return cached
        }
        
        guard let url = Bundle.main.url(forResource: "Openings", withExtension: "json") else {
            throw OpeningLoaderError.fileNotFound
        }
        
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw OpeningLoaderError.readError(error)
        }
        
        let decoder = JSONDecoder()
        let openingsData: OpeningsData
        do {
            openingsData = try decoder.decode(OpeningsData.self, from: data)
        } catch {
            throw OpeningLoaderError.parseError(error)
        }
        
        // Cache and return
        cachedOpenings = openingsData.openings
        return openingsData.openings
    }
    
    /// Load openings filtered by color
    /// - Parameter color: The piece color to filter by
    /// - Returns: Array of Opening objects for that color
    func loadOpenings(for color: PieceColor) throws -> [Opening] {
        let allOpenings = try loadOpenings()
        return allOpenings.filter { $0.color == color }
    }
    
    /// Load openings excluding premium content (for V1)
    /// - Returns: Array of free Opening objects
    func loadFreeOpenings() throws -> [Opening] {
        let allOpenings = try loadOpenings()
        return allOpenings.filter { !$0.isPremium }
    }
    
    /// Load a specific opening by ID
    /// - Parameter id: The opening's unique identifier
    /// - Returns: The Opening if found
    func loadOpening(id: String) throws -> Opening? {
        let allOpenings = try loadOpenings()
        return allOpenings.first { $0.id == id }
    }
    
    /// Clear the cache (useful for testing or reloading)
    func clearCache() {
        cachedOpenings = nil
    }
}

// MARK: - Errors

/// Errors that can occur when loading openings
enum OpeningLoaderError: LocalizedError {
    case fileNotFound
    case readError(Error)
    case parseError(Error)
    
    var errorDescription: String? {
        switch self {
        case .fileNotFound:
            return "Openings data file not found in app bundle."
        case .readError(let error):
            return "Failed to read openings file: \(error.localizedDescription)"
        case .parseError(let error):
            return "Failed to parse openings data: \(error.localizedDescription)"
        }
    }
}
