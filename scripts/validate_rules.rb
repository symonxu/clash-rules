#!/usr/bin/env ruby
require_relative 'generate_clash_variants'
ClashVariants.run(check: true)
load File.expand_path('validate_clash.rb', __dir__)
load File.expand_path('validate_shadowrocket.rb', __dir__)
load File.expand_path('validate_clash_hako.rb', __dir__)
load File.expand_path('validate_clash_ios.rb', __dir__)
load File.expand_path('validate_urls.rb', __dir__)
