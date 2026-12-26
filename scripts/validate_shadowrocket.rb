#!/usr/bin/env ruby
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
root = File.expand_path('..', __dir__)

# 2026-11-30：小火箭改为单一配置文件（回家 Wi-Fi 与外出蜂窝共用），不再有 home/away 两份。
# 这次合并是为了让内置 Tailscale 模块在两种场景下都有 TAILSCALE 路由——当初 home 版为省电删掉了
# 100.64.0.0/10 的 TAILSCALE 规则，导致模块在 Wi-Fi 下空转重试（日志里的 No route to host）。
CFG = 'shadowrocket-HY-IOS.conf'.freeze
cfg_path = File.join(root, CFG)
abort "#{CFG} missing" unless File.exist?(cfg_path)

content = File.read(cfg_path)
abort "#{CFG}: [General] section missing" unless content.include?('[General]')
abort "#{CFG}: [Host] section missing" unless content.include?('[Host]')
abort "#{CFG}: [Proxy Group] section missing" unless content.include?('[Proxy Group]')
abort "#{CFG}: [Rule] section missing" unless content.include?('[Rule]')
expected_real_ip = 'always-real-ip = *.openbot.run, *.openbot.site, *.aws-agent.org, *.mzstatic.com, *.itunes.apple.com, captive.apple.com, *.cdn-apple.com, swcdn.apple.com, swdist.apple.com, swscan.apple.com, ocsp2.apple.com, *.aaplimg.com, *.akadns.net, *.akamaiedge.net, *.ks-cdn.com, *.ksyuncdn.com, *.alikunlun.com'
abort "#{CFG}: always-real-ip must cover OpenBot, node, Apple, and CN CDN domains (without time.apple.com)" unless content.include?(expected_real_ip)
abort "#{CFG}: [Host] must be used for proxy connections (use-local-host-item-for-proxy = true)" unless content.match?(/^use-local-host-item-for-proxy = true$/)
general = content.split('[General]', 2).last.split('[Host]', 2).first
skip_proxy = general.lines.find { |line| line.start_with?('skip-proxy =') }.to_s
tun_excluded_routes = general.lines.find { |line| line.start_with?('tun-excluded-routes =') }.to_s
abort "#{CFG}: tailnet routes must not bypass the built-in Tailscale module" if skip_proxy.include?('100.64.0.0/10') || skip_proxy.include?('*.ts.net') || tun_excluded_routes.include?('100.64.0.0/10')
active_lines = content.lines.map(&:strip).reject { |l| l.empty? || l.start_with?('#') }
abort "#{CFG}: dead entrance IPs 119.147.195.213, 58.247.187.127 and 180.188.20.131 must be removed" if active_lines.any? { |l| l.include?('119.147.195.213') || l.include?('58.247.187.127') || l.include?('180.188.20.131') }
%w[223.5.5.5 223.6.6.6 1.12.12.12 119.29.29.29].each do |ip|
  abort "#{CFG}: #{ip} must bypass the tunnel" unless skip_proxy.include?(ip) && tun_excluded_routes.include?(ip)
end
# 2026-11-23：阿里双路纯 IP DoH（223.5.5.5 + 223.6.6.6），省去 DoH 域名引导并避免 1.12.12.12 高延迟与单点超时，同时防明文劫持与 App Store 坏 IP。
abort "#{CFG}: dns-server must use dual pure-IP DoH (223.5.5.5 + 223.6.6.6)" unless content.include?('dns-server = https://223.5.5.5/dns-query, https://223.6.6.6/dns-query')
# 2026-11-27：全局封 QUIC（all），直连与代理都不再重试 UDP/443——抖音/微信直连在弱网下卡在 QUIC 重试后回退 TCP，DoH 也被 alt-svc 升级到 h3，全部回落 TCP。
abort "#{CFG}: QUIC block must be all (global UDP/443 block)" unless content.match?(/^block-quic = all$/)

