export CC="clang -arch arm64 -mios-version-min=12.0 -fobjc-weak -Wno-incompatible-function-pointer-types -Wno-int-conversion -Wno-implicit-function-declaration -isysroot /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk -DUSE_GLES -DAAPI_SDL2 -DWAPI_SDL2 -DTARGET_OS_IOS"
export CXX="clang++ -arch arm64 -mios-version-min=12.0 -fobjc-weak -std=c++11 -Wno-incompatible-function-pointer-types -Wno-int-conversion -Wno-implicit-function-declaration -isysroot /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk -DUSE_GLES -DAAPI_SDL2 -DWAPI_SDL2 -DTARGET_OS_IOS"
export IOSINCLUDE="../ioslib/include"
export IOSLIBS="../ioslib/lib"
export CODE_SIGN_IDENTITY="-"
export CODE_SIGN_ENTITLEMENTS="sm64ios.entitlements"

printf '#!/bin/bash\nargs=()\nfor a in "$@"; do [[ "$a" == "--defsym" ]] && continue; [[ "$a" == *=* ]] && args+=("-D$a") && continue; [[ "$a" == "-MD" ]] && args+=("-MF") && continue; args+=("$a"); done\nexec clang -arch arm64 -mios-version-min=12.0 -c -x assembler-with-cpp -isysroot /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS.sdk "${args[@]}"\n' > /tmp/ios_as.sh
chmod +x /tmp/ios_as.sh
gmake ios -j4 TARGET_IOS=1 TARGET_OS_IOS=1 AS="/tmp/ios_as.sh"


