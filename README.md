# hashmanifest

`hashmanifest` is a small Ruby command-line tool for generating and verifying file integrity manifests. It recursively scans a directory, computes a digest for each file, and writes a sorted manifest that can later be used to detect changed, missing, or unexpected files.

## Features

- Generate manifests using SHA-256, SHA-1, or MD5.
- Verify files against an existing manifest.
- Detect changed and missing files.
- Optionally detect extra files with `--strict`.
- Ignore paths with glob patterns.
- Write manifests in a `sha256sum`-compatible two-space format.

## Installation

Clone the repository and run the executable directly:

```sh
git clone https://github.com/autumnriver64/hashmanifest.git
cd hashmanifest
chmod +x bin/hashmanifest
```

Ruby 3.0 or newer is recommended.

## Usage

Generate a manifest for the current directory:

```sh
./bin/hashmanifest generate . -o manifest.txt
```

Generate a manifest using SHA-1:

```sh
./bin/hashmanifest generate src --algorithm sha1 --output src.manifest
```

Verify a directory against its manifest:

```sh
./bin/hashmanifest verify manifest.txt
```

Verify with a different root directory:

```sh
./bin/hashmanifest verify manifest.txt ./release --strict
```

Ignore generated files or directories:

```sh
./bin/hashmanifest generate . --ignore '*.log' --ignore 'tmp/**' -o manifest.txt
```

When no output file is given, manifest lines are written to standard output:

```sh
./bin/hashmanifest generate .
```

## Manifest format

Each non-empty line has the form:

```text
<digest>  <relative/path>
```

Example:

```text
2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824  hello.txt
```

## Exit status

- `0`: command succeeded; for `verify`, no changed, missing, or extra files were found.
- `1`: verification found one or more problems.
- `2`: invalid arguments or an I/O error occurred.

## Development

Run the test suite:

```sh
rake test
```

Run a single check manually:

```sh
ruby -Ilib bin/hashmanifest generate . -o /tmp/manifest.txt
ruby -Ilib bin/hashmanifest verify /tmp/manifest.txt .
```

## License

MIT
