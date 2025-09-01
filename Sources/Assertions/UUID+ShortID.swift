import Foundation

extension UUID {
    var shortID: String {
        String(uuidString.suffix(4))
    }
}
