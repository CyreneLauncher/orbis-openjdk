#!/usr/bin/env bash
set -Eeuo pipefail

# Hosted, pinned source assembly and build. All generated data is under RUNNER_TEMP.
ROOT="${GITHUB_WORKSPACE:?}"
PSB="${RUNNER_TEMP:?}/orbisboid-opence-mesa"
OUT="$PSB/artifacts"; LOGS="$OUT/logs"; PROV="$OUT/build-provenance.json"
if [ -e "$PSB" ]; then echo "Refusing to reuse existing runner-temp path: $PSB" >&2; exit 1; fi
mkdir -p "$OUT" "$LOGS"
STAGE=initialization
cat > "$PROV" <<'JSON'
{
  "schema_version": 1,
  "declared_inputs": {
    "mesa_commit": "60e95b787857afbc9a00b693b91c0d9c8923a430",
    "opence_commit": "dcf1b836085829999a004afef86bb3c45d361642",
    "crema_commit": "475b8d5bd3498dbd5cfefe8175f98d017a017739",
    "openorbis": "v0.5.4",
    "llvm_mesa_host": "21.1.6",
    "llvm_open_ce_guest": "22.1.8"
  },
  "pipeline_status": "IN_PROGRESS",
  "stages": {},
  "artifacts": {}
}
JSON
stage_status() {
  python3 - "$PROV" "$1" "$2" "$3" <<'PY'
import json,sys
p,key,status,detail=sys.argv[1:]
d=json.load(open(p,encoding="utf-8")); d.setdefault("stages",{})[key]={"status":status,"detail":detail}
with open(p,"w",encoding="utf-8") as f: json.dump(d,f,indent=2,sort_keys=True); f.write("\n")
PY
}
finish() {
  rc=$?; trap - EXIT
  if [ "$rc" -eq 0 ]; then status=VERIFIED; else status=BLOCKED; fi
  stage_status "$STAGE" "$status" "process exit status $rc"
  printf 'Last stage: %s; status=%s; exit=%s\n' "$STAGE" "$status" "$rc" | tee "$OUT/final-status.txt"
  python3 - "$PROV" "$OUT" "$status" "$rc" <<'PY'
import hashlib,json,os,sys
p,out,status,rc=sys.argv[1:]
d=json.load(open(p,encoding="utf-8"))
d["pipeline_status"]="COMPLETED" if rc == "0" else "FAILED"
d["evidence_classification"]={
    "source_and_toolchain": "VERIFIED" if rc == "0" else "see_stage_statuses",
    "mesa_and_opence_build": "COMPILES_ONLY" if rc == "0" else "BLOCKED_OR_INCOMPLETE",
    "ps4_runtime": "NOT_TESTED",
    "opengl_43_compatibility": "UNKNOWN"
}
artifacts={}
for base,dirs,files in os.walk(out):
    for name in sorted(files):
        path=os.path.join(base,name)
        if name in ("build-provenance.json","SHA256SUMS"): continue
        h=hashlib.sha256()
        with open(path,"rb") as f:
            for block in iter(lambda:f.read(1024*1024),b""): h.update(block)
        artifacts[os.path.relpath(path,out)]={"size_bytes":os.path.getsize(path),"sha256":h.hexdigest()}
d["artifacts"]=artifacts
with open(p,"w",encoding="utf-8") as f:
    json.dump(d,f,indent=2,sort_keys=True); f.write("\n")
PY
  find "$OUT" -type f ! -name SHA256SUMS ! -name build-provenance.json -print0 | sort -z | xargs -0 sha256sum > "$OUT/SHA256SUMS"
  sha256sum "$PROV" >> "$OUT/SHA256SUMS"
  {
    echo "Pipeline: $([ "$rc" -eq 0 ] && echo COMPLETED || echo FAILED)"
    echo "Last stage: $STAGE; stage status: $status"
    echo "Mesa/OpenCE compilation classification: $([ "$rc" -eq 0 ] && echo COMPILES_ONLY || echo BLOCKED_OR_INCOMPLETE)"
    echo "PS4 runtime: NOT_TESTED; OpenGL 4.3 Compatibility: UNKNOWN"
  } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
  exit "$rc"
}
trap finish EXIT
stage() {
  if [ "$STAGE" != initialization ]; then stage_status "$STAGE" VERIFIED "next stage entered"; fi
  STAGE="$1"; stage_status "$STAGE" IN_PROGRESS "started"; echo "STATUS $STAGE: IN_PROGRESS"
}
verify() { printf '%s  %s\n' "$2" "$3" | sha256sum --check --status; }
fetch() { curl --fail --location --retry 3 --retry-all-errors --silent --show-error "$1" -o "$3"; verify "$1" "$2" "$3"; }
clone_at() {
  git init -q "$3"; git -C "$3" remote add origin "$1"
  git -C "$3" fetch --quiet --depth=1 origin "$2"; git -C "$3" checkout --quiet --detach FETCH_HEAD
}

