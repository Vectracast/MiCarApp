import Foundation
import ImageIO
import UIKit

@MainActor final class PlaylistCovers {
  var requestBitmap: ((String) -> Int?)?
  var onImage: ((String, UIImage) -> Void)?
  private var pending = [Track]()
  private var running = Set<String>()
  private var tasks = [String: Task<Void, Never>]()
  private var ids = [Int: String]()
  private var failed = [String: Date]()
  private var generation = UUID()
  private let session: URLSession = {
    let c = URLSessionConfiguration.ephemeral
    c.timeoutIntervalForRequest = 5
    c.timeoutIntervalForResource = 7
    c.httpCookieStorage = nil
    c.urlCredentialStorage = nil
    c.httpShouldSetCookies = false
    c.urlCache = URLCache(memoryCapacity: 16 * 1024 * 1024, diskCapacity: 0)
    return URLSession(configuration: c)
  }()
  static func imageURL(_ raw: Any?) -> URL? {
    guard let raw = raw as? String, let url = URL(string: raw),
      let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
      let host = url.host, !host.isEmpty, url.user == nil, url.password == nil
    else { return nil }
    return url
  }

  func enqueue(_ tracks: [Track]) {
    for track in tracks.reversed()
    where !running.contains(track.id)
      && (failed[track.id].map { Date().timeIntervalSince($0) > 8 } ?? true)
    {
      pending.removeAll { $0.id == track.id }
      pending.insert(track, at: 0)
    }
    pending = Array(pending.prefix(24))
    pump()
  }
  private func pump() {
    while running.count < 3, !pending.isEmpty {
      let track = pending.removeFirst()
      guard !running.contains(track.id) else { continue }
      running.insert(track.id)
      let epoch = generation
      tasks[track.id] = Task { [weak self] in
        guard let self else { return }
        if let url = track.coverURL {
          do {
            let (data, response) = try await self.session.data(from: url)
            guard !Task.isCancelled, self.generation == epoch else { return }
            if let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let image = Self.thumbnail(data)
            {
              self.finish(track.id, image: image)
              return
            }
          } catch {}
        }
        guard !Task.isCancelled, self.generation == epoch else { return }
        if let id = self.requestBitmap?(track.id) {
          self.ids[id] = track.id
          do { try await Task.sleep(for: .seconds(5)) } catch { return }
        }
        if self.generation == epoch { self.finish(track.id, image: nil) }
      }
    }
  }
  func receive(id: Int?, key: String, code: Int?, data: Data?) {
    guard let id, let track = ids.removeValue(forKey: id), running.contains(track) else { return }
    let matching = key.isEmpty || key == track
    finish(track, image: code == 200 && matching ? data.flatMap(Self.thumbnail) : nil)
  }
  static func thumbnail(_ data: Data) -> UIImage? {
    guard data.count <= 8_388_608, let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceThumbnailMaxPixelSize: 360,
          kCGImageSourceCreateThumbnailWithTransform: true,
        ] as CFDictionary)
    else { return nil }
    return UIImage(cgImage: image)
  }
  private func finish(_ key: String, image: UIImage?) {
    tasks.removeValue(forKey: key)?.cancel()
    running.remove(key)
    ids = ids.filter { $0.value != key }
    if let image {
      failed[key] = nil
      onImage?(key, image)
    } else {
      failed[key] = Date()
    }
    pump()
  }
  func reset() {
    generation = UUID()
    tasks.values.forEach { $0.cancel() }
    tasks.removeAll()
    pending.removeAll()
    running.removeAll()
    ids.removeAll()
    failed.removeAll()
  }
}
