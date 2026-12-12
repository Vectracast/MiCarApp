#if DEBUG && targetEnvironment(simulator)
  import Foundation

  extension Player {
    func checkDenied() async {
      guard profile?.host == "127.0.0.1" else { return }
      let report = URL.documentsDirectory.appending(path: "mock-check.txt")
      for _ in 0..<60 {
        if pausedRetry { break }
        do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
      }
      let passed =
        pausedRetry && !online && !canControl && !preview && launch == .failed(state)
        && state.contains("没有有效的会话标识")
      let result = passed ? "PASS 启动授权失败后等待用户选择，未自动演示、订阅或重试" : "FAIL 拒绝流程 " + state
      try? result.write(to: report, atomically: true, encoding: .utf8)
    }

    func checkMock() async {
      let report = URL.documentsDirectory.appending(path: "mock-check.txt")
      var steps = [String]()
      func wait(_ name: String, _ ready: () -> Bool) async throws {
        for _ in 0..<45 {
          if ready() && !busy && notice.isEmpty {
            steps.append(name)
            return
          }
          try await Task.sleep(for: .milliseconds(100))
        }
        throw Wire.Failure.invalid
      }
      var result = ""
      do {
        try await wait("读取并匹配模拟车机指纹") { found != nil && found?.fingerprint == profile?.pin }
        try await wait("启动成功后进入正常界面") { online && launch == .ready && !preview }
        try await wait("音乐订阅和封面歌词") {
          profile?.host == "127.0.0.1" && online && !preview && trackID == "demo-road"
            && queue.count == 3 && artwork != nil && !lyrics.isEmpty && clock.playing
        }
        try await wait("播放列表封面加载") {
          !queue.isEmpty && queue.allSatisfy { thumbnails[$0.id] != nil }
        }
        precondition(
          PlaylistCovers.imageURL("http://example.com:80/a.png?size=360")?.absoluteString
            == "http://example.com:80/a.png?size=360")
        precondition(PlaylistCovers.imageURL("file:///a.png") == nil)
        precondition(PlaylistCovers.imageURL("https://user:pass@example.com/a.png") == nil)
        precondition(PlaylistCovers.imageURL("https://example.com/a.png") != nil)
        try await wait("首页车辆状态读取和订阅") {
          vehicle.readings["7.2.1"]?.value == 23 && vehicle.readings["7.2.3"]?.value == 24
            && vehicle.readings["7.4.1"]?.value == 3
        }
        let local = profile
        func test(_ body: () -> Void) throws {
          guard online, profile?.host == "127.0.0.1", profile?.port == local?.port,
            profile?.pin == local?.pin,
            trackID.hasPrefix("demo-")
          else { throw Wire.Failure.invalid }
          body()
        }
        for (iid, value) in [
          ("7.2.3", 25.5), ("7.4.1", 4), ("7.1.5", 0), ("7.1.6", 1), ("7.1.10", 1), ("14.1.15", 31),
          ("14.1.12", 2), ("6.4.1", 2), ("6.6.1", 1),
        ] {
          guard let control = VehicleControl.all.first(where: { $0.id == iid }) else {
            throw Wire.Failure.invalid
          }
          try await wait("可调节 " + iid) { canSetVehicle(control) }
          try test { setVehicle(control, value: value) }
          try await wait("设置确认 " + iid) {
            !vehicleWritePending && vehicle.readings[iid]?.value == value
          }
        }
        if let volume = VehicleControl.audio.first {
          try test {
            setVehicle(volume, value: 32)
            precondition(canSetVehicle(VehicleControl.climate[0]))
            setVehicle(volume, value: 33)
            setVehicle(volume, value: 34)
            setVehicle(volume, value: 35)
          }
          try await wait("连续调节合并与控件稳定") {
            !vehicleWritePending && vehicleTargets.isEmpty
              && vehicle.readings[volume.id]?.value == 35
          }
        }
        if let volume = VehicleControl.audio.first {
          try test { setVehicle(volume, value: 22) }
          try await wait("音量取整后按车机回读结束等待") {
            !vehicleWritePending && vehicleTargets[volume.id] == nil
              && vehicle.readings[volume.id]?.value == 21
              && controlDisplayValue(volume) == 21
          }
        }
        try test { perform(.toggle) }
        try await wait("暂停") { !clock.playing }
        try test { seek(22000) }
        try await wait("进度定位") { clock.now() == 22000 }
        try test { perform(.toggle) }
        try await wait("恢复") { clock.playing }
        try test { perform(.next) }
        try await wait("下一首") { trackID == "demo-night" && !lyrics.isEmpty && artwork != nil }
        try test { perform(.previous) }
        try await wait("上一首") { trackID == "demo-road" && !lyrics.isEmpty }
        guard let track = queue.last else { throw Wire.Failure.invalid }
        try test { select(track) }
        try await wait("列表点歌") { trackID == "demo-home" && !lyrics.isEmpty && artwork != nil }
        result = "PASS " + steps.joined(separator: "、")
      } catch {
        result = "FAIL " + steps.joined(separator: "、") + " " + state + " " + notice
      }
      try? result.write(to: report, atomically: true, encoding: .utf8)
    }
  }
#endif
