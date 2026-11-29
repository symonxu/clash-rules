# 📋 TASKS.md — XM 个人分流规则 (clash-rules) 进度与双端交接看板

> 💬 **零终端使用方式（直接对 Cursor 或 Antigravity 说话即可）**：
> - 说 **“读取最新进展”**：AI 自动同步 GitHub 最新代码并读取本看板。
> - 说 **“帮我把 XXX 域名加到 AI / Web3 分流里”**：AI 自动同时修改 `XM-Clash-JSY.yaml` 与 `XM-Clash-HY.yaml`（rules 保持一致） 并自动运行 Ruby 校验脚本。
> - 说 **“保存并同步到 GitHub”**：AI 自动更新本看板并上传到 GitHub (`https://github.com/symonxu/clash-rules`)。

---

## 🤝 双端 AI 交接上下文 (Antigravity ⇄ Cursor)

- **最近更新端**：`OpenBot` (2026-11-29)
- **GitHub 仓库**：`https://github.com/symonxu/clash-rules` (Public, 分支 `main`)
- **当前运行状态**：花云配置（`XM-Clash-HY.yaml`、`shadowrocket-away.conf`、`shadowrocket-home.conf`）的入口 `hosts` / `[Host]` 当前统一指向 `180.188.20.131`（`e3585sh2-3ad5`、`fd025gz0-c617`、`0bc52bj8-10e0`）；小火箭配置为 `shadowrocket-away.conf`（309 条规则，含内置 Tailscale）与 `shadowrocket-home.conf`（308 条规则，无 Tailscale），均使用 `block-quic = all` 与阿里双路纯 IP DoH。花云全局 TCP 保活是闲置 30 秒、间隔 15 秒。Google、AI、OpenBot、OpenCode 和文档里的第三方模型接口走 `XM-AI工具`。

---

## 🔥 进行中 / 待办事项 (Backlog)

- [ ] 日常按需增补 Web3、AI、Google 等分流域名规则。

---

## ✅ 最近已完成 (Recently Completed)

- [x] **2026-11-29**：花云入口 IP 故障切换修复（`shadowrocket-away.conf`、`shadowrocket-home.conf`、`XM-Clash-HY.yaml`、`scripts/validate_clash.rb`、`scripts/validate_shadowrocket.rb`、`AGENTS.md`）。小火箭日志显示 35 次节点测速与代理请求因 `[Host]` 写死 `58.247.187.127` 全部 3–5 秒超时；独立内核交叉拨号实测 `58.247.187.127` 与 `119.147.195.213` 对日/台/欧三组全超时（504），`116.242.224.8` 仅欧线可用，而 `180.188.20.131` 已恢复且日/台/欧三组全部正常（200）。本次将仓库配置 `[Host]`/`hosts`、`skip-proxy`、`tun-excluded-routes` 及校验断言从 `58.247.187.127` 统一切回 `180.188.20.131`（同时 Mac Clash Verge `Script.js` 也同步加入 `hosts` 映射恢复 `fd025gz0` 港台新节点）；改动前已备份 7 个文件至 `../backups/entry-180-20261129-195748/`。回滚：用备份恢复这 7 个文件即可。

- [x] **2026-11-28**：小火箭两份配置（`shadowrocket-away.conf` / `shadowrocket-home.conf`）补充国内高频 App 显式 `DIRECT` 规则（共 21 条，排在 `GEOIP,CN,DIRECT` 之前）：小红书（`xiaohongshu.com`、`xhscdn.com`、`xhslink.com`）、抖音/字节系（`douyin.com`、`douyinpic.com`、`douyinvod.com`、`douyinstatic.com`、`snssdk.com`、`amemv.com`、`bytedance.com`、`byteimg.com`、`pstatp.com`、`zijieapi.com`、`ecombdapi.com`、`bdurl.net`、`ibytedtos.com`）、美团/点评（`meituan.com`、`meituan.net`、`dianping.com`、`sankuai.com`）及腾讯 HTTPDNS（`httpdns.qcloud.com`）。实测日志中小红书（`ads-i10.xhscdn.com`、`sns-video-v14/v27/v28.xhscdn.com`）与美团（`*.d.meituan.net`、`dnspod.meituan.httpdns.qcloud.com`）因拿到境外 CDN IP 或 `GeoLite2` 误标 IP 漏过 `GEOIP,CN` 落入 `FINAL` 走日本代理，补齐域名规则后可避免误走代理。同步更新 `scripts/validate_shadowrocket.rb`（规则数改为 away 309 / home 308 并校验这 21 条须在 `GEOIP,CN,DIRECT` 之前）、`README.md`；改动前已备份 6 个文件至 `../backups/shadowrocket-20261128-084800/`。回滚：用备份恢复这 6 个文件即可。