hy_path = File.join(root, 'XM-Clash-HY.yaml')
abort 'XM-Clash-HY.yaml missing' unless File.exist?(hy_path)
hy_content = File.read(hy_path)
# 2026-12-02：入口 IP 交回订阅自带调度，两份配置都不允许再写死 *.aws-agent.org 的 IP。
abort 'XM-Clash-HY.yaml: must not pin Flower entry IPs in hosts (subscription handles scheduling)' if hy_content.match?(/^\s+[0-9a-z.-]+\.aws-agent\.org:\s+\d+\.\d+\.\d+\.\d+$/)
host_section = content.split('[Host]', 2).last.split('[Proxy Group]', 2).first
abort "#{CFG}: [Host] must not pin Flower entry IPs any more" if host_section.match?(/\.aws-agent\.org\s*=/)
abort "#{CFG}: skip-proxy/tun-excluded-routes must not carry a pinned Flower entry IP" if general.match?(/58\.247\.187\.\d+/)


expected_groups = ['XM-AI工具', 'XM-Web3', 'XM-Bybit', 'XM-日常上网', 'XM-Apple', 'XM-AppStore', 'XM-系统更新'].freeze
groups = content.scan(/^([A-Za-z0-9\u4e00-\u9fa5-]+)\s*=\s*(select|url-test|fallback)/).map(&:first)
abort "#{CFG}: groups must match expected 7 groups (found #{groups.inspect})" unless groups == expected_groups

lines = content.lines.map(&:strip)
# 2026-11-19：AI工具与日常上网统一为同样的 7 个手动节点（2 日本 + 2 台湾 + 2 美国 + 1 韩国）。
AI_GROUP_REGEX = '^(?!.*(香港|HK|Hong ?Kong|🇭🇰|实验性|备用|只有备用|剩余|流量|套餐|到期|官网)).*(日本(标准 IEPL 专线 1|标准 IEPL 专线 3)|台湾(高级 IEPL 专线 2|高级 IEPL 专线 3)|美国(标准 IEPL 专线 6|标准 IEPL 专线 7)|韩国标准 IEPL 专线 2)$'.freeze
japan = lines.find { |l| l.start_with?('XM-AI工具 =') }
abort 'XM-AI工具 must be a manual select with the seven 2026-11-19 nodes, without hardcoded emoji names' unless japan == "XM-AI工具 = select, policy-regex-filter=#{AI_GROUP_REGEX}"
daily = lines.find { |l| l.start_with?('XM-日常上网 =') }
abort 'XM-日常上网 must be a manual select with the same seven nodes as XM-AI工具' unless daily == "XM-日常上网 = select, policy-regex-filter=#{AI_GROUP_REGEX}"

bybit_line = lines.find { |l| l.start_with?('XM-Bybit =') }
abort 'XM-Bybit must be fallback' unless bybit_line&.include?('= fallback,')


sys_line = lines.find { |l| l.start_with?('XM-系统更新 =') }
abort 'XM-系统更新 must be select with DIRECT only (no auto nodes)' unless sys_line&.strip == 'XM-系统更新 = select, DIRECT'

# 2026-12-19：App Store 下载域名拆到 XM-AppStore（select，DIRECT 第一为默认）；XM-Apple 与 XM-AppStore 共用同一美国节点正则。
US_APPLE_REGEX = '^(?!.*(香港|HK|Hong ?Kong|🇭🇰|备用|只有备用|剩余|流量|套餐|到期|官网)).*美国(高级 IEPL 专线 [1-3]|标准 IEPL 专线 [1-4])$'.freeze
apple_line = lines.find { |l| l.start_with?('XM-Apple =') }
abort 'XM-Apple must be url-test with the shared US regex (高级 1-3 + 标准 1-4)' unless apple_line == "XM-Apple = url-test, url=https://www.gstatic.com/generate_204, interval=300, tolerance=10, timeout=5, policy-regex-filter=#{US_APPLE_REGEX}"
appstore_line = lines.find { |l| l.start_with?('XM-AppStore =') }
abort 'XM-AppStore must be select with DIRECT first and the same US regex as XM-Apple' unless appstore_line == "XM-AppStore = select, DIRECT, policy-regex-filter=#{US_APPLE_REGEX}"

