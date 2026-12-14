#!/bin/bash
# Legato Klav – bygg programmet på din egen Mac.
# Kör i Terminal:  curl -fsSL https://raw.githubusercontent.com/johangustavsson81-prog/legato-klav/main/bygg-mac.sh | bash
# Tar 30–90 minuter beroende på dator. Datorn kan användas under tiden.
set -e
say() { printf "\n\033[1;34m==> %s\033[0m\n" "$1"; }

say "1/6 Kontrollerar utvecklarverktyg (Xcode Command Line Tools)"
if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  echo "Ett fönster för att installera utvecklarverktygen har öppnats. Klicka Installera, vänta tills det är klart och kör sedan samma kommando igen."
  exit 1
fi

say "2/6 Kontrollerar Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew saknas. Installera det med kommandot på https://brew.sh (klistra in i Terminal), och kör sedan detta skript igen."
  exit 1
fi
brew install cmake ninja wget p7zip git >/dev/null

WORK="$HOME/LegatoKlav-bygge"
mkdir -p "$WORK"; cd "$WORK"

say "3/6 Hämtar källkoden"
if [ -d legato-klav/.git ]; then git -C legato-klav pull --ff-only; else git clone --depth 1 https://github.com/johangustavsson81-prog/legato-klav.git; fi
cd legato-klav

say "4/6 Hämtar Qt och övriga bibliotek (cirka 1 GB)"
QT_DIR="$HOME/Qt/6.10.2/macos"
if [ ! -x "$QT_DIR/bin/qmake" ]; then
  wget -q --show-progress -O /tmp/qt.7z 'https://github.com/cbjeukendrup/musescore_build_qt/releases/download/v21960860930/Qt-6.10.2-macOS-10.15.7z'
  7z x -y /tmp/qt.7z -o"$QT_DIR" >/dev/null; rm /tmp/qt.7z
fi
if [ ! -d "$HOME/musescore_deps_macos" ]; then
  wget -q --show-progress -O /tmp/deps.tar.gz https://raw.githubusercontent.com/cbjeukendrup/musescore_deps/main/musescore_deps_macos.tar.gz
  mkdir -p "$HOME/musescore_deps_macos"; tar xf /tmp/deps.tar.gz -C "$HOME/musescore_deps_macos"; rm /tmp/deps.tar.gz
fi
export PATH="$QT_DIR/bin:$PATH" QT_ROOT_DIR="$QT_DIR" QT_PLUGIN_PATH="$QT_DIR/plugins" QML2_IMPORT_PATH="$QT_DIR/qml"

say "5/6 Bygger Legato Klav (detta tar längst tid)"
MUSESCORE_MACOS_DEPS_PATH="$HOME/musescore_deps_macos" \
CMAKE_OSX_ARCHITECTURES="$(uname -m)" \
MUSESCORE_INSTALL_DIR="../applebuild" \
MUSE_APP_BUILD_MODE=release \
MUSESCORE_BUILD_NUMBER=1 \
MUSESCORE_REVISION="$(git rev-parse --short=7 HEAD)" \
MUSESCORE_BUILD_CRASHPAD_CLIENT=OFF \
MUSESCORE_BUILD_VST_MODULE=ON \
MUSESCORE_BUILD_WEBSOCKET=ON \
bash ./ninja_build.sh -t installrelwithdebinfo

say "6/6 Paketerar och installerar i Program"
APP=applebuild/mscore.app
macdeployqt "$APP" -qmldir=. -executable="$APP/Contents/PlugIns/MuseScoreQuickLookPreviewExtension.appex/Contents/MacOS/MuseScoreQuickLookPreviewExtension" || macdeployqt "$APP" -qmldir=.
find "$APP/Contents" -type d -name "*.dSYM" -exec rm -r {} + || true
if [ -d "$APP/Contents/Resources/qml" ]; then mv "$APP/Contents/Resources/qml" "$APP/Contents/Resources/qml_mu"; sed -i '' 's:Resources/qml:Resources/qml_mu:g' "$APP/Contents/Resources/qt.conf"; fi
codesign --force --deep -s - "$APP"
rm -rf "/Applications/Legato Klav.app"
cp -R "$APP" "/Applications/Legato Klav.app"
say "Klart! Legato Klav finns nu i mappen Program."
open "/Applications/Legato Klav.app"
