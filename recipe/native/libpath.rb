require "mkmf"

# mkmf must be able to run programs linked to libruby
abort "cannot run a program linked to libruby" unless try_run(<<~C)
  #include <ruby.h>
  #include <ruby/version.h>
  int main(void) { return ruby_api_version[0] > 0 ? 0 : 1; }
C

# but must not let our libraries shadow the ones from macOS
abort "DYLD_LIBRARY_PATH is set" if RbConfig::CONFIG["LIBPATHENV"] == "DYLD_LIBRARY_PATH"
