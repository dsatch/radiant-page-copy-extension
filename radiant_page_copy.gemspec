require_relative "lib/radiant_page_copy/version"

Gem::Specification.new do |spec|
  spec.name        = "radiant_page_copy"
  spec.version     = RadiantPageCopy::VERSION
  spec.authors     = [ "Andrea Franz", "Dean Satchell" ]
  spec.homepage    = "https://github.com/dsatch/radiant-page-copy-extension"
  spec.summary     = "Copy Radiant CMS pages, with or without their children."
  spec.description = "Radiant CMS extension that copies a page, a page and its children, or a whole branch " \
                     "to another place in the page tree, based on the copy_move extension."
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.3"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  spec.add_dependency "radiant"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config}/**/*", "lib/**/*", "CHANGELOG.md", "LICENSE", "README.md"]
  end
end
