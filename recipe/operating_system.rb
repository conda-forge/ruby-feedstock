# Defaults for the conda-forge Ruby, loaded by RubyGems on startup.
module Gem
  class << self
    alias_method :conda_forge_original_default_dir, :default_dir
    alias_method :conda_forge_original_default_bindir, :default_bindir
    alias_method :conda_forge_original_default_path, :default_path
    alias_method :conda_forge_original_default_specifications_dir, :default_specifications_dir

    # Gems live in $PREFIX/share/rubygems, independent of the Ruby version.
    # This is the same directory that the activation scripts set as GEM_HOME,
    # so that gems are also found in environments that are not activated.
    def default_dir
      @conda_forge_default_dir ||= begin
        prefix = RbConfig::CONFIG["prefix"]
        # On Windows, Ruby is installed in $PREFIX/Library
        prefix = File.dirname(prefix) if win_platform? && File.basename(prefix).casecmp?("Library")
        File.join(prefix, "share", "rubygems")
      end
    end

    def default_bindir
      File.join(default_dir, "bin")
    end

    # The gems that are bundled with Ruby stay in lib/ruby/gems
    def default_path
      conda_forge_original_default_path | [default_dir, conda_forge_original_default_dir]
    end

    def default_specifications_dir
      File.join(conda_forge_original_default_dir, "specifications", "default")
    end
  end

  # Explain what is missing before a native extension fails to compile
  pre_install do |installer|
    next if installer.spec.extensions.empty?

    compiler = RbConfig::CONFIG["CC"].to_s.split.first
    missing = [compiler, "make"].compact.reject do |tool|
      ENV["PATH"].to_s.split(File::PATH_SEPARATOR).any? {|dir| File.executable?(File.join(dir, tool)) }
    end
    unless win_platform? || missing.empty?
      installer.alert_warning <<~MSG
        #{installer.spec.name} has a native extension, but #{missing.join(" and ")} cannot be found.
        Install the conda-forge compilers into the environment that contains Ruby:

            conda install -c conda-forge compilers make
            pixi add compilers make
            pixi global install ruby --with compilers --with make
      MSG
    end
  end
end
