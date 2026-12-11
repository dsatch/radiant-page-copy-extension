module RadiantPageCopy
  class Engine < ::Rails::Engine
    # RadiantPageCopy::Copyable in app/models/concerns is autoloaded. Nothing is
    # mixed in automatically: the host's Page model opts in by including it.
  end
end
