//
//  EventBannerCache.swift
//  Solar
//
//  Created by Albert Zhang on 2/19/26.
//


import UIKit

final class EventBannerCache {

    static let shared = EventBannerCache()
    private init() {}

    private func fileURL(for sku: String) -> URL {
        let safeSKU = sku.replacingOccurrences(of: "/", with: "_")
        let directory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return directory.appendingPathComponent("banner_\(safeSKU).jpg")
    }

    func loadImage(for sku: String) -> UIImage? {
        let url = fileURL(for: sku)
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }

    func saveImage(_ image: UIImage, for sku: String) {
        let url = fileURL(for: sku)
        guard let data = image.jpegData(compressionQuality: 0.9) else { return }
        try? data.write(to: url)
    }

    func hasImage(for sku: String) -> Bool {
        FileManager.default.fileExists(atPath: fileURL(for: sku).path)
    }
}