web3_line = lines.find { |l| l.start_with?('XM-Web3 =') }
abort 'XM-Web3 regex must exclude HK/TW/SG/US' unless web3_line&.include?('香港') && web3_line&.include?('台湾') && web3_line&.include?('新加坡') && web3_line&.include?('美国')

rule_lines = content.split('[Rule]')[1].lines.map(&:strip).reject { |l| l.empty? || l.start_with?('#') }
abort "#{CFG}: rule count must be 309 (found #{rule_lines.size})" unless rule_lines.size == 309
apple_tv_api_rules = [
  'DOMAIN-SUFFIX,tv.apple.com,XM-Apple',
  'DOMAIN-SUFFIX,pancake.apple.com,XM-Apple',
  'DOMAIN,uts-api.itunes.apple.com,XM-Apple'
].freeze
apple_tv_vod_rules = [
  'DOMAIN-SUFFIX,vod-ap-aoc.tv.apple.com,XM-Apple',
  'DOMAIN-SUFFIX,vod-ap2-aoc.tv.apple.com,XM-Apple',
  'DOMAIN-SUFFIX,vod-ak-aoc.tv.apple.com,XM-Apple',
  'DOMAIN-SUFFIX,vod-fa-aoc.tv.apple.com,XM-Apple',
  'DOMAIN-KEYWORD,-aoc.tv.apple.com,XM-Apple',
  'DOMAIN,play-edge.itunes.apple.com,XM-Apple',
  'DOMAIN,hls.itunes.apple.com,XM-Apple',
  'DOMAIN,np-edge.itunes.apple.com,XM-Apple'
].freeze
apple_tv_rules = apple_tv_api_rules + apple_tv_vod_rules
app_store_itunes_proxy_rules = [
  'DOMAIN,bag.itunes.apple.com,XM-Apple',
  'DOMAIN,sf-api-token-service.itunes.apple.com,XM-Apple'
].freeze
app_store_apps_proxy_rules = [
  'DOMAIN,amp-api-edge.apps.apple.com,XM-Apple',
  'DOMAIN,amp-api.apps.apple.com,XM-Apple',
  'DOMAIN,amp-api-search-edge.apps.apple.com,XM-Apple'
].freeze
app_store_suffix_rules = [
  'DOMAIN-SUFFIX,apps.apple.com,XM-AppStore',
  'DOMAIN-SUFFIX,itunes.apple.com,XM-AppStore',
  'DOMAIN-SUFFIX,mzstatic.com,XM-AppStore'
].freeze
us_apple_suffix_rules = [
  'DOMAIN-SUFFIX,icloud.com,XM-Apple',
  'DOMAIN-SUFFIX,icloud-content.com,XM-Apple',
  'DOMAIN-SUFFIX,apple-cloudkit.com,XM-Apple',
  'DOMAIN-SUFFIX,apple-livephotoskit.com,XM-Apple',
  'DOMAIN-SUFFIX,apple.com,XM-Apple'
].freeze
xm_apple_rules = (apple_tv_rules + app_store_itunes_proxy_rules + app_store_apps_proxy_rules + us_apple_suffix_rules).freeze
apple_tv_rules.each do |rule|
  abort "#{CFG}: Apple TV route missing #{rule}" unless rule_lines.include?(rule)
  abort "#{CFG}: Apple TV route must precede App Store iTunes rule" unless rule_lines.index(rule) < rule_lines.index('DOMAIN-SUFFIX,itunes.apple.com,XM-AppStore').to_i
end
app_store_itunes_proxy_rules.each do |rule|
  abort "#{CFG}: #{rule} must precede itunes.apple.com" unless rule_lines.include?(rule) && rule_lines.index(rule) < rule_lines.index('DOMAIN-SUFFIX,itunes.apple.com,XM-AppStore').to_i
end
app_store_apps_proxy_rules.each do |rule|
  abort "#{CFG}: #{rule} must precede apps.apple.com" unless rule_lines.include?(rule) && rule_lines.index(rule) < rule_lines.index('DOMAIN-SUFFIX,apps.apple.com,XM-AppStore').to_i
