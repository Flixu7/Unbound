import Foundation
import UnboundCore

final class ContentBlockerRequestHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let bridge = SharedDataBridge(bundle: Bundle(for: ContentBlockerRequestHandler.self))
        let sharedURL = bridge.blockerRulesFileURL

        let attachment: NSItemProvider?
        if FileManager.default.fileExists(atPath: sharedURL.path),
           let provider = NSItemProvider(contentsOf: sharedURL) {
            attachment = provider
        } else if let bundleURL = Bundle(for: ContentBlockerRequestHandler.self).url(forResource: "blockerList", withExtension: "json"),
                  let provider = NSItemProvider(contentsOf: bundleURL) {
            attachment = provider
        } else {
            attachment = nil
        }

        let item = NSExtensionItem()
        if let attachment {
            item.attachments = [attachment]
        }
        context.completeRequest(returningItems: [item], completionHandler: nil)
    }
}
