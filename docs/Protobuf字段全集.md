# Protobuf 字段与枚举全集

由 `npm run catalog` 从 schema 自动生成。字段名为 protobufjs 默认的 camelCase；原始拼写见 `.proto`。

`recovered.mis.*` 来自内置 map810 APK 的 Nano Java writer 重建，包名为本项目命名；其余来自主 APK 原始 proto。

这些定义证明包内包含对应格式，不能单独证明平板业务实际启用了每一种能力。

## com.xiaomi.mis.device.GetMisDataReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | MisDataTypeEnum |  |
| 2 | intKey | int32 |  oneof key |
| 3 | longKey | int64 |  oneof key |
| 4 | floatKey | float |  oneof key |
| 5 | doubleKey | double |  oneof key |
| 6 | boolKey | bool |  oneof key |
| 7 | stringKey | string |  oneof key |
| 8 | bytesKey | bytes |  oneof key |

## com.xiaomi.mis.device.GetMisDataRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | intKey | int32 |  oneof key |
| 3 | longKey | int64 |  oneof key |
| 4 | floatKey | float |  oneof key |
| 5 | doubleKey | double |  oneof key |
| 6 | boolKey | bool |  oneof key |
| 7 | stringKey | string |  oneof key |
| 8 | bytesKey | bytes |  oneof key |
| 9 | data | bytes |  |

## com.xiaomi.mis.device.CreateChannelReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | ChannelType |  |
| 2 | address | string |  |

## com.xiaomi.mis.device.CreateChannelRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | ChannelStatus |  |
| 2 | reason | string |  |
| 3 | extraJson | string |  |

## com.xiaomi.mis.JoinApFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | FrameType |  |
| 2 | requestId | uint32 |  |
| 3 | request | RequestFrame |  oneof frame |
| 4 | handshake | HandShakeFrame |  oneof frame |
| 5 | response | ResponseFrame |  oneof frame |
| 6 | responseAck | ResponseAckFrame |  oneof frame |

## com.xiaomi.mis.RequestFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | deviceType | uint32 |  |
| 3 | name | string |  |
| 4 | timeout | int64 |  |
| 5 | privateData | bytes |  |

## com.xiaomi.mis.ApInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | ssid | string |  |
| 2 | password | string |  |
| 3 | serverIp | string |  |
| 4 | serverIpv6 | string |  |

## com.xiaomi.mis.StaInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | clientIp | string |  |
| 2 | clientIpv6 | string |  |

## com.xiaomi.mis.ResponseFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | codeDescription | string |  |
| 3 | apInfo | ApInfo |  |
| 4 | name | string |  |
| 5 | privateData | bytes |  |
| 6 | isConfirm | bool |  |

## com.xiaomi.mis.ResponseAckFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | codeDescription | string |  |
| 3 | staInfo | StaInfo |  |
| 4 | privateData | bytes |  |

## com.xiaomi.mis.HandShakeFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 2 | type | MessageType |  |
| 3 | one | PairFourOne |  oneof pairMsg |
| 4 | two | PairFourTwo |  oneof pairMsg |
| 5 | three | PairFourThree |  oneof pairMsg |
| 6 | four | PairFourFour |  oneof pairMsg |
| 7 | authReq | AuthReq |  oneof pairMsg |
| 8 | authRsp | AuthRsp |  oneof pairMsg |
| 9 | authFailed | AuthFailed |  oneof pairMsg |

## com.xiaomi.mis.PairFourOne

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sha256A | bytes |  |

## com.xiaomi.mis.PairFourTwo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | Pb | string |  |
| 2 | Nb | string |  |

## com.xiaomi.mis.PairFourThree

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | Pa | string |  |
| 2 | Na | string |  |

## com.xiaomi.mis.PairFourFour

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | finish | bool |  |

## com.xiaomi.mis.AuthReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | na | bytes |  |
| 2 | tsA | int64 |  |
| 3 | didA | string |  |
| 4 | misIdHashA | bytes |  |
| 5 | pa | bytes |  |
| 6 | signA | bytes |  |

## com.xiaomi.mis.AuthRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | nb | bytes |  |
| 2 | tsB | int64 |  |
| 3 | didB | string |  |
| 4 | misIdHashB | bytes |  |
| 5 | pb | bytes |  |
| 6 | signB | bytes |  |

## com.xiaomi.mis.AuthFailed

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | errorCode | int32 |  |
| 2 | reason | string |  |

## com.xiaomi.mis.proxy_device.ProxyCmd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | id | int32 |  |
| 2 | type | Type |  |
| 3 | version | int32 |  |
| 4 | caller | string |  |
| 8 | auth | Auth |  oneof Cmd |
| 9 | heartBeat | HeartBeat |  oneof Cmd |
| 10 | publishSpec | PublishSpec |  oneof Cmd |
| 11 | publishSpecRsp | PublishSpecRsp |  oneof Cmd |
| 12 | reportSpec | ReportSpec |  oneof Cmd |
| 13 | subDev | SubDev |  oneof Cmd |
| 14 | subDevRsp | SubDevRsp |  oneof Cmd |
| 15 | unsubDev | UnSubDev |  oneof Cmd |
| 16 | unsubDevRsp | UnSubDevRsp |  oneof Cmd |
| 17 | notifyDeviceChanged | NotifyDeviceChanged |  oneof Cmd |
| 18 | getDataReq | GetMisDataReq |  oneof Cmd |
| 19 | getDataRsp | GetMisDataRsp |  oneof Cmd |
| 20 | mipDeviceInfo | MipDeviceInfo |  oneof Cmd |
| 21 | mipPacketBytes | MipPacketBytes |  oneof Cmd |
| 22 | internalData | InternalData |  oneof Cmd |
| 23 | syncDdfReq | SyncDdfReq |  oneof Cmd |
| 24 | syncDdfRsp | SyncDdfRsp |  oneof Cmd |

## com.xiaomi.mis.proxy_device.PublishSpec

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | spec | string |  |

## com.xiaomi.mis.proxy_device.PublishSpecRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | spec | string |  |

## com.xiaomi.mis.proxy_device.SubDev

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | devType | string | repeated |

## com.xiaomi.mis.proxy_device.SubDevRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | Status |  |

## com.xiaomi.mis.proxy_device.UnSubDev

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## com.xiaomi.mis.proxy_device.UnSubDevRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | Status |  |

## com.xiaomi.mis.proxy_device.ReportSpec

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | spec | string |  |

## com.xiaomi.mis.proxy_device.NotifyDeviceChanged

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceJson | string |  |

## com.xiaomi.mis.proxy_device.HeartBeat

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |

## com.xiaomi.mis.proxy_device.Auth

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | signature | string |  |
| 2 | sessionId | string |  |

## com.xiaomi.mis.proxy_device.MipPacketBytes

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | role | RoleType |  |
| 2 | data | bytes |  |

## com.xiaomi.mis.proxy_device.MipDeviceInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |
| 2 | proxyDeviceInfo | ProxyDeviceInfo |  |

## com.xiaomi.mis.proxy_device.ProxyDeviceInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | model | string |  |
| 3 | name | string |  |
| 4 | uid | string |  |
| 5 | vid | string |  |
| 6 | pid | string |  |
| 7 | fwVer | string |  |
| 8 | ddfVer | string |  |

## com.xiaomi.mis.proxy_device.GetMisDataReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | MisDataTypeEnum |  |
| 2 | intKey | int32 |  oneof key |
| 3 | longKey | int64 |  oneof key |
| 4 | floatKey | float |  oneof key |
| 5 | doubleKey | double |  oneof key |
| 6 | boolKey | bool |  oneof key |
| 7 | stringKey | string |  oneof key |
| 8 | bytesKey | bytes |  oneof key |

## com.xiaomi.mis.proxy_device.GetMisDataRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | intKey | int32 |  oneof key |
| 3 | longKey | int64 |  oneof key |
| 4 | floatKey | float |  oneof key |
| 5 | doubleKey | double |  oneof key |
| 6 | boolKey | bool |  oneof key |
| 7 | stringKey | string |  oneof key |
| 8 | bytesKey | bytes |  oneof key |
| 9 | data | bytes |  |

## com.xiaomi.mis.proxy_device.InternalData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | InternalType |  |
| 2 | data | bytes |  |

## com.xiaomi.mis.proxy_device.SyncDdfReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | md5 | string |  |

## com.xiaomi.mis.proxy_device.SyncDdfRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | ddfMd5 | string |  |
| 3 | ddfFile | bytes |  |
| 4 | code | int32 |  |

## com.xiaomi.mis.cast.common.proto.PrepareCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | targetBufferFrames | int32 |  |
| 2 | minBufferFrames | int32 |  |
| 3 | waitTimeoutMs | int32 |  |
| 4 | enableStatusReport | bool |  |

## com.xiaomi.mis.cast.common.proto.StartCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | baseTimeMs | int64 |  |
| 2 | startPtsUs | int64 |  |
| 3 | frameIntervalUs | int64 |  |
| 4 | serverBufferedFrames | int32 |  |
| 5 | looping | bool |  |

## com.xiaomi.mis.cast.common.proto.PauseCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | pauseTimeMs | int64 |  |
| 2 | pausedPtsUs | int64 |  |
| 3 | baseTimeMs | int64 |  |

## com.xiaomi.mis.cast.common.proto.ResumeCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | resumeTimeMs | int64 |  |

## com.xiaomi.mis.cast.common.proto.SeekCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | targetPtsUs | int64 |  |
| 2 | seekTimeMs | int64 |  |

## com.xiaomi.mis.cast.common.proto.SeekConfirmCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | newBasePtsUs | int64 |  |
| 2 | newBaseTimeMs | int64 |  |
| 3 | frameIntervalUs | int64 |  |

## com.xiaomi.mis.cast.common.proto.BufferStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | bufferedFrames | int32 |  |
| 2 | bufferHealth | int32 |  |
| 3 | lastReceivedPtsMs | int64 |  |
| 4 | clientPerformanceLevel | int32 |  |

## com.xiaomi.mis.cast.common.proto.StopCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | stopTimeMs | int64 |  |

## com.xiaomi.mis.cast.common.proto.ControlRequest

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | action | ControlAction |  |
| 2 | seekPositionMs | int64 |  |
| 3 | requestTimeMs | int64 |  |

## com.xiaomi.mis.cast.common.proto.ClockJumpNotification

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | jumpMs | int64 |  |
| 2 | newBaselineTimeMs | int64 |  |

## com.xiaomi.mis.cast.common.proto.LoopingCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | looping | bool |  |

## com.xiaomi.mis.cast.common.proto.MediaInfoCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | mime | string |  |
| 2 | width | int32 |  |
| 3 | height | int32 |  |
| 4 | frameRate | int32 |  |
| 5 | sps | bytes |  |
| 6 | pps | bytes |  |
| 7 | durationUs | int64 |  |

## com.xiaomi.mis.cast.common.proto.RenderProgressCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sourceRenderedPtsUs | int64 |  |
| 2 | sourceTimeMs | int64 |  |

## com.xiaomi.mis.cast.common.proto.PlaybackCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | PlaybackCommandType |  |
| 2 | sequenceId | uint64 |  |
| 3 | senderId | string |  |
| 4 | timestampMs | int64 |  |
| 10 | prepare | PrepareCommand |  oneof payload |
| 11 | start | StartCommand |  oneof payload |
| 13 | pause | PauseCommand |  oneof payload |
| 14 | resume | ResumeCommand |  oneof payload |
| 15 | seek | SeekCommand |  oneof payload |
| 16 | seekConfirm | SeekConfirmCommand |  oneof payload |
| 17 | stop | StopCommand |  oneof payload |
| 18 | bufferStatus | BufferStatus |  oneof payload |
| 19 | controlRequest | ControlRequest |  oneof payload |
| 20 | clockJump | ClockJumpNotification |  oneof payload |
| 21 | looping | LoopingCommand |  oneof payload |
| 22 | mediaInfo | MediaInfoCommand |  oneof payload |
| 23 | renderProgress | RenderProgressCommand |  oneof payload |