- [x] **2026-11-27**：小火箭两份配置（外出 / 在家）把 `[General] block-quic = all-proxy` 改为 `block-quic = all`，全局封 UDP/443。用户反馈国内网站（抖音、微信公众号）卡；日志显示这些域名规则命中正确（`GEOIP,CN,DIRECT` / `DOMAIN-SUFFIX,qq.com,DIRECT`）、连接多为 50–260ms，但部分字节直连连接耗时 1–3 秒，且阿里 DoH 被 alt-svc 升级为 DNS-over-QUIC(h3) 受 UDP/443 丢包拖累。此前 `all-proxy` 只封代理、直连保留 HTTP/3，弱网下直连卡在 QUIC 重试后才回退 TCP，故改为全局封。代价：App Store 首屏可能重新出现先重试再回退的短暂延迟，若明显再评估。同步更新 `scripts/validate_shadowrocket.rb`（断言改为 all）、`README.md`、`AGENTS.md` 的红线说明。校验通过（away 288 条 / home 287 条规则不变）。改动前已备份 5 个文件，存于 agent 工作区 `../backups/shadowrocket-20261127-143405/`（后缀 `.bak-20261127-143405`），未放进仓库以免污染 git。回滚：用备份恢复这 5 个文件即可。

- [x] **2026-11-14**：为两份 Clash 配置补充 macOS Tailscale 精确 `PROCESS-NAME` 直连规则，并修复校验脚本非 UTF-8 环境报错（`XM-Clash-HY.yaml`、`XM-Clash-JSY.yaml`、`scripts/validate_clash.rb`、`scripts/validate_shadowrocket.rb`、`README.md`、`AGENTS.md`）。实测 Mac 上 `Tailscale` 进程（UDP 3478 STUN）和 `io.tailscale.ipn.macsys.network-extension` 均未被域名规则命中而走 `Match -> XM-日常上网` 绕道日本节点。在 QUIC 规则之后新增 `PROCESS-NAME,io.tailscale.ipn.macsys.network-extension,DIRECT` 与 `PROCESS-NAME,Tailscale,DIRECT`（两份 Clash 配置均从 280 条增至 282 条，rules 保持逐字节一致；iOS Clash 安全跳过精确 `PROCESS-NAME` 规则；小火箭保持 280 条不变）；`validate_clash.rb` 支持无通配精确 `PROCESS-NAME` 并校验这两条规则；两份 Ruby 校验脚本默认使用 UTF-8 编码。回滚：从两份 YAML 删除两条 `PROCESS-NAME` 规则，恢复 `validate_clash.rb` 规则类型与 `tailscale` 断言（并按需移除脚本编码设定），同步文档规则数。
- [x] **2026-11-14**：修复小火箭内置 Tailscale 模块与 TUN 的路由冲突（`XM-Shadowrocket-HY.conf`）。从 `skip-proxy` 和 `tun-excluded-routes` 移除 `100.64.0.0/10` / `*.ts.net` 旁路，增加控制面直连规则和 Tailnet `TAILSCALE` 策略规则；IPv6 仍关闭，因此按 IPv4 Tailnet 地址连接。同步更新 README、AGENTS 与 validator，CI 将检查 Tailscale 规则和旁路设置。Clash YAML 未改，继续支持官方 Tailscale App。
- [x] **2026-11-13**：彻底解决 Clash TUN 与官方 Tailscale App 共存时的 MagicDNS 劫持与路由问题（`XM-Clash-HY.yaml`、`XM-Clash-JSY.yaml`、`scripts/validate_clash.rb`）。实测 Mac 本机官方 Tailscale 已能直连 iPhone（`100.110.9.29`），但 Clash TUN 把 `*.ts.net` 劫持为 fake-ip（`198.18.*`），且默认接管路由表需要排除 `100.64.0.0/10`。本次在两份 Clash 配置中同步：① `dns.fake-ip-filter` 新增 `+.ts.net`；② `dns.nameserver-policy` 新增 `'+.ts.net': ['100.100.100.100']`（交回 Tailscale MagicDNS 解析真 IP）；③ 新增 `tun.route-exclude-address: [100.64.0.0/10]`，在组合规则方案时自动排除 Tailscale CGNAT 网段（含 `100.100.100.100`）出 TUN，保留官方 Tailscale App 双向互通，无需手动改 App UI 设置。`rules` 部分 280 条保持逐字节一致。回滚：从两份 YAML 删除 `+.ts.net` 的 `fake-ip-filter` / `nameserver-policy` 与 `tun` 段，并还原 `scripts/validate_clash.rb` 对应断言。
- [x] **2026-11-12**：Mac 上 Tailscale 连不上设备。两个原因：一是 Mac 的 Clash TUN 把 `tailscale.com` / `*.ts.net` 全部解析成假 IP（`198.18.*`），又没有任何 Tailscale 规则，控制面和 DERP 落到默认组绕日本节点出去（netcheck 实测出口是东京 IIJ `202.214.238.55`，各区域 DERP 延迟 1.3 秒以上），MagicDNS 的 `100.100.100.100` 也被劫持，`node-1.tailb7ef7f.ts.net` 解析成 `198.18.9.140`；二是 iPhone `node-1` 本身离线（Tailscale 显示 last seen 18m ago）。两份 Clash 配置在 QUIC 规则之后补 4 条 Tailscale 直连规则（`tailscale.com`、`tailscale.io`、`ts.net`、`100.64.0.0/10`），规则从 276 条增到 280 条，validator 加断言。小火箭原本已有 `skip-proxy` / `tun-excluded-routes`，未改。MagicDNS 名称要完全恢复，还需在 Clash App 的 TUN 设置里把 `100.64.0.0/10` 排除出隧道（`100.100.100.100` 在 macOS 上被 Clash 加了主机路由）。回滚：删掉这 4 条规则和 validator 断言。
- [x] **2026-11-12**：小火箭花云配置节点修复。`[Host]` 默认只用于 DNS 解析，不用于节点连接，所以补上 `use-local-host-item-for-proxy = true`；不开这一项，节点会去连 `147.90.*` 的公网解析，手机上延迟测试全部超时。花云订阅新增第三个节点域名 `0bc52bj8-10e0.aws-agent.org`（欧洲 17 条在用，公网已解析到国内 `58.247.187.127`），Clash hosts 和小火箭 `[Host]` 一起补齐，并把该 IP 写进 `skip-proxy`、`tun-excluded-routes`。规则和分组没动。回滚：删掉这一项、该域名和 IP，校验脚本恢复两条 hosts 的断言。
- [x] **2026-11-12**：小火箭默认规则正常、新规则方案节点全部超时。原因是节点域名在假 IP 模式下会变成 `198.18.*.*`，入口 IP 又被隧道吸回去。`always-real-ip` 加上 `*.aws-agent.org`，并把 `180.188.20.131`、`119.147.195.213`、`223.5.5.5`、`119.29.29.29` 排除出隧道。
- [x] **2026-11-12**：小火箭 `XM-AI工具` 改回按节点名正则手动选择那 5 条日本线路，不再把带国旗的节点名写死。写死后小火箭对不上花云订阅，更新配置会整份连不上。规则段里的注释也删了。Mac 上的 Clash 仍是写死的 5 个节点，那边连接正常。
- [x] **2026-11-12**：`XM-AI工具` 增加 OpenCode（`opencode.ai`、`models.dev`）和 OpenCode 文档里的第三方模型接口，共 39 条。`openrouter.ai` 原来就在这组。国内端点（`.cn`、阿里云、火山）和客户自建的 Azure、Bedrock 地址没写。Clash 两份规则和小火箭一起改，规则从 237 条增到 276 条。
- [x] **2026-11-12**：花云 `XM-Clash-HY.yaml` 增加全局 TCP 保活：`keep-alive-idle: 30`、`keep-alive-interval: 15`、`disable-keep-alive: false`。不进规则和策略组。极速云与小火箭未改。刷新花云规则方案后生效。
- [x] **2026-11-11**：花云订阅入口换成 `e3585sh2-3ad5.aws-agent.org`、`fd025gz0-c617.aws-agent.org`，分别写到 `180.188.20.131`、`119.147.195.213`。北京 `116.242.224.8` 已拒绝连接，从 hosts 删除。`XM-OpenBot` 改为按节点名写死顺序，因为这款 Clash 会把 filter 结果按名字重排，高级线路排不到前面。Clash 与小火箭一起改。回滚：把 hosts 和 `XM-OpenBot` 换回上一版，并还原校验脚本里的对应断言。
- [x] **2026-10-31**：按用户指令清理未在使用的机场订阅配置，删掉 `XM-Clash-BOOST.yaml`、`XM-Clash-MESL.yaml`、`XM-Clash-SWY.yaml` 及 `XM-Clash-MULTI.yaml`，仅保留核心在用的两份配置 `XM-Clash-HY.yaml`（花云）与 `XM-Clash-JSY.yaml`（极速云），以及 `XM-Shadowrocket.conf`（小火箭）。校验脚本及文档同步精简。
- [x] **2026-10-31**：在 XM-AI 分组中补齐 Notion 官方 AI 域名与状态服务（`notion.ai`、`notion-status.com`），规则由 234 条扩增至 236 条。六份配置文件（JSY / HY / MESL / BOOST / SWY / MULTI）与小火箭配置同步更新并通过 CI 全量校验。
- [x] **2026-10-30**：上一版 hosts 写成 `*.apt-agent.org` 之后，家庭 Wi-Fi 上节点仍全部超时。实测 `147.90.*` 的节点端口超时，对应国内入口 `116.242.224.8` / `180.188.20.131` / `119.147.195.213` 同端口能连上；`tls://119.29.29.29`（853）在这条宽带上超时，会吃掉 5 秒健康检查。`hosts` 改为这三个 IP，`nameserver` 去掉挂死的 DoT，`proxy-server-nameserver` 用明文 223.5.5.5 / 119.29.29.29。
- [x] **2026-10-30**：花云个人规则在家庭 Wi-Fi 上不通、蜂窝上正常。对照花云订阅自带配置：节点域名是 `*.aws-agent.org`，hosts 改写到 `*.apt-agent.org`，并用 DoT/DoH 解析。Clash 组合规则方案时丢掉订阅里的 hosts，个人规则又用明文 DNS，所以家庭宽带解析到公网地址、连不上国内入口。`XM-Clash-HY.yaml` 写入这 3 条 hosts，`nameserver` 改成 `tls://119.29.29.29`、`tls://223.5.5.5`、`https://dns.pub/dns-query`、`https://dns.alidns.com/dns-query`，fake-ip-filter 加 `+.apt-agent.org`，并删掉花云上那两条 OpenBot UDP REJECT（MULTI 保留）。分组和 234 条 rules 没动。订阅轮换这 3 个入口域名时要一起改 hosts。
- [x] **2026-10-30**：修复 `XM-Clash-HY.yaml` 在家庭 Wi-Fi 下 OpenBot 连接超时。① `XM-OpenBot` 分组候选节点过滤正则扩充为日本高级 1–3 + 日本标准 1–4（共 7 个节点，按高级在前标准在后 fallback）；② rules 在 `DOMAIN-SUFFIX,openbot.run,XM-OpenBot` 之前插入两条 UDP 拒绝规则（`AND,((NETWORK,UDP),(DOMAIN-SUFFIX,openbot.run)),REJECT` 和 `...openbot.site,REJECT`），强制客户端立刻回退到 TCP 443，防止 UDP WebRTC/TURN 报文在专线 NAT 穿透丢包超时。校验脚本 `scripts/validate_clash.rb` 同步更新断言（HY rules 允许这两条 UDP REJECT，单订阅 JSY/MESL/BOOST/SWY 仍保持逐字节一致）。回滚：把 `XM-Clash-HY.yaml` 的 filter 还原为高级 1–3，删去两条 UDP REJECT 规则，并将 `scripts/validate_clash.rb` 校验还原。
- [x] **2026-10-30**：修复花云 `XM-Clash-HY.yaml` 在家庭 Wi-Fi 宽带下无法连接的问题，DNS 还原为标准 fake-ip 模式。
  - 问题根因：之前采用的 `redir-host` + 境外 DoH/DoT（8.8.8.8 / 1.1.1.1）在家庭 Wi-Fi 环境下遭到污染与阻断，导致域名解析彻底失败；还原为 fake-ip 后由远端节点解析即可恢复正常。
  - DNS 配置还原：`enhanced-mode: fake-ip`、`fake-ip-range: 198.18.0.1/16`、包含 `+.openbot.run` 与 `+.openbot.site` 的完整 `fake-ip-filter`，`nameserver` 与 `default-nameserver` 均为 `223.5.5.5` 与 `119.29.29.29`。
  - 校验脚本同步：`scripts/validate_clash.rb` 统一断言所有 Clash 配置均为 fake-ip，`scripts/validate_urls.rb` 移除 `8.8.8.8` 白名单。
  - 校验测试：`ruby scripts/validate_rules.rb` 自动化测试全量 100% 通过。
