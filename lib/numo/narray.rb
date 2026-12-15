require "numo/narray.#{RUBY_PLATFORM.include?('darwin') ? 'bundle' : 'so'}"
require "numo/narray/extra"
require "numo/narray/numpy"
