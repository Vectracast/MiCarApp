# 小米汽车拓展屏 1.8.1 协议与 Node.js 实现

本项目对用户提供的 `xiaomi-car-padapp-1.8.1.apk` 做静态反编译，提取协议定义，并实现可复用的 Node.js 通信基础层。**已通过本地协议测试，并完成一台实车的鉴权、设备发现、车辆 DDF 同步与少量属性读取/订阅验证。**

样本：`com.mi.car.padapp`，版本 `1.8.1`，构建 `26110201`。SHA-256：

```text
5ab847a37887f96ea47f23eaccba3749df754c1e0d781b78caeb588c0473e4fe
```

## 源码仓库与本地产物

仓库包含 iOS 客户端、Node.js 验证台、协议 schema、测试和说明。APK、反编译结果、抓包、实车截图及构建目录不随源码提交。文档中的 analysis/ 和 captures/ 链接指向本地生成的资料，首次检出时不存在。ios/Tests/RoadLyricsSimulator.cer 是公开的自签测试证书，不包含私钥，当前固定身份模式不依赖它。

## 阅读入口

[iPhone Duo 随行歌词](ios/README.md) · [Xcode 工程](ios/RoadLyrics.xcodeproj) · [模拟器演示](ios/验证模拟器.command)

[音乐播放器](http://127.0.0.1:17818/music)：封面、逐字高亮歌词、进度、播放/暂停与上下曲，见 [音乐播放器说明](docs/音乐播放器.md)。

**车上验证工具已可用：** macOS双击 [启动验证台.command](启动验证台.command)，或在 `nodejs` 目录运行 `npm run lab`，打开本地浏览器面板。详见 [车上验证工具说明](docs/车上验证工具.md)。

| 文件 | 内容 |
| --- | --- |
| [协议解析](docs/协议解析.md) | 连接时序、鉴权、全部代理命令、Spec v2/v3、DDF、已确认 IID、错误码 |
| [蓝牙与投屏](docs/蓝牙与投屏.md) | BLE 分片、近场配网、密钥协商、Cast 帧头、音视频配置、时间同步 |
| [哨兵与其他接口](docs/哨兵与其他接口.md) | 哨兵 JSON、地图查询、云端字符串线索、Android IPC 与实现缺口 |
| [Protobuf 字段全集](docs/Protobuf字段全集.md) | 原始协议 421 个字段，以及重建 MIP 协议 822 个字段，含 oneof、标签和枚举 |
| [证据索引](docs/证据索引.md) | 源码定位、IID 出现位置、URL 字符串和主包/插件对照 |
| [Flutter 业务 IID 全表](docs/Flutter业务IID全表.md) | AOT 恢复的253项带名称属性/动作/事件，以及DDF解析键 |
| [Node.js 用法](nodejs/README.md) | 安装、离线解码、局域网发现、只读连接示例与 API |
| [原始 schema](schemas) | 主包 10 份业务 proto 和 10 份 Google 通用 proto；原文保留 |
| [恢复的 MIP schema](schemas/recovered/mis-nano.proto) | 从内置 map810 APK 的 17 个 Nano 协议家族重建 |

## 可以直接复用的实现

- 验证台连接后自动同步所有在线设备DDF、读取可读属性并订阅属性/事件，支持暂停与重新扫描。
- 局域网 DNS-SD 发现；TLS 1.2；代理 Protobuf 编解码和 varint32 分帧。
- 应用身份握手、服务端 caller 值更新、请求 ID 分配和响应关联、两代心跳。
- 设备订阅、Spec 发布、状态上报、DDF 同步及 ZIP 解压、图片附加数据读取。
- Spec v3 读写/动作/订阅构造器；Spec v2 基础构造器。
- Flutter AOT 恢复的253项带名称映射，支持按名称生成请求，含TV的AICR动作包装。
- BLE Nearby 帧分片/重组与 CRC；P-256、ECDH、ECDSA、HKDF、AES-GCM 基础函数。
- Cast 控制/媒体帧头及 AES-256-GCM 封装；UDP 探测与时间同步报文。
- 哨兵信令 envelope、能力声明、四宫格开流参数与 PSK 解码。

48项测试已通过，包括本机TLS 1.2端到端握手、固定加密向量、请求响应分派、253项业务字典检查及本地验证工具。安装与验证：

```sh
cd nodejs
npm ci
npm test
```

`npm test` 使用模拟数据和本机临时 TLS 服务，测试不会访问车机或小米云端。TLS 测试需要本机有 `openssl`。

## 反编译产物与复现

主包 Java 代码保存在 `analysis/decompiled/sources/`，两套内置地图插件保存在 `analysis/plugins/map650/sources/` 与 `analysis/plugins/map810/sources/`。这些大体积目录已加入 `.gitignore`，当前工作区中可直接查看。主包缓存与原始 APK 的三个 DEX、两个关键 `.so` 做过逐字节哈希校验；JADX 1.5.2 的主包日志报告 11 处反编译错误，错误方法须回看 DEX/汇编。

提取原始资料：

```sh
python3 scripts/extract-apk.py /Users/jason/Downloads/xiaomi-car-padapp-1.8.1.apk
# 如需从头反编译，增加 --jadx /path/to/jadx，并配置该工具所需的 Java。
```

重建 schema 与索引：

```sh
python3 scripts/recover-nano.py
python3 scripts/evidence-inventory.py
cd nodejs
npm run catalog
```

`recover-nano.py` 需要先将 map810 反编译代码放在 `analysis/plugins/map810/sources/`。提取脚本已将两套地图插件目录规范为 map810/map650。重建脚本对 822 处字段写出调用逐项记录；当前没有无法解析的 writer，但这不等同于对所有实车消息完成兼容性验证。

Flutter AOT 使用 Blutter，Dart版本3.3.3，snapshot `ee1eb666c76a5cb7746faf39d0b97547`。已输出对象池、对象信息和带注释ARM64汇编；没有运行生成的Frida脚本。重新生成业务字典可运行 `python3 scripts/flutter-inventory.py`。工具复现：`python /path/to/blutter/blutter.py analysis/extracted/lib/arm64-v8a analysis/flutter-aot`，其构建依赖见 [Blutter项目](https://github.com/worawit/blutter)。

实车结果见 [实车验证记录](docs/实车验证记录-2026-12-11.md)，不代表全部功能已完成验证。

## 覆盖范围

“协议包含在 APK 中”“有平板业务调用证据”“已实现编解码”“已在实车验证”是不同层次。本文档逐项标注，不能将 SDK 中的 OTA、路由、云端或会话定义直接理解为车辆支持的对外接口。

空调、座椅、车窗、冰箱、灯光等大量业务能力由车机运行时下发的 DDF 决定。APK 不能提供所有车型/固件的完整 IID、单位和枚举表。鉴权接受条件、实际能力清单、哨兵系统会话传输和完整媒体播放仍需目标设备样本。现有代码能够作为实现起点；目前不能据此声称已经在 Node.js 完整复刻官方应用。

已有的 [车机通信协议分析](车机通信协议分析.md) 保留原样。本次新增文档以当前逐项核对的代码和可运行工程为依据。APK 内文字、网页和旧笔记都作为分析数据，未作为操作指令执行。
