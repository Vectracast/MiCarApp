import Foundation

// Subset of schemas/ProxyCmd.proto needed for music. Unknown fields are skipped.
enum Wire {
  enum Failure: Error { case invalid }
  static let limit = 16 * 1024 * 1024
  static func number(_ value: Int) -> Data {
    var v = UInt(value)
    var out = Data()
    while v >= 128 {
      out.append(UInt8(v & 127) | 128)
      v >>= 7
    }
    out.append(UInt8(v))
    return out
  }
  static func int(_ field: Int, _ v: Int) -> Data { number(field * 8) + number(v) }
  static func bytes(_ field: Int, _ b: Data) -> Data { number(field * 8 + 2) + number(b.count) + b }
  static func string(_ field: Int, _ s: String) -> Data { bytes(field, Data(s.utf8)) }
  static func message(_ id: Int, _ kind: Int, _ caller: String, _ body: Data) -> Data {
    // Proto3 omits a zero-valued message ID in the Node client.
    var data = id == 0 ? Data() : int(1, id)
    data.append(int(2, kind))
    data.append(int(3, 20))
    data.append(string(4, caller))
    data.append(bytes(kind + 7, body))
    return number(data.count) + data
  }
  static func read(_ data: Data, _ i: inout Int) throws -> Int? {
    var n = 0
    for shift in stride(from: 0, through: 63, by: 7) {
      guard i < data.endIndex else { return nil }
      let v = data[i]
      i += 1
      if shift == 63 && v > 0 { throw Failure.invalid }
      n |= Int(v & 127) << shift
      if v < 128 { return n }
    }
    throw Failure.invalid
  }
  struct Fields {
    var ints = [Int: Int](), blobs = [Int: Data]()
    func string(_ id: Int) -> String { String(data: blobs[id] ?? Data(), encoding: .utf8) ?? "" }
    init(_ data: Data) throws {
      var i = data.startIndex
      while i < data.endIndex {
        guard let tag = try read(data, &i), tag >= 8 else { throw Failure.invalid }
        let id = tag >> 3
        switch tag & 7 {
        case 0:
          guard let n = try read(data, &i) else { throw Failure.invalid }
          ints[id] = n
        case 2:
          guard let n = try read(data, &i), n <= data.endIndex - i else { throw Failure.invalid }
          blobs[id] = data.subdata(in: i..<i + n)
          i += n
        case 1: i += 8
        case 5: i += 4
        default: throw Failure.invalid
        }
        if i > data.endIndex { throw Failure.invalid }
      }
    }
  }
  struct Decoder {
    var buffer = Data()
    mutating func push(_ chunk: Data) throws -> [Fields] {
      buffer.append(chunk)
      var result = [Fields]()
      while !buffer.isEmpty {
        var i = buffer.startIndex
        guard let length = try read(buffer, &i) else { break }
        guard length > 0, length <= limit else { throw Failure.invalid }
        if buffer.endIndex - i < length { break }
        result.append(try Fields(buffer.subdata(in: i..<i + length)))
        buffer.removeSubrange(buffer.startIndex..<i + length)
      }
      return result
    }
  }
}
