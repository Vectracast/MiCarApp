import SwiftUI
import UIKit

struct Track: Identifiable, Equatable {
  let id: String, title: String, artist: String
  var playable = true
  var coverURL: URL? = nil
}
typealias ObjectMap = [String: Any]

@MainActor final class Player: ObservableObject {
  enum Launch: Equatable {
    case connecting, confirmVehicle
    case failed(String)
    case ready
  }
  @Published private(set) var launch = Launch.connecting
  private var rediscoveredAtLaunch = false
  @Published var pausedRetry = false
  @Published var state = "等待配对"
  @Published var title = ""
  @Published var artist = ""
  @Published var artwork: UIImage? {
    didSet { if let artwork { palette = AlbumPalette(image: artwork) } }
  }
  @Published var palette = AlbumPalette()
  @Published var queue = [Track]()
  @Published var thumbnails = [String: UIImage]()
  @Published var vehicle = VehicleState()
  @Published var vehicleWritePending = false
  @Published var vehicleMessage = ""
  @Published private(set) var vehicleTargets = [String: Double]()
  private var vehicleConfirmedAt = [String: Date]()
  private var vehicleSyncTimeouts = [String: Task<Void, Never>]()
  private var queuedVehicle = [String: Double]()
  private var vehicleOrder = [String]()
  private var activeVehicleSetting: (id: String, value: Double)?
  func controlDisplayValue(_ control: VehicleControl) -> Double? {
    vehicleTargets[control.id] ?? vehicle.readings[control.id]?.value
  }
  @Published var connectedAt: Date?
  private var vehicleWrite: Int?
  private var vehicleWriteTimeout: Task<Void, Never>?
  func canSetVehicle(_ control: VehicleControl) -> Bool {
    guard let reading = vehicle.readings[control.id],
      let value = reading.value,
      control.id == "14.1.15" ? control.range.contains(value) : control.accepts(value)
    else { return false }
    return preview || (online && Date().timeIntervalSince(reading.received) < 65)
  }
  func setVehicle(_ control: VehicleControl, value: Double) {
    guard VehicleControl.all.contains(where: { $0.id == control.id && $0.accepts(value) }),
      control.accepts(value),
      canSetVehicle(control)
    else { return }
    vehicleMessage = ""
    if preview {
      vehicle.accept([["did": "demo", "iid": control.id, "value": value]], did: "demo")
      vehicleMessage = "演示设置已更新"
      return
    }
    guard value != controlDisplayValue(control) else { return }
    vehicleSyncTimeouts.removeValue(forKey: control.id)?.cancel()
    vehicleConfirmedAt[control.id] = nil
    vehicleTargets[control.id] = value
    queuedVehicle[control.id] = value
    if !vehicleOrder.contains(control.id) { vehicleOrder.append(control.id) }
    sendNextVehicleSetting()
  }
  private func sendNextVehicleSetting() {
    guard !vehicleWritePending, online, !vehicleOrder.isEmpty else { return }
    let key = vehicleOrder.removeFirst()
    guard let value = queuedVehicle.removeValue(forKey: key),
      let control = VehicleControl.all.first(where: { $0.id == key }), canSetVehicle(control)
    else {
      vehicleTargets[key] = nil
      sendNextVehicleSetting()
      return
    }
    activeVehicleSetting = (key, value)
    vehicleWritePending = true
    vehicleWrite = publish("set_properties_v3", [["did": did, "iid": key, "value": value]])
    vehicleWriteTimeout = Task { [weak self] in
      do { try await Task.sleep(for: .seconds(6)) } catch { return }
      self?.completeVehicleSetting(false, message: "车机未确认此次设置，未重复发送")
    }
  }
  private func completeVehicleSetting(_ success: Bool, message: String) {
    vehicleWriteTimeout?.cancel()
    if let active = activeVehicleSetting {
      if !success {
        queuedVehicle[active.id] = nil
        vehicleOrder.removeAll { $0 == active.id }
        clearVehicleTarget(active.id)
      } else if vehicleTargets[active.id] == active.value, queuedVehicle[active.id] == nil {
        let confirmed = Date()
        vehicleConfirmedAt[active.id] = confirmed
        vehicleSyncTimeouts[active.id] = Task { [weak self] in
          do { try await Task.sleep(for: .seconds(6)) } catch { return }
          guard let self, self.vehicleConfirmedAt[active.id] == confirmed else { return }
          self.clearVehicleTarget(active.id)
          self.vehicleMessage = "设置已确认，状态回读未更新"
        }
      }
    }
    activeVehicleSetting = nil
    vehicleWrite = nil
    vehicleWritePending = false
    vehicleMessage = message
    refreshVehicle()
    sendNextVehicleSetting()
    reconcileVehicleTargets()
  }
  private func clearVehicleTarget(_ key: String) {
    vehicleSyncTimeouts.removeValue(forKey: key)?.cancel()
    vehicleConfirmedAt[key] = nil
    vehicleTargets[key] = nil
  }
  private func reconcileVehicleTargets() {
    for key in Array(vehicleTargets.keys)
    where queuedVehicle[key] == nil && activeVehicleSetting?.id != key {
      guard let confirmed = vehicleConfirmedAt[key], let reading = vehicle.readings[key],
        reading.received >= confirmed, reading.value != nil
      else { continue }
      // The car may quantize a requested value. Its fresh readback is authoritative.
      clearVehicleTarget(key)
    }
  }
  private var vehicleQuery: Int?
  private var vehiclePolls = 0
  func refreshVehicle() {
    guard online, !preview else { return }
    vehicleQuery = publish(
      "get_properties_v3", VehicleState.metrics.map { ["did": did, "iid": $0.id] })
  }
  private lazy var coverLoader: PlaylistCovers = {
    let store = PlaylistCovers()
    store.requestBitmap = { [weak self] id in
      guard let self, self.online else { return nil }
      return self.link?.send(11, self.session, Wire.int(1, 1) + Wire.string(7, id))
    }
    store.onImage = { [weak self] id, image in
      guard let self, self.online, self.queue.contains(where: { $0.id == id }) else { return }
      self.cacheCover(id, image)
    }
    return store
  }()
  private func cacheCover(_ id: String, _ image: UIImage) {
    if thumbnails.count >= 48, thumbnails[id] == nil,
      let key = thumbnails.keys.first(where: { $0 != trackID })
    {
      thumbnails[key] = nil
    }
    thumbnails[id] = image
  }
  func loadCovers(around id: String? = nil) {
    guard online, !preview, !queue.isEmpty else { return }
    let index = queue.firstIndex { $0.id == (id ?? trackID) } ?? 0
    let indices = Array(max(0, index - 3)..<min(index + 4, queue.count)).sorted {
      abs($0 - index) < abs($1 - index)
    }
    coverLoader.enqueue(
      indices.map { queue[$0] }.filter {
        thumbnails[$0.id] == nil && ($0.id != trackID || artwork == nil)
      })
  }
  private var awaitingDevice: Task<Void, Never>?
  @Published var lyrics = [Verse]()
  @Published var clock = PlayClock()
  @Published var online = false
  @Published var busy = false
  @Published var preview = false
  @Published var profile = Profile.load()
  @Published var trackID = ""
  @Published var notice = ""
  @Published var canControl = false
  @Published var lyricStatus = "正在同步歌词"
  @Published var returnToSong = 0
  var isLive: Bool { online || preview }
  private var link: MusicLink?
  private var did = "", session = "", sequence = 0, backoff = 1, coverRequest = -1
  private var retry: Task<Void, Never>?, timeout: Task<Void, Never>?,
    progressTask: Task<Void, Never>?
  private var controlRequest: Int?, lyricRequest: Int?
  private var lyricWait: Task<Void, Never>?
  private var demoIndex = 0
  enum Command { case previous, toggle, next }
  @Published var found: CarEndpoint?
  @Published var searching = false
  @Published var discoveryStatus = ""
  private var browser: CarDiscovery?
  func scan() {
    guard !searching, !online, link == nil else { return }
    if launch != .ready {
      launch = .connecting
    }
    retry?.cancel()
    searching = true
    found = nil
    discoveryStatus = "正在搜索车机音乐服务"
    let search = CarDiscovery()
    browser = search
    search.onStatus = { [weak self] in self?.discoveryStatus = $0 }
    search.onResult = { [weak self] result, status, stop in
      guard let self else { return }
      self.browser = nil
      self.searching = false
      self.discoveryStatus = status
      self.found = result
      if !self.preview, self.launch != .ready {
        if result == nil {
          self.pausedRetry = stop
          self.state = status
          self.launch = .failed(status)
          return
        }
        if self.profile == nil {
          self.launch = .confirmVehicle
          return
        }
      }
      guard let p = self.profile, !self.preview else { return }
      guard !self.pausedRetry else {
        if self.launch == .connecting { self.launch = .failed(self.state) }
        return
      }
      if let result, result.fingerprint == p.pin {
        self.profile = Profile(
          host: result.host, port: p.port, fingerprint: p.pin, signature: p.signature, relay: false)
        self.open()
      } else if stop {
        self.pausedRetry = true
        self.state = status
      } else {
        self.open()
      }
    }
    search.start(pin: profile?.pin, testProfile: profile)
  }
  func open() {
    guard launch == .connecting || launch == .ready else { return }
    returnToSong += 1
    if preview { return }
    guard !pausedRetry, !searching else { return }
    guard let profile else {
      if found == nil { scan() }
      return
    }
    guard link == nil else {
      if online { action("14.1.6") }
      return
    }
    let signature = profile.effectiveSignature
    retry?.cancel()
    state = "正在连接车机"
    let client = MusicLink()
    link = client
    client.onReady = { [weak self] in
      self?.state = "证书已匹配，正在等待应用授权"
      self?.link?.send(
        1, CarClientIdentity.packageName,
        Wire.string(1, signature))
    }
    client.onMessage = { [weak self] msg in self?.receive(msg) }
    client.onHeartbeat = { [weak self] in
      guard let self else { return }
      self.link?.send(2, self.session, Wire.int(1, 1))
    }
    client.onEnd = { [weak self] reason in
      guard let self else { return }
      self.pausedRetry = self.link?.stopRetry == true
      self.stop()
      self.state = reason
      if self.launch == .connecting {
        // A saved address can change. Allow one discovery pass before asking the user.
        if !self.pausedRetry, profile.port == 46666, !self.rediscoveredAtLaunch {
          self.rediscoveredAtLaunch = true
          self.scan()
        } else {
          self.launch = .failed(reason)
        }
        return
      }
      guard !self.pausedRetry else { return }
      let delay = self.backoff
      self.backoff = min(20, delay * 2)
      self.retry = Task { [weak self] in
        do { try await Task.sleep(for: .seconds(delay)) } catch { return }
        if profile.port == 46666 { self?.scan() } else { self?.open() }
      }
    }
    client.start(profile)
  }
  func stop() {
    if preview { vehicle = VehicleState() }
    browser?.cancel()
    browser = nil
    searching = false
    retry?.cancel()
    timeout?.cancel()
    progressTask?.cancel()
    lyricWait?.cancel()
    awaitingDevice?.cancel()
    queue = []
    thumbnails = [:]
    coverLoader.reset()
    link?.close()
    link = nil
    session = ""
    did = ""
    online = false
    vehicleQuery = nil
    connectedAt = nil
    vehicleWriteTimeout?.cancel()
    vehicleWrite = nil
    vehicleWritePending = false
    activeVehicleSetting = nil
    queuedVehicle.removeAll()
    vehicleOrder.removeAll()
    vehicleTargets.removeAll()
    vehicleConfirmedAt.removeAll()
    for timeout in vehicleSyncTimeouts.values { timeout.cancel() }
    vehicleSyncTimeouts.removeAll()
    vehiclePolls = 0
    busy = false
    controlRequest = nil
    lyricRequest = nil
    coverRequest = -1
    canControl = false
    clock.update(position: nil, status: 2)
    UIApplication.shared.isIdleTimerDisabled = false
  }
  func reconnect() {
    stop()
    launch = .connecting
    rediscoveredAtLaunch = false
    if profile == nil { found = nil }
    preview = false
    pausedRetry = false
    backoff = 1
    resetSong()
    open()
  }
  func configure(_ url: URL) throws {
    let access = url.startAccessingSecurityScopedResource()
    defer { if access { url.stopAccessingSecurityScopedResource() } }
    try Profile.save(Data(contentsOf: url))
    profile = Profile.load()
    if profile?.pin != found?.fingerprint { found = nil }
    reconnect()
  }
  func forget() throws {
    try FileManager.default.removeItem(at: Profile.file)
    profile = nil
    found = nil
    reconnect()
  }
  private func resetSong() {
    lyricWait?.cancel()
    title = ""
    artist = ""
    trackID = ""
    lyrics = []
    artwork = nil
    clock = PlayClock()
    notice = ""
    canControl = false
    coverRequest = -1
    lyricRequest = nil
    lyricStatus = "正在同步歌词"
  }
  private func receive(_ msg: Wire.Fields) {
    guard let kind = msg.ints[2], (1...17).contains(kind) else { return }
    if session.isEmpty {
      guard kind == 1 else { return }
      guard let bytes = msg.blobs[8], let body = try? Wire.Fields(bytes),
        !body.string(1).isEmpty
      else {
        link?.fail("无效的授权回复", invalidAuthorizationReply: true)
        return
      }
      session = body.string(1)
      link?.authorized = true
      state = "应用已获授权，正在订阅音乐"
      link?.send(6, session, Wire.string(1, "micar.car"))
      awaitingDevice = Task { [weak self] in
        do { try await Task.sleep(for: .seconds(12)) } catch { return }
        if self?.online == false { self?.link?.fail("未收到在线车机信息") }
      }
      return
    }
    guard link?.authorized == true, let bytes = msg.blobs[kind + 7],
      let body = try? Wire.Fields(bytes)
    else { return }
    switch kind {
    case 2: if body.ints[1] != 2 { link?.send(2, session, Wire.int(1, 2)) }
    case 7: if (body.ints[1] ?? 0) != 0 { link?.fail("音乐设备订阅失败") }
    case 10:
      if let raw = body.blobs[1], let data = try? JSONSerialization.jsonObject(with: raw) {
        discover(data)
      }
    case 4, 5:
      if let raw = body.blobs[1],
        let data = try? JSONSerialization.jsonObject(with: raw) as? ObjectMap
      {
        accept(data)
      }
    case 12:
      let key = body.string(7)
      if key == trackID, body.ints[1] == 200, let data = body.blobs[9], data.count <= 8_388_608,
        let image = UIImage(data: data)
      {
        artwork = image
        cacheCover(key, image)
      }
      coverLoader.receive(id: msg.ints[1], key: key, code: body.ints[1], data: body.blobs[9])
    default: break
    }
  }
  private func discover(_ node: Any, depth: Int = 0) {
    if depth > 12 { return }
    if let map = node as? ObjectMap {
      guard link != nil else { return }
      if let id = map["did"] as? String, !id.isEmpty, let status = map["status"] as? Int {
        if id == did && status != 1 {
          link?.fail("车机已离线")
          return
        }
        if status == 1 && did.isEmpty && (map["model"] as? String)?.hasPrefix("micar.car") == true {
          did = id
          awaitingDevice?.cancel()
          online = true
          launch = .ready
          connectedAt = Date()
          backoff = 1
          state = profile?.host == "127.0.0.1" ? "模拟车机" : "车机直连"
          resetSong()
          vehicle = VehicleState()
          vehicle.name = map["name"] as? String ?? "我的小米汽车"
          vehicle.model = map["model"] as? String ?? ""
          refreshVehicle()
          publish(
            "subscribe_events_v3",
            ["did": id, "iid": ["14.1.7", "14.1.8", "14.1.13", "14.1.16", "14.1.17"]])
          publish(
            "subscribe_properties_v3",
            ["did": id, "iid": ["14.1.2"] + VehicleState.metrics.map(\.id)])
          action("14.1.5")
          action("14.1.4")
          action("14.1.6")
          progressTask = Task { [weak self] in
            while !Task.isCancelled {
              do { try await Task.sleep(for: .seconds(15)) } catch { return }
              if self?.trackID.isEmpty == true { self?.action("14.1.5") }
              self?.action("14.1.6")
              self?.vehiclePolls += 1
              if self?.vehiclePolls.isMultiple(of: 2) == true { self?.refreshVehicle() }
            }
          }
          return
        }
      }
      for value in map.values { discover(value, depth: depth + 1) }
    } else if let items = node as? [Any] {
      for child in items { discover(child, depth: depth + 1) }
    }
  }
  @discardableResult private func publish(_ method: String, _ params: Any) -> Int {
    sequence += 1
    if let data = try? JSONSerialization.data(withJSONObject: [
      "id": sequence, "method": method, "params": params,
    ]) {
      link?.send(3, session, Wire.bytes(1, data))
    }
    return sequence
  }
  @discardableResult private func action(_ iid: String, _ inputs: [Any] = []) -> Int {
    publish("action_v3", ["did": did, "iid": iid, "in": inputs.map { ["value": $0] }])
  }
  private func accept(_ event: ObjectMap) {
    if let id = event["id"] as? Int, id == vehicleWrite {
      let items = event["result"] as? [ObjectMap]
      let success =
        items?.count == 1 && items?.first?["did"] as? String == did
        && items?.first?["iid"] as? String == activeVehicleSetting?.id
        && items?.first?["code"] as? Int == 200
      completeVehicleSetting(success, message: success ? "车机已确认，正在同步状态" : "车机未执行此次设置")
      return
    }
    if event["id"] as? Int == vehicleQuery, let items = event["result"] as? [ObjectMap] {
      vehicle.accept(items, did: did)
      reconcileVehicleTargets()
      return
    }
    if let result = event["result"] as? ObjectMap, let id = event["id"] as? Int {
      if id == controlRequest {
        busy = false
        timeout?.cancel()
        controlRequest = nil
        if result["code"] as? Int != 200 { notice = "车机没有执行这次操作" }
        action("14.1.6")
      }
      if id == lyricRequest && result["code"] as? Int != 200 { lyricStatus = "当前音源暂无歌词" }
      if id == coverRequest {
        if let encoded = (result["out"] as? [ObjectMap])?.first?["value"] as? String,
          let data = Self.artData(encoded), let image = UIImage(data: data)
        {
          artwork = image
        } else {
          link?.send(11, session, Wire.int(1, 1) + Wire.string(7, trackID))
        }
      }
      return
    }
    if event["method"] as? String == "properties_changed_v3",
      let items = event["params"] as? [ObjectMap]
    {
      vehicle.accept(items, did: did)
      reconcileVehicleTargets()
      for item in items where item["did"] as? String == did && item["iid"] as? String == "14.1.2" {
        clock.update(position: nil, status: item["value"] as? Int)
        UIApplication.shared.isIdleTimerDisabled = online && clock.playing
      }
      return
    }
    guard event["method"] as? String == "event_occurred_v3", let p = event["params"] as? ObjectMap,
      p["did"] as? String == did, let args = p["arguments"] as? [ObjectMap]
    else { return }
    func arg(_ n: Int) -> Any? { args.indices.contains(n) ? args[n]["value"] : nil }
    switch p["iid"] as? String {
    case "14.1.7":
      var detail = arg(0) as? ObjectMap
      if let raw = arg(0) as? String {
        detail = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) as? ObjectMap
      }
      guard let d = detail, let id = d["id"] as? String, !id.isEmpty else { return }
      let changed = id != trackID
      if changed {
        if let artwork, !trackID.isEmpty { cacheCover(trackID, artwork) }
        resetSong()
        trackID = id
        artwork = thumbnails[id]
      }
      title = d["name"] as? String ?? "未知歌曲"
      artist = d["author"] as? String ?? ""
      clock.duration = d["totalTime"] as? Double ?? 0
      clock.update(position: d["playTime"] as? Double, status: d["playState"] as? Int)
      canControl = d["playable"] as? Bool != false
      if changed {
        if let text = d["lyric"] as? String { lyrics = Verse.decode(text) }
        if d["supportLyric"] as? Bool != false {
          lyricRequest = action("14.1.14", [id])
          lyricWait = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(9)) } catch { return }
            if self?.trackID == id { self?.lyricStatus = "当前音源暂无歌词" }
          }
        } else {
          lyricStatus = "当前音源暂无歌词"
        }
        coverRequest = action("26.4.2", [1])
      }
    case "14.1.8":
      var items = arg(0) as? [ObjectMap]
      if let raw = arg(0) as? String {
        items = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [ObjectMap]
      }
      guard let items else { return }
      var seen = Set<String>()
      queue = items.prefix(200).compactMap { item in
        guard let id = item["id"] as? String, !id.isEmpty, seen.insert(id).inserted else {
          return nil
        }
        return Track(
          id: id, title: item["name"] as? String ?? "未知歌曲", artist: item["author"] as? String ?? "",
          playable: item["playable"] as? Bool != false,
          coverURL: PlaylistCovers.imageURL(item["coverUrl"]))
      }
      loadCovers()
    case "14.1.13":
      if let id = arg(2) as? String, !id.isEmpty, id != trackID {
        action("14.1.5")
        return
      }
      clock.update(position: arg(0) as? Double, status: arg(1) as? Int)
    case "14.1.16":
      if arg(0) as? String == trackID { coverRequest = action("26.4.2", [1]) }
    case "14.1.17":
      guard arg(1) as? String == trackID else { return }
      if arg(0) as? Int == 0 {
        let lines = Verse.decode(arg(2) as? String ?? "", arg(3) as? String ?? "")
        if !lines.isEmpty { lyrics = lines }
      }
      lyricStatus = "当前音源暂无歌词"
    default: break
    }
    UIApplication.shared.isIdleTimerDisabled = online && clock.playing
  }
  private static func artData(_ str: String) -> Data? {
    guard str.utf8.count <= 16_777_216 else { return nil }
    let bytes = Array(str.utf8)
    func digit(_ b: UInt8) -> UInt8? {
      switch b {
      case 48...57: return b - 48
      case 65...70: return b - 55
      case 97...102: return b - 87
      default: return nil
      }
    }
    var out = Data(capacity: bytes.count / 2)
    for i in stride(from: 0, to: bytes.count, by: 2) {
      guard i + 1 < bytes.count, let a = digit(bytes[i]), let b = digit(bytes[i + 1]) else {
        return Data(base64Encoded: str)
      }
      out.append(a * 16 + b)
    }
    return out
  }
  func select(_ track: Track) {
    guard queue.contains(track), track.playable, track.id != trackID, !busy, canControl else {
      return
    }
    if preview, let idx = queue.firstIndex(of: track) {
      demoIndex = idx
      demo()
      return
    }
    if online { issue("14.1.10", [track.id]) }
  }
  func seek(_ ms: Double) {
    guard !busy, canControl, ms.isFinite, clock.duration > 0 else { return }
    let target = min(max(0, ms), clock.duration)
    if preview {
      clock.update(position: target, status: nil)
      return
    }
    if online && target <= 1_000_000 { issue("14.1.11", [Int(target)]) }
  }
  func perform(_ command: Command) {
    guard canControl, !busy else { return }
    if preview {
      if command == .toggle {
        clock.update(position: nil, status: clock.playing ? 2 : 1)
      } else {
        demoIndex = (demoIndex + (command == .next ? 1 : queue.count - 1)) % queue.count
        demo()
      }
      return
    }
    guard online else { return }
    if command == .toggle {
      issue("14.1.3", [])
    } else {
      issue("14.1.9", [command == .previous ? 1 : 2])
    }
  }
  private func issue(_ iid: String, _ inputs: [Any]) {
    busy = true
    notice = ""
    controlRequest = action(iid, inputs)
    timeout = Task { [weak self] in
      do { try await Task.sleep(for: .seconds(5)) } catch { return }
      self?.controlRequest = nil
      self?.busy = false
      self?.notice = "车机没有回复，未重复发送"
    }
  }
  func demo() {
    stop()
    resetSong()
    preview = true
    launch = .ready
    canControl = true
    state = "本地演示"
    connectedAt = Date()
    vehicle = VehicleState()
    vehicle.name = "我的小米汽车"
    let demoValues: [ObjectMap] = [
      ["iid": "7.2.1", "value": 23], ["iid": "7.2.2", "value": 16],
      ["iid": "7.2.3", "value": 24], ["iid": "7.4.1", "value": 2],
      ["iid": "13.9.1", "value": 2], ["iid": "7.1.5", "value": 1],
      ["iid": "7.1.6", "value": 0], ["iid": "14.1.15", "value": 23],
      ["iid": "7.1.10", "value": 0], ["iid": "7.4.2", "value": 3], ["iid": "7.7.5", "value": 0],
      ["iid": "6.4.2", "value": 1], ["iid": "6.5.2", "value": 0], ["iid": "6.6.2", "value": 0],
      ["iid": "6.4.1", "value": 1], ["iid": "6.6.1", "value": 0], ["iid": "14.1.12", "value": 0],
    ]
    let demoReadings = demoValues.map {
      $0.merging(["did": "demo"], uniquingKeysWith: { a, _ in a })
    }
    vehicle.accept(demoReadings, did: "demo")
    trackID = "demo-\(demoIndex)"
    let titles = ["沿途有光", "城市入夜", "回家这条路", "风从海上来", "昨日天空", "星光回声", "漫长的夏天"]
    queue = titles.enumerated().map {
      Track(id: "demo-" + String($0.offset), title: $0.element, artist: "随行")
    }
    for (i, track) in queue.enumerated() { thumbnails[track.id] = DemoArt.images[i] }
    title = titles[demoIndex]
    artist = queue[demoIndex].artist
    artwork = thumbnails[trackID]
    let lines = [
      "把今天的烦恼留在身后", "车窗外的风轻轻吹过", "穿过暮色中的街口", "沿途有光，慢慢向前走", "每一段旅途都值得停留", "听见远方，也听见自己", "星光在前方等候",
      "下一站是温柔",
    ]
    lyrics = (0..<32).map { n in
      let text = lines[(n + demoIndex * 2) % lines.count]
      let start = Double(n * 6000)
      let words = text.enumerated().map { i, c in
        let t = start + Double(i) * 5800 / Double(text.count)
        return Verse.Word(text: String(c), start: t, end: t + 5500 / Double(text.count))
      }
      return Verse(start: start, text: text, words: words)
    }
    clock.duration = 192000
    clock.update(position: 20100, status: 1)
    progressTask = Task { [weak self] in
      while !Task.isCancelled {
        do { try await Task.sleep(for: .seconds(1)) } catch { return }
        guard let self, self.preview else { return }
        if self.clock.playing && self.clock.now() >= self.clock.duration {
          self.perform(.next)
          return
        }
      }
    }
  }
}
