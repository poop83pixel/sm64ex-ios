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

gmake ios -j4 TARGET_IOS=1 TARGET_OS_IOS=1 IOSLIB="../ioslib/lib" IOSINCLUDE="../ioslib/include" AS="/tmp/ios_as.sh" OBJCOPY="/tmp/ios_objcopy.sh"





