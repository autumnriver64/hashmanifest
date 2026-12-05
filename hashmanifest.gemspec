require_relative "lib/hashmanifest"

Gem::Specification.new do |spec|
  spec.name = "hashmanifest"
  spec.version = HashManifest::VERSION
  spec.summary = "Generate and verify file integrity manifests"
  spec.description = "A small Ruby CLI for creating and verifying directory file manifests."
  spec.authors = ["HashManifest Contributors"]
  spec.license = "MIT"
  spec.files = Dir["lib/**/*.rb", "bin/*", "README.md", "LICENSE"]
  spec.bindir = "bin"
  spec.executables = ["hashmanifest"]
  spec.require_paths = ["lib"]
end
