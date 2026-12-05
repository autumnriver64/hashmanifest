require "digest"
require "fileutils"
require "pathname"

module HashManifest
  VERSION = "0.1.0"

  ALGORITHMS = {
    "sha256" => Digest::SHA256,
    "sha1" => Digest::SHA1,
    "md5" => Digest::MD5
  }.freeze

  class Error < StandardError; end

  def self.algorithm_class(name)
    ALGORITHMS[name.to_s.downcase] || raise(Error, "unknown algorithm: #{name}")
  end
end

require_relative "hashmanifest/manifest"
require_relative "hashmanifest/cli"
