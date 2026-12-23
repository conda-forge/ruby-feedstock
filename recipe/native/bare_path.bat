@echo off
:: The extensions must find their DLLs next to ruby.exe, without help from PATH
setlocal
set "PATH=%SystemRoot%\System32;%SystemRoot%"
"%PREFIX%\Library\bin\ruby.exe" -r openssl -r fiddle -r yaml -r zlib -e "puts OpenSSL::OPENSSL_LIBRARY_VERSION"
exit /b %errorlevel%