stage resource-preflight
runner_os="${RUNNER_OS:-$(uname -s 2>/dev/null || printf unknown)}"
runner_arch="$(uname -m 2>/dev/null || printf unknown)"
cpus="$(nproc)"
mem_kib="$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)"
disk_bytes="$(df -PB1 "$RUNNER_TEMP" | awk 'NR==2 {print $4}')"
cpu_status=PASS; memory_status=PASS; disk_status=PASS
[[ "$cpus" =~ ^[0-9]+$ ]] && (( cpus >= 8 )) || cpu_status=FAIL
[[ "$mem_kib" =~ ^[0-9]+$ ]] && (( mem_kib >= 16777216 )) || memory_status=FAIL
[[ "$disk_bytes" =~ ^[0-9]+$ ]] && (( disk_bytes >= 64424509440 )) || disk_status=FAIL
failures=()
[[ "$cpu_status" == PASS ]] || failures+=("CPU count ${cpus:-unknown} is below 8")
[[ "$memory_status" == PASS ]] || failures+=("MemAvailable ${mem_kib:-unknown} KiB is below 16777216 KiB (16 GiB)")
[[ "$disk_status" == PASS ]] || failures+=("free disk ${disk_bytes:-unknown} bytes is below 64424509440 bytes (60 GiB)")
overall=PASS
((${#failures[@]} == 0)) || overall=FAIL
{
  printf 'runner_mode=%s\n' "${USE_CONFIGURED_RUNNER:-unknown}"
  printf 'runner_os=%s\nrunner_arch=%s\n' "$runner_os" "$runner_arch"
  printf 'cpu_count=%s\nrequired_cpu_count=8\ncpu_check=%s\n' "$cpus" "$cpu_status"
  printf 'available_memory_kib=%s\nrequired_memory_kib=16777216\nmemory_check=%s\n' "$mem_kib" "$memory_status"
  printf 'free_disk_bytes=%s\nrequired_free_disk_bytes=64424509440\ndisk_check=%s\n' "$disk_bytes" "$disk_status"
  printf 'overall_status=%s\n' "$overall"
  if ((${#failures[@]})); then
    printf 'failure_reason='
    printf '%s; ' "${failures[@]}"
    printf '\nNo source/tool downloads were started.\n'
  else
    printf 'failure_reason=none\n'
  fi
} | tee "$LOGS/resource-preflight-helper.log"
if [[ "$overall" != PASS ]]; then
  echo "BLOCKED: resource preflight failed; see $LOGS/resource-preflight-helper.log" >&2
  exit 1
fi
python3 - "$ROOT/graphics/orbis-zink/opence-source-lock.json" "$ROOT/graphics/orbis-zink/mesa-patches/0001-request-compatibility-profile.patch" <<'PY'
import hashlib,json,sys
lock=json.load(open(sys.argv[1],encoding="utf-8"))
mesa=lock["selected_candidate"]["mesa_upstream"]
crema=lock["selected_candidate"]["crema_ps4_integration"]
opence=lock["selected_candidate"]["opence_integration"]
tools=lock["toolchain_and_build_inputs"]
checks={
 "Mesa commit":(mesa["immutable_commit"],"60e95b787857afbc9a00b693b91c0d9c8923a430"),
 "Mesa archive SHA-256":(mesa["source_archive_sha256"],"caf1c0061a68e88dfa74967a7e780c0e85d65b6c4e334cd69095a5dc54ad78bc"),
 "Crema commit":(crema["immutable_commit"],"475b8d5bd3498dbd5cfefe8175f98d017a017739"),
 "OpenCE commit":(opence["immutable_commit"],"dcf1b836085829999a004afef86bb3c45d361642"),
 "OpenCE patch SHA-256":(opence["patch_sha256"],"eee1620eb04e6aa675861f5515cc7816c5b85a11b016bbd267a1b5fc51d09e56"),
 "OpenOrbis SHA-256":(tools["openorbis"]["archive_sha256"],"3c7cd5bb593ca74fa1c13fd59f3938dc0fc07985167f7275063019e63abe4526"),
 "PacBrew CMake toolchain SHA-256":(tools["pacbrew_cmake_toolchain"]["sha256"],"2b74e57e47fcb4aaead0006d0c1a91f1222002cd572b0e6b0e4ca6d9e0e86dc4"),
 "PacBrew wrapper SHA-256":(tools["pacbrew_cmake_wrapper"]["sha256"],"0a32ce4e9a41e91df50e036f9f22b2aafac2778ae8286b8b7fc84fafb38aa38a"),
 "LLVM 21 SHA-256":(tools["llvm"]["mesa_and_ps4_host"]["sha256"],"8ac1aadfa96b87b8747f7383d06ed9579f9d5c32a1af7af947b0cfe29d88ac87"),
 "LLVM 22 SHA-256":(tools["llvm"]["opence_guest"]["sha256"],"df0e1ecf16caf3489a272a5eea4eec9b0d82878f6477fa309504f918a0006384"),
 "OpenCE app patch SHA-256":(tools["open_ce_application"]["ps4_patch_sha256"],"d41fbef52f1f897590f2a4d025c3f2057a7567b609fc93079ef200d0e30372a1"),
}
for name,(actual,expected) in checks.items():
 if actual!=expected: raise SystemExit(f"{name} mismatch: lock={actual!r}; helper={expected!r}")
expected_crema=["a8216658435e953aa3ae1a06dfab46eab99bd810e9dd9345728db399526aa2fb","af52cab9eb7b1575f91c9ea1490d83e5877289cf6e8ebf276da37231a1b13a40"]
if [p["sha256"] for p in crema["patches"]]!=expected_crema:
 raise SystemExit("Crema patch lock/helper hash mismatch")
if crema["source_overlay"]["sha256"]!="34b5807c6fb27bed4b269834962f012e35dc96556e81c4e6f3c9f65124e88c83":
 raise SystemExit("Crema overlay lock/helper hash mismatch")
patch_hash=hashlib.sha256(open(sys.argv[2],"rb").read()).hexdigest()
expected=lock["selected_candidate"]["orbisboid_compatibility_profile_overlay"]["sha256"]
if patch_hash!=expected: raise SystemExit(f"Orbisboid compatibility patch hash mismatch: {patch_hash}")
print("Source-lock/helper pin consistency: VERIFIED")
PY

stage source-and-tool-acquisition
mkdir -p "$PSB/downloads" "$PSB/src" "$PSB/toolchains"
cp "$RUNNER_TEMP/host-packages.txt" "$OUT/host-packages.txt"
python3 -m venv "$PSB/mesa-venv"
cat > "$PSB/requirements.txt" <<'REQ'
Mako==1.3.2 --hash=sha256:32a99d70754dfce237019d17ffe4a282d2d3351b9c476e90d8a60e63f133b80c
MarkupSafe==2.1.5 --hash=sha256:f5dfb42c4604dddc8e4305050aa6deb084540643ed5804d7455b5df8fe16f5e5
meson==1.6.1 --hash=sha256:3f41f6b03df56bb76836cc33c94e1a404c3584d48b3259540794a60a21fad1f9
PyYAML==6.0.2 --hash=sha256:80bab7bfc629882493af4aa31a4cfa43a4c57c83813253626916b8c7ada83476
REQ
"$PSB/mesa-venv/bin/pip" install --disable-pip-version-check --require-hashes -r "$PSB/requirements.txt" 2>&1 | tee "$LOGS/python-tools-install.log"
export PATH="$PSB/mesa-venv/bin:$PATH"
{
  echo "runner=${ImageOS:-unknown} ${ImageVersion:-unknown}"
  python3 --version; git --version; cmake --version | head -1; ninja --version
  glslangValidator --version | head -4; dpkg-query -W -f='${Package}=${Version}\n' | sort
} > "$OUT/host-tool-versions.txt"
fetch https://archive.mesa3d.org/mesa-26.0.8.tar.xz caf1c0061a68e88dfa74967a7e780c0e85d65b6c4e334cd69095a5dc54ad78bc "$PSB/downloads/mesa.tar.xz"
tar -xJf "$PSB/downloads/mesa.tar.xz" -C "$PSB/src"; mv "$PSB/src/mesa-26.0.8" "$PSB/src/mesa"
fetch https://github.com/OpenOrbis/OpenOrbis-PS4-Toolchain/releases/download/v0.5.4/toolchain-llvm-18.tar.gz 3c7cd5bb593ca74fa1c13fd59f3938dc0fc07985167f7275063019e63abe4526 "$PSB/downloads/openorbis.tar.gz"
mkdir -p "$PSB/sdk"; tar -xzf "$PSB/downloads/openorbis.tar.gz" -C "$PSB/sdk"; OPENORBIS="$PSB/sdk/OpenOrbis/PS4Toolchain"
fetch https://github.com/llvm/llvm-project/releases/download/llvmorg-21.1.6/LLVM-21.1.6-Linux-X64.tar.xz 8ac1aadfa96b87b8747f7383d06ed9579f9d5c32a1af7af947b0cfe29d88ac87 "$PSB/downloads/llvm21.tar.xz"
fetch https://github.com/llvm/llvm-project/releases/download/llvmorg-22.1.8/LLVM-22.1.8-Linux-X64.tar.xz df0e1ecf16caf3489a272a5eea4eec9b0d82878f6477fa309504f918a0006384 "$PSB/downloads/llvm22.tar.xz"
mkdir -p "$PSB/toolchains/llvm21" "$PSB/toolchains/llvm22"
tar -xJf "$PSB/downloads/llvm21.tar.xz" -C "$PSB/toolchains/llvm21" --strip-components=1
tar -xJf "$PSB/downloads/llvm22.tar.xz" -C "$PSB/toolchains/llvm22" --strip-components=1
LLVM21="$PSB/toolchains/llvm21"; LLVM22="$PSB/toolchains/llvm22"
clone_at https://github.com/iHaiDeeZ/OpenCE-PS4.git dcf1b836085829999a004afef86bb3c45d361642 "$PSB/src/OpenCE-PS4"
git -C "$PSB/src/OpenCE-PS4" submodule update --init --recursive
git -C "$PSB/src/OpenCE-PS4" submodule status --recursive > "$OUT/opence-ps4-submodules.txt"
clone_at https://github.com/OpenCommunityEdition/OpenCE.git 9662f0f6cb60746444bee9549e4271e387fdc659 "$PSB/src/OpenCE"
git -C "$PSB/src/OpenCE" submodule update --init --recursive
CREMA=https://raw.githubusercontent.com/iHaiDeeZ/Crema/475b8d5bd3498dbd5cfefe8175f98d017a017739
fetch "$CREMA/patches/mesa-ps4.patch" a8216658435e953aa3ae1a06dfab46eab99bd810e9dd9345728db399526aa2fb "$PSB/downloads/crema-1.patch"
fetch "$CREMA/patches/mesa-ps4-aligned-vertex-fetch.patch" af52cab9eb7b1575f91c9ea1490d83e5877289cf6e8ebf276da37231a1b13a40 "$PSB/downloads/crema-2.patch"
fetch "$CREMA/port/mesa/ac_ps4_drm.c" 34b5807c6fb27bed4b269834962f012e35dc96556e81c4e6f3c9f65124e88c83 "$PSB/downloads/ac_ps4_drm.c"
fetch https://raw.githubusercontent.com/iHaiDeeZ/OpenCE-PS4/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch eee1620eb04e6aa675861f5515cc7816c5b85a11b016bbd267a1b5fc51d09e56 "$PSB/downloads/mesa-opence.patch"
fetch https://raw.githubusercontent.com/OpenCommunityEdition/OpenCE/9662f0f6cb60746444bee9549e4271e387fdc659/patches/opence-ps4.patch d41fbef52f1f897590f2a4d025c3f2057a7567b609fc93079ef200d0e30372a1 "$PSB/downloads/opence-ps4.patch"
fetch https://raw.githubusercontent.com/PacBrew/ps4-openorbis/16f27e38760ea21eaf1187d0edbf4342c4a44021/vars/ps4.cmake 2b74e57e47fcb4aaead0006d0c1a91f1222002cd572b0e6b0e4ca6d9e0e86dc4 "$PSB/downloads/ps4.cmake"
grep -q '^cmake_minimum_required' "$PSB/downloads/ps4.cmake"
grep -q 'set(CMAKE_SYSTEM_NAME Generic)' "$PSB/downloads/ps4.cmake"
if head -n 1 "$PSB/downloads/ps4.cmake" | grep -Eq '(^#!|exec[[:space:]]+cmake)'; then
  echo 'Pinned vars/ps4.cmake is unexpectedly a shell wrapper, refusing to stage it as a CMake toolchain.' >&2
  exit 1
fi

stage ordered-source-assembly
MESA="$PSB/src/mesa"; git -C "$MESA" init -q; git -C "$MESA" config user.name 'Orbisboid CI'; git -C "$MESA" config user.email 'orbisboid-ci@localhost'
git -C "$MESA" add -A; git -C "$MESA" commit -qm 'Mesa 26.0.8 official archive baseline'; MESA_BASE="$(git -C "$MESA" rev-parse HEAD)"
for p in "$PSB/downloads/crema-1.patch" "$PSB/downloads/crema-2.patch"; do git -C "$MESA" apply --check "$p"; git -C "$MESA" apply "$p"; git -C "$MESA" add -A; git -C "$MESA" -c user.name='Orbisboid CI' -c user.email='orbisboid-ci@localhost' commit -qm "Apply $(basename "$p")"; done
install -D -m 0644 "$PSB/downloads/ac_ps4_drm.c" "$MESA/src/amd/common/ac_ps4_drm.c"
git -C "$MESA" add -A; git -C "$MESA" -c user.name='Orbisboid CI' -c user.email='orbisboid-ci@localhost' commit -qm 'Add pinned Crema PS4 DRM source'
git -C "$MESA" am --keep-cr "$PSB/downloads/mesa-opence.patch" 2>&1 | tee "$LOGS/opence-git-am.log"
git -C "$MESA" apply --check "$ROOT/graphics/orbis-zink/mesa-patches/0001-request-compatibility-profile.patch"
git -C "$MESA" apply "$ROOT/graphics/orbis-zink/mesa-patches/0001-request-compatibility-profile.patch"
git -C "$MESA" add -A; git -C "$MESA" -c user.name='Orbisboid CI' -c user.email='orbisboid-ci@localhost' commit -qm 'Apply Orbisboid compatibility profile overlay'
git -C "$MESA" diff --check "$MESA_BASE" HEAD; git -C "$MESA" diff "$MESA_BASE" HEAD > "$OUT/mesa-final-diff.patch"
git -C "$MESA" log --format='%H %T %s' --reverse > "$OUT/mesa-commit-tree-list.txt"
APP="$PSB/src/OpenCE"; git -C "$APP" apply --check "$PSB/downloads/opence-ps4.patch"; git -C "$APP" apply "$PSB/downloads/opence-ps4.patch"
git -C "$APP" add -A; git -C "$APP" -c user.name='Orbisboid CI' -c user.email='orbisboid-ci@localhost' commit -qm 'Apply pinned OpenCE PS4 port'
test -z "$(git -C "$APP" status --porcelain)"
git -C "$APP" submodule status --recursive > "$OUT/opence-submodules.txt"

stage sysroot-provisioning
mkdir -p "$OPENORBIS/cmake" "$OPENORBIS/bin" "$PSB/host-tools-bin"
install -m 0644 "$PSB/downloads/ps4.cmake" "$OPENORBIS/cmake/ps4.cmake"
for t in clang clang++ ld.lld llvm-ar llvm-ranlib llvm-strip; do ln -sfn "$LLVM21/bin/$t" "$OPENORBIS/bin/$t"; ln -sfn "$LLVM21/bin/$t" "$PSB/host-tools-bin/${t}-21"; done
for t in clang clang++ ld.lld llvm-ar llvm-ranlib llvm-strip llvm-size; do ln -sfn "$LLVM22/bin/$t" "$PSB/host-tools-bin/${t}-22"; done
ln -sfn "$OPENORBIS/bin/linux/create-fself" "$OPENORBIS/bin/create-fself"
export OPENORBIS PS4_SYSROOT="$PSB/sysroot" PSB JOBS="${JOBS:-8}" CLANG_VER=21
export PATH="$PSB/host-tools-bin:$LLVM21/bin:$LLVM22/bin:$PATH"
"$LLVM21/bin/clang" --target=x86_64-pc-freebsd12-elf -print-target-triple > "$OUT/toolchain-report.txt"
"$LLVM22/bin/clang" --target=x86_64-linux-gnux32 -print-target-triple >> "$OUT/toolchain-report.txt"
"$LLVM21/bin/clang" --version | head -1 >> "$OUT/toolchain-report.txt"
"$LLVM21/bin/ld.lld" --version >> "$OUT/toolchain-report.txt"
"$LLVM22/bin/clang" --version | head -1 >> "$OUT/toolchain-report.txt"
"$LLVM22/bin/ld.lld" --version >> "$OUT/toolchain-report.txt"
grep -Eq 'x86_64.*freebsd12-elf' "$OUT/toolchain-report.txt"
grep -Eq 'x86_64.*linux-gnux32' "$OUT/toolchain-report.txt"
grep -Eq 'clang version 21\.1\.6' "$OUT/toolchain-report.txt"
grep -Eq 'LLD 21\.1\.6' "$OUT/toolchain-report.txt"
grep -Eq 'clang version 22\.1\.8' "$OUT/toolchain-report.txt"
grep -Eq 'LLD 22\.1\.8' "$OUT/toolchain-report.txt"
for p in \
  cmake/ps4.cmake link.x include/pthread.h include/c++/v1/cstddef \
  lib/libc.a lib/libkernel.so lib/libSceLibcInternal.so \
  lib/libSceSysmodule.so lib/libSceSystemService.so lib/libSceUserService.so \
  lib/libSceVideoOut.so lib/libSceAudioOut.so lib/libScePad.so \
  lib/libSceNet.so lib/libSceNetCtl.so \
  lib/libclang_rt.builtins-x86_64.a lib/libunwind.a \
  lib/crt1.o lib/crti.o lib/crtn.o \
  bin/clang bin/clang++ bin/ld.lld bin/llvm-ar bin/llvm-ranlib bin/llvm-strip \
  bin/create-fself; do
  test -e "$OPENORBIS/$p" || { echo "Missing required OpenOrbis input: $p" >&2; exit 1; }
done
for p in cmake/ps4.cmake link.x include/pthread.h lib/libc.a lib/libkernel.so \
  lib/libSceLibcInternal.so lib/libSceSysmodule.so lib/libSceSystemService.so \
  lib/libSceUserService.so lib/libSceVideoOut.so lib/libSceAudioOut.so \
  lib/libScePad.so lib/libSceNet.so lib/libSceNetCtl.so \
  lib/libclang_rt.builtins-x86_64.a lib/libunwind.a \
  lib/crt1.o lib/crti.o lib/crtn.o; do
  sha256sum "$OPENORBIS/$p"
done > "$OUT/openorbis-file-hashes.txt"
fetch https://github.com/llvm/llvm-project/releases/download/llvmorg-21.1.6/llvm-project-21.1.6.src.tar.xz ae67086eb04bed7ca11ab880349b5f1ab6f50e1b88cda376eaf8a845b935762b "$PSB/downloads/llvm21-source.tar.xz"
tar -xJf "$PSB/downloads/llvm21-source.tar.xz" -C "$PSB/src" 'llvm-project-21.1.6.src/runtimes' 'llvm-project-21.1.6.src/libcxx' 'llvm-project-21.1.6.src/libcxxabi' 'llvm-project-21.1.6.src/libunwind' 'llvm-project-21.1.6.src/libc' 'llvm-project-21.1.6.src/cmake' 'llvm-project-21.1.6.src/llvm/cmake' 'llvm-project-21.1.6.src/llvm/utils/lit' 'llvm-project-21.1.6.src/llvm/utils/llvm-lit' 'llvm-project-21.1.6.src/third-party'
LLVM_LOCAL_SRC="$PSB/src" "$PSB/src/OpenCE-PS4/toolchain/build-libcxx.sh" 2>&1 | tee "$LOGS/libcxx-build.log"
"$PSB/src/OpenCE-PS4/toolchain/opence-overlay.sh" 2>&1 | tee "$LOGS/sysroot-overlay.log"
for p in include/c++/v1/cstddef lib/libc++.a lib/libc++abi.a \
  libc-overlay/math.h libc-overlay/time.h libc-overlay/unistd.h \
  libc-overlay/sys/mman.h libc-overlay/bits/signal.h libc-overlay/machine/fpu.h; do
  test -s "$PS4_SYSROOT/$p" || { echo "Missing generated OpenCE sysroot output: $p" >&2; exit 1; }
done
find "$PS4_SYSROOT" -type f \( -path '*/lib/*.a' -o -path '*/libc-overlay/*' \) -print0 \
  | sort -z | xargs -0 sha256sum > "$OUT/generated-sysroot-hashes.txt"
fetch https://github.com/mesonbuild/wrapdb/releases/download/zlib_1.3.1-1/zlib-1.3.1.tar.gz 9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23 "$PSB/downloads/zlib.tar.gz"
mkdir -p "$PSB/src/zlib"; tar -xzf "$PSB/downloads/zlib.tar.gz" -C "$PSB/src/zlib" --strip-components=1
cmake -S "$PSB/src/zlib" -B "$PSB/build/zlib" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$PSB/src/OpenCE-PS4/toolchain/ps4-opence.cmake" \
  -DCMAKE_C_COMPILER_TARGET=x86_64-pc-freebsd12-elf \
  -DCMAKE_INSTALL_PREFIX="$PS4_SYSROOT" -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DZLIB_BUILD_TESTING=OFF -DBUILD_SHARED_LIBS=OFF 2>&1 | tee "$LOGS/zlib-configure.log"
cmake --build "$PSB/build/zlib" --parallel "$JOBS" 2>&1 | tee "$LOGS/zlib-build.log"
cmake --install "$PSB/build/zlib" 2>&1 | tee "$LOGS/zlib-install.log"
test -s "$PS4_SYSROOT/lib/libz.a"

stage mesa-configuration
fetch https://dri.freedesktop.org/libdrm/libdrm-2.4.123.tar.xz a2b98567a149a74b0f50e91e825f9c0315d86e7be9b74394dae8b298caadb79e "$PSB/downloads/libdrm.tar.xz"
tar -xJf "$PSB/downloads/libdrm.tar.xz" -C "$PSB/src"; mv "$PSB/src/libdrm-2.4.123" "$PSB/src/libdrm"
mkdir -p "$PSB/mesa-pkgconfig"
cat > "$PSB/mesa-pkgconfig/libdrm_amdgpu.pc" <<EOF
Name: libdrm_amdgpu
Description: pinned header-only libdrm; target uses GNM
Version: 2.4.123
Cflags: -I$PSB/src/libdrm -I$PSB/src/libdrm/include/drm -I$PSB/src/libdrm/amdgpu
Libs:
EOF
cat > "$PSB/mesa-ps4-cross.ini" <<EOF
[binaries]
c = '$LLVM21/bin/clang'
cpp = '$LLVM21/bin/clang++'
ar = '$LLVM21/bin/llvm-ar'
strip = '$LLVM21/bin/llvm-strip'
pkg-config = 'pkg-config'
[properties]
needs_exe_wrapper = true
pkg_config_libdir = '$PSB/mesa-pkgconfig'
[built-in options]
c_args = ['--target=x86_64-pc-freebsd12-elf','-D_GNU_SOURCE','-D__PS4__','-D__OPENORBIS__','-D__ORBIS__','-DPS4','-D__BSD_VISIBLE','-D_BSD_SOURCE','-fPIC','-funwind-tables','-march=btver2','--sysroot=$OPENORBIS','-isystem','$PS4_SYSROOT/libc-overlay','-isystem','$PSB/src/OpenCE-PS4/port/mesa-overlay','-I$PSB/src/libdrm','-I$PSB/src/libdrm/include/drm','-isystem','$OPENORBIS/include','-I$OPENORBIS/usr/include']
cpp_args = ['-nostdinc++','-isystem','$PS4_SYSROOT/include/c++/v1','--target=x86_64-pc-freebsd12-elf','-D_GNU_SOURCE','-D__PS4__','-D__OPENORBIS__','-D__ORBIS__','-DPS4','-D__BSD_VISIBLE','-D_BSD_SOURCE','-fPIC','-funwind-tables','-march=btver2','--sysroot=$OPENORBIS','-isystem','$PS4_SYSROOT/libc-overlay','-isystem','$PSB/src/OpenCE-PS4/port/mesa-overlay','-I$PSB/src/libdrm','-I$PSB/src/libdrm/include/drm','-isystem','$OPENORBIS/include','-I$OPENORBIS/usr/include']
c_link_args = ['-fuse-ld=$LLVM21/bin/ld.lld','-nostdlib','-Wl,-m,elf_x86_64','-Wl,-pie','-Wl,--eh-frame-hdr','-Wl,--script,$OPENORBIS/link.x','-L$OPENORBIS/lib','$OPENORBIS/lib/crt1.o','-lkernel','-lc','-lclang_rt.builtins-x86_64','-lSceLibcInternal']
cpp_link_args = ['-fuse-ld=$LLVM21/bin/ld.lld','-nostdlib','-Wl,-m,elf_x86_64','-Wl,-pie','-Wl,--eh-frame-hdr','-Wl,--script,$OPENORBIS/link.x','-L$OPENORBIS/lib','$OPENORBIS/lib/crt1.o','-lkernel','-lc','-lclang_rt.builtins-x86_64','-lSceLibcInternal','$PS4_SYSROOT/lib/libc++.a','$PS4_SYSROOT/lib/libc++abi.a','$OPENORBIS/lib/libunwind.a']
[host_machine]
system = 'freebsd'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'
EOF
MESA="$PSB/src/mesa"; MESA_BUILD="$PSB/build/mesa-zink"; MESA_ID="$(git -C "$MESA" rev-parse HEAD)"; export PKG_CONFIG_LIBDIR="$PSB/mesa-pkgconfig"
"$PSB/mesa-venv/bin/meson" setup "$MESA_BUILD" "$MESA" --cross-file "$PSB/mesa-ps4-cross.ini" -Dbuildtype=release -Db_ndebug=true -Ddefault_library=static -Dvulkan-drivers=amd -Dgallium-drivers=zink -Dplatforms= -Dllvm=disabled -Damd-use-llvm=false -Dopengl=true -Dgles1=disabled -Dgles2=enabled -Dglx=disabled -Degl=disabled -Dgbm=disabled -Dglvnd=disabled -Dzstd=disabled -Dexpat=disabled -Dxmlconfig=disabled -Dvalgrind=disabled -Dlibunwind=disabled -Dlmsensors=disabled -Dbuild-tests=false -Dshader-cache=enabled -Dvulkan-layers= -Dtools= -Dvideo-codecs= -Dspirv-tools=disabled -Dperfetto=false -Dselinux=false -Dgallium-va=disabled -Dgallium-rusticl=false -Dgallium-extra-hud=false -Dps4-gl=true -Dradv-build-id="$MESA_ID" 2>&1 | tee "$LOGS/meson-setup.log"
cp "$MESA_BUILD/meson-logs/meson-log.txt" "$OUT/meson-log.txt"; "$PSB/mesa-venv/bin/meson" configure "$MESA_BUILD" > "$OUT/meson-summary.txt"
"$PSB/mesa-venv/bin/meson" introspect "$MESA_BUILD" --buildoptions > "$OUT/meson-buildoptions.json"
cp "$PSB/mesa-ps4-cross.ini" "$OUT/mesa-ps4-cross.ini"
python3 - "$OUT/meson-buildoptions.json" <<'PY'
import json,sys
opts={o['name']:o.get('value') for o in json.load(open(sys.argv[1],encoding='utf-8'))}
expected={'vulkan-drivers':['amd'],'gallium-drivers':['zink'],'opengl':True,'gles2':'enabled','llvm':'disabled','amd-use-llvm':False,'ps4-gl':True,'default_library':'static','shader-cache':'enabled','tools':[]}
bad={k:(opts.get(k),v) for k,v in expected.items() if opts.get(k)!=v}
if bad: raise SystemExit('Required Mesa option mismatch (actual, expected): '+repr(bad))
PY
python3 - "$PSB/src/OpenCE-PS4/ps4/CMakeLists.txt" "$OUT/mesa-archives.txt" <<'PY'
import re,sys
s=open(sys.argv[1],encoding="utf-8").read(); a=[]
for key in ("RADV_LIBS","GL_LIBS"):
 m=re.search(r"set\("+key+r"\s*(.*?)\)",s,re.S)
 if not m: raise SystemExit("missing "+key)
 a += re.findall(r"src/[^\s()]+\.a",m.group(1))
if not a: raise SystemExit("empty OpenCE archive closure")
open(sys.argv[2],"w",encoding="utf-8").write("\n".join(dict.fromkeys(a))+"\n")
PY
mapfile -t libs < "$OUT/mesa-archives.txt"
ninja -C "$MESA_BUILD" -t targets all | cut -d: -f1 > "$OUT/available-meson-targets.txt"
for a in "${libs[@]}"; do grep -Fxq "$a" "$OUT/available-meson-targets.txt" || { echo "Missing required Mesa target: $a" >&2; exit 1; }; done
stage mesa-static-compilation
ninja -C "$MESA_BUILD" -j"$JOBS" "${libs[@]}" 2>&1 | tee "$LOGS/mesa-build.log"
tar --zstd -cf "$OUT/mesa-static-libs.tar.zst" -C "$MESA_BUILD" -T "$OUT/mesa-archives.txt"
printf '%s\n' 'zink_check_requirements: NOT_IMPLEMENTED as a PS4 result; pinned OpenCE uses -Dtools=.' 'A host checker queries the host Vulkan device; target reporting remains a separate PS4 gate.' > "$OUT/zink-checker-status.txt"

stage opence-guest-configuration
APP="$PSB/src/OpenCE"; LLVM21="$PSB/toolchains/llvm21"; LLVM22="$PSB/toolchains/llvm22"; export PATH="$PSB/host-tools-bin:$LLVM21/bin:$LLVM22/bin:$PATH"
python3 "$APP/configure.py" --release --ps4-gl-include "$PSB/src/mesa/include" --ps4-guest-cc clang-22 --ps4-guest-ld ld.lld-22 --ps4-guest-ar llvm-ar-22 > "$LOGS/opence-configure.log" 2>&1 || { tail -80 "$LOGS/opence-configure.log"; exit 1; }
stage opence-guest-compilation
ninja -C "$APP" -j"$JOBS" ps4 2>&1 | tee "$LOGS/opence-guest-build.log"; test -s "$APP/build/ps4/halo_guest.elf"
EB="$PSB/build/eboot"
stage opence-host-configuration
cmake -S "$PSB/src/OpenCE-PS4/ps4" -B "$EB" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$PSB/src/OpenCE-PS4/toolchain/ps4-opence.cmake" "-DCMAKE_PROJECT_opence_INCLUDE=$PSB/src/OpenCE-PS4/toolchain/ps4-love-style.cmake" -DPS4_PAID=0x3800000000000035 -DPS4_MESA_BUILD="$PSB/build/mesa-zink" -DOPENCE_SRC="$APP" -DMESA_SRC="$PSB/src/mesa" -DOPENCE_VERSION=00.01 2>&1 | tee "$LOGS/opence-cmake.log"
stage opence-host-link
ninja -C "$EB" -j"$JOBS" 2>&1 | tee "$LOGS/opence-host-build.log"
test -s "$EB/eboot"; test -s "$EB/eboot_eboot/eboot.bin"
mkdir -p "$OUT/opence-ps4"; cp "$EB/eboot" "$OUT/opence-ps4/eboot.elf"; cp "$EB/eboot_eboot/eboot.bin" "$OUT/opence-ps4/eboot.bin"; cp "$APP/build/ps4/halo_guest.elf" "$OUT/opence-ps4/halo_guest.elf"
[ ! -f "$EB/eboot_eboot/eboot.oelf" ] || cp "$EB/eboot_eboot/eboot.oelf" "$OUT/opence-ps4/eboot.oelf"
file "$OUT/opence-ps4/"* | tee "$OUT/elf-file-report.txt"; readelf -h "$OUT/opence-ps4/eboot.elf" > "$OUT/elf-header.txt"

stage artifact-provenance
cp "$LOGS/"*.log "$OUT/" 2>/dev/null || true
cp "$ROOT/graphics/orbis-zink/opence-source-lock.json" "$OUT/opence-source-lock.json"
python3 - "$PROV" "$OUT" "$PSB" "$ROOT" <<'PY'
import hashlib,json,os,subprocess,sys
p,out,root,repo=sys.argv[1:]; d=json.load(open(p,encoding="utf-8"))
def g(path,*args): return subprocess.check_output(["git","-C",path,*args],text=True).strip()
d["source"]={"orbisboid_checkout_commit":os.environ.get("GITHUB_SHA"),"mesa_commit":"60e95b787857afbc9a00b693b91c0d9c8923a430","mesa_archive_sha256":"caf1c0061a68e88dfa74967a7e780c0e85d65b6c4e334cd69095a5dc54ad78bc","mesa_final_commit":g(root+"/src/mesa","rev-parse","HEAD"),"mesa_final_tree":g(root+"/src/mesa","rev-parse","HEAD^{tree}"),"mesa_applied_commits":open(out+"/mesa-commit-tree-list.txt",encoding="utf-8").read().splitlines(),"crema_patch_sha256":["a8216658435e953aa3ae1a06dfab46eab99bd810e9dd9345728db399526aa2fb","af52cab9eb7b1575f91c9ea1490d83e5877289cf6e8ebf276da37231a1b13a40"],"crema_overlay_sha256":"34b5807c6fb27bed4b269834962f012e35dc96556e81c4e6f3c9f65124e88c83","opence_patch_sha256":"eee1620eb04e6aa675861f5515cc7816c5b85a11b016bbd267a1b5fc51d09e56","orbisboid_profile_patch_sha256":hashlib.sha256(open(os.path.join(repo,"graphics/orbis-zink/mesa-patches/0001-request-compatibility-profile.patch"),"rb").read()).hexdigest(),"opence_port_commit":g(root+"/src/OpenCE-PS4","rev-parse","HEAD"),"opence_app_base":"9662f0f6cb60746444bee9549e4271e387fdc659","opence_app_patched":g(root+"/src/OpenCE","rev-parse","HEAD"),"opence_submodules":g(root+"/src/OpenCE","submodule","status","--recursive")}
d["toolchain"]={"openorbis":"v0.5.4 sha256 3c7cd5bb593ca74fa1c13fd59f3938dc0fc07985167f7275063019e63abe4526","llvm21":"21.1.6","llvm22":"22.1.8","runner_image":"ubuntu:24.04 pinned digest sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391","ubuntu_apt_snapshot":"20261214T000000Z","installed_host_packages_file":"host-packages.txt"}
json.dump(d,open(p,"w",encoding="utf-8"),indent=2,sort_keys=True); open(p,"a",encoding="utf-8").write("\n")
PY
echo 'VERIFIED: inputs, patch sequence, and hashes; COMPILES_ONLY: build; UNKNOWN: PS4 runtime/OpenGL capability.' >> "$GITHUB_STEP_SUMMARY"
