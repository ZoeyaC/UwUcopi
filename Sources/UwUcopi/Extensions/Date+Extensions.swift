import Foundation

extension Date {
    /// Formats the date as `MM-DD HH:mm` (e.g. "06-18 14:22").
    var clipboardTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: self)
    }
}
