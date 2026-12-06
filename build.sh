#!/bin/sh
# Builds addons/godot-gamecenter/bin: {debug,release}/GodotGameCenter.framework for iOS arm64, macos/ (empty desktop stub).
set -eu
cd "$(dirname "$0")"
GODOT_CPP=${GODOT_CPP:-godot-cpp}
GODOT_CPP_REV=8f5fd84de8d5f533c5f72bb438e9e5cb8b029137
[ -d "$GODOT_CPP" ] || { git clone -q https://github.com/godotengine/godot-cpp "$GODOT_CPP"; git -C "$GODOT_CPP" checkout -q $GODOT_CPP_REV; }
export GODOT_CPP
# Keep the build machine's paths out of the binaries (__FILE__ in error messages).
export CCC_OVERRIDE_OPTIONS="+-ffile-prefix-map=$PWD/= +-ffile-prefix-map=$(cd "$GODOT_CPP" && pwd)/=godot-cpp/"
name=GodotGameCenter
pack() { # platform kind out
  rm -rf "$3"
  mkdir -p "$3"
  cp "build/$1/$2/$name" "$3/$name"
  sed "s/@NAME@/$name/g" Info.plist.in > "$3/Info.plist"
}
for kind in debug release; do
  scons -j"$(sysctl -n hw.ncpu)" platform=ios arch=arm64 target=template_$kind api_version=4.7 ios_min_version=17.0
  pack ios $kind addons/godot-gamecenter/bin/$kind/$name.framework
done
scons -j"$(sysctl -n hw.ncpu)" platform=macos arch=universal target=template_debug api_version=4.7
pack macos debug addons/godot-gamecenter/bin/macos/$name.framework
