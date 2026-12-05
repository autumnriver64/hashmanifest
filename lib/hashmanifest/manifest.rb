module HashManifest
  class Manifest
    DEFAULT_IGNORES = [".git", ".git/**"].freeze

    attr_reader :root, :algorithm, :ignores

    def initialize(root, algorithm: "sha256", ignores: [])
      @root = File.expand_path(root)
      @algorithm = algorithm.to_s.downcase
      HashManifest.algorithm_class(@algorithm)
      @ignores = Array(ignores)
    end

    def generate(output: nil)
      skip = skip_relative(output)
      files = self.class.collect_files(@root, effective_ignores, skip)

      entries = files.map do |relative_path|
        full_path = File.join(@root, relative_path)
        {
          path: relative_path,
          digest: HashManifest.algorithm_class(@algorithm).file(full_path).hexdigest,
          size: File.size(full_path)
        }
      end

      content = entries.map { |entry| "#{entry[:digest]}  #{entry[:path]}" }.join("\n")
      content += "\n" unless content.empty?

      if output
        output_path = File.expand_path(output)
        output_dir = File.dirname(output_path)
        FileUtils.mkdir_p(output_dir) unless File.directory?(output_dir)
        File.write(output_path, content)
      end

      entries
    end

    def verify(manifest_path, root: nil, strict: false, ignores: [], algorithm: nil)
      manifest_path = File.expand_path(manifest_path)
      base = root ? File.expand_path(root) : File.dirname(manifest_path)
      selected_algorithm = (algorithm || @algorithm).to_s.downcase
      HashManifest.algorithm_class(selected_algorithm)
      verify_ignores = @ignores + Array(ignores)

      lines = File.readlines(manifest_path, chomp: true)
      if lines.first&.lstrip&.start_with?("#")
        if lines.first =~ /algorithm\s*[:=]\s*([A-Za-z0-9]+)/
          selected_algorithm = $1.downcase
          HashManifest.algorithm_class(selected_algorithm)
        end
        lines.shift
      end

      expected = {}
      lines.each_with_index do |raw_line, index|
        line = raw_line.strip
        next if line.empty? || line.start_with?("#")

        parts = line.split(/\s+/, 2)
        raise HashManifest::Error, "invalid manifest line #{index + 1}" unless parts.size == 2

        digest, path = parts
        path = path.sub(/\A\*/, "").strip
        raise HashManifest::Error, "empty path on manifest line #{index + 1}" if path.empty?
        if path.include?("\0") || path.match?(/[\r\n]/) ||
           path.start_with?("/") || path.match?(/\A[A-Za-z]:[\\\/]/) ||
           path.match?(/\A[\\]{2}/) || path.split(%r{[\\/]}).include?("..")
          raise HashManifest::Error, "unsafe path on manifest line #{index + 1}"
        end

        expected[path] = digest.downcase
      end

      result = {
        algorithm: selected_algorithm,
        ok: [],
        changed: [],
        missing: [],
        extra: []
      }

      expected.each do |path, digest|
        full_path = File.join(base, path)
        if !File.file?(full_path) || File.symlink?(full_path)
          result[:missing] << path
        else
          actual_digest = HashManifest.algorithm_class(selected_algorithm).file(full_path).hexdigest
          if actual_digest == digest
            result[:ok] << path
          else
            result[:changed] << path
          end
        end
      end

      if strict
        actual_files = self.class.collect_files(base, verify_ignores + DEFAULT_IGNORES)
        manifest_relative = self.class.relative_path_within(base, manifest_path)
        actual_files.delete(manifest_relative) if manifest_relative
        result[:extra] = (actual_files - expected.keys).sort
      end

      result[:ok].sort!
      result[:changed].sort!
      result[:missing].sort!
      result[:extra].sort!

      result
    end

    def self.collect_files(root, ignores = [], skip_relative = nil)
      root = File.expand_path(root)
      result = []

      Dir.glob(File.join(root, "**", "*"), File::FNM_DOTMATCH).each do |full_path|
        next if File.directory?(full_path)
        next if File.symlink?(full_path)
        next unless File.file?(full_path)

        prefix = root == File::SEPARATOR ? File::SEPARATOR : root + File::SEPARATOR
        next unless full_path.start_with?(prefix)
        relative_path = full_path[prefix.length..]
        next if relative_path.nil? || relative_path.empty?
        relative_path = relative_path.split(File::SEPARATOR).join("/")

        next if skip_relative && relative_path == skip_relative
        next if ignored?(relative_path, ignores)

        result << relative_path
      end

      result.uniq.sort
    end

    def self.ignored?(relative_path, patterns)
      Array(patterns).any? do |raw_pattern|
        pattern = raw_pattern.to_s
        if pattern.end_with?("/")
          relative_path == pattern.chomp("/") || relative_path.start_with?(pattern)
        else
          File.fnmatch?(pattern, relative_path, File::FNM_PATHNAME | File::FNM_DOTMATCH) ||
            File.fnmatch?(pattern, File.basename(relative_path), File::FNM_DOTMATCH)
        end
      end
    end

    def self.relative_path_within(base, path)
      base_path = Pathname.new(File.expand_path(base))
      target_path = Pathname.new(File.expand_path(path))
      relative = target_path.relative_path_from(base_path).to_s
      return nil if relative == "." || relative.start_with?("..") || relative.start_with?("/")

      relative.split(File::SEPARATOR).join("/")
    rescue ArgumentError
      nil
    end

    private

    def effective_ignores
      @ignores + DEFAULT_IGNORES
    end

    def skip_relative(output)
      return nil unless output

      output_path = File.expand_path(output)
      return nil if output_path == @root

      prefix = @root == File::SEPARATOR ? File::SEPARATOR : @root + File::SEPARATOR
      return nil unless output_path.start_with?(prefix)

      relative = Pathname.new(output_path).relative_path_from(Pathname.new(@root)).to_s
      relative.split(File::SEPARATOR).join("/")
    rescue ArgumentError
      nil
    end
  end
end
