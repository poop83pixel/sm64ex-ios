export CC="clang -arch arm64 -mios-version-min=12.0 -fobjc-weak -Wno-incompatible-function-pointer-types -Wno-int-conversion -Wno-implicit-function-declaration -isysroot /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk -DUSE_GLES -DAAPI_SDL2 -DWAPI_SDL2 -DTARGET_OS_IOS"
export CXX="clang++ -arch arm64 -mios-version-min=12.0 -fobjc-weak -std=c++11 -Wno-incompatible-function-pointer-types -Wno-int-conversion -Wno-implicit-function-declaration -isysroot /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk -DUSE_GLES -DAAPI_SDL2 -DWAPI_SDL2 -DTARGET_OS_IOS"
export IOSINCLUDE="../ioslib/include"
export IOSLIB="../ioslib/lib"
export CODE_SIGN_IDENTITY="-"

printf '<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://apple.com"><plist version="1.0"><dict/></plist>' > /tmp/entitlements.plist
export CODE_SIGN_ENTITLEMENTS="/tmp/entitlements.plist"

cp ../ioslib/lib/libSDL2.a ./libSDL2.a

cat << 'EOF' > /tmp/ios_as.sh
#!/bin/bash
out=""
args=()
prev=""
for a in "$@"; do
  if [[ "$prev" == "-o" ]]; then out="$a"; prev=""; continue; fi
  if [[ "$a" == "-o" ]]; then prev="-o"; continue; fi
  args+=("$a")
done
aarch64-elf-as "${args[@]}" -o "${out}.elf" || exit 1
aarch64-elf-objcopy -O binary -j .rodata "${out}.elf" "${out}.bin" || exit 1
{
  echo '.section __TEXT,__const'
  aarch64-elf-nm -n --defined-only "${out}.elf" | awk '$2=="R" || $2=="r" || $2=="D" || $2=="d" {
    printf ".globl _%s\n.set _%s, _seq_base + 0x%s\n", $3, $3, $1
  }'
  echo '_seq_base:'
  printf '.incbin "%s.bin"\n' "$out"
} | clang -arch arm64 -mios-version-min=12.0 -c -x assembler - -o "$out"
EOF
chmod +x /tmp/ios_as.sh

cat << 'EOF' > /tmp/ios_objcopy.sh
#!/bin/bash
in=""
for a in "$@"; do [[ "$a" == *.o ]] && in="$a"; done
out="${@: -1:1}"
cp "${in}.bin" "$out"
EOF
chmod +x /tmp/ios_objcopy.sh

gmake -j4 TARGET_IOS=1 TARGET_OS_IOS=1 IOSLIB="../ioslib/lib" IOSINCLUDE="../ioslib/include" AS="/tmp/ios_as.sh" OBJCOPY="/tmp/ios_objcopy.sh"

# Empaquetado limpio del .app e .ipa con Storyboards y Assets compilados
rm -rf build/Payload build/sm64ios.ipa
mkdir -p build/Payload/sm64ios.app/Base.lproj
cp build/us_pc/sm64ios build/Payload/sm64ios.app/sm64ios

# Buscar y compilar Storyboards (Main.storyboard contiene TouchControlsViewController)
MAIN_SB=$(find src ios sm64ios -name "Main.storyboard" | head -n 1)
LAUNCH_SB=$(find src ios sm64ios -name "LaunchScreen.storyboard" | head -n 1)

ibtool --minimum-deployment-target 12.0 --compile build/Payload/sm64ios.app/Base.lproj/Main.storyboardc "$MAIN_SB"
ibtool --minimum-deployment-target 12.0 --compile build/Payload/sm64ios.app/Base.lproj/LaunchScreen.storyboardc "$LAUNCH_SB"

# Compilar Assets.xcassets a Assets.car (iconos de botones táctiles y AppIcon)
actool --compile build/Payload/sm64ios.app \
  --platform iphoneos \
  --minimum-deployment-target 12.0 \
  --app-icon AppIcon \
  --output-partial-info-plist /tmp/assetcatalog_generated_info.plist \
  sm64ios/sm64ios/Assets.xcassets

# Crear Info.plist completo para iPad y iPhone (SIN UIMainStoryboardFile porque SDL2 carga Main manualmente)
cat << 'EOF' > build/Payload/sm64ios.app/Info.plist
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://apple.com">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleDisplayName</key>
	<string>Super Mario 64</string>
	<key>CFBundleExecutable</key>
	<string>sm64ios</string>
	<key>CFBundleIconName</key>
	<string>AppIcon</string>
	<key>CFBundleIdentifier</key>
	<string>com.poop83pixel.sm64ios</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>Super Mario 64</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0</string>
	<key>CFBundleSupportedPlatforms</key>
	<array>
		<string>iPhoneOS</string>
	</array>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSRequiresIPhoneOS</key>
	<true/>
	<key>MinimumOSVersion</key>
	<string>12.0</string>
	<key>UIDeviceFamily</key>
	<array>
		<integer>1</integer>
		<integer>2</integer>
	</array>
	<key>UIFileSharingEnabled</key>
	<true/>
	<key>UILaunchStoryboardName</key>
	<string>LaunchScreen</string>
	<key>UIRequiredDeviceCapabilities</key>
	<array>
		<string>arm64</string>
	</array>
	<key>UIRequiresFullScreen</key>
	<true/>
	<key>UIStatusBarHidden</key>
	<true/>
	<key>UISupportedInterfaceOrientations</key>
	<array>
		<string>UIInterfaceOrientationLandscapeLeft</string>
		<string>UIInterfaceOrientationLandscapeRight</string>
	</array>
	<key>UISupportedInterfaceOrientations~ipad</key>
	<array>
		<string>UIInterfaceOrientationLandscapeLeft</string>
		<string>UIInterfaceOrientationLandscapeRight</string>
	</array>
</dict>
</plist>
EOF

codesign -f -s "-" --entitlements "/tmp/entitlements.plist" build/Payload/sm64ios.app
cd build && zip -r -q sm64ios.ipa Payload && cd ..