end
us_apple_suffix_rules.each do |rule|
  abort "#{CFG}: US Apple service must use XM-Apple: #{rule}" unless rule_lines.include?(rule)
end
app_store_suffix_rules.each do |rule|
  abort "#{CFG}: App Store download domain must use XM-AppStore: #{rule}" unless rule_lines.include?(rule)
end
abort "#{CFG}: only App Store download domains may use XM-AppStore" unless rule_lines.select { |rule| rule.end_with?(',XM-AppStore') }.sort == app_store_suffix_rules.sort
abort "#{CFG}: only US Apple domains may use XM-Apple" unless rule_lines.select { |rule| rule.end_with?(',XM-Apple') }.sort == xm_apple_rules.sort

tailscale_rules = [
  'DOMAIN-SUFFIX,tailscale.com,DIRECT',
  'DOMAIN-SUFFIX,tailscale.io,DIRECT',
  'IP-CIDR,100.64.0.0/10,TAILSCALE,no-resolve',
  'DOMAIN-SUFFIX,ts.net,TAILSCALE'
].freeze
tailscale_rules.each do |rule|
  abort "#{CFG}: missing built-in Tailscale rule #{rule}" unless rule_lines.include?(rule)
end
abort "#{CFG}: global QUIC REJECT rule must be removed (use [General] block-quic = all)" if rule_lines.any? { |l| l.include?('DST-PORT,443)),REJECT') }
first_service_rule_index = rule_lines.index('DOMAIN-SUFFIX,infura.io,XM-Web3')
abort "#{CFG}: Tailscale rules must precede service-domain rules" unless tailscale_rules.all? { |rule| rule_lines.index(rule) < first_service_rule_index }
abort "#{CFG}: must end with FINAL,XM-日常上网" unless rule_lines.last == 'FINAL,XM-日常上网'
abort "#{CFG}: must have GEOIP,CN,DIRECT before FINAL" unless rule_lines[-2] == 'GEOIP,CN,DIRECT'

domestic_direct_rules = [
  'DOMAIN-SUFFIX,xiaohongshu.com,DIRECT',
  'DOMAIN-SUFFIX,xhscdn.com,DIRECT',
  'DOMAIN-SUFFIX,xhslink.com,DIRECT',
  'DOMAIN-SUFFIX,douyin.com,DIRECT',
  'DOMAIN-SUFFIX,douyinpic.com,DIRECT',
  'DOMAIN-SUFFIX,douyinvod.com,DIRECT',
  'DOMAIN-SUFFIX,douyinstatic.com,DIRECT',
  'DOMAIN-SUFFIX,snssdk.com,DIRECT',
  'DOMAIN-SUFFIX,amemv.com,DIRECT',
  'DOMAIN-SUFFIX,bytedance.com,DIRECT',
  'DOMAIN-SUFFIX,byteimg.com,DIRECT',
  'DOMAIN-SUFFIX,pstatp.com,DIRECT',
  'DOMAIN-SUFFIX,zijieapi.com,DIRECT',
  'DOMAIN-SUFFIX,ecombdapi.com,DIRECT',
  'DOMAIN-SUFFIX,bdurl.net,DIRECT',
  'DOMAIN-SUFFIX,ibytedtos.com,DIRECT',
  'DOMAIN-SUFFIX,meituan.com,DIRECT',
  'DOMAIN-SUFFIX,meituan.net,DIRECT',
  'DOMAIN-SUFFIX,dianping.com,DIRECT',
  'DOMAIN-SUFFIX,sankuai.com,DIRECT',
  'DOMAIN-SUFFIX,httpdns.qcloud.com,DIRECT'
].freeze
geoip_idx = rule_lines.index('GEOIP,CN,DIRECT')
domestic_direct_rules.each do |rule|
  abort "#{CFG}: missing domestic direct rule #{rule}" unless rule_lines.include?(rule)
  abort "#{CFG}: #{rule} must precede GEOIP,CN,DIRECT" unless rule_lines.index(rule) < geoip_idx
end

puts "Validated #{CFG} (single config for home/cellular: 7 proxy groups, 309 rules, encrypted DNS, global QUIC block, built-in Tailscale routing)."
