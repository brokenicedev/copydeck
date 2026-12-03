import DeckLocalization
import SwiftUI

struct SourceAppIconView: View {
  let bundleID: String?

  var body: some View {
    Group {
      if let bundleID, let nsImage = SourceApplication.icon(forBundleID: bundleID) {
        Image(nsImage: nsImage)
          .resizable()
          .interpolation(.high)
      } else {
        Image(systemName: "app.dashed")
          .font(.system(size: 11, weight: .medium))
          .foregroundStyle(.secondary.opacity(0.7))
      }
    }
    .frame(width: 18, height: 18)
    .help(helpText)
  }

  private var helpText: String {
    guard let bundleID else { return tr("Unknown app") }
    return SourceApplication.localizedName(forBundleID: bundleID)
  }
}