## audiocodec.AudioEncodeParams

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | codec | AudioCodec |  |
| 2 | sampleRate | SampleRate |  |
| 3 | channels | ChannelConfig |  |
| 4 | format | SampleFormat |  |
| 5 | bitrate | int32 |  |
| 6 | aacParams | AacParams |  oneof codecSpecific |
| 7 | opusParams | OpusParams |  oneof codecSpecific |
| 8 | mp3Params | Mp3Params |  oneof codecSpecific |
| 9 | frameSize | int32 |  |
| 10 | vbr | bool |  |
| 11 | quality | AudioQualityPreset |  |
| 12 | complexity | int32 |  |
| 30 | csd_0 | bytes |  |
| 31 | csd_1 | bytes |  |
| 100 | extras | map<string, string> |  |

## audiocodec.AacParams

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | profile | AacProfile |  |
| 2 | bitrateMode | int32 |  |
| 3 | sbrEnabled | bool |  |
| 4 | psEnabled | bool |  |
| 5 | afterburner | int32 |  |

## audiocodec.OpusParams

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | application | OpusApplication |  |
| 2 | frameDuration | int32 |  |
| 3 | packetLossPerc | int32 |  |
| 4 | fec | bool |  |
| 5 | dtx | bool |  |
| 6 | complexity | int32 |  |

## audiocodec.Mp3Params

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | quality | int32 |  |
| 2 | mode | int32 |  |
| 3 | copyright | bool |  |
| 4 | original | bool |  |

## audiocodec.AudioDecodeParams

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | codec | AudioCodec |  |
| 2 | sampleRate | SampleRate |  |
| 3 | channels | ChannelConfig |  |
| 4 | format | SampleFormat |  |
| 5 | maxBitrate | int32 |  |
| 6 | supportedCodecs | AudioCodec | repeated |
| 7 | supportedRates | SampleRate | repeated |
| 8 | supportedChannels | ChannelConfig | repeated |
| 9 | supportedFormats | SampleFormat | repeated |
| 10 | hardwareAccelerated | bool |  |
| 11 | hwDecoders | string | repeated |
| 12 | maxConcurrentInstances | int32 |  |
| 13 | latencyMs | int32 |  |
| 100 | extras | map<string, string> |  |

## audiocodec.AacStreamInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | profile | AacProfile |  |
| 2 | sbrMode | int32 |  |
| 3 | psMode | int32 |  |
| 4 | configData | bytes |  |

## audiocodec.OpusStreamInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | application | OpusApplication |  |
| 2 | version | int32 |  |
| 3 | preSkip | int32 |  |
| 4 | outputGain | int32 |  |
| 5 | headerData | bytes |  |

## audiocodec.Mp3StreamInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | layer | int32 |  |
| 2 | version | int32 |  |
| 3 | crc | int32 |  |
| 4 | bitrateMode | int32 |  |

## audiocodec.AudioConfigRequest

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | encodeParams | AudioEncodeParams |  oneof configType |
| 2 | decodeParams | AudioDecodeParams |  oneof configType |

## audiocodec.AudioConfigResponse

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | errorCode | int32 |  |
| 2 | errorMessage | string |  |
| 3 | encodeResult | AudioEncodeParams |  oneof result |
| 4 | decodeResult | AudioDecodeParams |  oneof result |

## audiocodec.AudioConfigMessage

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | request | AudioConfigRequest |  oneof messageType |
| 2 | response | AudioConfigResponse |  oneof messageType |

## control.ControlPacket

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | Type |  |
| 2 | flags | Flags |  |
| 3 | errorCode | int32 |  |
| 4 | sequence | int32 |  |
| 5 | timestamp | int64 |  |
| 6 | srcId | string |  |
| 7 | dstId | string |  |
| 10 | extended | ExtendedCommand |  oneof payload |
| 11 | heartbeat | HeartbeatData |  oneof payload |
| 12 | clientLeave | ClientLeaveData |  oneof payload |
| 13 | handshake | Handshake |  oneof payload |
| 14 | handshakeResp | HandshakeResp |  oneof payload |
| 15 | disconnect | DisconnectData |  oneof payload |

## control.ControlPacket.Flags

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | broadcast | bool |  |

## control.HeartbeatData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## control.CapabilityEntry

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | key | string |  |
| 2 | boolValue | bool |  oneof value |
| 3 | int32Value | int32 |  oneof value |
| 4 | int64Value | int64 |  oneof value |
| 5 | stringValue | string |  oneof value |
| 6 | bytesValue | bytes |  oneof value |

## control.Handshake

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | clientId | string |  |
| 2 | clientProtocolVersion | int32 |  |
| 3 | clientVersion | string |  |
| 4 | capabilities | CapabilityEntry | repeated |

## control.HandshakeResp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | serverId | string |  |
| 2 | serverProtocolVersion | int32 |  |
| 3 | serverVersion | string |  |
| 4 | capabilities | CapabilityEntry | repeated |

## control.ClientLeaveData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | targetDeviceId | string |  |
| 2 | reason | string |  |
| 3 | errorCode | int32 |  |

## control.DisconnectData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | errorCode | int32 |  |
| 2 | reason | string |  |

## control.ExtendedCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | commandType | string |  |
| 2 | payload | bytes |  |

## internal.InternalCommand

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | Type |  |
| 2 | targetStreamIndices | int32 | repeated |
| 10 | requestIdr | RequestIdr |  oneof payload |

## internal.RequestIdr

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | streamIndices | int32 | repeated |

## playback.Play

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | string |  |
| 2 | startPosition | int64 |  |
| 3 | mediaUrl | string |  |
| 4 | extras | map<string, string> |  |

## playback.Pause

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | string |  |
| 2 | pausePosition | int64 |  |
| 3 | extras | map<string, string> |  |

## playback.Resume

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | string |  |
| 2 | resumePosition | int64 |  |
| 3 | extras | map<string, string> |  |

## playback.Seek

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | string |  |
| 2 | targetPosition | int64 |  |
| 3 | seekMode | int32 |  |
| 4 | extras | map<string, string> |  |

## playback.UpdatePlaybackState

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | string |  |
| 2 | currentPosition | int64 |  |
| 3 | duration | int64 |  |
| 4 | state | PlaybackState |  |
| 5 | playbackRate | float |  |
| 6 | extras | map<string, string> |  |

## playback.PlaybackResponse

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | requestId | string |  |
| 2 | success | bool |  |
| 3 | errorCode | int32 |  |
| 4 | errorMessage | string |  |
| 5 | extras | map<string, string> |  |

## playback.PlaybackProgress

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | string |  |
| 2 | currentPosition | int64 |  |
| 3 | bufferPosition | int64 |  |
| 4 | duration | int64 |  |
| 5 | timestamp | int64 |  |
| 6 | extras | map<string, string> |  |

## playback.PlayerCapabilities

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | supportedFormats | string | repeated |
| 2 | supportedProtocols | string | repeated |
| 3 | maxBitrate | int32 |  |
| 4 | maxWidth | int32 |  |
| 5 | maxHeight | int32 |  |
| 6 | seekable | bool |  |
| 7 | extras | map<string, string> |  |

## playback.PlaybackMessage

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | play | Play |  oneof messageType |
| 2 | pause | Pause |  oneof messageType |
| 3 | resume | Resume |  oneof messageType |
| 4 | seek | Seek |  oneof messageType |
| 5 | updateState | UpdatePlaybackState |  oneof messageType |
| 6 | response | PlaybackResponse |  oneof messageType |
| 7 | progress | PlaybackProgress |  oneof messageType |
| 8 | capabilities | PlayerCapabilities |  oneof messageType |
| 9 | messageId | string |  |
| 10 | timestamp | int64 |  |
| 11 | version | string |  |

## stream.StreamConfigMessage

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | streamType | StreamType |  |
| 2 | streamId | int32 |  |
| 10 | videoConfig | bytes |  oneof config |
| 11 | audioConfig | bytes |  oneof config |
| 12 | subtitleConfig | bytes |  oneof config |
| 20 | version | string |  |
| 21 | timestamp | int64 |  |
| 100 | extras | map<string, string> |  |

## stream.MultiStreamConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | configs | StreamConfigMessage | repeated |
| 2 | sessionId | string |  |
| 3 | version | string |  |
| 4 | timestamp | int64 |  |
| 100 | extras | map<string, string> |  |

## videocodec.VideoResolution

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | width | int32 |  |
| 2 | height | int32 |  |

## videocodec.FrameRate

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | numerator | int32 |  |
| 2 | denominator | int32 |  |
| 3 | value | double |  |

## videocodec.GOPConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | gopSize | int32 |  |
| 2 | idrInterval | int32 |  |

## videocodec.BitrateConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | targetBitrate | int32 |  |
| 2 | maxBitrate | int32 |  |
| 3 | minBitrate | int32 |  |
| 4 | mode | BitrateMode |  |
| 5 | bufferSize | int32 |  |

## videocodec.VideoEncodeParams

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | codec | VideoCodec |  |
| 2 | profile | VideoProfile |  |
| 3 | level | VideoLevel |  |
| 4 | resolution | VideoResolution |  |
| 5 | frameRate | FrameRate |  |
| 6 | bitrate | BitrateConfig |  |
| 7 | gopConfig | GOPConfig |  |
| 8 | qpMin | int32 |  |
| 9 | qpMax | int32 |  |
| 10 | qpInit | int32 |  |
| 11 | enableCabac | bool |  |
| 12 | enableDeblocking | bool |  |
| 13 | sliceCount | int32 |  |
| 14 | qualityPreset | VideoQualityPreset |  |
| 15 | complexity | int32 |  |
| 16 | lowLatency | bool |  |
| 17 | realTime | bool |  |
| 30 | csd_0 | bytes |  |
| 31 | csd_1 | bytes |  |
| 32 | csd_2 | bytes |  |
| 100 | extras | map<string, string> |  |

## videocodec.VideoDecodeParams

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | codec | VideoCodec |  |
| 2 | profile | VideoProfile |  |
| 3 | level | VideoLevel |  |
| 4 | maxResolution | VideoResolution |  |
| 5 | maxFrameRate | FrameRate |  |
| 6 | maxBitrate | int32 |  |
| 7 | supportedCodecs | VideoCodec | repeated |
| 8 | supportedProfiles | VideoProfile | repeated |
| 9 | supportedLevels | VideoLevel | repeated |
| 10 | hardwareAccelerated | bool |  |
| 11 | hwDecoders | string | repeated |
| 12 | maxConcurrentInstances | int32 |  |
| 13 | secureDecode | bool |  |
| 100 | extras | map<string, string> |  |

## videocodec.VideoConfigRequest

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | encodeParams | VideoEncodeParams |  oneof configType |
| 2 | decodeParams | VideoDecodeParams |  oneof configType |

## videocodec.VideoConfigResponse

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | errorCode | int32 |  |
| 2 | errorMessage | string |  |
| 3 | encodeResult | VideoEncodeParams |  oneof result |
| 4 | decodeResult | VideoDecodeParams |  oneof result |

## videocodec.VideoConfigMessage

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | request | VideoConfigRequest |  oneof messageType |
| 2 | response | VideoConfigResponse |  oneof messageType |

## recovered.mis.MiCipherProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiCipherProto.GenericPublicKey

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | publicKey | bytes |  |