- [x] **2026-10-30**：花云（HY）订阅切换 Trojan 协议适配与兼容。
  - 节点命名审计：花云 Trojan 订阅节点包含国旗 Emoji（`🇨🇳 台湾`、`🇯🇵 日本`、`🇺🇸 美国`、`🇸🇬 新加坡`、`🇭🇰 香港`，高级/标准 IEPL 专线）。
  - 正则与排港校验：`XM-Clash-HY.yaml` 与 `XM-Shadowrocket.conf` 现有正则对带国旗 Emoji 完全向前兼容并有效剔除实验性与香港节点；严格排港机制（`exclude-filter`）正常生效。
  - 代理来源名称兼容：文档与指引适配 `Flower_SS / Flower_Trojan`，并在客户端说明中明确刷新与添加代理来源步骤。
  - 测试与校验：`ruby scripts/validate_rules.rb` 全量通过（YAML、规则一致性、Shadowrocket 语法、URL 白名单 100% PASS）。
- [x] **2026-10-29**：新增三文鱼（SWY）配置 `XM-Clash-SWY.yaml` 与小火箭配置文件 `XM-Shadowrocket.conf`。
  - 适配三文鱼订阅（swywl.com）全部 54 个节点：日本-1–6、台湾家宽|1.5X|-1、美国-1–6、韩国、印度、德国、英国、加拿大等；严格排除香港节点（CI 禁止）、只有备用及信息条目。
  - `XM-Shadowrocket.conf`：标准小火箭 `.conf` 格式，支持 `[General]`（本地 DNS 223.5.5.5 / 119.29.29.29、skip-proxy、tun-excluded-routes）、`[Proxy Group]`（九大分流策略组，通过 `policy-regex-filter` 自动匹配节点）、`[Rule]`（全量 234 条分流规则 + QUIC 拦截 + FINAL 收尾）。
  - `XM-Clash-SWY.yaml`：遵循 Clash 规范，与其他四份 rules 逐字节完全一致，9 个固定分组。
  - 校验：新增 `scripts/validate_shadowrocket.rb`，更新 `scripts/validate_clash.rb`、`scripts/validate_urls.rb`、`scripts/validate_rules.rb`，本地及 CI 100% 通过。
  - 回滚：删掉 `XM-Clash-SWY.yaml`、`XM-Shadowrocket.conf` 和 `scripts/validate_shadowrocket.rb`，并从 `scripts/validate_clash.rb`、`scripts/validate_urls.rb`、`scripts/validate_rules.rb`、README、AGENTS 移除 SWY 和 Shadowrocket 相关条目。
