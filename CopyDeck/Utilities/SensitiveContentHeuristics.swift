import DeckLocalization
import Foundation

enum SensitiveContentHeuristics {
  /// Euristica leggera: non sostituisce la protezione di sistema sui campi password.
  static func isLikelySensitive(plainText: String?) -> Bool {
    guard let plainText else { return false }
    let trimmed = plainText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return false }

    if trimmed.count <= 64, trimmed.range(of: #"\s"#, options: .regularExpression) == nil {
      let lower = trimmed.lowercased()
      if lower.hasPrefix("sk-") || lower.hasPrefix("pk_") || lower.hasPrefix("api_") {
        return true
      }
      if lower.contains("apikey") || lower.contains("api_key") || lower.contains("bearer ") {
        return true
      }
    }

    if looksLikeCreditCard(trimmed) { return true }

    if trimmed.count >= 24, trimmed.count <= 128,
       trimmed.range(of: #"^[A-Za-z0-9+/_=\-]+$"#, options: .regularExpression) != nil,
       !trimmed.contains(" ") {
      let lower = trimmed.lowercased()
      if lower.contains("password") || lower.contains("secret") || lower.contains("token") {
        return false
      }
      if trimmed.filter({ $0 == "=" }).count >= 2 || trimmed.filter({ $0 == "/" }).count >= 3 {
        return true
      }
    }

    return false
  }

  private static func looksLikeCreditCard(_ text: String) -> Bool {
    let digits = text.filter(\.isNumber)
    guard digits.count >= 13, digits.count <= 19 else { return false }
    let nonSpace = text.replacingOccurrences(of: " ", with: "")
    guard nonSpace.filter(\.isNumber).count == digits.count else { return false }
    return nonSpace.count == digits.count || text.contains("-") || text.contains(" ")
  }

  static func maskedPlaceholder(for text: String?) -> String {
    guard let text, !text.isEmpty else { return tr("Sensitive content") }
    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).count
    if lines > 1 { return tr("Sensitive content ({1} lines)", String(lines)) }
    return tr("Sensitive content")
  }
}
