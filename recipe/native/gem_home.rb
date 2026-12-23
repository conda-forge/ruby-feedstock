# Gems must be installed to and loaded from $PREFIX/share/rubygems, also when
# the environment is not activated and GEM_HOME is not set.
require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

CLEAN = { "GEM_HOME" => nil, "GEM_PATH" => nil, "RUBYOPT" => nil }
# Does not look for `gem` in PATH, which is a batch file on Windows
GEM = [RbConfig.ruby, "-r", "rubygems/gem_runner", "-e", "Gem::GemRunner.new.run(ARGV)"]

def run(*cmd, env: {})
  out, status = Open3.capture2e(CLEAN.merge(env), *cmd)
  [out, status.success?]
end

def run!(*cmd)
  out, ok = run(*cmd)
  abort "failed: #{cmd.join(" ")}\n#{out}" unless ok
  out.strip
end

def make_gem(name, files, extensions = [])
  files.each { |path, text| FileUtils.mkdir_p(File.dirname(path)); File.write(path, text) }
  spec = Gem::Specification.new(name, "1.0.0") do |s|
    s.summary = s.description = "test"
    s.authors = ["test"]
    s.homepage = "https://example.com"
    s.license = "MIT"
    s.files = files.keys
    s.extensions = extensions
  end
  File.write("#{name}.gemspec", spec.to_ruby)
  run!(*GEM, "build", "#{name}.gemspec")
end

# the gems bundled with Ruby are still found
run!(RbConfig.ruby, "-e", "gem 'minitest'; require 'minitest'; require 'json'; require 'bundler'")

Dir.mktmpdir do |dir|
  Dir.chdir(dir) do
    make_gem("cf_pure_test", { "lib/cf_pure_test.rb" => "CF_PURE_TEST = 1\n" })
    run!(*GEM, "install", "-N", "-l", "cf_pure_test-1.0.0.gem")

    # the directory may not exist before the first gem is installed
    gem_dir = File.realpath(run!(RbConfig.ruby, "-e", "puts Gem.dir"))
    expected = File.join(File.realpath(ENV.fetch("PREFIX")), "share", "rubygems")
    abort "gem dir is #{gem_dir}, not #{expected}" unless gem_dir.casecmp?(expected)

    run!(RbConfig.ruby, "-e", "require 'cf_pure_test'")
    run!(*GEM, "uninstall", "-x", "cf_pure_test")

    # a missing compiler is explained
    unless Gem.win_platform?
      make_gem("cf_ext_test", { "ext/extconf.rb" => "require 'mkmf'\nabort 'no compiler' unless have_header('stdio.h')\ncreate_makefile('cf_ext_test')\n" }, ["ext/extconf.rb"])
      out, ok = run(*GEM, "install", "-N", "-l", "cf_ext_test-1.0.0.gem", env: { "PATH" => dir })
      abort "expected a failure without a compiler" if ok
      abort "no hint about the compilers:\n#{out}" unless out.include?("conda-forge compilers")
    end
  end
end
puts "gem home ok"
