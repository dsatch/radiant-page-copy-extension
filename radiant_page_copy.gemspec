require_relative "lib/radiant_page_copy/version"

Gem::Specification.new do |spec|
  spec.name        = "radiant_page_copy"
  spec.version     = RadiantPageCopy::VERSION
  spec.authors     = [ "Andrea Franz", "Dean Satchell" ]
  spec.homepage    = "https://github.com/dsatch/radiant-page-copy-extension"
  spec.summary     = "Copy Radiant CMS pages, with or without their children."
  spec.description = "A Rails engine for Radiant CMS on Rails 8, based on the copy actions of " \
                     "the copy_move extension. It copies a page, a page and its children, or a " \
                     "whole branch, with its parts and fields, to a new parent."
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.3"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"]   = "#{spec.homepage}/blob/master/CHANGELOG.md"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,lib}/**/*", "CHANGELOG.md", "LICENSE", "README.md"]
  end

  spec.add_dependency "rails", ">= 8.0", "< 9"
end
