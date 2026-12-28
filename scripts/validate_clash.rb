#!/usr/bin/env ruby
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require 'yaml'
root = File.expand_path('..', __dir__)
# XM-Clash-HY.yaml（花云）：Clash App（clash.md，iPhone / iPad / Mac）用的规则配置，节点来自 App 里另外导入的订阅。
# 花云另有 hosts：3 个 *.aws-agent.org 写成国内入口 IP。Clash 组合规则方案时丢掉订阅里的 hosts。
# 不含节点或订阅；使用 include-all + filter + exclude-filter。
FILES = ['XM-Clash-HY.yaml'].freeze
GROUP_NAMES = ['XM-AI工具', 'XM-Web3', 'XM-Bybit', 'XM-日常上网', 'XM-Apple', 'XM-AppStore', 'XM-系统更新'].freeze
QUIC_RULE = 'AND,((NETWORK,UDP),(DST-PORT,443)),REJECT'.freeze
OPENBOT_UDP_RULES = [
  'AND,((NETWORK,UDP),(DOMAIN-SUFFIX,openbot.run)),REJECT',
  'AND,((NETWORK,UDP),(DOMAIN-SUFFIX,openbot.site)),REJECT'
].freeze
TEST_URL = 'https://www.gstatic.com/generate_204'.freeze

# 任何分组都不得包含香港节点。每组必须有 exclude-filter，且它要能剔除下面这些（虚构的）香港节点名；
# 另外把每个预期节点名套上香港前缀 / 后缀做成对抗样本，确认 filter 选中后也会被剔除。
HK_SAMPLES = ['🇭🇰 香港 01', '🇭🇰 香港_03', '🇭🇰 香港HKT家宽1', 'HK 01', 'hk-02', 'Hong Kong 03', 'HongKong 04', 'hong kong 05', '🇭🇰 Test'].freeze
HK_RE = /香港|hk|hong ?kong|🇭🇰/i
def hk_variants(name)
  ["🇭🇰 香港 #{name}", "HK #{name}", "Hong Kong #{name}", name.sub(/\A\S+ /, '🇭🇰 '), "香港中转 #{name}"]
end

# 节点名形如「🇯🇵 日本_05」「🇸🇬 新加坡_02」（以下全是虚构样例，不是真实节点）；另有「剩余流量」「套餐到期」等信息条目，必须被排除。
jp = (1..12).map { |n| '🇯🇵 日本_%02d' % n }
JSY_EXPECTED = {
  'XM-AI工具' => jp, 'XM-日常上网' => jp,
  'XM-Web3' => ['🇲🇾 马来西亚', '🇵🇭 菲律宾', '🇻🇳 越南'],
  'XM-Bybit' => (1..12).map { |n| '🇹🇼 台湾_%02d' % n },
  'XM-Apple' => (1..3).map { |n| '🇺🇸 美国_%02d' % n },
  # 系统更新：DIRECT 在前（默认），日本_01–03 备用。
  'XM-系统更新' => (1..3).map { |n| '🇯🇵 日本_%02d' % n }
}.freeze
JSY_SAMPLES = (1..12).flat_map { |n| ['🇯🇵 日本_%02d', '🇺🇸 美国_%02d', '🇭🇰 香港_%02d', '🇹🇼 台湾_%02d', '🇸🇬 新加坡_%02d', '🇰🇷 韩国%02d'].map { |f| f % n } } +
  (1..6).map { |n| '🇭🇰 香港HKT家宽%d' % n } +
  ['🇯🇵 日本', '🇺🇸 美国', '🇲🇾 马来西亚', '🇵🇭 菲律宾', '🇻🇳 越南', '🇹🇼 台湾', '🇯🇵 日本_01 [0.5X]',
   '剩余流量：100.00 GB', '套餐到期：长期有效', '官网：example', '距离下次重置剩余：30 天', '订阅更新时间', '剩余流量 日本_01', '套餐到期 台湾_01', '官网 新加坡_01', '过期时间 日本_02']