- [x] **2026-10-29**：花云 `XM-Clash-HY.yaml` 的 DNS 从 fake-ip 改成 `redir-host` + 加密 DNS（用户指定，只改这一份）：`enhanced-mode: redir-host`，`nameserver` 为 `https://doh.pub/dns-query`、`tls://dns.alidns.com`，`fallback` 为 `tls://1.1.1.1`、``8.8.8.8-dns-query` (已移除)`，`fallback-filter: {geoip: true, geoip-code: CN}`，`default-nameserver` 保留 223.5.5.5 / 119.29.29.29 只做主机名引导，`nameserver-policy`（Apple OTA 走 DoH）保留。redir-host 下 fake-ip-range / fake-ip-filter 无效，已从该文件删掉。分组、节点、234 条 rules 一个字没动，其余三份配置和 MULTI 都没动。`scripts/validate_clash.rb` 改为按文件校验两套 DNS（花云 redir-host + 加密服务器，其余 fake-ip，且真解析服务器不允许明文 53）；`scripts/validate_urls.rb` 白名单加了 ``8.8.8.8-dns-query` (已移除)`。本机 mihomo 1.19.32 起实例实测：`api.openbot.run` 返回 172.67.136.14 / 104.21.46.68，`turn.openbot.run` 返回 95.216.243.233，都是真实地址（不是 198.18.x）。回滚：把 `XM-Clash-HY.yaml` 的 dns 段换回 fake-ip 那套（含 fake-ip-range 与 20 条 fake-ip-filter），`validate_clash.rb` 去掉 HY 分支，`validate_urls.rb` 删掉 8.8.8.8 那条。
- [x] **2026-10-29**：花云全部节点健康检查失败（花云 90 个节点全挂，7 个日本 + 韩/越/印尼都不 alive），`XM-OpenBot` 和 `XM-Web3` 同时失效，OpenBot 实时连接断。MULTI 改成极速云为主：① `XM-OpenBot` 回到极速云日本 fallback（日本_01 → 07 → 05 → 08 → 06 → 04 → 02 → 03；02/04 当前是死的，放备份位），UDP 拒绝那两条规则保留，OpenBot 走 TCP；② `XM-Web3` 改成极速云优先（日本_01–08 → 马来西亚 → 菲律宾 → 越南），花云韩国标准 1–2、越南标准 1、印尼标准 1、马来西亚标准 1、菲律宾标准 1、泰国标准 1 整组垫底，花云恢复后会自动接管。校验脚本的 `MULTI_WEB3` 期望和 Web3 禁用地区断言同步改（MULTI 的 Web3 现在允许日本，仍禁止美国/香港/新加坡/台湾，并断言极速云日本在前、花云在后）。四份单订阅配置一个字没动。回滚：把 `XM-OpenBot` 和 `XM-Web3` 的 proxies 换回 PR #89 的花云版本，`scripts/validate_clash.rb` 的 `MULTI_EXPECTED` / `MULTI_WEB3` 一起改回，Web3 禁用地区断言加回 `日本`。
- [x] **2026-10-29**：修 `XM-Clash-MULTI.yaml` 的手机掉线。极速云 AnyTLS 的 UDP 撑不住 TURN：连续 15 次 STUN 到 `turn.openbot.run:3478`、间隔 2.5 秒，9 次成功 6 次超时，连接表里该 UDP 会话字节数冻住后 socket 直接消失（同配置 TCP 一直通）。改成 OpenBot 走 TCP：① `XM-OpenBot` 由「极速云 8 个日本」换成花云 日本高级 IEPL 专线 1→2→3 + 日本标准 IEPL 专线 1→2→3→4，仍是 fallback（无 tolerance）；② rules 在 `DOMAIN-SUFFIX,openbot.run,XM-OpenBot` 之前插入 `AND,((NETWORK,UDP),(DOMAIN-SUFFIX,openbot.run)),REJECT` 和 `AND,((NETWORK,UDP),(DOMAIN-SUFFIX,openbot.site)),REJECT`，让客户端立刻退到 TURN 的 TCP 443。这两条只有 MULTI 有，另外四份 rules 仍逐字节一致；`scripts/validate_clash.rb` 的 MULTI 断言从「逐字节相同」放宽为「234 条相同 + 恰好这两条，且排在 QUIC 之后、openbot 域名规则之前」，四份单订阅的校验没动。其余分组、`fake-ip-filter`、`nameserver-policy` 都没改。回滚：把 `XM-OpenBot` 的 proxies 换回极速云 日本_01→07→05→08→06→04→02→03，删掉那两条 AND 规则，并把 validator 里 `MULTI_ONLY_RULES` 改回空、`MULTI_EXPECTED['XM-OpenBot']` 改回 `JSY_JP`。
- [x] **2026-10-29**：`XM-Clash-MULTI.yaml` 改为纯规则方案。去掉节点集合和 19 段规则集，234 条规则与四份逐字节内联。分组直接写极速云、花云的显示名：OpenBot 只走极速云日本 fallback（01→07→05→08→06→04→02→03）；Web3 走花云韩国标准 1–2、越南标准 1、印尼标准 1，失败再用马来西亚/菲律宾/泰国；其余组花云优先、极速云垫底。订阅地址不进仓库。删掉 `rules/`、`scripts/build_multi.rb`，并删掉本机带订阅地址的 `local/XM-Clash-MULTI.yaml`。回滚：回到 `3e90e034b3ead807ff2e92f6b493991163295682` 上的这些文件。不要动四份原规则。
- [x] **2026-10-29**：新增多订阅模板 `XM-Clash-MULTI.yaml`（仓库内只有占位符，没有订阅地址）。OpenBot 只走极速云日本 fallback（01→07→05→08→06→04→02→03）；Web3 走花云韩国/越南/印尼，失败再用马来西亚/菲律宾/泰国；其余组花云优先、极速云垫底。234 条规则拆成 19 个 classical 规则集（GEOIP 和 MATCH 留在主配置里），因为内核一条 RULE-SET 只认一个策略，而且 GEOIP 放进规则集会被丢掉。本机可导入文件是 gitignore 的 `local/XM-Clash-MULTI.yaml`。回滚：删掉 `XM-Clash-MULTI.yaml`、`rules/`、`scripts/build_multi.rb` 和 `.gitignore`，并撤回 `scripts/validate_clash.rb`、`scripts/validate_urls.rb`、README、AGENTS 里的 MULTI 条目。不要动四份原规则。
- [x] **2026-10-28**：新增 `XM-Clash-BOOST.yaml`。节点名不带国旗。Google / AI / 日常上网 / OpenBot 用日本1–8；Web3 再加马来西亚-3倍率；Bybit 台湾1–4 fallback；Apple 美国1–3；Anki 与系统更新备用日本1–3。香港、新加坡和其余倍率节点不进组。回滚：删除该文件，并从 `scripts/validate_clash.rb`、`scripts/validate_urls.rb`、README、AGENTS 去掉 Boost 条目。
- [x] **2026-10-28**：极速云 `XM-OpenBot` 改为日本_01 → 07 → 05 → 08 → 06 → 04 → 02 → 03。02/03/04 在家里宽带上刚测是死的，放到备份位。花云、MESL 和 rules 未改。回滚：把 `XM-Clash-JSY.yaml` 的 filter 和 `scripts/validate_clash.rb` 里 JSY 的 `XM-OpenBot` 期望改回日本_02 → 03 → 04。
- [x] **2026-10-28**：新增 `XM-OpenBot` fallback 组（排在 `XM-AI` 之后）。极速云 日本_02 → 03 → 04，花云 日本高级 1 → 2 → 3，MESL 日本 02 → 03 → 04。`openbot.run` / `openbot.site` 改走该组，不跟 XM-AI 测速绑定。回滚：删掉三份 YAML 的 `XM-OpenBot`，两条域名规则改回 `XM-AI`，`scripts/validate_clash.rb` 的分组名单和校验一并改回。
- [x] **2026-10-28**：新增 `XM-Clash-MESL.yaml`。八个分组与另外两份相同，rules 逐字节一致；只按 MESL 节点名筛选（日本 02–07 与 08–12 家宽、Web3 不用新加坡/台湾/香港、Bybit 从台湾 02 起 fallback、美国 01–03、Anki/系统更新备用日本 02–04）。带 `[0.3X]` 的节点不进组。回滚时删除该文件，并从校验脚本、README、AGENTS 去掉 MESL 条目即可。
- [x] **2026-10-28**：`fake-ip-filter` 增加 `+.openbot.run`、`+.openbot.site`（两份 YAML，紧跟 `+.akamaiedge.net`）。TURN/WebRTC 拿到真实 IP，分流规则仍走 `XM-AI`。回滚时从两份 YAML 的 `fake-ip-filter` 删掉这两行即可，rules 不变。
- [x] **2026-10-28**：将 OpenBot 域名（`openbot.run` 含 api / analytics，以及 `openbot.site`）接入 `XM-AI`，排在 `GEOIP,CN` 之前（两份配置的 rules 同步及 CI 校验）。回滚时从两份 YAML 与 `scripts/validate_clash.rb` 移除上述 2 条规则即可，未命中流量将恢复落入 `MATCH,XM-日常上网`。
- [x] **2026-10-27**：回滚 #78 的 itunes/mzstatic 直连（直连超时、App Store 更新卡住），恢复走 XM-日常上网，长期保留。

