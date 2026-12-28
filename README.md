# XM 个人分流规则

这些配置提供分组、分流和 DNS，不含节点或订阅地址。先在客户端添加花云订阅，再选对应的规则配置。极速云救急时直接用它的订阅默认配置，本仓不另提供规则方案。

| 使用场景 | 推荐配置 | 配置链接 |
| --- | --- | --- |
| Mac · Clash.app + 系统 Tailscale | `clash-HY-Mac.yaml` | https://raw.githubusercontent.com/symonxu/clash-rules/main/clash-HY-Mac.yaml |
| iPhone / iPad · Clash.app + 内置 Tailscale | `clash-HY-IOS.yaml` | https://raw.githubusercontent.com/symonxu/clash-rules/main/clash-HY-IOS.yaml |
| 小火箭（Shadowrocket）· Wi‑Fi / 蜂窝通用 | `shadowrocket-HY-IOS.conf` | https://raw.githubusercontent.com/symonxu/clash-rules/main/shadowrocket-HY-IOS.conf |

这些是规则配置链接，不是节点订阅。旧配置不会自动切换到新地址；请用上表重新导入，确认可用后再停用旧配置。`XM-Clash-HY.yaml` 是维护基准，不在这三份导入配置中。

## Clash.app：导入和组合

1. 在「配置 → 添加配置 → 配置链接」添加花云订阅。如果打不开 GitHub，先选中花云订阅、开启「规则」模式并连接。
2. 用同样方式添加表中对应的规则配置。如有「同时登记它的规则」，保持开启。规则配置没有节点，不要单独启用。
3. 组合时以花云订阅为节点来源，选对应的规则方案。选中组合后的配置，使用「规则」模式连接。
4. 在「代理」确认分组有可用选项，在「连接」查看实际命中的规则和出站。需要立即获取更新时，在规则库点「刷新规则」。

**Mac**：`clash-HY-Mac` 不内置 Tailscale，继续用系统 Tailscale App；不要同时开启其他代理软件的 TUN。

**iPhone / iPad**：iOS 只有一个 VPN 槽。用 `clash-HY-IOS` 时，在「我的节点」添加 Tailscale 类型的 `TS-iPhone`，将 auth key 仅填在 App 内，打开 `udp`、留空 `exit-node`；组合时同时勾选花云订阅与「我的节点」。首次连接后访问一次 Mac 的 Tailnet 地址（如 `100.x`）触发节点加入。此版保留 HTTP/3，与 HY/Hako 的 QUIC 拦截不同。

> 已知限制：OpenBot Mobile Connect 的「专用网络」不识别 Clash / 小火箭在手机上的内置 Tailscale（`nightly-labs/openbot#10433`）。遇到一直「连接中」，在 Mac 上把 Mobile Connect 切回「Through OpenBot」。Safari、SSH 等 Tailnet 访问不受此限制。

## 小火箭：导入并启用

1. 在主界面通过 `+` 添加花云订阅并更新节点。
2. 在「配置 → +」粘贴表中配置链接，下载后在「远程文件」选择「使用配置」。
3. 如需 Tailnet，在「设置 → Tailscale」启用内置模块，密钥仅填在 App 内，出口节点留空；不要同时启用系统 Tailscale App。
4. 全局路由选「配置」并连接。Wi‑Fi 与蜂窝共用同一份配置，不需要切换。

## 常用分流操作

- **Google、AI、Notion、OpenBot**：在 `XM-AI工具` 手动选线路；Google 连不上时可切美国节点。`XM-日常上网` 使用相同的节点候选，AnkiWeb 也走这组。
- **国区 / 美区 App Store**：`XM-AppStore` 默认直连；需要美区时手动选美国节点。客户端可能记住选择，切回国区时记得改回 `DIRECT`。
- **Apple TV**：走 `XM-Apple`（美国节点），与 App Store 下载分开。国区 Apple、推送和系统更新保持直连。
- **iCloud 照片和文件**：Clash Mac 和 iOS 的 iCloud 同步相关域名直连，不再走 `XM-Apple`。小火箭配置不变。

## 可选：Clash.app 花云入口监控

- 模块链接：`https://raw.githubusercontent.com/symonxu/clash-rules/main/modules/flower-entry-monitor.sgmodule`
- 在「配置 → 配置库 → 模块」添加链接，在模块设置里填入本机外部控制器（`127.0.0.1:9090`）的密钥。模块每 30 分钟和切网时检查代表节点延迟与入口解析，异常会发通知，也可在模块面板手动刷新。

维护入口见 [AGENTS.md](AGENTS.md)。
