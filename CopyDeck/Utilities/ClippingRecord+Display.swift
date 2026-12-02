import AppKit
import Foundation
import SwiftUI

extension ClippingRecord {
  var isHeuristicallySensitive: Bool {
    SensitiveContentHeuristics.isLikelySensitive(plainText: plainText)
  }

  var shouldMaskInList: Bool {
    guard Preferences.maskSensitiveInList else { return false }
    guard isHeuristicallySensitive else { return false }
    return !Preferences.unmaskedClippingIDs.contains(id)
  }

  var visibleListPreviewText: String {
    if shouldMaskInList {
      return SensitiveContentHeuristics.maskedPlaceholder(for: plainText)
    }
    return listPreviewText
  }

  var rtfAttributedPreview: AttributedString? {
    guard payloadFormat == .rtf, !shouldMaskInList else { return nil }
    guard let attributed = try? NSAttributedString(
      data: payload,
      options: [.documentType: NSAttributedString.DocumentType.rtf],
      documentAttributes: nil
    ) else { return nil }
    let text = attributed.string.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return nil }
    let clipped = String(text.prefix(400))
    return AttributedString(clipped)
  }
}