- [x] **2026-10-27**：全面梳理：极速云 XM-Web3 去掉新加坡（CI 禁止新加坡/台湾）；fake-ip-filter 补 ocsp2/akadns/akamaiedge；geox-url 用 jsDelivr 镜像；X 补 pscp.tv/periscope.tv/twittercdn.com；注释与文档更新。旧 PR #5 已关闭，移出待办。

- [x] **2026-10-27**：新增 `XM-系统更新` select 组（DIRECT 默认 + 日本 1–3），Apple OTA 域名全部走该组（#74）。
- [x] **2026-10-25**：将 Notion 全家域名（`notion.so`、`notion.com`、`notion.site`、`notion.new`、`notion-static.com`、`notionusercontent.com`、`makenotion.com`、`cron.com` 及 `prod-files-secure.s3.us-west-2.amazonaws.com`）接入 `XM-AI` 分组并排在 `GEOIP,CN` 之前（两份配置的 rules 同步及 CI 校验，任务 23 / `#72`）。回滚时从两份 YAML 与 `scripts/validate_clash.rb` 移除上述 9 条 Notion 规则即可，未命中流量将恢复落入后续规则或 `MATCH,XM-日常上网`。
- [x] **2026-10-25**：在 `GEOIP,CN` 之前为 x.com、twitter.com、twimg.com、t.co 增加 `DOMAIN-SUFFIX` → `XM-日常上网`（两份配置的 rules 同步，任务 22）。回滚时删掉这四条即可，未命中的流量仍按原顺序落到 `GEOIP,CN,DIRECT` 或 `MATCH,XM-日常上网`。
- [x] **2026-10-17**：配置独立自治的 **「Cursor ⇄ Antigravity 零终端全自动规则 (`AGENTS.md` & `.cursor/rules`)」** 与进度看板 (`TASKS.md`)。
- [x] **2026-10-16**：精简为单一配置，删除旧同步程序，校验改为独立检查 (`#46`)。
