require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "hashmanifest"

class TestManifest < Minitest::Test
  def setup
    @directory = Dir.mktmpdir
    File.write(File.join(@directory, "a.txt"), "hello")
    FileUtils.mkdir_p(File.join(@directory, "sub"))
    File.write(File.join(@directory, "sub", "b.txt"), "world")
  end

  def teardown
    FileUtils.rm_rf(@directory)
  end

  def test_generate_writes_sorted_entries
    manifest_path = File.join(@directory, "manifest.txt")
    manifest = HashManifest::Manifest.new(@directory)

    entries = manifest.generate(output: manifest_path)

    assert_equal ["a.txt", "sub/b.txt"], entries.map { |entry| entry[:path] }
    assert_equal 2, File.readlines(manifest_path).size
  end

  def test_verify_detects_changed_and_missing_files
    manifest_path = File.join(@directory, "manifest.txt")
    HashManifest::Manifest.new(@directory).generate(output: manifest_path)

    File.write(File.join(@directory, "a.txt"), "changed")
    FileUtils.rm_f(File.join(@directory, "sub", "b.txt"))

    result = HashManifest::Manifest.new(@directory).verify(manifest_path)

    assert_equal ["a.txt"], result[:changed]
    assert_equal ["sub/b.txt"], result[:missing]
    assert_empty result[:ok]
  end

  def test_strict_detects_extra_files
    manifest_path = File.join(@directory, "manifest.txt")
    HashManifest::Manifest.new(@directory).generate(output: manifest_path)
    File.write(File.join(@directory, "extra.txt"), "unexpected")

    result = HashManifest::Manifest.new(@directory).verify(manifest_path, strict: true)

    assert_equal ["extra.txt"], result[:extra]
  end

  def test_ignore_pattern
    manifest_path = File.join(@directory, "manifest.txt")
    manifest = HashManifest::Manifest.new(@directory, ignores: ["sub/*"])

    entries = manifest.generate(output: manifest_path)

    assert_equal ["a.txt"], entries.map { |entry| entry[:path] }
  end

  def test_md5_manifest_round_trips
    manifest_path = File.join(@directory, "manifest.txt")
    HashManifest::Manifest.new(@directory, algorithm: "md5").generate(output: manifest_path)

    result = HashManifest::Manifest.new(@directory, algorithm: "md5").verify(manifest_path)

    assert_equal 2, result[:ok].size
    assert_empty result[:changed]
    assert_empty result[:missing]
  end
end
