#!/bin/bash
set -eux
WS="$1"
RUN_SECONDS="$2"
export PATH="$HOME/.local/bin:$HOME/Library/Python/3.9/bin:$PATH"
OUT="$WS/out"
mkdir -p "$OUT"

timeout 120 adb root || true
timeout 300 adb wait-for-device || true
sleep 15
adb shell getprop ro.product.cpu.abilist
adb shell getprop ro.product.cpu.abi
adb shell getprop ro.build.version.sdk
adb shell getprop ro.dalvik.vm.native.bridge || true
adb shell id

APK=$(ls "$WS"/assets/*.apk | head -1)
OBB=$(ls "$WS"/assets/*.obb | head -1)
JS=$(ls "$WS"/assets/dump_libunpacker*.js | head -1)
echo "APK=$APK"
echo "OBB=$OBB"
echo "JS=$JS"

OK=0
for i in $(seq 1 180); do
  if adb shell service check package 2>/dev/null | grep -q 'found'; then OK=$((OK+1)); else OK=0; fi
  if [ "$OK" -ge 3 ]; then break; fi
  sleep 5
done
adb shell service check package || true
adb shell getprop init.svc.zygote || true
adb shell setprop pm.dexopt.install verify || true
adb shell settings put global verifier_verify_adb_installs 0 || true
timeout 1800 adb install --no-streaming -r -g "$APK" || timeout 1800 adb install --no-streaming -r "$APK"

adb shell mkdir -p /sdcard/Android/obb/com.proxima.dfm
timeout 1200 adb push "$OBB" /sdcard/Android/obb/com.proxima.dfm/main.2385.com.proxima.dfm.obb

python3 -m pip install --user --quiet frida-tools
V=$(frida --version)
echo "frida=$V"
ABI=$(adb shell getprop ro.product.cpu.abi | tr -d '\r')
case "$ABI" in
  arm64*) FS_ARCH=arm64 ;;
  x86_64*) FS_ARCH=x86_64 ;;
  *) FS_ARCH=arm ;;
esac
echo "FS_ARCH=$FS_ARCH"
curl -L --retry 3 --retry-delay 5 -o /tmp/frida-server.xz \
  "https://github.com/frida/frida/releases/download/${V}/frida-server-${V}-android-${FS_ARCH}.xz"
python3 -c "import lzma; open('/tmp/frida-server','wb').write(lzma.open('/tmp/frida-server.xz','rb').read())"
adb push /tmp/frida-server /data/local/tmp/frida-server
adb shell chmod 755 /data/local/tmp/frida-server
adb shell "pkill frida-server || true"
adb shell "/data/local/tmp/frida-server -D" || true
sleep 3
timeout 60 frida-ps -U | head -40 || true

adb push "$JS" /data/local/tmp/dump_libunpacker.js
adb shell "setenforce 0 || true"

RUN_SECONDS="$RUN_SECONDS" python3 - <<'PY'
import os, subprocess, signal, time
cmd=['frida','-U','-f','com.proxima.dfm','-l','/data/local/tmp/dump_libunpacker.js','--no-pause']
p=subprocess.Popen(cmd)
try:
    p.wait(timeout=int(os.environ.get('RUN_SECONDS','600')))
except subprocess.TimeoutExpired:
    p.send_signal(signal.SIGTERM)
    time.sleep(3)
    p.kill()
PY

sleep 5
adb logcat -d -t 300 > "$OUT/logcat_tail.txt" || true
adb shell ls -lh /data/local/tmp/ | tail -40 || true
adb pull /data/local/tmp/dfm_modules.txt "$OUT/" || true
adb pull /data/local/tmp/dfm_openat.log "$OUT/" || true
adb shell 'ls /data/local/tmp/libunpacker_* 2>/dev/null' | tr -d '\r' | while read -r f; do
  if [ -n "$f" ]; then adb pull "$f" "$OUT/" || true; fi
done
ls -lh "$OUT" || true
