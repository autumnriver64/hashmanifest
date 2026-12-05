require "optparse"

module HashManifest
  class CLI
    def initialize(argv, output = $stdout, error = $stderr)
      @argv = argv.dup
      @output = output
      @error = error
    end

    def run
      command = @argv.shift

      case command
      when nil, "help", "--help", "-h"
        print_help
        0
      when "version", "--version"
        @output.puts "hashmanifest #{VERSION}"
        0
      when "generate"
        run_generate
      when "verify"
        run_verify
      else
        raise Error, "unknown command: #{command}"
      end
    rescue HashManifest::Error, OptionParser::ParseError, Errno::SystemCallError, IOError, ArgumentError => error
      @error.puts "hashmanifest: #{error.message}"
      2
    end

    private

    def run_generate
      options = {
        algorithm: "sha256",
        ignores: [],
        output: nil
      }

      parser = OptionParser.new do |opts|
        opts.banner = "Usage: hashmanifest generate [DIRECTORY] [options]"
        opts.on("-a", "--algorithm NAME", "Digest algorithm: sha256, sha1, or md5") do |value|
          options[:algorithm] = value
        end
        opts.on("-o", "--output FILE", "Write the manifest to FILE") do |value|
          options[:output] = value
        end
        opts.on("-i", "--ignore PATTERN", "Ignore paths matching PATTERN") do |value|
          options[:ignores] << value
        end
      end

      parser.parse!(@argv)
      root = @argv.shift || "."
      raise Error, "unexpected argument: #{@argv.first}" unless @argv.empty?

      manifest = Manifest.new(root, algorithm: options[:algorithm], ignores: options[:ignores])
      entries = manifest.generate(output: options[:output])

      if options[:output].nil?
        entries.each { |entry| @output.puts "#{entry[:digest]}  #{entry[:path]}" }
      else
        @output.puts "Generated #{entries.size} entr#{entries.size == 1 ? "y" : "ies"} in #{options[:output]}"
      end

      0
    end

    def run_verify
      options = {
        algorithm: nil,
        ignores: [],
        strict: false
      }

      parser = OptionParser.new do |opts|
        opts.banner = "Usage: hashmanifest verify MANIFEST [DIRECTORY] [options]"
        opts.on("-a", "--algorithm NAME", "Digest algorithm used by the manifest") do |value|
          options[:algorithm] = value
        end
        opts.on("-i", "--ignore PATTERN", "Ignore paths matching PATTERN") do |value|
          options[:ignores] << value
        end
        opts.on("--strict", "Report files that are not listed in the manifest") do
          options[:strict] = true
        end
      end

      parser.parse!(@argv)
      manifest_path = @argv.shift
      raise Error, "manifest path is required" if manifest_path.nil? || manifest_path.empty?

      root = @argv.shift
      raise Error, "unexpected argument: #{@argv.first}" unless @argv.empty?

      manifest = Manifest.new(root || ".", algorithm: options[:algorithm] || "sha256", ignores: options[:ignores])
      result = manifest.verify(
        manifest_path,
        root: root,
        strict: options[:strict],
        ignores: options[:ignores],
        algorithm: options[:algorithm]
      )

      result[:ok].each { |path| @output.puts "OK       #{path}" }
      result[:changed].each { |path| @output.puts "CHANGED  #{path}" }
      result[:missing].each { |path| @output.puts "MISSING  #{path}" }
      result[:extra].each { |path| @output.puts "EXTRA    #{path}" }

      @output.puts format(
        "Summary: %d ok, %d changed, %d missing, %d extra",
        result[:ok].size,
        result[:changed].size,
        result[:missing].size,
        result[:extra].size
      )

      result[:changed].empty? && result[:missing].empty? && result[:extra].empty? ? 0 : 1
    end

    def print_help
      @output.puts <<~HELP
        Usage: hashmanifest COMMAND [options]

        Commands:
          generate [DIRECTORY]   Create a manifest for DIRECTORY (default: .)
          verify MANIFEST [DIR]  Verify DIR (default: manifest directory) against MANIFEST
          help                   Show this help
          version                Show the version

        Generate options:
          -a, --algorithm NAME   sha256 (default), sha1, or md5
          -o, --output FILE      Write manifest to FILE instead of stdout
          -i, --ignore PATTERN   Ignore matching paths

        Verify options:
          -a, --algorithm NAME   Algorithm used to create the manifest
          -i, --ignore PATTERN   Ignore matching paths
          --strict               Report files not listed in the manifest
      HELP
    end
  end
end