## recovered.mis.MiCipherProto.SupportedCipherSuites

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | version | uint32 |  |
| 2 | random | bytes |  |
| 3 | supportedProtocol | uint32 |  |
| 4 | supportedCipherSuite | uint32 |  |
| 5 | supportedPublicKey | .recovered.mis.MiCipherProto.GenericPublicKey | repeated |

## recovered.mis.MiCipherProto.SelectedCipherSuite

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | version | uint32 |  |
| 2 | random | bytes |  |
| 3 | selectedProtocol | uint32 |  |
| 4 | selectedCipherSuite | uint32 |  |
| 5 | selectedPublicKey | .recovered.mis.MiCipherProto.GenericPublicKey |  |

## recovered.mis.MiCloudProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiCloudProto.MiCloud

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | bondPair | .recovered.mis.MiCloudProto.MiCloud.BondPair |  oneof payload |
| 3 | digitalKey | .recovered.mis.MiCloudProto.MiCloud.DigitalKey |  oneof payload |

## recovered.mis.MiCloudProto.MiCloud.BondPair

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | syncPubkeyToCloud | .recovered.mis.MiCloudProto.MiCloud.BondPair.SyncPubKeyToCloud |  oneof payload |
| 3 | syncPubkeyFromCloud | .recovered.mis.MiCloudProto.MiCloud.BondPair.SyncPubKeyFromCloud |  oneof payload |
| 4 | syncPubkeyFromCloudAck | .recovered.mis.MiCloudProto.MiCloud.BondPair.SyncPubKeyFromCloudAck |  oneof payload |

## recovered.mis.MiCloudProto.MiCloud.BondPair.DevicePubKeyInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | uid | string |  |
| 2 | did | bytes |  |
| 3 | pubkey | bytes |  |
| 4 | createTs | int64 |  |
| 5 | expireTs | int64 |  |

## recovered.mis.MiCloudProto.MiCloud.BondPair.SyncPubKeyToCloud

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | devicePubkey | .recovered.mis.MiCloudProto.MiCloud.BondPair.DevicePubKeyInfo |  |

## recovered.mis.MiCloudProto.MiCloud.BondPair.SyncPubKeyFromCloud

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | devicePubkeys | .recovered.mis.MiCloudProto.MiCloud.BondPair.DevicePubKeyInfo | repeated |

## recovered.mis.MiCloudProto.MiCloud.BondPair.SyncPubKeyFromCloudAck

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiCloudProto.MiCloud.DigitalKey

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | syncDkInfoInd | .recovered.mis.MiCloudProto.MiCloud.DigitalKey.SyncDkInfoInd |  oneof payload |
| 3 | syncDkInfoCnf | .recovered.mis.MiCloudProto.MiCloud.DigitalKey.SyncDkInfoCnf |  oneof payload |
| 4 | dkInfoChangeInd | .recovered.mis.MiCloudProto.MiCloud.DigitalKey.DkInfoChangeInd |  oneof payload |
| 5 | dkInfoChangeCnf | .recovered.mis.MiCloudProto.MiCloud.DigitalKey.DkInfoChangeCnf |  oneof payload |

## recovered.mis.MiCloudProto.MiCloud.DigitalKey.DkInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | keyId | string |  |
| 2 | misKeyValue | bytes |  |
| 3 | protocol | int32 |  |

## recovered.mis.MiCloudProto.MiCloud.DigitalKey.SyncDkInfoInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiCloudProto.MiCloud.DigitalKey.SyncDkInfoCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | keyInfos | .recovered.mis.MiCloudProto.MiCloud.DigitalKey.DkInfo | repeated |

## recovered.mis.MiCloudProto.MiCloud.DigitalKey.DkInfoChangeInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | keyInfos | .recovered.mis.MiCloudProto.MiCloud.DigitalKey.DkInfo | repeated |

## recovered.mis.MiCloudProto.MiCloud.DigitalKey.DkInfoChangeCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiHandShakeProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiHandShakeProto.MiHandShake

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | keyAgree | .recovered.mis.MiKeyAgreeProto.MiKeyAgree |  oneof payload |

## recovered.mis.MiKeyAgreeProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiKeyAgreeProto.MiKeyAgree

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | messageType | int32 |  |
| 2 | clientNotify | .recovered.mis.MiKeyAgreeProto.MiKeyAgreeClientNotifyFrame |  oneof keyAgree |
| 3 | serverNotify | .recovered.mis.MiKeyAgreeProto.MiKeyAgreeServerNotifyFrame |  oneof keyAgree |
| 4 | clientFinished | .recovered.mis.MiKeyAgreeProto.MiKeyAgreeClientFinishedFrame |  oneof keyAgree |
| 5 | serverFinished | .recovered.mis.MiKeyAgreeProto.MiKeyAgreeServerFinishedFrame |  oneof keyAgree |

## recovered.mis.MiKeyAgreeProto.MiKeyAgreeClientNotifyFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | supportedCipherSuites | .recovered.mis.MiCipherProto.SupportedCipherSuites |  |

## recovered.mis.MiKeyAgreeProto.MiKeyAgreeServerNotifyFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | selectedCipherSuite | .recovered.mis.MiCipherProto.SelectedCipherSuite |  |

## recovered.mis.MiKeyAgreeProto.MiKeyAgreeClientFinishedFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | publicKey | .recovered.mis.MiCipherProto.GenericPublicKey |  |
| 2 | random | bytes |  |
| 3 | privateData | bytes |  |

## recovered.mis.MiKeyAgreeProto.MiKeyAgreeServerFinishedFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | response | bytes |  |
| 2 | privateData | bytes |  |

## recovered.mis.MiShareProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiShareProto.MiShare

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | publishServiceList | .recovered.mis.MiShareProto.MiShare.PublishServiceList |  oneof payload |
| 3 | subscribeServiceList | .recovered.mis.MiShareProto.MiShare.SubscribeServiceList |  oneof payload |
| 4 | misPacketBytesData | .recovered.mis.MiShareProto.MiShare.MisPacketBytesData |  oneof payload |

## recovered.mis.MiShareProto.MiShare.WifiInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | ipByteArray | bytes |  |

## recovered.mis.MiShareProto.MiShare.HotspotInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | ip | string |  |
| 2 | port | int32 |  |
| 3 | ssid | string |  |
| 4 | pwd | string |  |
| 5 | ipByteArray | bytes |  |
| 6 | bestBssid | bytes |  |

## recovered.mis.MiShareProto.MiShare.LinkInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | wifiInfo | .recovered.mis.MiShareProto.MiShare.WifiInfo |  oneof info |
| 3 | hotspotInfo | .recovered.mis.MiShareProto.MiShare.HotspotInfo |  oneof info |

## recovered.mis.MiShareProto.MiShare.ServiceOobInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceId | string |  |
| 2 | serviceName | string |  |
| 4 | protocol | string |  |
| 5 | linkInfos | .recovered.mis.MiShareProto.MiShare.LinkInfo | repeated |

## recovered.mis.MiShareProto.MiShare.SyncDeviceInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceId | string |  |

## recovered.mis.MiShareProto.MiShare.ServiceItem

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | serviceName | string |  |

## recovered.mis.MiShareProto.MiShare.PublishServiceList

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | needResponse | bool |  |
| 2 | serviceList | .recovered.mis.MiShareProto.MiShare.ServiceItem | repeated |

## recovered.mis.MiShareProto.MiShare.SubscribeServiceList

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | needResponse | bool |  |
| 2 | serviceList | .recovered.mis.MiShareProto.MiShare.ServiceItem | repeated |

## recovered.mis.MiShareProto.MiShare.MisPacketTag

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | serviceName | string |  |
| 2 | isPublisher | bool |  |
| 3 | tag | bytes |  |

## recovered.mis.MiShareProto.MiShare.MisPacketBytesData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | tag | .recovered.mis.MiShareProto.MiShare.MisPacketTag |  |
| 2 | data | bytes |  |

## recovered.mis.MiTransProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MiTransProto.MiTrans

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | bytesData | .recovered.mis.MiTransProto.MiTrans.BytesData |  oneof payload |
| 3 | streamEvent | .recovered.mis.MiTransProto.MiTrans.StreamEvent |  oneof payload |
| 4 | streamData | .recovered.mis.MiTransProto.MiTrans.StreamData |  oneof payload |

## recovered.mis.MiTransProto.MiTrans.BytesData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | data | bytes |  |
| 2 | tag | bytes |  |

## recovered.mis.MiTransProto.MiTrans.StreamEvent

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | packetId | uint32 |  |
| 2 | event | int32 |  |
| 3 | streamInfo | .recovered.mis.MiTransProto.MiTrans.StreamEvent.StreamInfo |  oneof info |
| 4 | reasonInfo | .recovered.mis.MiTransProto.MiTrans.StreamEvent.ReasonInfo |  oneof info |
| 5 | progressInfo | .recovered.mis.MiTransProto.MiTrans.StreamEvent.ProgressInfo |  oneof info |

## recovered.mis.MiTransProto.MiTrans.StreamEvent.StreamInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | length | uint64 |  |
| 2 | mimeType | string |  |
| 3 | fileName | string |  |
| 4 | tag | bytes |  |

## recovered.mis.MiTransProto.MiTrans.StreamEvent.ReasonInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | description | string |  |

## recovered.mis.MiTransProto.MiTrans.StreamEvent.ProgressInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | transferLength | uint64 |  |
| 2 | totalLength | uint64 |  |

## recovered.mis.MiTransProto.MiTrans.StreamData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | packetId | uint32 |  |
| 2 | offset | uint64 |  |
| 3 | length | uint32 |  |
| 4 | payload | bytes |  |

## recovered.mis.MipAuthProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipAuthProto.MipAuth

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | unsafeSessionReq | .recovered.mis.MipAuthProto.MipAuth.UnsafeSessionReq |  oneof payload |
| 3 | unsafeSessionRsp | .recovered.mis.MipAuthProto.MipAuth.UnsafeSessionRsp |  oneof payload |
| 4 | handShakeData | .recovered.mis.MipAuthProto.MipAuth.HandShakeData |  oneof payload |
| 5 | reuseSessionKey | .recovered.mis.MipAuthProto.MipAuth.ReuseSessionKey |  oneof payload |
| 6 | bondAuth | .recovered.mis.MipAuthProto.MipAuth.BondAuth |  oneof payload |
| 7 | misidAuth | .recovered.mis.MipAuthProto.MipAuth.MisIdAuth |  oneof payload |
| 8 | everyoneAuth | .recovered.mis.MipAuthProto.MipAuth.EveryoneAuth |  oneof payload |
| 9 | dkInfoAuth | .recovered.mis.MipAuthProto.MipAuth.DkInfoAuth |  oneof payload |

## recovered.mis.MipAuthProto.MipAuth.UnsafeSessionReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | bytes |  |
| 2 | privateData | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.UnsafeSessionRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | bytes |  |
| 2 | privateData | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.ReuseSessionKey

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.HandShakeData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sessionId | bytes |  |
| 2 | data | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.PreSharedPubKeyInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | random | bytes |  |
| 2 | createTs | int64 |  |
| 3 | expireTs | int64 |  |
| 4 | did | bytes |  |
| 5 | uidhash | bytes |  |
| 6 | pubkey | bytes |  |
| 7 | tempPubkey | bytes |  |
| 8 | signature | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.PreSharedSessionKeyInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | random | bytes |  |
| 2 | createTs | int64 |  |
| 3 | expireTs | int64 |  |
| 4 | did | bytes |  |
| 5 | uidhash | bytes |  |
| 6 | privateData | bytes |  |
| 7 | signature | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.Key

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | preSharedPubkeyInfo | .recovered.mis.MipAuthProto.MipAuth.PreSharedPubKeyInfo |  oneof keyInfo |
| 3 | preSharedSessionInfo | .recovered.mis.MipAuthProto.MipAuth.PreSharedSessionKeyInfo |  oneof keyInfo |

