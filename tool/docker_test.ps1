# Runs `flutter test` in Linux (Docker) because Windows Smart App Control blocks flutter_tester.exe.
# Usage:  tool\docker_test.ps1                 # whole suite
#         tool\docker_test.ps1 test\ui         # some paths
#         tool\docker_test.ps1 -Icons          # render assets/icon/*.png from the logo
# The project is copied into the container, so Windows' .dart_tool and build folders are never touched.
param([switch]$Icons, [Parameter(ValueFromRemainingArguments = $true)][string[]]$Paths)

$root = Split-Path $PSScriptRoot -Parent
$targets = if ($Icons) { 'tool/render_icon_test.dart' } elseif ($Paths) { ($Paths -replace '\\', '/') -join ' ' } else { '' }
$copy = "tar -C /src --exclude=./.dart_tool --exclude=./build --exclude=./android --exclude=./.git --exclude=./.idea -cf - . | tar -xf - -C /work"
$iconArgs = if ($Icons) { @('-v', "${root}\assets\icon:/icon-out", '-e', 'ICON_OUT=/icon-out') } else { @() }

docker run --rm -v "${root}:/src:ro" -v pocketcap-pub-cache:/root/.pub-cache @iconArgs pocketcap-test:3.47.9 `
  bash -c "$copy && flutter pub get > /dev/null && flutter test $targets"
exit $LASTEXITCODE
