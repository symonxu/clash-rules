#!/usr/bin/env ruby
# 2026-12-13：Clash.app（Hako）极速云替代版校验。
# 花云故障期间沿用同一套规则：rules 必须与对应花云版逐条相同，
# 只允许分组里的节点名换成极速云命名（日本_01…08、台湾_01…05、美国_01…08、韩国01/02）。
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require 'yaml'

def validate_clash_jsy(root)
  {
    'XM-Clash-Hako-JSY.yaml' => 'XM-Clash-Hako.yaml',
    'XM-Clash-iOS-JSY.yaml' => 'XM-Clash-iOS.yaml'
  }.each do |file, parent_file|
    path = File.join(root, file)
    parent_path = File.join(root, parent_file)
    abort "#{file} missing" unless File.exist?(path)
    raw = File.read(path)
    clash = YAML.safe_load(raw)
    parent = YAML.safe_load(File.read(parent_path))
    code = raw.lines.reject { |l| l.strip.start_with?('#') }.join

    abort "#{file}: mode must be rule" unless clash['mode'] == 'rule'
    abort "#{file}: ipv6 must be false" unless clash['ipv6'] == false
    abort "#{file}: must not contain a tun block" if clash.key?('tun')
    abort "#{file}: must not pin a Flower entry (no hosts)" if clash.key?('hosts')
    abort "#{file}: must not define proxies (nodes come from the subscription source)" if clash.key?('proxies')
    abort "#{file}: must not contain a built-in tailscale outbound" if code.match?(/type:\s*tailscale/)
    abort "#{file}: must not contain a real Tailscale auth key" if code.include?('tskey-')

    # 规则必须与对应花云版逐条相同（只有分组节点名不同）
    abort "#{file}: rules must match #{parent_file} byte for byte" unless clash['rules'] == parent['rules']

    groups = clash['proxy-groups']
    abort "#{file}: proxy-groups missing" unless groups.is_a?(Array)
    names = groups.map { |g| g['name'] }
    abort "#{file}: groups must match #{parent_file} (found #{names.inspect})" unless names == parent['proxy-groups'].map { |g| g['name'] }

    select_filter = '(^| )日本_0[1-4]$`(^| )台湾_0[2-3]$`(^| )美国_0[6-7]$`(^| )韩国02$'
    %w[XM-AI工具 XM-日常上网].each do |gname|
      g = groups.find { |x| x['name'] == gname }
      abort "#{file}: #{gname} must be a select group" unless g['type'] == 'select'
      abort "#{file}: #{gname} must use include-all" unless g['include-all'] == true
      abort "#{file}: #{gname} must list 日本_01-04 + 台湾_02/03 + 美国_06/07 + 韩国02" unless g['filter'] == select_filter
    end

    update = groups.find { |g| g['name'] == 'XM-系统更新' }
    abort "#{file}: XM-系统更新 must only contain DIRECT" unless update['proxies'] == ['DIRECT']

    groups.each do |g|
      next unless g['proxies'].is_a?(Array)
      abort "#{file}: group #{g['name']} must not contain Hong Kong nodes" if g['proxies'].any? { |n| n =~ /香港|HK|Hong ?Kong|🇭🇰/ }
      abort "#{file}: group #{g['name']} must not contain traffic/expire rows" if g['proxies'].any? { |n| n =~ /剩余|流量|套餐|到期|Traffic|Expire/ }
    end

    # 极速云命名：分组与 filter 里不得残留花云命名
    if code.match?(/日本标准 IEPL 专线|台湾高级 IEPL 专线|美国标准 IEPL 专线|韩国标准 IEPL 专线/)
      abort "#{file}: must not reference 花云 node names"
    end

    if file.end_with?('iOS-JSY.yaml')
      tailnet = groups.find { |g| g['name'] == 'TAILNET' }
      abort "#{file}: TAILNET must be a select group with exactly TS-iPhone" unless tailnet['type'] == 'select' && tailnet['proxies'] == ['TS-iPhone']
      %w[DOMAIN-SUFFIX,ts.net,TAILNET IP-CIDR,100.64.0.0/10,TAILNET,no-resolve].each do |r|
        abort "#{file}: missing rule #{r}" unless clash['rules'].include?(r)
      end
      ['DOMAIN-SUFFIX,ts.net,DIRECT', 'IP-CIDR,100.64.0.0/10,DIRECT,no-resolve'].each do |r|
        abort "#{file}: must not keep DIRECT tailnet rule #{r}" if clash['rules'].include?(r)
      end
      abort "#{file}: must not contain macOS PROCESS-NAME rules" if clash['rules'].any? { |r| r.start_with?('PROCESS-NAME,') }
    else
      %w[DOMAIN-SUFFIX,ts.net,DIRECT IP-CIDR,100.64.0.0/10,DIRECT,no-resolve].each do |r|
        abort "#{file}: missing rule #{r}" unless clash['rules'].include?(r)
      end
    end

    puts "Validated #{file}: #{clash['rules'].size} rules identical to #{parent_file}, 极速云 node names, #{names.size} groups."
  end
end

validate_clash_jsy(File.expand_path('..', __dir__))
