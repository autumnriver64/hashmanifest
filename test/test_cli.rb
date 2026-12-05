require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "stringio"
require "hashmanifest"

class TestCLI < Minitest::Test
  def setup
    @directory = Dir.mktmpdir
    File.write(File.join(@directory, "a.txt"), "hello")
  end

  def teardown
    FileUtils.rm_rf(@directory)
  end

  def test_generate_prints_to_stdout
    output = StringIO.new
    error = StringIO.new
    cli = HashManifest::CLI.new(["generate", @directory], output, error)

    assert_equal 0, cli.run
    assert_includes output.string, "a.txt"
  end

  def test_verify_reports_success
    manifest_path = File.join(@directory, "manifest.txt")
    HashManifest::Manifest.new(@directory).generate(output: manifest_path)

    output = StringIO.new
    error = StringIO.new
    cli = HashManifest::CLI.new(["verify", manifest_path], output, error)

    assert_equal 0, cli.run
    assert_includes output.string, "Summary:"
  end

  def test_verify_returns_one_for_changed_file
    manifest_path = File.join(@directory, "manifest.txt")
    HashManifest::Manifest.new(@directory).generate(output: manifest_path)
    File.write(File.join(@directory, "a.txt"), "changed")

    output = StringIO.new
    error = StringIO.new
    cli = HashManifest::CLI.new(["verify", manifest_path], output, error)

    assert_equal 1, cli.run
  end

  def test_unknown_command_returns_two
    cli = HashManifest::CLI.new(["frobnicate"], StringIO.new, StringIO.new)

    assert_equal 2, cli.run
  end
end
