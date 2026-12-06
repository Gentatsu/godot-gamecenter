#!/usr/bin/env python
# scons platform=ios|macos target=template_debug|template_release api_version=4.7 (GODOT_CPP=godot-cpp checkout)
import os

env = SConscript(os.environ.get("GODOT_CPP", "godot-cpp") + "/SConstruct").Clone()
name = "GodotGameCenter"
kind = "debug" if env["target"] == "template_debug" else "release"
frameworks = ["Foundation", "GameKit", "UIKit"] if env["platform"] == "ios" else []
flags = sum((["-framework", f] for f in frameworks), [])
env.Append(CCFLAGS=["-fobjc-arc"], SHLINKFLAGS=flags + ["-install_name", f"@rpath/{name}.framework/{name}"])
lib = env.SharedLibrary(f"build/{env['platform']}/{kind}/{name}", source=["src/game_center.mm"], SHLIBPREFIX="", SHLIBSUFFIX="")
env.NoCache(lib)
Default(lib)