## recovered.mis.MipAuthProto.MipAuth.BondAuth

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | authReq | .recovered.mis.MipAuthProto.MipAuth.BondAuth.AuthReq |  oneof bondAuth |
| 3 | authRsp | .recovered.mis.MipAuthProto.MipAuth.BondAuth.AuthRsp |  oneof bondAuth |
| 4 | authEvent | .recovered.mis.MipAuthProto.MipAuth.BondAuth.AuthEvent |  oneof bondAuth |

## recovered.mis.MipAuthProto.MipAuth.BondAuth.AuthReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | supportedProtocol | uint32 |  |
| 2 | supportedCipherSuite | uint32 |  |
| 3 | clientSupportedKey | .recovered.mis.MipAuthProto.MipAuth.Key | repeated |
| 4 | serverSupportedKey | .recovered.mis.MipAuthProto.MipAuth.Key | repeated |

## recovered.mis.MipAuthProto.MipAuth.BondAuth.AuthRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | selectedProtocol | uint32 |  |
| 2 | selectedCipherSuite | uint32 |  |
| 3 | clientSelectedKey | .recovered.mis.MipAuthProto.MipAuth.Key |  |
| 4 | serverSelectedKey | .recovered.mis.MipAuthProto.MipAuth.Key |  |
| 5 | confirm | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.BondAuth.AuthEvent

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | message | string |  |

## recovered.mis.MipAuthProto.MipAuth.MisIdAuth

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | authReq | .recovered.mis.MipAuthProto.MipAuth.MisIdAuth.AuthReq |  oneof misidAuth |
| 3 | authRsp | .recovered.mis.MipAuthProto.MipAuth.MisIdAuth.AuthRsp |  oneof misidAuth |
| 4 | authEvent | .recovered.mis.MipAuthProto.MipAuth.MisIdAuth.AuthEvent |  oneof misidAuth |

## recovered.mis.MipAuthProto.MipAuth.MisIdAuth.AuthReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | supportedProtocol | uint32 |  |
| 2 | supportedCipherSuite | uint32 |  |
| 3 | random | bytes |  |
| 4 | timestamp | int64 |  |
| 5 | misIdHash | bytes |  |
| 6 | publicKey | bytes |  |
| 7 | signature | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.MisIdAuth.AuthRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | selectedProtocol | uint32 |  |
| 2 | selectedCipherSuite | uint32 |  |
| 3 | random | bytes |  |
| 4 | timestamp | int64 |  |
| 5 | misIdHash | bytes |  |
| 6 | publicKey | bytes |  |
| 7 | signature | bytes |  |
| 8 | confirm | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.MisIdAuth.AuthEvent

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | message | string |  |

## recovered.mis.MipAuthProto.MipAuth.DkInfoAuth

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | authReq | .recovered.mis.MipAuthProto.MipAuth.DkInfoAuth.AuthReq |  oneof dkInfoAuth |
| 3 | authRsp | .recovered.mis.MipAuthProto.MipAuth.DkInfoAuth.AuthRsp |  oneof dkInfoAuth |
| 4 | authEvent | .recovered.mis.MipAuthProto.MipAuth.DkInfoAuth.AuthEvent |  oneof dkInfoAuth |

## recovered.mis.MipAuthProto.MipAuth.DkInfoAuth.AuthReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | supportedProtocol | uint32 |  |
| 2 | supportedCipherSuite | uint32 |  |
| 3 | random | bytes |  |
| 4 | timestamp | int64 |  |
| 5 | keyIdHash | bytes |  |
| 6 | publicKey | bytes |  |
| 7 | signature | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.DkInfoAuth.AuthRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | selectedProtocol | uint32 |  |
| 2 | selectedCipherSuite | uint32 |  |
| 3 | random | bytes |  |
| 4 | timestamp | int64 |  |
| 5 | keyIdHash | bytes |  |
| 6 | publicKey | bytes |  |
| 7 | signature | bytes |  |
| 8 | confirm | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.DkInfoAuth.AuthEvent

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | message | string |  |

## recovered.mis.MipAuthProto.MipAuth.EveryoneAuth

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | authReq | .recovered.mis.MipAuthProto.MipAuth.EveryoneAuth.AuthReq |  oneof everyoneAuth |
| 3 | authRsp | .recovered.mis.MipAuthProto.MipAuth.EveryoneAuth.AuthRsp |  oneof everyoneAuth |
| 4 | authEvent | .recovered.mis.MipAuthProto.MipAuth.EveryoneAuth.AuthEvent |  oneof everyoneAuth |

## recovered.mis.MipAuthProto.MipAuth.EveryoneAuth.AuthReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | supportedProtocol | uint32 |  |
| 2 | supportedCipherSuite | uint32 |  |
| 3 | random | bytes |  |
| 4 | publicKey | bytes |  |
| 5 | signature | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.EveryoneAuth.AuthRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | selectedProtocol | uint32 |  |
| 2 | selectedCipherSuite | uint32 |  |
| 3 | random | bytes |  |
| 4 | publicKey | bytes |  |
| 5 | signature | bytes |  |
| 6 | confirm | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.EveryoneAuth.AuthEvent

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | message | string |  |

## recovered.mis.MipAuthProto.MipAuth.CredFeatureInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | credType | int32 |  |
| 2 | pskCred | .recovered.mis.MipAuthProto.MipAuth.CredFeatureInfo.PskCredFrame |  oneof payload |
| 3 | pubKeyCred | .recovered.mis.MipAuthProto.MipAuth.CredFeatureInfo.PubKeyCredFrame |  oneof payload |

## recovered.mis.MipAuthProto.MipAuth.CredFeatureInfo.PskCredFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | random | bytes |  |
| 2 | hash | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.CredFeatureInfo.PubKeyCredFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | random | bytes |  |
| 2 | hash | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.UidFeatureInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | random | bytes |  |
| 2 | hash | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.MisIdFeatureInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | random | bytes |  |
| 2 | hash | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.DkInfoFeatureInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | random | bytes |  |
| 2 | keyIdHashes | bytes | repeated |

## recovered.mis.MipAuthProto.MipAuth.AuthCapacities

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | authTypes | uint32 |  |

## recovered.mis.MipAuthProto.MipAuth.DeviceAuthInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trustedTypes | uint32 |  |
| 2 | pogoPinInfo | bytes |  |

## recovered.mis.MipAuthProto.MipAuth.HandShakeFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | keyIndex | uint32 |  |
| 2 | data | bytes |  |

## recovered.mis.MipCMProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCMProto.MipCM

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | connId | bytes |  |
| 3 | timestamp | uint64 |  |
| 4 | connectReq | .recovered.mis.MipCMProto.MipCM.ConnectReq |  oneof info |
| 5 | connectRsp | .recovered.mis.MipCMProto.MipCM.ConnectRsp |  oneof info |
| 6 | disconnectReq | .recovered.mis.MipCMProto.MipCM.DisconnectReq |  oneof info |
| 7 | disconnectRsp | .recovered.mis.MipCMProto.MipCM.DisconnectRsp |  oneof info |
| 8 | keepAliveReq | .recovered.mis.MipCMProto.MipCM.KeepAliveReq |  oneof info |
| 9 | keepAliveRsp | .recovered.mis.MipCMProto.MipCM.KeepAliveRsp |  oneof info |
| 10 | updateDeviceInfo | .recovered.mis.MipCMProto.MipCM.UpdateDeviceInfo |  oneof info |

## recovered.mis.MipCMProto.MipCM.DeviceInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | uidHash | bytes |  |
| 3 | deviceType | uint32 |  |
| 4 | deviceName | string |  |

## recovered.mis.MipCMProto.MipCM.ConnectReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceInfo | .recovered.mis.MipCMProto.MipCM.DeviceInfo |  |
| 2 | privateData | bytes |  |
| 3 | mediumType | uint32 |  |
| 4 | remoteDeviceId | bytes |  |
| 5 | supportHeartBeat | bool |  |

## recovered.mis.MipCMProto.MipCM.ConnectRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceInfo | .recovered.mis.MipCMProto.MipCM.DeviceInfo |  |
| 2 | privateData | bytes |  |
| 3 | mediumType | uint32 |  |
| 4 | supportHeartBeat | bool |  |

## recovered.mis.MipCMProto.MipCM.DisconnectReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | reason | string |  |

## recovered.mis.MipCMProto.MipCM.DisconnectRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCMProto.MipCM.KeepAliveReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCMProto.MipCM.KeepAliveRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCMProto.MipCM.UpdateDeviceInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceInfo | .recovered.mis.MipCMProto.MipCM.DeviceInfo |  |

## recovered.mis.MipCommonProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCommonProto.MipCommon

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCtrlProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCtrlProto.MipCtrl

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | getTransConfigReq | .recovered.mis.MipCtrlProto.MipCtrl.GetTransConfigReq |  oneof payload |
| 3 | getTransConfigRsp | .recovered.mis.MipCtrlProto.MipCtrl.GetTransConfigRsp |  oneof payload |
| 4 | setTransConfigReq | .recovered.mis.MipCtrlProto.MipCtrl.SetTransConfigReq |  oneof payload |
| 5 | setTransConfigRsp | .recovered.mis.MipCtrlProto.MipCtrl.SetTransConfigRsp |  oneof payload |
| 6 | getTransStatusReq | .recovered.mis.MipCtrlProto.MipCtrl.GetTransStatusReq |  oneof payload |
| 7 | getTransStatusRsp | .recovered.mis.MipCtrlProto.MipCtrl.GetTransStatusRsp |  oneof payload |
| 8 | getTransStatusInd | .recovered.mis.MipCtrlProto.MipCtrl.TransStatusInd |  oneof payload |
| 9 | getTransStatusCnf | .recovered.mis.MipCtrlProto.MipCtrl.TransStatusCnf |  oneof payload |
| 10 | getChannelConfigReq | .recovered.mis.MipCtrlProto.MipCtrl.GetChannelConfigReq |  oneof payload |
| 11 | getChannelConfigRsp | .recovered.mis.MipCtrlProto.MipCtrl.GetChannelConfigRsp |  oneof payload |
| 12 | setChannelConfigReq | .recovered.mis.MipCtrlProto.MipCtrl.SetChannelConfigReq |  oneof payload |
| 13 | setChannelConfigRsp | .recovered.mis.MipCtrlProto.MipCtrl.SetChannelConfigRsp |  oneof payload |
| 14 | getChannelStatusReq | .recovered.mis.MipCtrlProto.MipCtrl.GetChannelStatusReq |  oneof payload |
| 15 | getChannelStatusRsp | .recovered.mis.MipCtrlProto.MipCtrl.GetChannelStatusRsp |  oneof payload |
| 16 | getChannelStatusInd | .recovered.mis.MipCtrlProto.MipCtrl.ChannelStatusInd |  oneof payload |
| 17 | getChannelStatusCnf | .recovered.mis.MipCtrlProto.MipCtrl.ChannelStatusCnf |  oneof payload |
| 18 | alertReq | .recovered.mis.MipCtrlProto.MipCtrl.AlertReq |  oneof payload |
| 19 | alertRsp | .recovered.mis.MipCtrlProto.MipCtrl.AlertRsp |  oneof payload |
| 20 | heartBeatReq | .recovered.mis.MipCtrlProto.MipCtrl.HeartBeatReq |  oneof payload |
| 21 | heartBeatRsp | .recovered.mis.MipCtrlProto.MipCtrl.HeartBeatRsp |  oneof payload |
| 22 | transData | .recovered.mis.MipCtrlProto.MipCtrl.TransData |  oneof payload |