# 花云：节点名形如「🇯🇵 日本高级 IEPL 专线 1」「🇨🇳 台湾标准 IEPL 专线 2」，信息条目为英文「Traffic: … | …」「Expire: …」（以下全是虚构样例）。
# 样例也包含极速云风格（「日本_01」等），花云 filter 不应选中。
TIERS = ['高级', '实验性', '标准'].freeze
hy = ->(flag, place, ns) { TIERS.flat_map { |t| ns.map { |n| "#{flag} #{place}#{t} IEPL 专线 #{n}" } } }
hy_tw = (1..5).map { |n| "🇨🇳 台湾高级 IEPL 专线 #{n}" }
hy_tw_other = (1..5).flat_map { |n| ["🇨🇳 台湾标准 IEPL 专线 #{n}", "🇨🇳 台湾实验性 IEPL 专线 #{n}"] }
# 花云：每组同地区高级 1–3 + 标准 1–4（台湾标准只有 1–3），全部 url-test，300 秒 / 10ms。
hy_pick = ->(flag, place, std) { (1..3).map { |n| "#{flag} #{place}高级 IEPL 专线 #{n}" } + (1..std).map { |n| "#{flag} #{place}标准 IEPL 专线 #{n}" } }
# XM-Apple 与 XM-AppStore 共用同一组美国节点（高级 1–3 + 标准 1–4，2026-12-19）；XM-AppStore 是 select，DIRECT 必须排第一为默认。
hy_us = hy_pick.call('🇺🇸', '美国', 4)
HY_APPSTORE_NODES = ['DIRECT'] + hy_us
# 2026-11-19：日本出口访问谷歌主站/YouTube/账号全部超时，美国节点正常；AI工具与日常上网两组统一为同样的 7 个手动节点。
HY_PINNED_NODES = ['🇯🇵 日本标准 IEPL 专线 1', '🇯🇵 日本标准 IEPL 专线 3', '🇨🇳 台湾高级 IEPL 专线 2', '🇨🇳 台湾高级 IEPL 专线 3', '🇺🇸 美国标准 IEPL 专线 6', '🇺🇸 美国标准 IEPL 专线 7', '🇰🇷 韩国标准 IEPL 专线 2'].freeze
HY_EXPECTED = {
  # Web3：Hyperliquid HIP-4 限制新加坡/台湾、日本隐藏预测市场，只用韩国标准 1–2、越南标准 1、印尼标准 1（花云这三地没有高级线路）。
  'XM-Web3' => ['🇰🇷 韩国标准 IEPL 专线 1', '🇰🇷 韩国标准 IEPL 专线 2', '🇻🇳 越南标准 IEPL 专线 1', '🇮🇩 印尼标准 IEPL 专线 1'],
  'XM-Bybit' => hy_pick.call('🇨🇳', '台湾', 3),
  'XM-Apple' => hy_us,
  'XM-系统更新' => (1..3).map { |n| "🇯🇵 日本高级 IEPL 专线 #{n}" }
}.freeze
# 负样本：标准 1–12（含 10+）、实验性、台湾标准 4–5、香港、马来西亚/菲律宾/越南等。
HY_SAMPLES = JSY_SAMPLES + hy.call('🇯🇵', '日本', 1..12) + hy.call('🇸🇬', '新加坡', 1..12) + hy.call('🇲🇾', '马来西亚', 1..2) + hy.call('🇵🇭', '菲律宾', 1..2) + hy.call('🇻🇳', '越南', 1..12) +
  hy_tw + hy_tw_other + hy.call('🇺🇸', '美国', 1..12) + hy.call('🇭🇰', '香港', 1..9) + hy.call('🇰🇷', '韩国', 1..12) +
  hy.call('🇹🇭', '泰国', 1..2) + hy.call('🇮🇩', '印尼', 1..12) + ['🇮🇩 印度尼西亚', '🇰🇷 韩国01', '🇻🇳 越南', '🇭🇰 韩国标准 IEPL 专线 1 香港'] +
  ['Traffic: 0.08 GB | 150 GB', 'Expire: 2030-01-01', 'traffic 日本高级 IEPL 专线 1', 'EXPIRE 台湾高级 IEPL 专线 1', 'Traffic 新加坡标准 IEPL 专线 1']
