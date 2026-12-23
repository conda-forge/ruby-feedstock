#!/bin/bash
set -e
set -x

# Get an updated config.sub and config.guess
cp $BUILD_PREFIX/share/gnuconfig/config.* ./tool

# We don't want to leak the $BUILD_PREFIX into the final output
export CC=$(basename $CC)
export CPP=$(basename $CPP)
export CXX=$(basename $CXX)
export STRIP=$(basename $STRIP)
export OBJDUMP=$(basename $OBJDUMP)
export AS=$(basename $AS)
export AR=$(basename $AR)
export RANLIB=$(basename $RANLIB)
export LD=$(basename $LD)

# we have to use `llvm-nm` instead of `nm` for the ruby build
# because of the Rust YJIT dependency
export NM=llvm-nm

autoconf

./configure \
  --prefix="${PREFIX}" \
  --host="${HOST}" \
  --build="${BUILD}" \
  --disable-install-doc \
  --enable-load-relative \
  --enable-shared \
  --enable-dtrace=no \
  --with-libffi-dir="$PREFIX" \
  --with-libyaml-dir="$PREFIX" \
  --with-openssl-dir="$PREFIX" \
  --with-readline-dir="$PREFIX" \
  --with-zlib-dir="$PREFIX"

make -j ${CPU_COUNT}
# make check works locally on Linux, but not on CI Nodes, issue seems related to IPv6 and closed ports
# make check
make install

if [[ "${target_platform}" == osx-* ]]; then
  # mkmf runs compilers and test programs with this variable set to $PREFIX/lib.
  # DYLD_LIBRARY_PATH makes our libraries (e.g. libiconv) shadow the ones from
  # macOS, which breaks system tools. The fallback variable still lets test
  # programs find libruby, but does not override any library.
  rbconfig=$(ls "${PREFIX}"/lib/ruby/*/*/rbconfig.rb)
  sed -i.bak 's/CONFIG\["LIBPATHENV"\] = "DYLD_LIBRARY_PATH"/CONFIG["LIBPATHENV"] = "DYLD_FALLBACK_LIBRARY_PATH"/' "${rbconfig}"
  rm "${rbconfig}.bak"
  grep -q '"DYLD_FALLBACK_LIBRARY_PATH"' "${rbconfig}"
fi

# Defaults for RubyGems, e.g. where gems are installed
for libdir in "${PREFIX}"/lib/ruby/*.0/rubygems; do
  mkdir -p "${libdir}/defaults"
  cp "${RECIPE_DIR}/operating_system.rb" "${libdir}/defaults/"
done

mkdir -p $PREFIX/etc
mkdir -p $PREFIX/share/rubygems/bin/
ln -s $PREFIX/bin/ruby $PREFIX/share/rubygems/bin/ruby

echo "gemhome: ${PREFIX}/share/rubygems" > $PREFIX/etc/gemrc

# Copy the [de]activate scripts to $PREFIX/etc/conda/[de]activate.d.
# This will allow them to be run on environment activation.
for CHANGE in "activate" "deactivate"
do
    mkdir -p "${PREFIX}/etc/conda/${CHANGE}.d"
    cp "${RECIPE_DIR}/${CHANGE}.sh" "${PREFIX}/etc/conda/${CHANGE}.d/${PKG_NAME}_${CHANGE}.sh"
    cp "${RECIPE_DIR}/${CHANGE}.ps1" "${PREFIX}/etc/conda/${CHANGE}.d/${PKG_NAME}_${CHANGE}.ps1"
done
