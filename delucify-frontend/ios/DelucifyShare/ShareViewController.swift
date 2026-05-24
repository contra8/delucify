//
//  ShareViewController.swift
//  DelucifyShare
//
//  Created by Christian Achter on 22.05.2026.
//

import UIKit
import Social
import UniformTypeIdentifiers

class ShareViewController: SLComposeServiceViewController {

    private let appGroupId = "group.com.example.delucify"

    override func isContentValid() -> Bool {
        // Do validation of contentText and/or NSExtensionContext attachments here
        return true
    }

    override func didSelectPost() {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
            return
        }

        Task {
            do {
                if let (containerPath, filename) = try await extractFirstAudioToAppGroup(items: items) {
                    openHostApp(containerPath: containerPath, filename: filename)
                }
            } catch {
                // ignore
            }

            extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
        }
    }

    override func configurationItems() -> [Any]! {
        // To add configuration options via table cells at the bottom of the sheet, return an array of SLComposeSheetConfigurationItem here.
        return []
    }

    private func extractFirstAudioToAppGroup(items: [NSExtensionItem]) async throws -> (String, String)? {
        let providers: [NSItemProvider] = items
            .flatMap { $0.attachments ?? [] }

        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.audio.identifier) {
                let url = try await provider.loadItem(forTypeIdentifier: UTType.audio.identifier)
                if let sourceUrl = url as? URL {
                    return try copyToAppGroup(sourceUrl: sourceUrl)
                }
            }

            // WhatsApp sometimes uses generic file types.
            if provider.hasItemConformingToTypeIdentifier(UTType.data.identifier) {
                let url = try await provider.loadItem(forTypeIdentifier: UTType.data.identifier)
                if let sourceUrl = url as? URL {
                    return try copyToAppGroup(sourceUrl: sourceUrl)
                }
            }
        }

        return nil
    }

    private func copyToAppGroup(sourceUrl: URL) throws -> (String, String) {
        guard let containerUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else {
            throw NSError(domain: "DelucifyShare", code: 1)
        }

        let filename = sourceUrl.lastPathComponent.isEmpty ? "audio" : sourceUrl.lastPathComponent
        let destUrl = containerUrl.appendingPathComponent(filename)

        if FileManager.default.fileExists(atPath: destUrl.path) {
            try FileManager.default.removeItem(at: destUrl)
        }

        try FileManager.default.copyItem(at: sourceUrl, to: destUrl)
        return (destUrl.path, filename)
    }

    private func openHostApp(containerPath: String, filename: String) {
        var comps = URLComponents()
        comps.scheme = "delucify"
        comps.host = "share"
        comps.queryItems = [
            URLQueryItem(name: "path", value: containerPath),
            URLQueryItem(name: "filename", value: filename),
        ]

        guard let url = comps.url else { return }

        // iOS extensions can't call UIApplication.shared.open directly; walk responder chain.
        var responder: UIResponder? = self
        while responder != nil {
            if let app = responder as? UIApplication {
                app.open(url, options: [:], completionHandler: nil)
                break
            }
            responder = responder?.next
        }
    }

}

private extension NSItemProvider {
    func loadItem(forTypeIdentifier typeIdentifier: String) async throws -> NSSecureCoding {
        try await withCheckedThrowingContinuation { continuation in
            self.loadItem(forTypeIdentifier: typeIdentifier, options: nil) { item, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                if let item {
                    continuation.resume(returning: item)
                    return
                }
                continuation.resume(throwing: NSError(domain: "DelucifyShare", code: 2))
            }
        }
    }
}
