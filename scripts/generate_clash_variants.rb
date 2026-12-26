#!/usr/bin/env ruby
# Generate the two Clash.app profiles from the HY baseline. Shadowrocket is independent.
require 'yaml'

module ClashVariants
  ROOT = File.expand_path('..', __dir__).freeze
  SOURCE = 'XM-Clash-HY.yaml'.freeze
  VARIANTS = {
    hako: ['clash-HY-Mac.yaml', 'Mac：系统 Tailscale，保留 QUIC 拦截。'],
    ios: ['clash-HY-IOS.yaml', 'iPhone / iPad：内置 TS-iPhone，保留 QUIC（HTTP/3）。']
  }.freeze
  GROUPS_WITH_EXTRA_JAPAN = %w[XM-AI工具 XM-日常上网].freeze
  QUIC = 'AND,((NETWORK,UDP),(DST-PORT,443)),REJECT'.freeze
  TAILNET_SUFFIX = '+.ts.net'.freeze
  CONTROL_RULES = %w[DOMAIN-SUFFIX,tailscale.com,DIRECT DOMAIN-SUFFIX,tailscale.io,DIRECT].freeze
  HY_TAILNET_RULES = [
    'PROCESS-NAME,io.tailscale.ipn.macsys.network-extension,DIRECT',
    'PROCESS-NAME,Tailscale,DIRECT',
    *CONTROL_RULES,
    'DOMAIN-SUFFIX,ts.net,DIRECT',
    'IP-CIDR,100.64.0.0/10,DIRECT,no-resolve'
  ].freeze
  HAKO_TAILNET_RULES = [
    HY_TAILNET_RULES[0],
    'PROCESS-NAME,IPNExtension,DIRECT',
    HY_TAILNET_RULES[1],
    'PROCESS-NAME,tailscaled,DIRECT',
    'DOMAIN-SUFFIX,ts.net,DIRECT',
    *CONTROL_RULES,
    'IP-CIDR,100.64.0.0/10,DIRECT,no-resolve',
    'DST-PORT,41641,DIRECT'
  ].freeze
  IOS_TAILNET_RULES = [
    *CONTROL_RULES,
    'DOMAIN-SUFFIX,ts.net,TAILNET',
    'IP-CIDR,100.64.0.0/10,TAILNET,no-resolve'
  ].freeze

  def self.anchor(list, value)
    abort "#{SOURCE}: expected exactly one #{value.inspect}" unless list.count(value) == 1
    list.index(value)
  end

  def self.build(source, variant)
    config = YAML.safe_load(source)
    config.delete('tun') # Apple Network Extension owns the tunnel.
    dns = config.fetch('dns')
    filters = dns.fetch('fake-ip-filter')
    policies = dns.fetch('nameserver-policy')
    ts_index = anchor(filters, TAILNET_SUFFIX)
    magic_dns = policies.delete(TAILNET_SUFFIX)
    abort "#{SOURCE}: missing MagicDNS policy for #{TAILNET_SUFFIX}" unless magic_dns

    groups = config.fetch('proxy-groups')
    GROUPS_WITH_EXTRA_JAPAN.each do |name|
      group = groups.fetch(anchor(groups.map { |g| g.fetch('name') }, name))
      nodes = group.fetch('proxies')
      # Both Apple profiles add Japan 2 after 1 and Japan 4 after 3.
      [1, 3].each do |number|
        prefix = '🇯🇵 日本标准 IEPL 专线 '
        nodes.insert(anchor(nodes, "#{prefix}#{number}") + 1, "#{prefix}#{number + 1}")
      end
    end

    rules = config.fetch('rules')
    quic_index = anchor(rules, QUIC)
    unless rules.slice(quic_index + 1, HY_TAILNET_RULES.size) == HY_TAILNET_RULES
      abort "#{SOURCE}: Tailnet block changed after QUIC; review both Apple variants"
    end
    case variant
    when :hako
      filters.insert(ts_index + 1, '+.tailscale.com')
      dns['nameserver-policy'] = { TAILNET_SUFFIX => magic_dns }.merge(policies)
      # Mac: system Tailnet exceptions precede LAN and QUIC rules.
      rules.slice!(quic_index + 1, HY_TAILNET_RULES.size)
      rules.unshift(*HAKO_TAILNET_RULES)
    when :ios
      filters.delete_at(ts_index)
      groups << { 'name' => 'TAILNET', 'type' => 'select', 'proxies' => ['TS-iPhone'] }
      # iOS: keep HTTP/3 for media and delegate Tailnet to the in-app node.
      rules[quic_index, HY_TAILNET_RULES.size + 1] = IOS_TAILNET_RULES
    else
      raise ArgumentError, "unknown variant: #{variant}"
    end
    config
  end

  # Compare ordered entries as well as values, without depending on Psych's YAML formatting.
  def self.ordered(value)
    case value
    when Hash then value.map { |key, item| [key, ordered(item)] }
    when Array then value.map { |item| ordered(item) }
    else value
    end
  end

  def self.run(check:)
    source = File.read(File.join(ROOT, SOURCE), encoding: 'UTF-8')
    outputs = VARIANTS.map { |variant, (file, note)| [file, note, build(source, variant)] }
    outputs.each do |file, note, expected|
      path = File.join(ROOT, file)
      if check
        actual = File.file?(path) && YAML.safe_load(File.read(path, encoding: 'UTF-8'))
        unless actual.eql?(expected) && ordered(actual).eql?(ordered(expected))
          abort "#{file}: out of sync; run ruby scripts/generate_clash_variants.rb"
        end
      else
        header = "# 由 scripts/generate_clash_variants.rb 生成，请勿手改。基准：#{SOURCE}。\n# #{note}\n"
        File.write(path, header + YAML.dump(expected, line_width: -1), encoding: 'UTF-8')
        puts "Generated #{file}"
      end
    end
    puts 'Validated Clash variants against the HY baseline.' if check
  end
end

if $PROGRAM_NAME == __FILE__
  abort 'Usage: ruby scripts/generate_clash_variants.rb [--check]' unless [[], ['--check']].include?(ARGV)
  ClashVariants.run(check: ARGV == ['--check'])
end
