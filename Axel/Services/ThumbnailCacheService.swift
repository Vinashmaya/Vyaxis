//
//  ThumbnailCacheService.swift
//  Axel
//
//  High-performance thumbnail caching service
//  - Memory cache (NSCache) for instant scrolling access
//  - Disk cache (FileManager) for persistence across launches
//  - Deduplicated requests using Task merging
//

import UIKit
import AVFoundation
import CryptoKit

actor ThumbnailCacheService {
    static let shared = ThumbnailCacheService()
    
    // Memory cache
    private let memoryCache = NSCache<NSString, UIImage>()
    
    // In-flight tasks to prevent duplicate processing
    private var activeTasks: [String: Task<UIImage?, Never>] = [:]
    
    // Disk cache directory
    private let diskCacheURL: URL = {
        let urls = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        let cacheDir = urls[0].appendingPathComponent("AxelThumbnails")
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        return cacheDir
    }()
    
    private init() {
        memoryCache.countLimit = 200 // Store up to 200 thumbnails in memory
    }
    
    enum MediaType {
        case image
        case video
    }
    
    /// Get thumbnail for a remote URL
    /// - URL: Remote URL of image or video
    /// - Type: Media type to process
    func getThumbnail(for url: URL, type: MediaType) async -> UIImage? {
        let key = cacheKey(for: url)
        
        // 1. Check Memory Cache
        if let cachedImage = memoryCache.object(forKey: key as NSString) {
            return cachedImage
        }
        
        // 2. Check Active Tasks (Deduplication)
        if let existingTask = activeTasks[key] {
            return await existingTask.value
        }
        
        // 3. Start New Task
        let task = Task<UIImage?, Never> {
            // Check Disk Cache
            if let diskImage = loadFromDisk(key: key) {
                memoryCache.setObject(diskImage, forKey: key as NSString)
                return diskImage
            }
            
            // Generate/Download
            let generatedImage: UIImage?
            switch type {
            case .image:
                generatedImage = await downloadAndDownsample(url: url)
            case .video:
                generatedImage = await extractVideoFrame(url: url)
            }
            
            // Save to caches
            if let image = generatedImage {
                saveToDisk(image: image, key: key)
                memoryCache.setObject(image, forKey: key as NSString)
            }
            
            return generatedImage
        }
        
        activeTasks[key] = task
        let result = await task.value
        activeTasks[key] = nil
        return result
    }
    
    // MARK: - Processors
    
    private func downloadAndDownsample(url: URL) async -> UIImage? {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return await Task.detached {
                guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
                
                let maxPixelSize: CGFloat = 300 // Thumbnail size
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceShouldCacheImmediately: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
                ]
                
                guard let thumbnailCG = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
                return UIImage(cgImage: thumbnailCG)
            }.value
        } catch {
            print("⚠️ Cache Service: Failed to download image \(url): \(error)")
            return nil
        }
    }
    
    private func extractVideoFrame(url: URL) async -> UIImage? {
        do {
            let asset = AVURLAsset(url: url)
            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 300, height: 300)
            
            let time = CMTime(seconds: 0.5, preferredTimescale: 600)
            
            // Try extracting at 0.5s
            do {
                let cgImage = try await generator.image(at: time).image
                return UIImage(cgImage: cgImage)
            } catch {
                // Fallback to 0s
                let cgImage = try await generator.image(at: .zero).image
                return UIImage(cgImage: cgImage)
            }
        } catch {
            print("⚠️ Cache Service: Failed video extract \(url): \(error)")
            return nil
        }
    }
    
    // MARK: - Disk Helpers
    
    private func cacheKey(for url: URL) -> String {
        // Use SHA256 of URL string as filename to handle long/complex URLs safely
        let input = Data(url.absoluteString.utf8)
        let hashed = SHA256.hash(data: input)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }
    
    private func saveToDisk(image: UIImage, key: String) {
        // Run on detached task to not block actor
        Task.detached(priority: .background) {
            guard let data = image.jpegData(compressionQuality: 0.7) else { return }
            let fileURL = self.diskCacheURL.appendingPathComponent(key)
            try? data.write(to: fileURL)
        }
    }
    
    private func loadFromDisk(key: String) -> UIImage? {
        let fileURL = diskCacheURL.appendingPathComponent(key)
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }
    func clearCache() {
        // Clear memory
        memoryCache.removeAllObjects()
        
        // Clear disk
        Task.detached(priority: .background) {
            try? FileManager.default.removeItem(at: self.diskCacheURL)
            try? FileManager.default.createDirectory(at: self.diskCacheURL, withIntermediateDirectories: true)
        }
    }
}