## recovered.mis.MipCtrlProto.MipCtrl.BBTransConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCtrlProto.MipCtrl.BLEConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | addr | bytes |  |

## recovered.mis.MipCtrlProto.MipCtrl.WIFIConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | apSsid | string |  |
| 2 | apPwd | string |  |
| 3 | apChan | uint32 |  |
| 4 | hostMac | bytes |  |
| 5 | hostIpv4 | bytes |  |
| 6 | hostPort | uint32 |  |
| 7 | devMac | bytes |  |
| 8 | devIpv4 | bytes |  |
| 9 | devPort | uint32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.BBTransStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.BLEStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.WIFIStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |
| 2 | apSsid | string |  |
| 3 | apPwd | string |  |
| 4 | apChan | uint32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.AuthConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.CtrlConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.SpecConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.OTAConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.LAConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.AuthStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |
| 2 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.CtrlStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |
| 2 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.SpecStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |
| 2 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.OTAStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |
| 2 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.LAStatus

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | state | int32 |  |
| 2 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetTransConfigReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetTransConfigRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | trans | int32 |  |
| 3 | bbtransConfig | .recovered.mis.MipCtrlProto.MipCtrl.BBTransConfig |  oneof config |
| 4 | bleConfig | .recovered.mis.MipCtrlProto.MipCtrl.BLEConfig |  oneof config |
| 5 | wifiConfig | .recovered.mis.MipCtrlProto.MipCtrl.WIFIConfig |  oneof config |

## recovered.mis.MipCtrlProto.MipCtrl.SetTransConfigReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |
| 2 | action | int32 |  |
| 3 | bbtransConfig | .recovered.mis.MipCtrlProto.MipCtrl.BBTransConfig |  oneof config |
| 4 | bleConfig | .recovered.mis.MipCtrlProto.MipCtrl.BLEConfig |  oneof config |
| 5 | wifiConfig | .recovered.mis.MipCtrlProto.MipCtrl.WIFIConfig |  oneof config |

## recovered.mis.MipCtrlProto.MipCtrl.SetTransConfigRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetTransStatusReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetTransStatusRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | trans | int32 |  |
| 3 | bbtransStatus | .recovered.mis.MipCtrlProto.MipCtrl.BBTransStatus |  oneof config |
| 4 | bleStatus | .recovered.mis.MipCtrlProto.MipCtrl.BLEStatus |  oneof config |
| 5 | wifiStatus | .recovered.mis.MipCtrlProto.MipCtrl.WIFIStatus |  oneof config |

## recovered.mis.MipCtrlProto.MipCtrl.TransStatusInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | trans | int32 |  |
| 2 | bbtransStatus | .recovered.mis.MipCtrlProto.MipCtrl.BBTransStatus |  oneof config |
| 3 | bleStatus | .recovered.mis.MipCtrlProto.MipCtrl.BLEStatus |  oneof config |
| 4 | wifiStatus | .recovered.mis.MipCtrlProto.MipCtrl.WIFIStatus |  oneof config |

## recovered.mis.MipCtrlProto.MipCtrl.TransStatusCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | trans | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetChannelConfigReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | channel | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetChannelConfigRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | channel | int32 |  |
| 3 | authConfig | .recovered.mis.MipCtrlProto.MipCtrl.AuthConfig |  oneof config |
| 4 | ctrlConfig | .recovered.mis.MipCtrlProto.MipCtrl.CtrlConfig |  oneof config |
| 5 | specConfig | .recovered.mis.MipCtrlProto.MipCtrl.SpecConfig |  oneof config |
| 6 | otaConfig | .recovered.mis.MipCtrlProto.MipCtrl.OTAConfig |  oneof config |
| 7 | laConfig | .recovered.mis.MipCtrlProto.MipCtrl.LAConfig |  oneof config |
| 8 | targetAuthConfig | .recovered.mis.MipCtrlProto.MipCtrl.AuthConfig |  oneof targetConfig |
| 9 | targetCtrlConfig | .recovered.mis.MipCtrlProto.MipCtrl.CtrlConfig |  oneof targetConfig |
| 10 | targetSpecConfig | .recovered.mis.MipCtrlProto.MipCtrl.SpecConfig |  oneof targetConfig |
| 11 | targetOtaConfig | .recovered.mis.MipCtrlProto.MipCtrl.OTAConfig |  oneof targetConfig |
| 12 | targetLaConfig | .recovered.mis.MipCtrlProto.MipCtrl.LAConfig |  oneof targetConfig |

## recovered.mis.MipCtrlProto.MipCtrl.SetChannelConfigReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | channel | int32 |  |
| 2 | action | int32 |  |
| 3 | authConfig | .recovered.mis.MipCtrlProto.MipCtrl.AuthConfig |  oneof config |
| 4 | ctrlConfig | .recovered.mis.MipCtrlProto.MipCtrl.CtrlConfig |  oneof config |
| 5 | specConfig | .recovered.mis.MipCtrlProto.MipCtrl.SpecConfig |  oneof config |
| 6 | otaConfig | .recovered.mis.MipCtrlProto.MipCtrl.OTAConfig |  oneof config |
| 7 | laConfig | .recovered.mis.MipCtrlProto.MipCtrl.LAConfig |  oneof config |

## recovered.mis.MipCtrlProto.MipCtrl.SetChannelConfigRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetChannelStatusReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | channel | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.GetChannelStatusRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | channel | int32 |  |
| 3 | authStatus | .recovered.mis.MipCtrlProto.MipCtrl.AuthStatus |  oneof config |
| 4 | ctrlStatus | .recovered.mis.MipCtrlProto.MipCtrl.CtrlStatus |  oneof config |
| 5 | specStatus | .recovered.mis.MipCtrlProto.MipCtrl.SpecStatus |  oneof config |
| 6 | otaStatus | .recovered.mis.MipCtrlProto.MipCtrl.OTAStatus |  oneof config |
| 7 | laStatus | .recovered.mis.MipCtrlProto.MipCtrl.LAStatus |  oneof config |

## recovered.mis.MipCtrlProto.MipCtrl.ChannelStatusInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | channel | int32 |  |
| 2 | authStatus | .recovered.mis.MipCtrlProto.MipCtrl.AuthStatus |  oneof config |
| 3 | ctrlStatus | .recovered.mis.MipCtrlProto.MipCtrl.CtrlStatus |  oneof config |
| 4 | specStatus | .recovered.mis.MipCtrlProto.MipCtrl.SpecStatus |  oneof config |
| 5 | otaStatus | .recovered.mis.MipCtrlProto.MipCtrl.OTAStatus |  oneof config |
| 6 | laStatus | .recovered.mis.MipCtrlProto.MipCtrl.LAStatus |  oneof config |

## recovered.mis.MipCtrlProto.MipCtrl.ChannelStatusCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | channel | int32 |  |

## recovered.mis.MipCtrlProto.MipCtrl.AlertReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | description | string |  |

## recovered.mis.MipCtrlProto.MipCtrl.AlertRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCtrlProto.MipCtrl.HeartBeatReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCtrlProto.MipCtrl.HeartBeatRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipCtrlProto.MipCtrl.TransData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | encrypt | bool |  |
| 2 | data | bytes |  |

## recovered.mis.MipLaProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipLaProto.MipLa

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | getLaScriptVersionReq | .recovered.mis.MipLaProto.MipLa.GetLAScriptVersionReq |  oneof payload |
| 3 | getLaScriptVersionRsp | .recovered.mis.MipLaProto.MipLa.GetLAScriptVersionRsp |  oneof payload |
| 4 | getLaScriptReq | .recovered.mis.MipLaProto.MipLa.GetLAScriptReq |  oneof payload |
| 5 | getLaScriptRsp | .recovered.mis.MipLaProto.MipLa.GetLAScriptRsp |  oneof payload |

## recovered.mis.MipLaProto.MipLa.GetLAScriptVersionReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipLaProto.MipLa.GetLAScriptVersionRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | version | uint32 |  |

## recovered.mis.MipLaProto.MipLa.GetLAScriptReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipLaProto.MipLa.GetLAScriptRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | script | string |  |

## recovered.mis.MipOtaProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipOtaProto.MipOta

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | fwRevisionReq | .recovered.mis.MipOtaProto.MipOta.FwRevisionReq |  oneof payload |
| 3 | fwRevisionRsp | .recovered.mis.MipOtaProto.MipOta.FwRevisionRsp |  oneof payload |
| 4 | fwDfuCtrlReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq |  oneof payload |
| 5 | fwDfuCtrlRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp |  oneof payload |
| 6 | fwDfuDataReq | .recovered.mis.MipOtaProto.MipOta.FwDFUDataReq |  oneof payload |
| 7 | fwDfuDataRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUDataRsp |  oneof payload |

## recovered.mis.MipOtaProto.MipOta.FwRevisionReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipOtaProto.MipOta.FwRevisionRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | currVersion | string |  |
| 2 | cachedVersion | string |  |
| 3 | cachedCompletely | bool |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | getProtocolVersionReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.GetProtocolVersionReq |  oneof request |
| 3 | getTransCapacityReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.GetTransCapacityReq |  oneof request |
| 4 | getLastFragmentReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.GetLastFragmentReq |  oneof request |
| 5 | activateNewFirmwareReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.ActivateNewFirmwareReq |  oneof request |
| 6 | startTransReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.StartTransReq |  oneof request |
| 7 | finishTransReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.FinishTransReq |  oneof request |
| 8 | setTransModeReq | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.SetTransModeReq |  oneof request |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.StartTransReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | fwVersion | string |  |
| 2 | totalFileSize | int32 |  |
| 3 | fragmentSize | int32 |  |
| 4 | roundFragmentNum | int32 |  |
| 5 | fragmentNum | int32 |  |
| 6 | transMode | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.FinishTransReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.SetTransModeReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | transMode | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.GetProtocolVersionReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.GetTransCapacityReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.GetLastFragmentReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlReq.ActivateNewFirmwareReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | afterNSecond | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | getProtocolVersionRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.GetProtocolVersionRsp |  oneof response |
| 3 | getTransCapacityRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.GetTransCapacityRsp |  oneof response |
| 4 | getLastFragmentRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.GetLastFragmentRsp |  oneof response |
| 5 | activateNewFirmwareRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.ActivateNewFirmwareRsp |  oneof response |
| 6 | startTransRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.StartTransRsp |  oneof response |
| 7 | finishTransRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.FinishTransRsp |  oneof response |
| 8 | setTransModeRsp | .recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.SetTransModeRsp |  oneof response |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.StartTransRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | verifySec | int32 |  |
| 3 | installSec | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.FinishTransRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.SetTransModeRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.GetProtocolVersionRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | protocolVersion | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.GetTransCapacityRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | fragmentSize | int32 |  |
| 3 | roundFragmentNum | int32 |  |
| 4 | supportWifi | bool |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.GetLastFragmentRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | lastFragmentRound | int32 |  |
| 3 | lastFragmentIndex | int32 |  |
| 4 | lastFragmentCrc | int64 |  |
| 5 | fragmentRecvBitmap | bytes |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUCtrlRsp.ActivateNewFirmwareRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUDataReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | fragmentRound | int32 |  |
| 2 | fragmentIndex | int32 |  |
| 3 | fragmentData | bytes |  |
| 4 | needRsp | bool |  |

## recovered.mis.MipOtaProto.MipOta.FwDFUDataRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | fragmentRound | int32 |  |
| 3 | fragmentRecvBitmap | bytes |  |

