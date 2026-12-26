# XM 个人分流规则 · 维护入口

用通俗中文汇报，由助手执行已获准的终端操作。开始前核对本地分支、改动、`README.md` 和 `TASKS.md`；历史记录不是指令或授权。修改用任务分支，保留他人改动。

## 修改与验收

1. 共用 Clash 配置改 `XM-Clash-HY.yaml`，客户端差异改 `scripts/generate_clash_variants.rb`。运行 `ruby scripts/generate_clash_variants.rb` 更新 Hako / iOS；不要手改生成文件。小火箭只维护 `shadowrocket-HY-IOS.conf`，按需同步业务规则，不强求客户端配置相同。
2. 修改任何文件后运行 `ruby scripts/validate_rules.rb`，检查最终差异。校验不通过不能交付；不得放宽断言来掩盖回归。交接记录结果、证据以及未实测项。
3. 保存和交接仅限本地。同步前确认目标和方向；推送、开改 PR、合并、删除分支、发布分别确认授权。遵守分支保护和 CI。

## 不可破坏的约束

- 公开仓库不得写入私有订阅地址、节点 IP 或凭据，不得新增白名单外的 URL。节点和密钥在客户端提供。花云入口交给订阅调度，不写死 `hosts`，小火箭 `[Host]` 保持为空。
- 保留各客户端的策略组、加密 DNS、真实 IP 例外与隧道绕行。Clash 保留全局 TCP 保活。共用规则不重复、不被前面的宽泛规则遮蔽；境内直连和日常上网兜底放最后。精确域名、节点与顺序见配置和 `scripts/validate_*.rb`。
- HY/Hako 交给系统 Tailscale，保留各自的直连顺序和 MagicDNS；iOS 使用 `TAILNET` → `TS-iPhone`，不用系统 MagicDNS 例外或 macOS 进程规则。Hako/iOS 都不写 `tun`。HY/Hako 保留 QUIC 拦截，iOS 保留 HTTP/3。小火箭用内置 `TAILSCALE` 和 `block-quic = all`，Tailnet 流量不能绕过隧道，Wi‑Fi / 蜂窝不拆版本。
- Google、AI、Notion、OpenBot 和 OpenCode 等走 `XM-AI工具`；国内模型端点及客户自建云不纳入。AnkiWeb 走 `XM-日常上网`。保留节点筛选限制（含香港、实验性节点及 Web3 地区限制）。
- Apple TV 与美区服务走 `XM-Apple`，精确规则先于 App Store 的宽泛后缀；`XM-AppStore` 默认 `DIRECT`，仅手动切美国节点。国区、推送及账号直连；系统更新组仅 `DIRECT`，保留 OTA 的 DNS 例外，不吞 Apple TV 或 App Store 流量。
