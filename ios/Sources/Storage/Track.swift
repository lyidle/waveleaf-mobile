import Foundation

/// The bookmark grants access without copying the user's audio into the app.
struct Track: Identifiable, Codable, Sendable {
    let id: String
    let bookmark: Data
    let title: String
    let artist: String
    let album: String
    let duration: Int64
    var favorite = false
    var syncId: String? = newID()
    var modifiedAt: Int64? = millisecondsNow()
}