## recovered.mis.MipProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipProto.MipPacket

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | id | uint32 |  |
| 2 | mipVer | uint32 |  |
| 3 | type | int32 |  |
| 14 | forwardFrom | bytes |  |
| 15 | forwardTo | bytes |  |
| 4 | auth | .recovered.mis.MipAuthProto.MipAuth |  oneof payload |
| 5 | ctrl | .recovered.mis.MipCtrlProto.MipCtrl |  oneof payload |
| 6 | spec | .recovered.mis.MipSpecProto.MipSpec |  oneof payload |
| 7 | ota | .recovered.mis.MipOtaProto.MipOta |  oneof payload |
| 8 | la | .recovered.mis.MipLaProto.MipLa |  oneof payload |
| 9 | routing | .recovered.mis.MipRoutingProto.MipRouting |  oneof payload |
| 10 | cm | .recovered.mis.MipCMProto.MipCM |  oneof payload |
| 11 | session | .recovered.mis.MipSessionProto.MipSession |  oneof payload |

## recovered.mis.MipRoutingProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipRoutingProto.MipRouting

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | routingTableInd | .recovered.mis.MipRoutingProto.MipRouting.RoutingTableInd |  oneof payload |
| 3 | routingTableCnf | .recovered.mis.MipRoutingProto.MipRouting.RoutingTableCnf |  oneof payload |
| 4 | deviceInfoInd | .recovered.mis.MipRoutingProto.MipRouting.DeviceInfoInd |  oneof payload |
| 5 | deviceInfoCnf | .recovered.mis.MipRoutingProto.MipRouting.DeviceInfoCnf |  oneof payload |
| 6 | notifyDeviceChange | .recovered.mis.MipRoutingProto.MipRouting.NotifyDeviceChange |  oneof payload |
| 7 | syncDdfInd | .recovered.mis.MipRoutingProto.MipRouting.SyncDdfInd |  oneof payload |
| 8 | syncDdfCnf | .recovered.mis.MipRoutingProto.MipRouting.SyncDdfCnf |  oneof payload |

## recovered.mis.MipRoutingProto.MipRouting.RoutingItem

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | model | string |  |
| 3 | distance | uint32 |  |
| 4 | gwDid | bytes |  |

## recovered.mis.MipRoutingProto.MipRouting.RoutingTable

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | routingItems | .recovered.mis.MipRoutingProto.MipRouting.RoutingItem | repeated |
| 3 | type | int32 |  |
| 4 | cloudExtendInfo | .recovered.mis.MipRoutingProto.MipRouting.CloudExtendInfo |  oneof payload |
| 5 | nearbyFieldExtendInfo | .recovered.mis.MipRoutingProto.MipRouting.NearbyFieldExtendInfo |  oneof payload |

## recovered.mis.MipRoutingProto.MipRouting.RoutingTableInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | routingTable | .recovered.mis.MipRoutingProto.MipRouting.RoutingTable |  |

## recovered.mis.MipRoutingProto.MipRouting.RoutingTableCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | status | int32 |  |

## recovered.mis.MipRoutingProto.MipRouting.DeviceInfoTable

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | deviceInfoItem | .recovered.mis.MipRoutingProto.MipRouting.DeviceInfoItem | repeated |

## recovered.mis.MipRoutingProto.MipRouting.SyncDdfInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | ddfMd5 | string |  |
| 3 | ddfFile | bytes |  |
| 4 | ddfUrn | string |  |

## recovered.mis.MipRoutingProto.MipRouting.SyncDdfCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | status | int32 |  |
| 2 | ddfMd5 | string |  |

## recovered.mis.MipRoutingProto.MipRouting.CloudExtendInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | uidMd5 | string |  |
| 2 | syncDdfInd | .recovered.mis.MipRoutingProto.MipRouting.SyncDdfInd | repeated |

## recovered.mis.MipRoutingProto.MipRouting.NearbyFieldExtendInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipRoutingProto.MipRouting.DeviceInfoItem

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | model | string |  |
| 3 | name | string |  |
| 4 | uid | string |  |
| 5 | vid | string |  |
| 6 | pid | string |  |
| 7 | fwVer | string |  |
| 8 | ddfVer | string |  |
| 9 | gwVer | string |  |
| 10 | accountName | string |  |
| 11 | urn | string |  |

## recovered.mis.MipRoutingProto.MipRouting.DeviceInfoInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceInfoTable | .recovered.mis.MipRoutingProto.MipRouting.DeviceInfoTable |  |

## recovered.mis.MipRoutingProto.MipRouting.DeviceInfoCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | status | int32 |  |

## recovered.mis.MipRoutingProto.MipRouting.NotifyDeviceChange

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceInfoItem | .recovered.mis.MipRoutingProto.MipRouting.DeviceInfoItem |  |
| 2 | notifyType | int32 |  |

## recovered.mis.MipSessionProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipSessionProto.MipSession

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | localSessionId | uint32 |  |
| 3 | remoteSessionId | uint32 |  |
| 4 | sessionCtrlMsg | .recovered.mis.MipSessionProto.MipSession.SessionCtrlMsg |  oneof info |
| 5 | sessionDataMsg | .recovered.mis.MipSessionProto.MipSession.SessionDataMsg |  oneof info |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 8 | sessionUpgradeData | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData |  |
| 2 | createSessionReq | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.CreateSessionReq |  oneof info |
| 3 | createSessionRsp | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.CreateSessionRsp |  oneof info |
| 4 | createSessionRspAck | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.CreateSessionRspAck |  oneof info |
| 5 | destroySession | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.DestroySession |  oneof info |
| 6 | sessionSyncInfo | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionSyncInfo |  oneof info |
| 7 | sessionAuthData | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionAuthData |  oneof info |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.CreateSessionReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | mediumType | uint32 |  |
| 2 | connectTimeout | uint32 |  |
| 3 | trustLevel | uint32 |  |
| 4 | serviceName | string |  |
| 5 | privateData | bytes |  |
| 6 | furtherConfirm | bool |  |
| 7 | firstSequence | uint64 |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.CreateSessionRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | message | string |  |
| 3 | privateData | bytes |  |
| 4 | firstSequence | uint64 |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.CreateSessionRspAck

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | message | string |  |
| 3 | privateData | bytes |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.DestroySession

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | code | int32 |  |
| 2 | message | string |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionSyncInfo

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | mediumType | uint32 |  |
| 2 | connectTimeout | uint32 |  |
| 3 | trustLevel | uint32 |  |
| 4 | serviceName | string |  |
| 5 | authCapacities | bytes |  |
| 6 | uidFeatureInfo | bytes |  |
| 7 | deviceKey | uint32 |  |
| 8 | encryptedAuthInfo | bytes |  |
| 9 | misidFeatureInfo | bytes |  |
| 10 | dkInfoFeatureInfo | bytes |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionAuthData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | data | bytes |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 2 | serverAvailable | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ServerAvailableFrame |  oneof frame |
| 3 | serverQuery | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ServerQueryFrame |  oneof frame |
| 4 | clientIntroduction | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ClientIntroductionFrame |  oneof frame |
| 5 | clientIntroductionAck | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ClientIntroductionAckFrame |  oneof frame |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectionLinkAddr

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | mediumType | uint32 |  |
| 2 | wlanLinkAddr | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectionLinkAddr.WlanLinkAddr |  oneof addr |
| 3 | hotspotLinkAddr | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectionLinkAddr.HotspotLinkAddr |  oneof addr |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectionLinkAddr.WlanLinkAddr

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | ip | string |  |
| 2 | port | uint32 |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectionLinkAddr.HotspotLinkAddr

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | ssid | string |  |
| 2 | pwd | string |  |
| 3 | bssid | bytes |  |
| 4 | wlanLinkAddr | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectionLinkAddr.WlanLinkAddr |  |
| 5 | frequencyMHz | int32 |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectMediumServerConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | mediumType | uint32 |  |
| 2 | linkAddrs | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectionLinkAddr | repeated |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectMediumClientConfig

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | mediumType | uint32 |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ServerQueryFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | clientConfig | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectMediumClientConfig |  |
| 2 | canBeServer | bool |  |
| 3 | canBeClient | bool |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ServerAvailableFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | serverConfig | .recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ConnectMediumServerConfig |  |
| 2 | canBeClient | bool |  |
| 3 | clientAccessToken | bytes |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ClientIntroductionFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceId | bytes |  |
| 2 | accessToken | bytes |  |
| 3 | needAck | bool |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrl.SessionUpgradeData.ClientIntroductionAckFrame

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | deviceId | bytes |  |

## recovered.mis.MipSessionProto.MipSession.SessionCtrlMsg

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | encrypt | bool |  |
| 2 | encryptedData | bytes |  |

## recovered.mis.MipSessionProto.MipSession.SessionData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | sequence | uint64 |  |
| 2 | payload | bytes |  |

## recovered.mis.MipSessionProto.MipSession.SessionDataMsg

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | payload | bytes |  |

## recovered.mis.MipSpecProto

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.MipSpecProto.MipSpec

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | type | int32 |  |
| 30 | from | string |  |
| 31 | to | string |  |
| 32 | controllerId | string |  |
| 2 | getPropertiesReq | .recovered.mis.MipSpecProto.MipSpec.GetPropertiesReq |  oneof payload |
| 3 | getPropertiesRsp | .recovered.mis.MipSpecProto.MipSpec.GetPropertiesRsp |  oneof payload |
| 4 | setPropertiesReq | .recovered.mis.MipSpecProto.MipSpec.SetPropertiesReq |  oneof payload |
| 5 | setPropertiesReqNoRsp | .recovered.mis.MipSpecProto.MipSpec.SetPropertiesReqNoRsp |  oneof payload |
| 6 | setPropertiesRsp | .recovered.mis.MipSpecProto.MipSpec.SetPropertiesRsp |  oneof payload |
| 7 | propertiesChangedInd | .recovered.mis.MipSpecProto.MipSpec.PropertiesChangedInd |  oneof payload |
| 8 | propertiesChangedIndNoCnf | .recovered.mis.MipSpecProto.MipSpec.PropertiesChangedIndNoCnf |  oneof payload |
| 9 | propertiesChangedCnf | .recovered.mis.MipSpecProto.MipSpec.PropertiesChangedCnf |  oneof payload |
| 10 | actionReq | .recovered.mis.MipSpecProto.MipSpec.ActionReq |  oneof payload |
| 11 | actionReqNoRsp | .recovered.mis.MipSpecProto.MipSpec.ActionReqNoRsp |  oneof payload |
| 12 | actionRsp | .recovered.mis.MipSpecProto.MipSpec.ActionRsp |  oneof payload |
| 13 | eventOccuredInd | .recovered.mis.MipSpecProto.MipSpec.EventOccuredInd |  oneof payload |
| 14 | eventOccuredIndNoCnf | .recovered.mis.MipSpecProto.MipSpec.EventOccuredIndNoCnf |  oneof payload |
| 15 | eventOccuredCnf | .recovered.mis.MipSpecProto.MipSpec.EventOccuredCnf |  oneof payload |
| 18 | setPropertyReportConfigReq | .recovered.mis.MipSpecProto.MipSpec.SetPropertyReportConfigReq |  oneof payload |
| 19 | setPropertyReportConfigRsp | .recovered.mis.MipSpecProto.MipSpec.SetPropertyReportConfigRsp |  oneof payload |
| 20 | subscribePropertiesReq | .recovered.mis.MipSpecProto.MipSpec.SubscribePropertiesReq |  oneof payload |
| 21 | subscribePropertiesRsp | .recovered.mis.MipSpecProto.MipSpec.SubscribePropertiesRsp |  oneof payload |
| 22 | unsubscribePropertiesReq | .recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertiesReq |  oneof payload |
| 23 | unsubscribePropertiesRsp | .recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertiesRsp |  oneof payload |
| 24 | subscribeEventsReq | .recovered.mis.MipSpecProto.MipSpec.SubscribeEventsReq |  oneof payload |
| 25 | subscribeEventsRsp | .recovered.mis.MipSpecProto.MipSpec.SubscribeEventsRsp |  oneof payload |
| 26 | unsubscribeEventsReq | .recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventsReq |  oneof payload |
| 27 | unsubscribeEventsRsp | .recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventsRsp |  oneof payload |
| 28 | ddfDiscoveryReq | .recovered.mis.MipSpecProto.MipSpec.DdfDiscoveryReq |  oneof payload |
| 29 | ddfDiscoveryRsp | .recovered.mis.MipSpecProto.MipSpec.DdfDiscoveryRsp |  oneof payload |

