#!/usr/bin/env ruby
# 2026-12-04：Clash.app（Hako）iOS 专用规则方案校验。
# 与 XM-Clash-Hako.yaml 的分流一致，只把 tailnet 一段改为 Clash 内置 Tailscale 出站：
#   ts.net 与 100.64.0.0/10 交给 TAILNET 组，节点由 App「我的节点」提供（固定名 TS-iPhone）。
# iOS 同一时间只允许一条 VPN 隧道，系统 Tailscale App 与 Clash 不能并存，所以手机端必须内置。
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require 'yaml'

def validate_clash_ios(root)
  file = 'XM-Clash-iOS.yaml'
  path = File.join(root, file)
  abort "#{file} missing" unless File.exist?(path)
  raw = File.read(path)
  clash = YAML.safe_load(raw)
  # 注释里允许出现历史 IP 记录，只校验生效行
  code = raw.lines.reject { |l| l.strip.start_with?('#') }.join

  # ---- 基础字段 ----
  abort "#{file}: mode must be rule" unless clash['mode'] == 'rule'
  abort "#{file}: ipv6 must be false" unless clash['ipv6'] == false
  abort "#{file}: must not contain a tun block (Clash.app manages the tunnel)" if clash.key?('tun')
  abort "#{file}: must not pin a Flower entry (no hosts, no *.aws-agent.org mapping)" if clash.key?('hosts') || code.match?(/^\s+[0-9a-z.-]+\.aws-agent\.org:/)
  abort "#{file}: must not contain a hard-coded entry IP" if code.match?(/58\.247\.187\.\d+|180\.188\.20\.1\d\d|119\.147\.195\.\d+|116\.242\.224\.\d+/)
  abort "#{file}: must not contain a real Tailscale auth key" if code.include?('tskey-')

  # ---- 节点仍由 App 的节点来源提供，规则方案里不写 proxies ----
  abort "#{file}: must not define proxies (the TS-iPhone node comes from Custom Nodes)" if clash.key?('proxies')
  abort "#{file}: must not contain a built-in tailscale outbound" if code.match?(/type:\s*tailscale/)

  # ---- 策略组 ----
  groups = clash['proxy-groups']
  abort "#{file}: proxy-groups missing" unless groups.is_a?(Array)
  names = groups.map { |g| g['name'] }
  expected = ['XM-AI工具', 'XM-Web3', 'XM-Bybit', 'XM-日常上网', 'XM-Apple', 'XM-AppStore', 'XM-系统更新', 'TAILNET']
  abort "#{file}: groups must be #{expected.inspect} (found #{names.inspect})" unless names == expected
  update = groups.find { |g| g['name'] == 'XM-系统更新' }
  abort "#{file}: XM-系统更新 must only contain DIRECT" unless update['proxies'] == ['DIRECT']
  appstore = groups.find { |g| g['name'] == 'XM-AppStore' }
  expected_appstore = ['DIRECT', '🇺🇸 美国高级 IEPL 专线 1', '🇺🇸 美国高级 IEPL 专线 2', '🇺🇸 美国高级 IEPL 专线 3', '🇺🇸 美国标准 IEPL 专线 1', '🇺🇸 美国标准 IEPL 专线 2', '🇺🇸 美国标准 IEPL 专线 3', '🇺🇸 美国标准 IEPL 专线 4']
  abort "#{file}: XM-AppStore must be a select with DIRECT first and the same US nodes as XM-Apple" unless appstore['type'] == 'select' && appstore['proxies'] == expected_appstore
  tailnet = groups.find { |g| g['name'] == 'TAILNET' }
  abort "#{file}: TAILNET must be a select group with exactly TS-iPhone" unless tailnet['type'] == 'select' && tailnet['proxies'] == ['TS-iPhone']
  # 任何分组都不得包含香港节点
  groups.each do |g|
    next unless g['proxies'].is_a?(Array)
    abort "#{file}: group #{g['name']} must not contain Hong Kong nodes" if g['proxies'].any? { |n| n =~ /香港|HK|Hong ?Kong|🇭🇰/ }
    abort "#{file}: group #{g['name']} must not contain traffic/expire rows" if g['proxies'].any? { |n| n =~ /剩余|流量|套餐|到期|Traffic|Expire/ }
  end

  # ---- 规则 ----
  rules = clash['rules']
  abort "#{file}: rules missing" unless rules.is_a?(Array) && rules.size > 200
  tail_rules = ['DOMAIN-SUFFIX,ts.net,TAILNET', 'IP-CIDR,100.64.0.0/10,TAILNET,no-resolve']
  tail_rules.each do |r|
    abort "#{file}: missing rule #{r}" unless rules.include?(r)
  end
  ['DOMAIN-SUFFIX,ts.net,DIRECT', 'IP-CIDR,100.64.0.0/10,DIRECT,no-resolve'].each do |r|
    abort "#{file}: must not keep DIRECT tailnet rule #{r}" if rules.include?(r)
  end
  abort "#{file}: must not contain macOS PROCESS-NAME rules" if rules.any? { |r| r.start_with?('PROCESS-NAME,') }
  cn = rules.index('GEOSITE,CN,DIRECT').to_i
  tail_rules.each do |r|
    abort "#{file}: #{r} must precede GEOSITE,CN,DIRECT" unless rules.index(r).to_i < cn
  end
  appstore_rules = %w[apps.apple.com itunes.apple.com mzstatic.com].map { |d| "DOMAIN-SUFFIX,#{d},XM-AppStore" }
  appstore_rules.each do |r|
    abort "#{file}: missing rule #{r}" unless rules.include?(r)
    abort "#{file}: #{r} must precede GEOSITE,CN,DIRECT" unless rules.index(r).to_i < cn
  end
  %w[apps.apple.com itunes.apple.com mzstatic.com].each do |d|
    abort "#{file}: DOMAIN-SUFFIX,#{d} must not use XM-Apple any more" if rules.include?("DOMAIN-SUFFIX,#{d},XM-Apple")
  end
  abort "#{file}: only App Store download domains may use XM-AppStore" unless rules.select { |r| r.end_with?(',XM-AppStore') }.sort == appstore_rules.sort
  abort "#{file}: last rule must be MATCH,XM-日常上网" unless rules.last == 'MATCH,XM-日常上网'
  abort "#{file}: duplicated rules" unless rules.uniq.size == rules.size

  # 每条规则的目标必须是 DIRECT / REJECT 或已定义的组
  targets = rules.map { |r| r.split(',').last }.uniq
  targets.each do |t|
    next if %w[DIRECT REJECT PASS].include?(t) || names.include?(t) || t.start_with?('no-resolve')
    abort "#{file}: rule target #{t} is not a defined group"
  end

  # ---- 内置 Tailscale 的 DNS ----
  dns = clash['dns']
  abort "#{file}: +.ts.net must not bypass fake-ip (built-in tailnet node resolves it)" if dns.fetch('fake-ip-filter').include?('+.ts.net')
  abort "#{file}: nameserver-policy must not send +.ts.net to 100.100.100.100" if dns.fetch('nameserver-policy').key?('+.ts.net')

  puts "Validated #{file}: #{rules.size} rules, #{names.size} groups, tailnet delegated to built-in Tailscale (TS-iPhone), no pinned entry."
end

validate_clash_ios(File.expand_path('..', __dir__))
