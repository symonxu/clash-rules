#!/usr/bin/env ruby
# 2026-12-02：Clash.app（Hako）专用规则方案校验。
# 与小火箭/Verge 版保持同样的分流，但有三处差异：
#   1. 不写死花云入口（无 hosts，入口交给订阅调度）；
#   2. 不写 tun 段（Clash.app 用 Apple NE 接管网络，连接即启动、断开即停止）；
#   3. 增加内置 tailnet 出站（type: tailscale）+ TAILNET 组 + 两条 ts.net 规则。
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require 'yaml'
root = File.expand_path('..', __dir__)

FILE = 'XM-Clash-Hako.yaml'.freeze
path = File.join(root, FILE)
abort "#{FILE} missing" unless File.exist?(path)
raw = File.read(path)
clash = YAML.safe_load(raw)
# 注释里允许出现历史 IP 记录，只校验生效行
code = raw.lines.reject { |l| l.strip.start_with?('#') }.join

# ---- 基础字段 ----
abort "#{FILE}: mode must be rule" unless clash['mode'] == 'rule'
abort "#{FILE}: ipv6 must be false" unless clash['ipv6'] == false
abort "#{FILE}: must not contain a tun block (Clash.app manages the tunnel)" if clash.key?('tun')
abort "#{FILE}: must not pin a Flower entry (no hosts, no *.aws-agent.org mapping)" if clash.key?('hosts') || code.match?(/^\s+[0-9a-z.-]+\.aws-agent\.org:/)
abort "#{FILE}: must not contain a hard-coded entry IP" if code.match?(/58\.247\.187\.\d+|180\.188\.20\.1\d\d|119\.147\.195\.\d+|116\.242\.224\.\d+/)
abort "#{FILE}: must not contain a real Tailscale auth key" if code.include?('tskey-')

# ---- 内置 tailnet 出站 ----
proxies = clash['proxies']
abort "#{FILE}: proxies must contain exactly the built-in tailnet node" unless proxies.is_a?(Array) && proxies.size == 1
ts = proxies.first
abort "#{FILE}: tailnet outbound must be type tailscale" unless ts['name'] == 'TAILNET-TS' && ts['type'] == 'tailscale'
abort "#{FILE}: tailnet outbound must not embed an auth key" if ts.key?('auth-key') && !ts['auth-key'].to_s.empty?

# ---- 策略组 ----
groups = clash['proxy-groups']
abort "#{FILE}: proxy-groups missing" unless groups.is_a?(Array)
names = groups.map { |g| g['name'] }
expected = ['XM-AI工具', 'XM-Web3', 'XM-Bybit', 'XM-日常上网', 'XM-Apple', 'XM-Anki', 'XM-系统更新', 'TAILNET']
abort "#{FILE}: groups must be #{expected.inspect} (found #{names.inspect})" unless names == expected
tailnet = groups.find { |g| g['name'] == 'TAILNET' }
abort "#{FILE}: TAILNET must be a select group containing TAILNET-TS" unless tailnet['type'] == 'select' && tailnet['proxies'] == ['TAILNET-TS']
update = groups.find { |g| g['name'] == 'XM-系统更新' }
abort "#{FILE}: XM-系统更新 must only contain DIRECT" unless update['proxies'] == ['DIRECT']
# 任何分组都不得包含香港节点
groups.each do |g|
  next unless g['proxies'].is_a?(Array)
  abort "#{FILE}: group #{g['name']} must not contain Hong Kong nodes" if g['proxies'].any? { |n| n =~ /香港|HK|Hong ?Kong|🇭🇰/ }
  abort "#{FILE}: group #{g['name']} must not contain traffic/expire rows" if g['proxies'].any? { |n| n =~ /剩余|流量|套餐|到期|Traffic|Expire/ }
end

# ---- 规则 ----
rules = clash['rules']
abort "#{FILE}: rules missing" unless rules.is_a?(Array) && rules.size > 200
need = ['DOMAIN-SUFFIX,ts.net,TAILNET', 'IP-CIDR,100.64.0.0/10,TAILNET,no-resolve']
need.each do |r|
  abort "#{FILE}: missing rule #{r}" unless rules.include?(r)
end
cn = rules.index('GEOSITE,CN,DIRECT').to_i
need.each do |r|
  abort "#{FILE}: #{r} must precede GEOSITE,CN,DIRECT" unless rules.index(r).to_i < cn
end
abort "#{FILE}: last rule must be MATCH,XM-日常上网" unless rules.last == 'MATCH,XM-日常上网'
abort "#{FILE}: duplicated rules" unless rules.uniq.size == rules.size

# 每条规则的目标必须是 DIRECT / REJECT 或已定义的组
targets = rules.map { |r| r.split(',').last }.uniq
targets.each do |t|
  next if %w[DIRECT REJECT PASS].include?(t) || names.include?(t) || t.start_with?('no-resolve')
  abort "#{FILE}: rule target #{t} is not a defined group"
end

puts "Validated #{FILE}: #{rules.size} rules, #{names.size} groups, built-in tailnet outbound, no pinned entry."