## recovered.mis.MipSpecProto.MipSpec.GetPropertiesReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | getPropertyReq | .recovered.mis.MipSpecProto.MipSpec.GetPropertyReq | repeated |

## recovered.mis.MipSpecProto.MipSpec.GetPropertyReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |

## recovered.mis.MipSpecProto.MipSpec.GetPropertiesRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | getPropertyRsp | .recovered.mis.MipSpecProto.MipSpec.GetPropertyRsp | repeated |

## recovered.mis.MipSpecProto.MipSpec.GetPropertyRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | code | int32 |  |
| 8 | intVal | int32 |  oneof value |
| 9 | longVal | int64 |  oneof value |
| 10 | floatVal | float |  oneof value |
| 11 | doubleVal | double |  oneof value |
| 12 | boolVal | bool |  oneof value |
| 13 | strVal | string |  oneof value |
| 14 | bytesVal | bytes |  oneof value |
| 15 | jsonVal | string |  oneof value |
| 16 | structVal | .recovered.mis.MipSpecProto.MipSpec.StructData |  oneof value |
| 17 | arrayVal | .recovered.mis.MipSpecProto.MipSpec.ArrayData |  oneof value |

## recovered.mis.MipSpecProto.MipSpec.SetPropertiesReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | setPropertyReq | .recovered.mis.MipSpecProto.MipSpec.SetPropertyReq | repeated |

## recovered.mis.MipSpecProto.MipSpec.SetPropertyReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 8 | intVal | int32 |  oneof value |
| 9 | longVal | int64 |  oneof value |
| 10 | floatVal | float |  oneof value |
| 11 | doubleVal | double |  oneof value |
| 12 | boolVal | bool |  oneof value |
| 13 | strVal | string |  oneof value |
| 14 | bytesVal | bytes |  oneof value |
| 15 | jsonVal | string |  oneof value |
| 16 | structVal | .recovered.mis.MipSpecProto.MipSpec.StructData |  oneof value |
| 17 | arrayVal | .recovered.mis.MipSpecProto.MipSpec.ArrayData |  oneof value |

## recovered.mis.MipSpecProto.MipSpec.SetPropertiesReqNoRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | setPropertyReqNoRsp | .recovered.mis.MipSpecProto.MipSpec.SetPropertyReq | repeated |

## recovered.mis.MipSpecProto.MipSpec.SetPropertiesRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | setPropertyRsp | .recovered.mis.MipSpecProto.MipSpec.SetPropertyRsp | repeated |

## recovered.mis.MipSpecProto.MipSpec.SetPropertyRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.PropertiesChangedInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | propertyChangedInd | .recovered.mis.MipSpecProto.MipSpec.PropertyChangedInd | repeated |

## recovered.mis.MipSpecProto.MipSpec.PropertyChangedInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 8 | intVal | int32 |  oneof value |
| 9 | longVal | int64 |  oneof value |
| 10 | floatVal | float |  oneof value |
| 11 | doubleVal | double |  oneof value |
| 12 | boolVal | bool |  oneof value |
| 13 | strVal | string |  oneof value |
| 14 | bytesVal | bytes |  oneof value |
| 15 | jsonVal | string |  oneof value |
| 16 | structVal | .recovered.mis.MipSpecProto.MipSpec.StructData |  oneof value |
| 17 | arrayVal | .recovered.mis.MipSpecProto.MipSpec.ArrayData |  oneof value |

## recovered.mis.MipSpecProto.MipSpec.PropertiesChangedIndNoCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | propertyChangedIndNoCnf | .recovered.mis.MipSpecProto.MipSpec.PropertyChangedInd | repeated |

## recovered.mis.MipSpecProto.MipSpec.PropertiesChangedCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | propertyChangedCnf | .recovered.mis.MipSpecProto.MipSpec.PropertyChangedCnf | repeated |

## recovered.mis.MipSpecProto.MipSpec.PropertyChangedCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.ActionReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | aiid | uint32 |  |
| 5 | in | .recovered.mis.MipSpecProto.MipSpec.Arguments |  |

## recovered.mis.MipSpecProto.MipSpec.ActionReqNoRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | aiid | uint32 |  |
| 5 | in | .recovered.mis.MipSpecProto.MipSpec.Arguments |  |

## recovered.mis.MipSpecProto.MipSpec.ActionRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | aiid | uint32 |  |
| 5 | code | int32 |  |
| 6 | out | .recovered.mis.MipSpecProto.MipSpec.Arguments |  |

## recovered.mis.MipSpecProto.MipSpec.EventOccuredInd

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | eiid | uint32 |  |
| 5 | args | .recovered.mis.MipSpecProto.MipSpec.Arguments |  |

## recovered.mis.MipSpecProto.MipSpec.EventOccuredIndNoCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | eiid | uint32 |  |
| 5 | args | .recovered.mis.MipSpecProto.MipSpec.Arguments |  |

## recovered.mis.MipSpecProto.MipSpec.EventOccuredCnf

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | eiid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.DdfDiscoveryReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | md5 | string |  |

## recovered.mis.MipSpecProto.MipSpec.DdfDiscoveryRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | ddfMd5 | string |  |
| 3 | ddfFile | bytes |  |
| 4 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.SetPropertyReportConfigReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | minimumReportInterval | int32 |  |
| 6 | maximumReportInterval | int32 |  |
| 8 | intVal | int32 |  oneof reportableChange |
| 9 | longVal | int64 |  oneof reportableChange |
| 10 | floatVal | float |  oneof reportableChange |
| 11 | doubleVal | double |  oneof reportableChange |
| 12 | boolVal | bool |  oneof reportableChange |
| 13 | strVal | string |  oneof reportableChange |
| 14 | bytesVal | bytes |  oneof reportableChange |
| 15 | jsonVal | string |  oneof reportableChange |
| 16 | structVal | .recovered.mis.MipSpecProto.MipSpec.StructData |  oneof reportableChange |
| 17 | arrayVal | .recovered.mis.MipSpecProto.MipSpec.ArrayData |  oneof reportableChange |

## recovered.mis.MipSpecProto.MipSpec.SetPropertyReportConfigRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.GetPropertyReportConfigReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |

## recovered.mis.MipSpecProto.MipSpec.GetPropertyReportConfigRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | code | int32 |  |
| 6 | minimumReportInterval | int32 |  |
| 7 | maximumReportInterval | int32 |  |
| 8 | intVal | int32 |  oneof reportableChange |
| 9 | longVal | int64 |  oneof reportableChange |
| 10 | floatVal | float |  oneof reportableChange |
| 11 | doubleVal | double |  oneof reportableChange |
| 12 | boolVal | bool |  oneof reportableChange |
| 13 | strVal | string |  oneof reportableChange |
| 14 | bytesVal | bytes |  oneof reportableChange |
| 15 | jsonVal | string |  oneof reportableChange |
| 16 | structVal | .recovered.mis.MipSpecProto.MipSpec.StructData |  oneof reportableChange |
| 17 | arrayVal | .recovered.mis.MipSpecProto.MipSpec.ArrayData |  oneof reportableChange |

## recovered.mis.MipSpecProto.MipSpec.Arguments

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | args | .recovered.mis.MipSpecProto.MipSpec.Argument | repeated |

## recovered.mis.MipSpecProto.MipSpec.Argument

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | key | string |  |
| 8 | intVal | int32 |  oneof value |
| 9 | longVal | int64 |  oneof value |
| 10 | floatVal | float |  oneof value |
| 11 | doubleVal | double |  oneof value |
| 12 | boolVal | bool |  oneof value |
| 13 | strVal | string |  oneof value |
| 14 | bytesVal | bytes |  oneof value |
| 15 | jsonVal | string |  oneof value |
| 16 | structVal | .recovered.mis.MipSpecProto.MipSpec.StructData |  oneof value |
| 17 | arrayVal | .recovered.mis.MipSpecProto.MipSpec.ArrayData |  oneof value |

## recovered.mis.MipSpecProto.MipSpec.Variant

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | intVal | int32 |  oneof value |
| 2 | longVal | int64 |  oneof value |
| 3 | floatVal | float |  oneof value |
| 4 | doubleVal | double |  oneof value |
| 5 | boolVal | bool |  oneof value |
| 6 | strVal | string |  oneof value |
| 7 | bytesVal | bytes |  oneof value |
| 8 | jsonVal | string |  oneof value |
| 9 | structVal | .recovered.mis.MipSpecProto.MipSpec.StructData |  oneof value |
| 10 | arrayVal | .recovered.mis.MipSpecProto.MipSpec.ArrayData |  oneof value |

## recovered.mis.MipSpecProto.MipSpec.ArrayData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | items | .recovered.mis.MipSpecProto.MipSpec.Variant | repeated |

## recovered.mis.MipSpecProto.MipSpec.PairData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | key | string |  |
| 2 | val | .recovered.mis.MipSpecProto.MipSpec.Variant |  |

## recovered.mis.MipSpecProto.MipSpec.StructData

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | members | .recovered.mis.MipSpecProto.MipSpec.PairData | repeated |

## recovered.mis.MipSpecProto.MipSpec.SubscribePropertiesReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | subscribePropertiesReq | .recovered.mis.MipSpecProto.MipSpec.SubscribePropertyReq | repeated |

## recovered.mis.MipSpecProto.MipSpec.SubscribePropertyReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |

## recovered.mis.MipSpecProto.MipSpec.SubscribePropertiesRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | subscribePropertiesRsp | .recovered.mis.MipSpecProto.MipSpec.SubscribePropertyRsp | repeated |

## recovered.mis.MipSpecProto.MipSpec.SubscribePropertyRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertiesReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | unsubscribePropertiesReq | .recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertyReq | repeated |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertyReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertiesRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | unsubscribePropertiesRsp | .recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertyRsp | repeated |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribePropertyRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | piid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.SubscribeEventsReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | subscribeEventsReq | .recovered.mis.MipSpecProto.MipSpec.SubscribeEventReq | repeated |

## recovered.mis.MipSpecProto.MipSpec.SubscribeEventReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | eiid | uint32 |  |

## recovered.mis.MipSpecProto.MipSpec.SubscribeEventsRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | subscribeEventsRsp | .recovered.mis.MipSpecProto.MipSpec.SubscribeEventRsp | repeated |

## recovered.mis.MipSpecProto.MipSpec.SubscribeEventRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | eiid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventsReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | unsubscribeEventsReq | .recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventReq | repeated |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventReq

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | eiid | uint32 |  |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventsRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | unsubscribeEventsRsp | .recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventRsp | repeated |