INFO = ['剩余流量：100.00 GB', '套餐到期：长期有效', '官网：example'].freeze

PROFILES = {
  'XM-Clash-HY.yaml' => { interval: 300, tolerance: 10, fallback: [], expected: HY_EXPECTED, samples: HY_SAMPLES, info: INFO + ['Traffic: 1 GB | 100 GB', 'Expire: 2030-01-01', 'TRAFFIC 1 GB'],
                          bybit_order: nil, pinned: { 'XM-AI工具' => HY_PINNED_NODES, 'XM-日常上网' => HY_PINNED_NODES, 'XM-AppStore' => HY_APPSTORE_NODES } }
}.freeze

def check_file(root, file)
  prof = PROFILES.fetch(file)
  clash = YAML.safe_load(File.read(File.join(root, file)))
  expected_keys = %w[mode log-level ipv6 unified-delay tcp-concurrent keep-alive-idle keep-alive-interval disable-keep-alive geox-url profile dns tun proxy-groups rules]
  abort "#{file}: TCP keepalive must be idle 30s, interval 15s, and enabled" unless clash['keep-alive-idle'] == 30 && clash['keep-alive-interval'] == 15 && clash['disable-keep-alive'] == false
  abort "#{file}: unexpected top-level fields" unless clash.keys.sort == expected_keys.sort
  abort "#{file}: must not contain nodes or proxy/rule providers" if %w[proxies proxy-providers rule-providers].any? { |k| clash.key?(k) }
  abort "#{file}: mode must be rule and IPv6 off" unless clash['mode'] == 'rule' && clash['ipv6'] == false
  abort "#{file}: geox-url must be exactly the jsDelivr MetaCubeX mirror" unless clash['geox-url'] == { 'geoip' => 'https://testingcf.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geoip.dat', 'geosite' => 'https://testingcf.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geosite.dat', 'mmdb' => 'https://testingcf.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/country.mmdb' }
  dns = clash.fetch('dns')
  abort "#{file}: DNS must be fake-ip" unless dns['enhanced-mode'] == 'fake-ip'
  hy_ns = %w[tls://223.5.5.5 https://dns.alidns.com/dns-query]
  abort "#{file}: DNS must use the Wi-Fi-reachable encrypted nameservers, with plaintext 223/119 only as default-nameserver" unless dns['enable'] == true && dns['ipv6'] == false && dns['use-hosts'] == false && dns['nameserver'] == hy_ns && dns['default-nameserver'] == %w[223.5.5.5 119.29.29.29]
  abort "#{file}: proxy-server-nameserver must be UDP 223.5.5.5 / 119.29.29.29" unless dns['proxy-server-nameserver'] == %w[223.5.5.5 119.29.29.29]
  abort "#{file}: fake-ip-filter missing +.apt-agent.org" unless dns.fetch('fake-ip-filter').include?('+.apt-agent.org')
  abort "#{file}: Flower entry IPs must not be pinned in hosts (2026-12-02: subscription handles scheduling)" if clash.key?('hosts')
  apple_dns_key = '+.cdn-apple.com,swcdn.apple.com,swdist.apple.com,swscan.apple.com,ocsp2.apple.com,+.aaplimg.com,+.mzstatic.com,+.akadns.net,+.akamaiedge.net,+.ks-cdn.com,+.ksyuncdn.com,+.alikunlun.com'
  expected_policy = {
    apple_dns_key => %w[https://223.5.5.5/dns-query https://doh.pub/dns-query],
    '+.ts.net' => %w[100.100.100.100]
  }
  abort "#{file}: nameserver-policy must match Apple DoH and Tailscale MagicDNS" unless dns['nameserver-policy'] == expected_policy
  %w[+.cdn-apple.com swcdn.apple.com swdist.apple.com swscan.apple.com +.aaplimg.com +.mzstatic.com +.ks-cdn.com +.ksyuncdn.com +.alikunlun.com ocsp2.apple.com +.akadns.net +.akamaiedge.net +.openbot.run +.openbot.site +.ts.net].each { |d| abort "#{file}: fake-ip-filter missing #{d}" unless dns.fetch('fake-ip-filter').include?(d) }
  tun = clash.fetch('tun')
  abort "#{file}: tun must set mtu 1360 and route-exclude-address [100.64.0.0/10]" unless tun == { 'mtu' => 1360, 'route-exclude-address' => ['100.64.0.0/10'] }
  groups = clash.fetch('proxy-groups')
  abort "#{file}: groups must be exactly the seven XM groups in order" unless groups.map { |g| g['name'] } == GROUP_NAMES
  allowed_keys = %w[name type include-all filter exclude-filter url interval tolerance timeout]
  manual = []
  pinned = prof[:pinned] || {}
  samples = prof[:samples] + HK_SAMPLES + prof[:expected].values.flatten.uniq.flat_map { |n| hk_variants(n) }
  hk_direct = HK_SAMPLES + (1..15).flat_map { |n| ['🇭🇰 香港 %02d' % n, '🇭🇰 香港_%02d' % n, '🇭🇰 香港HKT家宽%d' % n] + TIERS.map { |t| "🇭🇰 香港#{t} IEPL 专线 #{n}" } }
  groups.each do |g|
    name = g['name']
    if name == 'XM-系统更新'
      # 只保留 DIRECT：系统更新走规则直连，不自动纳入节点，避免记忆状态把组切到日本节点。
      abort "#{file}: XM-系统更新 must be select with proxies [DIRECT] only" unless g['type'] == 'select' && g['proxies'] == ['DIRECT'] && (g.keys - %w[name type proxies]).empty?
      next
    end
    if (proxies = pinned[name])
      abort "#{file}: #{name} must be a select of #{proxies.inspect}" unless g['type'] == 'select' && g['proxies'] == proxies && (g.keys - %w[name type proxies]).empty?
      next
    end
    keys_ok = allowed_keys
    abort "#{file}: #{name} has unexpected keys #{(g.keys - keys_ok).inspect}" unless (g.keys - keys_ok).empty?
    abort "#{file}: #{name} must take nodes via include-all + filter only" unless g['include-all'] == true && g['filter'].is_a?(String)
    abort "#{file}: #{name} must have exclude-filter" unless g['exclude-filter'].is_a?(String)
    excl = Regexp.new(g['exclude-filter'])
    abort "#{file}: #{name} exclude-filter must remove every Hong Kong node" unless HK_SAMPLES.all? { |n| excl.match?(n) }
    abort "#{file}: #{name} exclude-filter must remove info nodes" unless prof[:info].all? { |n| excl.match?(n) }
    if manual.include?(name)
      # XM-Anki 是手动 select 组，不测速，由用户自己选节点。
      abort "#{file}: #{name} must be select without test options" unless g['type'] == 'select' && (g.keys & %w[url interval tolerance timeout]).empty?
    else
      abort "#{file}: #{name} wrong test options" unless g['url'] == TEST_URL && g['interval'] == prof[:interval] && g['timeout'] == 5000
    end
    if manual.include?(name)
      # select：节点集合在下面精确校验
    elsif prof[:fallback].include?(name)
      abort "#{file}: #{name} must be fallback" unless g['type'] == 'fallback' && !g.key?('tolerance')
    else
      abort "#{file}: #{name} must be url-test with #{prof[:tolerance]}ms tolerance" unless g['type'] == 'url-test' && g['tolerance'] == prof[:tolerance]
    end
    regs = g.fetch('filter').split('`').map { |re| Regexp.new(re) }
    hk_hit = regs.flat_map { |re| hk_direct.grep(re) }
    abort "#{file}: #{name} filter itself matches Hong Kong nodes #{hk_hit.uniq.inspect}" unless hk_hit.empty?
    # mihomo 的 filter 用反引号分隔多个正则，按顺序拼接结果（XM-Bybit 靠它保证优先级）；exclude-filter 再剔除。
    selected = regs.flat_map { |re| samples.select { |n| re.match?(n) } }.uniq
    selected.reject! { |n| excl.match?(n) }
    abort "#{file}: #{name} would contain Hong Kong nodes #{selected.grep(HK_RE).inspect}" unless selected.grep(HK_RE).empty?
    abort "#{file}: #{name} selects no nodes" if selected.empty?
    # Web3：Hyperliquid 限制新加坡/台湾，两家都不得选中。
    abort "#{file}: XM-Web3 must not contain Singapore/Taiwan nodes" if name == 'XM-Web3' && (selected.grep(/新加坡|台湾|SG|TW|Singapore|Taiwan/i).any? || regs.any? { |re| re.source.match?(/新加坡|台湾/) })
    want = prof[:expected][name]
    ok = selected.sort == want.sort
    if ok && name == 'XM-Bybit' && prof[:bybit_order]
      # fallback 顺序：1 号在前、2 号其次、其余在后。
      first, second = prof[:bybit_order]
      n1 = first.size
      n2 = second.size
      ok = selected.first(n1).sort == first.sort && selected[n1, n2].sort == second.sort
    end
    # XM-Anki 是 select，节点必须与预期逐个一致（1、2、3）。
    ok &&= selected == want if manual.include?(name)
    abort "#{file}: #{name} filter selects #{selected.inspect}" unless ok
  end

  # 规则：语法、目标、顺序与重复检查。
  rules = clash.fetch('rules')
  policies = GROUP_NAMES + %w[DIRECT REJECT]
  domain_types = %w[DOMAIN DOMAIN-SUFFIX DOMAIN-KEYWORD]
  ip_types = %w[IP-CIDR IP-CIDR6]
  seen = {}
  rules.each_with_index do |rule, i|
    abort "Clash: rule must be a string: #{rule.inspect}" unless rule.is_a?(String) && rule == rule.strip && !rule.include?(' ')
    fields = rule.split(',', -1)
    abort "Clash: empty field in #{rule}" if fields.any?(&:empty?)
    type = fields.first
    if type == 'AND'
      if rule == QUIC_RULE
        condition, target = 'quic', 'REJECT'
      else
        abort "#{file}: unsupported AND rule #{rule}"
      end
    elsif domain_types.include?(type)
      abort "Clash: expected DOMAIN*,value,target in #{rule}" unless fields.size == 3
      condition, target = fields[1], fields[2]
    elsif ip_types.include?(type)
      abort "Clash: expected IP-CIDR*,cidr,target[,no-resolve] in #{rule}" unless [3, 4].include?(fields.size)
      abort "Clash: fourth field must be no-resolve in #{rule}" if fields.size == 4 && fields[3] != 'no-resolve'
      condition, target = fields[1], fields[2]
    elsif %w[GEOIP GEOSITE].include?(type)
      abort "Clash: expected #{type},code,target in #{rule}" unless fields.size == 3
      condition, target = fields[1], fields[2]
    elsif type == 'PROCESS-NAME'
      abort "Clash: expected PROCESS-NAME,name,target in #{rule}" unless fields.size == 3
      abort "Clash: wildcard not allowed in PROCESS-NAME #{rule}" if fields[1].match?(/[*?]/)
      condition, target = fields[1], fields[2]
    elsif type == 'MATCH'
      abort "Clash: expected MATCH,target in #{rule}" unless fields.size == 2
      condition, target = '', fields[1]
    else
      abort "Clash: unknown rule type #{type} in #{rule}"
    end
    abort "Clash: unknown target #{target} in #{rule}" unless policies.include?(target)
    abort "Clash: duplicate rule #{rule}" if seen[rule]
    seen[rule] = true
  end

  abort 'Clash: last rule must be MATCH,XM-日常上网' unless rules.last == 'MATCH,XM-日常上网'
  abort 'Clash: second-to-last rule must be GEOIP,CN,DIRECT' unless rules[-2] == 'GEOIP,CN,DIRECT'
  abort 'Clash: third-to-last rule must be GEOSITE,CN,DIRECT' unless rules[-3] == 'GEOSITE,CN,DIRECT'
  # X / Twitter 走 XM-日常上网，必须排在 GEOSITE,CN / GEOIP,CN 之前（否则根据 DNS 结果被误判直连）。
  x_rules = %w[x.com twitter.com twimg.com t.co pscp.tv periscope.tv twittercdn.com].map { |d| "DOMAIN-SUFFIX,#{d},XM-日常上网" }
  geoip_at = rules.index('GEOSITE,CN,DIRECT')
  abort 'Clash: X/Twitter must use XM-日常上网 before GEOIP,CN' unless x_rules.all? { |r| rules.include?(r) && rules.index(r) < geoip_at }
  abort 'Clash: QUIC (UDP 443) must be rejected right after the LAN rules, before any domain rule' unless rules[11] == QUIC_RULE && rules.count(QUIC_RULE) == 1
  # Tailscale 的控制面、DERP/STUN 探针和 MagicDNS 必须直连，并且排在第一条走策略组的域名规则之前。
  # 不直连时 DERP 与 UDP 3478 STUN 会被送进机场（握手 1 秒以上且只能走中转），tailnet 名称还会被假 IP 接管。
  tailscale = ['PROCESS-NAME,io.tailscale.ipn.macsys.network-extension,DIRECT', 'PROCESS-NAME,Tailscale,DIRECT',
               'DOMAIN-SUFFIX,tailscale.com,DIRECT', 'DOMAIN-SUFFIX,tailscale.io,DIRECT',
               'DOMAIN-SUFFIX,ts.net,DIRECT', 'IP-CIDR,100.64.0.0/10,DIRECT,no-resolve']
  first_group_rule = rules.index('DOMAIN-SUFFIX,infura.io,XM-Web3')
  abort 'Clash: Tailscale must be DIRECT before the first proxied domain rule' unless tailscale.all? { |r| rules.include?(r) && rules.index(r) < first_group_rule }
  abort 'Clash: LAN ranges must be direct first' unless rules.first(11).all? { |r| r.match?(/\A(DOMAIN(-SUFFIX)?,(localhost|local|lan)|IP-CIDR6?,.*),DIRECT(,no-resolve)?\z/) }
  abort 'Clash: Bybit must use XM-Bybit' unless %w[bybit.com bybit.biz byabcde.com bycsi.com].all? { |d| rules.include?("DOMAIN-SUFFIX,#{d},XM-Bybit") } && rules.none? { |r| r.match?(/by(bit|abcde|csi)/) && !r.end_with?(',XM-Bybit') }
  abort 'Clash: AI Google domains must precede Google' unless rules.index('DOMAIN-SUFFIX,gemini.google.com,XM-AI工具') < rules.index('DOMAIN-SUFFIX,google.com,XM-AI工具')
  # Apple TV / apple.com 主站仍走 XM-Apple，App Store 下载走 XM-AppStore，iCloud 同步直连。
  tv_api = ['DOMAIN-SUFFIX,tv.apple.com', 'DOMAIN-SUFFIX,pancake.apple.com', 'DOMAIN,uts-api.itunes.apple.com']
  tv_vod = %w[play-edge hls np-edge].map { |h| "DOMAIN,#{h}.itunes.apple.com" } + %w[vod-ap-aoc vod-ap2-aoc vod-ak-aoc vod-fa-aoc].map { |h| "DOMAIN-SUFFIX,#{h}.tv.apple.com" } + ['DOMAIN-KEYWORD,-aoc.tv.apple.com']
  tv_all = tv_api + tv_vod
  app_store = %w[apps.apple.com itunes.apple.com mzstatic.com].map { |d| "DOMAIN-SUFFIX,#{d},XM-AppStore" }
  apple_main = 'DOMAIN-SUFFIX,apple.com,XM-Apple'
  xm_apple = (tv_all.map { |d| "#{d},XM-Apple" } + [apple_main]).freeze
  icloud_sync = %w[icloud.com icloud.apple.com apzones.com icloud-content.com apple-cloudkit.com apple-livephotoskit.com].map { |d| "DOMAIN-SUFFIX,#{d},DIRECT" }
  abort 'Clash: Apple TV catalog/auth and video CDN must use XM-Apple' unless tv_all.all? { |d| rules.include?("#{d},XM-Apple") }
  abort 'Clash: apple.com must use XM-Apple' unless rules.include?(apple_main)
  abort 'Clash: iCloud sync must use DIRECT before GEOIP,CN' unless icloud_sync.all? { |r| rules.include?(r) && rules.index(r) < geoip_at }
  abort 'Clash: icloud.apple.com must precede the apple.com proxy rule' unless rules.index('DOMAIN-SUFFIX,icloud.apple.com,DIRECT') < rules.index(apple_main)
  abort 'Clash: App Store download domains must use XM-AppStore' unless app_store.all? { |r| rules.include?(r) }
  abort 'Clash: only App Store download domains may use XM-AppStore' unless rules.select { |r| r.end_with?(',XM-AppStore') }.sort == app_store.sort
  abort 'Clash: Apple TV hosts must precede itunes.apple.com' unless tv_all.map { |d| "#{d},XM-Apple" }.all? { |r| rules.index(r) < rules.index('DOMAIN-SUFFIX,itunes.apple.com,XM-AppStore').to_i }
  notion = %w[notion.so notion.com notion.site notion.new notion.ai notion-static.com notion-status.com notionusercontent.com makenotion.com cron.com].map { |d| "DOMAIN-SUFFIX,#{d},XM-AI工具" } + ['DOMAIN,prod-files-secure.s3.us-west-2.amazonaws.com,XM-AI工具']
  abort 'Clash: Notion must use XM-AI工具 before GEOIP,CN' unless notion.all? { |r| rules.include?(r) && rules.index(r) < geoip_at }
  abort 'Clash: Notion domains must only use XM-AI工具' unless rules.select { |r| r.match?(/notion|cron\.com/) }.all? { |r| r.end_with?(',XM-AI工具') }
  model_suffixes = %w[opencode.ai models.dev 302.ai ai21.com baseten.co cerebras.ai chutes.ai cohere.com cortecs.ai deepinfra.com deepseek.com do-ai.run edenai.run fireworks.ai frogbot.ai githubcopilot.com gmi-serving.com groq.com helicone.ai huggingface.co intelligence.io.solutions kilo.ai minimax.io mistral.ai modal.direct moonshot.ai novita.ai ollama.com poe.com sambanova.ai scaleway.ai together.ai together.xyz venice.ai z.ai zenmux.ai]
  model_hosts = %w[integrate.api.nvidia.com api.tokenfactory.nebius.com ai-gateway.vercel.sh]
  model_apis = model_suffixes.map { |d| "DOMAIN-SUFFIX,#{d},XM-AI工具" } + model_hosts.map { |d| "DOMAIN,#{d},XM-AI工具" }
  abort 'Clash: OpenCode and third-party model APIs must use XM-AI工具 before GEOIP,CN' unless model_apis.all? { |r| rules.include?(r) && rules.index(r) < geoip_at }
  openbot = %w[openbot.run openbot.site].map { |d| "DOMAIN-SUFFIX,#{d},XM-AI工具" }
  abort 'Clash: OpenBot must use XM-AI工具 before GEOIP,CN' unless openbot.all? { |r| rules.include?(r) && rules.index(r) < geoip_at }
  abort "#{file}: OpenBot domains must only use XM-AI工具 or REJECT" unless rules.select { |r| r.include?('openbot') }.all? { |r| r.end_with?(',XM-AI工具', ',REJECT') }
  abort "#{file}: OpenBot UDP reject rules must not be present" if OPENBOT_UDP_RULES.any? { |r| rules.include?(r) }
  anki = %w[ankiweb.net ankiuser.net].map { |d| "DOMAIN-SUFFIX,#{d},XM-日常上网" }
  abort 'Clash: AnkiWeb must use XM-日常上网 before GEOIP,CN' unless anki.all? { |r| rules.include?(r) && rules.index(r) < geoip_at }
  vod = %w[vod-ap-aoc vod-ap2-aoc vod-ak-aoc vod-fa-aoc].map { |h| "DOMAIN-SUFFIX,#{h}.tv.apple.com,XM-Apple" } + ['DOMAIN-KEYWORD,-aoc.tv.apple.com,XM-Apple']
  abort 'Clash: Apple TV VOD CDN must use XM-Apple before tv.apple.com' unless vod.all? { |r| rules.include?(r) && rules.index(r) < rules.index('DOMAIN-SUFFIX,tv.apple.com,XM-Apple') }
  abort 'Clash: only Apple TV and apple.com rules may use XM-Apple' unless rules.select { |r| r.end_with?(',XM-Apple') }.sort == xm_apple.sort
  # OTA：cdn-apple.com 整站 + Apple 官方 Software updates 域名走 XM-系统更新（同出口，避免混合校验卡住）。
  direct = %w[DOMAIN-SUFFIX,apple.com.cn DOMAIN-SUFFIX,cn.apple.com DOMAIN-SUFFIX,icloud.com.cn DOMAIN,gs-loc-cn.apple.com DOMAIN-SUFFIX,push.apple.com DOMAIN-SUFFIX,aaplimg.com]
  abort 'Clash: CN Apple and push domains must stay DIRECT' unless direct.all? { |d| rules.include?("#{d},DIRECT") }
  abort 'Clash: CN Apple domains must precede DOMAIN-SUFFIX,apple.com' unless direct.all? { |d| rules.index("#{d},DIRECT").to_i < rules.index('DOMAIN-SUFFIX,apple.com,XM-Apple').to_i }
  ota_hosts = %w[
    appldnld.apple.com swcdn.apple.com swdist.apple.com swdownload.apple.com swscan.apple.com
    swquery.apple.com swpost.apple.com mesu.apple.com gdmf.apple.com gdmf-ados.apple.com
    gs.apple.com gsra.apple.com gg.apple.com ig.apple.com skl.apple.com xp.apple.com
    configuration.apple.com oscdn.apple.com osrecovery.apple.com cds.apple.com download.info.apple.com ocsp2.apple.com
  ]
  ota = ['DOMAIN-SUFFIX,cdn-apple.com,XM-系统更新'] + ota_hosts.map { |h| "DOMAIN,#{h},XM-系统更新" }
  abort 'Clash: system update domains must use XM-系统更新 before GEOIP,CN' unless ota.all? { |r| rules.include?(r) && rules.index(r) < geoip_at }
  abort 'Clash: only system update domains may use XM-系统更新' unless rules.select { |r| r.end_with?(',XM-系统更新') }.sort == ota.sort
  abort 'Clash: cdn-apple.com must use XM-系统更新 (not XM-日常上网)' unless rules.include?('DOMAIN-SUFFIX,cdn-apple.com,XM-系统更新') && rules.none? { |r| r.include?('cdn-apple.com') && r.end_with?(',XM-日常上网') }
  abort 'Clash: iCloud / push / system updates must stay DIRECT' unless direct.all? { |d| rules.include?("#{d},DIRECT") }
  # 后面的后缀规则不能被前面更宽的后缀规则遮住（否则永远匹配不到）。
  suffixes = []
  rules.each do |r|
    type, value = r.split(',')
    next unless %w[DOMAIN DOMAIN-SUFFIX].include?(type)
    shadow = suffixes.find { |s| value == s || value.end_with?(".#{s}") }
    abort "Clash: #{r} is shadowed by DOMAIN-SUFFIX,#{shadow}" if shadow
    suffixes << value if type == 'DOMAIN-SUFFIX'
  end
  rules.size
end

counts = FILES.map { |f| check_file(root, f) }
marker = "\n# 规则从上到下匹配"
texts = FILES.map { |f| File.read(File.join(root, f)) }
abort 'Clash: rules marker missing' unless texts.all? { |t| t.scan(marker).size == 1 }

puts "Validated #{FILES.join(' + ')}: #{counts[0]} rules; encrypted DNS, no pinned Flower entry."
