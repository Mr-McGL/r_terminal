@echo off
setlocal

set APP_DIR=%~dp0
set ENV_DIR=%APP_DIR%env

set PATH=%ENV_DIR%;%ENV_DIR%\Library\bin;%ENV_DIR%\Scripts;%ENV_DIR%\bin;%ENV_DIR%\Lib\R\bin;%ENV_DIR%\Lib\R\bin\x64;%PATH%

"%ENV_DIR%\Lib\R\bin\x64\Rterm.exe" --vanilla

endlocal