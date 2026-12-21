# iOS Examples and Showcases (`apps/cesdk_swift_examples`)

First-time setup: `./scripts/dev/setup-ios-dev.sh`, after installing Xcode.

Xcode projects are generated from YAML specs. Never edit a `.xcodeproj`; run `make` again after adding or removing
files.

For UI work without engine changes, try these in order:

```bash
make generateWithLocalUI                              # local IMGLYUI, published engine
make downloadNightlyEngine generateWithLocalEngine    # published engine is too old for the UI
```

`downloadNightlyEngine` fetches the newest nightly, so a branch behind `develop` may not compile against it. Download a
dated nightly whose commit is in your branch. Copy its link from the run summary of the nightly Apple job:
`https://ubique.img.ly/develop/xcframework/<DD>/IMGLYEngine-develop-<short sha>.xcframework.zip`. Unzip it to
`bindings/apple/develop/IMGLYEngine-swift/` as `downloadNightlyEngine` does, then delete the `ModuleCache.noindex` folder of your derived data and run
`make generateWithLocalEngine` alone. Otherwise Xcode can keep the modules of the old engine and report false
"ambiguous use" errors. Another `downloadNightlyEngine` replaces it with the newest nightly. A day folder is replaced one month later.

If both `make` commands fail, build the engine from source with `bindings/apple/generate_xcode_project.py` (see
`bindings/apple/DEVELOPMENT.md`). That project names its schemes differently, such as `showcases-app` instead of
`CESDK-Showcases`.

```bash
make generateWithLocalUI
xcodebuild -project CESDK-Showcases.xcodeproj -scheme CESDK-Showcases \
  -destination "platform=iOS Simulator,name=<an installed iPhone>" build
```
