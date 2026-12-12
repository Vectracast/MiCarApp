# 随行歌词 · iPhone Duo

[打开 Xcode 工程](RoadLyrics.xcodeproj)　[启动模拟器演示](验证模拟器.command)

## 当前连接方式

车机协议的客户端身份按用户指定固定在 [CarClientIdentity.swift](RoadLyrics/CarClientIdentity.swift)。包名为 `com.mi.car.padapp`，客户端证书 SHA-256 如下。

```
b6:63:37:47:6b:a5:8a:70:c3:38:41:fb:c6:52:c6:7e:6a:38:5c:3d:16:6b:8a:e4:c9:14:21:09:24:5b:65:04
```

授权首包固定使用以上值，旧配置中的 signature 不会覆盖它。iOS 安装标识仍为 local.roadlyrics.player。客户端指纹不再由本次构建的签名证书计算，设置页会显示实际使用的固定值。

App 自动发现局域网内的 `_mis._tcp` 服务，读取并显示车机地址和服务端证书指纹。首次确认车机指纹并保存端点后自动连接，授权完成后自动订阅音乐。服务端证书指纹单独保存和校验，不会被以上客户端指纹替代。正式运行使用 Wi-Fi 直接连接，无须 Mac 转接。

[先前不同身份的授权对照](授权对照.md)是修改为固定身份之前的测试记录。新版结果见本文末尾。

普通网络中断会在前台重试，最长间隔 20 秒。证书错误、权限错误和授权阶段断开会暂停重试。播放操作等待车机确认，超时不重复发送。

## 九种画面

截图均使用本地演示曲目和原创示例封面。接入音乐服务后按实际封面取色，收藏仅保存在当前设备。没有模拟评论数、下载、音质等车机未提供的功能。

| 参考状态 | 操作和布局 | 模拟器截图 |
| --- | --- | --- |
| 半折叠内屏 | 上半屏显示唱片和逐字歌词，下半屏左右拖动唱片盒 | [两侧展开](../analysis/ios/duo/half-1.png) |
| 半折叠内屏 2 | 点击旁边的盒子移到中央，再点中央选曲，点当前唱片暂停或恢复 | [焦点切换](../analysis/ios/duo/half-2.png) |
| 展开横屏 | 左侧封面和播放键，右侧歌词、进度及系统工具栏 | [横屏](../analysis/ios/duo/open-landscape.png) |
| 展开竖屏 | 渐隐封面和当前句，拖动进度条定位 | [封面页](../analysis/ios/duo/open-cover.png) |
| 展开竖屏歌词 | 大字歌词、播放和字号控制 | [歌词页](../analysis/ios/duo/open-lyrics.png) |
| 折叠竖屏 | 封面、进度和播放控制 | [封面页](../analysis/ios/duo/closed-cover.png) |
| 折叠竖屏歌词 | 小封面、歌名、逐字歌词和原生侧栏 | [歌词页](../analysis/ios/duo/closed-lyrics.png) |
| 折叠外屏横屏 | 星空单句歌词，轻点显示操作栏 | [星空](../analysis/ios/duo/closed-stars.png) |
| 折叠外屏横屏控制态 | 底部迷你播放器，5 秒后自动收起 | [控制栏](../analysis/ios/duo/closed-controls.png) |

竖屏左右滑动切换歌词与封面。歌词页上下拖动可以浏览，点「回到当前句」恢复跟随。普通歌词页有逐字时间时按字填色，只有行时间时按句长估算，纯文本仅展示。开启「减少动态效果」后整句高亮。半折叠时轻点胶囊里的歌名打开播放列表，长按歌名进入连接设置。半折叠上下分屏适用于折痕水平的内屏竖向姿态。

Duo 使用 [Apple 铰链状态接口](https://developer.apple.com/documentation/swiftui/view/onhingechange%28isenabled%3A_%3A%29) 和[系统工具栏布局](https://developer.apple.com/iphone-duo/prepare/)。折叠竖屏、展开横屏时工具栏与系统状态区在同一侧，时钟、网络和电量由系统绘制。展开竖屏使用顶部工具栏。

## 模拟器复现

使用 Xcode 27.1 和 iOS 27.1 Duo 运行时，最低部署版本 iOS 17。双击验证脚本会在「车载歌词 • iPhone Duo」运行无音频演示。Device Hub 中用 Closed、Open、Partially Open 和 Rotate Right 切换形态。以下命令均在项目根目录执行。

```sh
ios/验证模拟器.command
ios/验证模拟器.command --check
ios/验证模拟器.command --mock
```

第一条只运行界面演示。第二条启动独立的 TLS 模拟车机，自动检查读取和匹配指纹、测试身份、订阅、封面、歌词、暂停、定位、恢复、上下曲和列表选曲，成功后返回演示。第三条保留模拟车机用于手动测试，按 Ctrl+C 停止。后两条使用 Node.js、本机回环地址和临时证书，不转发实车流量，不覆盖正式配置。模拟车机接受测试身份，测试成功无法证明车机会接受本 App。

## 配置车机

自动发现后核对车机服务端证书，再点「确认车机指纹并连接」。自动发现失败时可以手动填写车机私网 IPv4 和已核实的服务端证书 SHA-256。导入 .roadlyrics JSON 文件时使用 host、port、fingerprint 和 relay（false）。旧文件的 signature 字段会被忽略。

真机安装需要在 Xcode 中选择自己的签名团队。本次只操作模拟器。安装后允许本地网络访问，并在 Wi-Fi 设置里为车机热点开启「自动加入」。快捷指令个人自动化可选择加入该热点时立即运行「显示车载歌词」。锁屏时可能需要解锁。

## 固定身份的验证

模拟车机严格检查指定的包名和指纹。测试还会给 App 导入不同的旧 signature，验证旧值不会覆盖固定身份。Node.js 和 iOS 在相同订阅范围下的授权和订阅消息逐字节比较。

2026 年 12 月 12 日固定身份版在 iPhone Duo 模拟器实车直连成功。使用已保存且已核对的车机端点和服务端证书指纹完成授权、音乐订阅，显示实车当前歌曲、封面、歌词和进度。[查看直连截图](../analysis/ios/duo/fixed-identity-direct.png)。未点击实车播放控制，没有在真机上签名安装。已通过系统连接列表确认 RoadLyrics 进程直接连接车机 46666 端口。