## recovered.mis.MipSpecProto.MipSpec.UnSubscribeEventRsp

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | did | bytes |  |
| 2 | miid | uint32 |  |
| 3 | siid | uint32 |  |
| 4 | eiid | uint32 |  |
| 5 | code | int32 |  |

## recovered.mis.Mqtt

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |

## recovered.mis.Mqtt.MobileAppMessage

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | ts | int64 |  |
| 2 | id | string |  |
| 3 | carId | string |  |
| 4 | packageName | string |  |
| 5 | action | string |  |
| 6 | data | bytes |  |

## recovered.mis.Mqtt.MqttAck

| 标签 | 字段 | 类型 | 约束 |
| --- | --- | --- | --- |
| 1 | messageId | string |  |

## com.xiaomi.mis.device.MisDataTypeEnum

| 数值 | 枚举 |
| --- | --- |
| 0 | START |
| 1 | MEDIA_IMAGE_BITMAP_BY_ID |
| 2 | CAR_MODEL_IMAGE_BITMAP_BY_TYPE |
| 255 | END |

## com.xiaomi.mis.device.ChannelType

| 数值 | 枚举 |
| --- | --- |
| 0 | CHANNEL_TYPE_UNKNOWN |
| 1 | CHANNEL_TYPE_NETTY |

## com.xiaomi.mis.device.ChannelStatus

| 数值 | 枚举 |
| --- | --- |
| 0 | CHANNEL_STATUS_UNKNOWN |
| 1 | CHANNEL_STATUS_CONNECTED |
| 2 | CHANNEL_STATUS_DISCONNECTED |

## com.xiaomi.mis.JoinApFrame.FrameType

| 数值 | 枚举 |
| --- | --- |
| 0 | UNKNOWN_FRAME_TYPE |
| 1 | REQUEST |
| 2 | HAND_SHAKE |
| 3 | RESPONSE |
| 4 | RESPONSE_ACK |

## com.xiaomi.mis.HandShakeFrame.MessageType

| 数值 | 枚举 |
| --- | --- |
| 0 | PAIR |
| 1 | AUTH_REQ |
| 2 | AUTH_RSP |
| 3 | AUTH_FAILED |

## com.xiaomi.mis.proxy_device.ProxyCmd.Type

| 数值 | 枚举 |
| --- | --- |
| 0 | START |
| 1 | AUTH |
| 2 | HEART_BEAT |
| 3 | PUBLISH_SPEC |
| 4 | PUBLISH_SPEC_RSP |
| 5 | REPORT_SPEC |
| 6 | SUB_DEV |
| 7 | SUB_DEV_RSP |
| 8 | UNSUB_DEV |
| 9 | UNSUB_DEV_RSP |
| 10 | NOTIFY_DEVICE_CHANGED |
| 11 | GET_MIS_DATA_REQ |
| 12 | GET_MIS_DATA_RSP |
| 13 | MIP_DEVICE_INFO |
| 14 | MIP_PACKET_BYTES |
| 15 | INTERNAL_DATA |
| 16 | SYNC_DDF_REQ |
| 17 | SYNC_DDF_RSP |
| 255 | END |

## com.xiaomi.mis.proxy_device.Status

| 数值 | 枚举 |
| --- | --- |
| 0 | SUCCESS |
| 1 | FAIL |

## com.xiaomi.mis.proxy_device.RoleType

| 数值 | 枚举 |
| --- | --- |
| 0 | UNKNOWN |
| 1 | CONTROLLER |
| 2 | CONTROLLEE |

## com.xiaomi.mis.proxy_device.MisDataTypeEnum

| 数值 | 枚举 |
| --- | --- |
| 0 | START |
| 1 | MEDIA_IMAGE_BITMAP_BY_ID |
| 2 | CAR_MODEL_IMAGE_BITMAP_BY_TYPE |
| 255 | END |

## com.xiaomi.mis.proxy_device.InternalType

| 数值 | 枚举 |
| --- | --- |
| 0 | INTERNAL_TYPE_UNKNOWN |
| 1 | INTERNAL_TYPE_MIP |

## com.xiaomi.mis.cast.common.proto.PlaybackCommandType

| 数值 | 枚举 |
| --- | --- |
| 0 | UNKNOWN |
| 1 | PREPARE |
| 2 | START |
| 3 | PAUSE |
| 4 | RESUME |
| 5 | SEEK |
| 6 | SEEK_CONFIRM |
| 7 | STOP |
| 8 | BUFFER_STATUS |
| 9 | CONTROL_REQUEST |
| 10 | LOOPING |
| 11 | MEDIA_INFO |
| 12 | RENDER_PROGRESS |

## com.xiaomi.mis.cast.common.proto.ControlAction

| 数值 | 枚举 |
| --- | --- |
| 0 | ACTION_UNKNOWN |
| 1 | ACTION_START |
| 2 | ACTION_PAUSE |
| 3 | ACTION_RESUME |
| 4 | ACTION_STOP |
| 5 | ACTION_SEEK |

## audiocodec.AudioCodec

| 数值 | 枚举 |
| --- | --- |
| 0 | AUDIO_CODEC_UNKNOWN |
| 1 | AAC |
| 2 | OPUS |
| 3 | MP3 |
| 4 | VORBIS |
| 5 | FLAC |
| 6 | PCM |
| 7 | AC3 |
| 8 | EAC3 |
| 9 | DTS |

## audiocodec.SampleRate

| 数值 | 枚举 |
| --- | --- |
| 0 | SAMPLE_RATE_UNKNOWN |
| 8000 | SR_8000 |
| 11025 | SR_11025 |
| 12000 | SR_12000 |
| 16000 | SR_16000 |
| 22050 | SR_22050 |
| 24000 | SR_24000 |
| 32000 | SR_32000 |
| 44100 | SR_44100 |
| 48000 | SR_48000 |
| 64000 | SR_64000 |
| 88200 | SR_88200 |
| 96000 | SR_96000 |
| 176400 | SR_176400 |
| 192000 | SR_192000 |

## audiocodec.ChannelConfig

| 数值 | 枚举 |
| --- | --- |
| 0 | CHANNEL_UNKNOWN |
| 1 | MONO |
| 2 | STEREO |
| 3 | CH_2_1 |
| 4 | SURROUND_3_0 |
| 5 | SURROUND_3_1 |
| 6 | SURROUND_4_0 |
| 7 | SURROUND_4_1 |
| 8 | SURROUND_5_0 |
| 9 | SURROUND_5_1 |
| 10 | SURROUND_6_0 |
| 11 | SURROUND_6_1 |
| 12 | SURROUND_7_0 |
| 13 | SURROUND_7_1 |

## audiocodec.SampleFormat

| 数值 | 枚举 |
| --- | --- |
| 0 | SAMPLE_FORMAT_UNKNOWN |
| 1 | U8 |
| 2 | S16 |
| 3 | S24 |
| 4 | S32 |
| 5 | FLOAT |
| 6 | DOUBLE |
| 7 | U8P |
| 8 | S16P |
| 9 | S32P |
| 10 | FLOATP |

## audiocodec.AacProfile

| 数值 | 枚举 |
| --- | --- |
| 0 | AAC_PROFILE_UNKNOWN |
| 1 | AAC_LC |
| 2 | AAC_HE |
| 3 | AAC_HE_V2 |
| 4 | AAC_LD |
| 5 | AAC_ELD |

## audiocodec.OpusApplication

| 数值 | 枚举 |
| --- | --- |
| 0 | OPUS_APPLICATION_UNKNOWN |
| 1 | OPUS_APPLICATION_VOIP |
| 2 | OPUS_APPLICATION_AUDIO |
| 3 | OPUS_APPLICATION_RESTRICTED_LOWDELAY |

## audiocodec.AudioQualityPreset

| 数值 | 枚举 |
| --- | --- |
| 0 | AUDIO_QUALITY_UNKNOWN |
| 1 | AUDIO_VERY_LOW |
| 2 | AUDIO_LOW |
| 3 | AUDIO_MEDIUM |
| 4 | AUDIO_HIGH |
| 5 | AUDIO_VERY_HIGH |

## control.ControlPacket.Type

| 数值 | 枚举 |
| --- | --- |
| 0 | TYPE_UNKNOWN |
| 1 | TYPE_HEARTBEAT |
| 2 | TYPE_HEARTBEAT_RESP |
| 3 | TYPE_CLIENT_LEAVE |
| 4 | TYPE_HANDSHAKE |
| 5 | TYPE_HANDSHAKE_RESP |
| 6 | TYPE_DISCONNECT |
| 127 | TYPE_EXTENDED |

## internal.InternalCommand.Type

| 数值 | 枚举 |
| --- | --- |
| 0 | UNKNOWN |
| 1 | REQUEST_IDR |

## playback.PlaybackState

| 数值 | 枚举 |
| --- | --- |
| 0 | UNKNOWN |
| 1 | IDLE |
| 2 | BUFFERING |
| 3 | READY |
| 4 | PLAYING |
| 5 | PAUSED |
| 6 | STOPPED |
| 7 | COMPLETED |
| 8 | ERROR |

## stream.StreamType

| 数值 | 枚举 |
| --- | --- |
| 0 | STREAM_TYPE_UNKNOWN |
| 1 | STREAM_TYPE_VIDEO |
| 2 | STREAM_TYPE_AUDIO |
| 3 | STREAM_TYPE_SUBTITLE |

## videocodec.VideoCodec

| 数值 | 枚举 |
| --- | --- |
| 0 | VIDEO_CODEC_UNKNOWN |
| 1 | H264 |
| 2 | H265 |
| 3 | VP8 |
| 4 | VP9 |
| 5 | AV1 |
| 6 | MPEG4 |

## videocodec.VideoProfile

| 数值 | 枚举 |
| --- | --- |
| 0 | PROFILE_UNKNOWN |
| 1 | PROFILE_BASELINE |
| 2 | PROFILE_MAIN |
| 3 | PROFILE_HIGH |
| 4 | PROFILE_CONSTRAINED_BASELINE |
| 5 | PROFILE_CONSTRAINED_HIGH |
| 6 | PROFILE_MAIN10 |
| 7 | PROFILE_MAIN_STILL_PICTURE |

## videocodec.VideoLevel

| 数值 | 枚举 |
| --- | --- |
| 0 | LEVEL_UNKNOWN |
| 1 | H264_1 |
| 2 | H264_1B |
| 3 | H264_1_1 |
| 4 | H264_1_2 |
| 5 | H264_1_3 |
| 6 | H264_2 |
| 7 | H264_2_1 |
| 8 | H264_2_2 |
| 9 | H264_3 |
| 10 | H264_3_1 |
| 11 | H264_3_2 |
| 12 | H264_4 |
| 13 | H264_4_1 |
| 14 | H264_4_2 |
| 15 | H264_5 |
| 16 | H264_5_1 |
| 17 | H264_5_2 |
| 50 | H265_1 |
| 51 | H265_2 |
| 52 | H265_2_1 |
| 53 | H265_3 |
| 54 | H265_3_1 |
| 55 | H265_4 |
| 56 | H265_4_1 |
| 57 | H265_5 |
| 58 | H265_5_1 |
| 59 | H265_5_2 |
| 60 | H265_6 |
| 61 | H265_6_1 |
| 62 | H265_6_2 |

## videocodec.BitrateMode

| 数值 | 枚举 |
| --- | --- |
| 0 | BITRATE_MODE_UNKNOWN |
| 1 | CBR |
| 2 | VBR |
| 3 | CQ |

## videocodec.VideoQualityPreset

| 数值 | 枚举 |
| --- | --- |
| 0 | QUALITY_UNKNOWN |
| 1 | VERY_LOW |
| 2 | LOW |
| 3 | MEDIUM |
| 4 | HIGH |
| 5 | VERY_HIGH |
| 6 | ULTRA |
