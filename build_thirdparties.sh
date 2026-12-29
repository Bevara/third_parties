#!/bin/bash
debuginfo="no"
no_gcc_opt="no"

for opt do
    case "$opt" in
        --enable-debug) debuginfo="yes"; no_gcc_opt="yes"
            ;;
    esac
done

echo "Updating submodules"
#git submodule update --init

echo "Setting environnement"
find source path
source_path="`echo $0 | sed -e 's#/build_thirdparties.sh##'`"
source_path_used="yes"
if test -z "$source_path" -o "$source_path" = "." ; then
    source_path="`pwd`"
    source_path_used="no"
    build_path=$source_path
else
    source_path="`cd \"$source_path\"; pwd`"
    build_path="`pwd`"
fi

if [ -z "$MAKEFLAGS" ]; then
    UNAMES=$(uname -s)
    MAKEFLAGS=
    if which nproc >/dev/null; then
        MAKEFLAGS=-j$(nproc)
    elif [ "$UNAMES" = "Darwin" ] && which sysctl >/dev/null; then
        MAKEFLAGS=-j$(sysctl -n machdep.cpu.thread_count)
    fi
fi

if test "$debuginfo" = "yes"; then
    EMCCFLAGS="-g"
    CMAKE_BUILD_TYPE="-DCMAKE_BUILD_TYPE=Debug"
else
    CMAKE_BUILD_TYPE="-DCMAKE_BUILD_TYPE=Release"
fi


echo "Configuring emsdk"
source $source_path/emsdk_vers.txt
cd $source_path/emsdk
# Fail here, loudly, rather than a thousand lines later. Without this the
# script has no set -e, so a failed install only printed "error: tool or SDK
# not found" and the build carried on to die on "emconfigure: command not
# found" - which looks like a broken PATH instead of an emsdk that never
# installed. It happens whenever emsdk_vers.txt names a release this emsdk
# checkout is too old to know about: the submodule pins a commit, and its
# emscripten-releases-tags.json is what resolves the version. Bump the emsdk
# submodule along with emsdk_vers.txt.
if ! ./emsdk install "$EMSDK_VERS"; then
    echo "emsdk: cannot install $EMSDK_VERS (from $source_path/emsdk_vers.txt)." >&2
    echo "emsdk: this checkout is $(git -C . rev-parse --short HEAD); its release index knows:" >&2
    python3 -c "import json;print('  latest =', json.load(open('emscripten-releases-tags.json'))['aliases']['latest'])" >&2 || true
    echo "emsdk: advance the emsdk submodule to a commit that lists $EMSDK_VERS." >&2
    exit 1
fi
./emsdk activate "$EMSDK_VERS" || { echo "emsdk: cannot activate $EMSDK_VERS" >&2; exit 1; }
. ./emsdk_env.sh
command -v emconfigure >/dev/null || { echo "emsdk: emconfigure not on PATH after activating $EMSDK_VERS" >&2; exit 1; }

EMSCRIPTEN=$EMSDK/upstream/emscripten
export PATH=$PATH:$EMSDK/upstream/bin

echo "Building emscripten libs"
embuilder build libc libc++ libc++abi zlib --pic

# echo "Building ffmpeg-x264"
# note: --disable-everything matters here. Without it libavcodec.a comes to
# 82 Mo and the accessor to 14,8 Mo; with it, 1,9 Mo and 1,7 Mo. x264 must be
# built first (see "Building libx264" below) so pkg-config finds it.
# export EM_PKG_CONFIG_PATH=$build_path/out/lib/pkgconfig
# mkdir -p $build_path/ffmpeg-x264
# cd $build_path/ffmpeg-x264
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --enable-gpl --enable-libx264 --enable-encoder=libx264
# emmake make "${MAKEFLAGS}"

# echo "Building ffmpeg-flac"
# mkdir -p $build_path/ffmpeg-flac
# cd $build_path/ffmpeg-flac
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --enable-decoder=flac
# emmake make "${MAKEFLAGS}"

# echo "Building ffmpeg-mpeg1"
# mkdir -p $build_path/ffmpeg-mpeg1
# cd $build_path/ffmpeg-mpeg1
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --enable-decoder=mpeg1video
# emmake make "${MAKEFLAGS}"

# echo "Building ffmpeg-hevc"
# mkdir -p $build_path/ffmpeg-hevc
# cd $build_path/ffmpeg-hevc
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --enable-decoder=hevc
# emmake make "${MAKEFLAGS}"

# echo "Building ffmpeg-h26x"
# mkdir -p $build_path/ffmpeg-h26x
# cd $build_path/ffmpeg-h26x
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=h261 --enable-decoder=h263 --enable-decoder=h263i --enable-decoder=h263p --enable-decoder=flv --extra-cflags="-fvisibility=hidden"
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o tx_float.o

# echo "Building ffmpeg-vc2"
# note: needs the dirac_decoder_select fix in ffmpeg.patch - diracdsp takes its
# ff_put_dirac_pixels* from qpeldsp, which dirac_decoder_select does not list.
# mkdir -p $build_path/ffmpeg-vc2
# cd $build_path/ffmpeg-vc2
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --enable-decoder=dirac
# emmake make "${MAKEFLAGS}"

# echo "Building ffmpeg-g726"
# mkdir -p $build_path/ffmpeg-g726
# cd $build_path/ffmpeg-g726
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --enable-decoder=adpcm_g726 --enable-decoder=adpcm_g726le
# emmake make "${MAKEFLAGS}"

# ffmpeg-eac3.patch: the side channels of a 7.1 sound, when the dependent frame
# does not give them again. The transforms in double precision and in integers,
# 13 MB that E-AC-3 does not use, are taken out of the archive; eac3_stubs.c in
# the filter stands for their tables.
# echo "Building ffmpeg-eac3"
# git -C $source_path/ffmpeg apply $source_path/ffmpeg-eac3.patch
# mkdir -p $build_path/ffmpeg-eac3
# cd $build_path/ffmpeg-eac3
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=eac3
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o

# The transforms, 17 MB that these lossless decoders do not use, are taken out of the archive.
# echo "Building ffmpeg-truehd"
# mkdir -p $build_path/ffmpeg-truehd
# cd $build_path/ffmpeg-truehd
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=mlp --enable-decoder=truehd --extra-cflags="-fvisibility=hidden"
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o tx_float.o

# echo "Building ffmpeg-vc1"
# mkdir -p $build_path/ffmpeg-vc1
# cd $build_path/ffmpeg-vc1
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=vc1 --enable-decoder=wmv3 --extra-cflags="-fvisibility=hidden"
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o tx_float.o

# echo "Building ffmpeg-msmpeg4"
# mkdir -p $build_path/ffmpeg-msmpeg4
# cd $build_path/ffmpeg-msmpeg4
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=wmv1 --enable-decoder=wmv2 --enable-decoder=msmpeg4v1 --enable-decoder=msmpeg4v2 --enable-decoder=msmpeg4v3 --extra-cflags="-fvisibility=hidden"
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o tx_float.o

# echo "Building ffmpeg-wmapro"
# mkdir -p $build_path/ffmpeg-wmapro
# cd $build_path/ffmpeg-wmapro
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=wmapro --enable-decoder=wmalossless --enable-decoder=wmavoice --extra-cflags="-fvisibility=hidden"
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o

# ffmpeg-h264.patch: H264_DEPTHS_8_10 leaves out the depths of 9, 12 and 14 bits, which
# make a third of the decoder. Hidden, the functions that nothing calls leave the module.
# echo "Building ffmpeg-h264"
# git -C $source_path/ffmpeg apply $source_path/ffmpeg-h264.patch
# mkdir -p $build_path/ffmpeg-h264
# cd $build_path/ffmpeg-h264
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=h264 --extra-cflags="-DH264_DEPTHS_8_10=1 -fvisibility=hidden"
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o tx_float.o

# echo "Building ffmpeg-ffv1"
# mkdir -p $build_path/ffmpeg-ffv1
# cd $build_path/ffmpeg-ffv1
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-debug --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --disable-everything --disable-avformat --disable-avfilter --disable-avdevice --disable-swscale --disable-swresample --enable-decoder=ffv1 --extra-cflags="-fvisibility=hidden"
# emmake make "${MAKEFLAGS}"
# emar d libavutil/libavutil.a tx_double.o tx_int32.o tx_float.o

# echo "Building ffmpeg-dmx"
# mkdir -p $build_path/ffmpeg-dmx
# cd $build_path/ffmpeg-dmx
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-decoders --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic  --disable-encoders --disable-parsers --disable-muxers --disable-protocols --disable-filters  --disable-indevs  --disable-bsfs --enable-protocol=file
# emmake make "${MAKEFLAGS}"

# echo "Building ffmpeg-full"
# mkdir -p $build_path/ffmpeg-full
# cd $build_path/ffmpeg-full
# emconfigure $source_path/ffmpeg/configure --target-os=none --arch=x86_32 --enable-cross-compile --disable-x86asm --disable-inline-asm --disable-stripping --disable-programs --disable-doc --disable-runtime-cpudetect --disable-autodetect --disable-pthreads --pkg-config-flags="--static" --nm="$source_path/emsdk/upstream/bin/llvm-nm" --ar=emar --ranlib=emranlib --cc=emcc --cxx=em++ --objcc=emcc --dep-cc=emcc --enable-pic --enable-gpl
# emmake make "${MAKEFLAGS}"


echo "Building gpac"
cd $source_path/gpac
source $source_path/gpac/check_revision.sh

mkdir -p $build_path/gpac
cd $build_path/gpac
gpac_flags="--enable-pic --use-xvid=no --disable-qjs --use-png=no --use-jpeg=no --disable-ogg --use-vorbis=no --extra-libs=-sERROR_ON_UNDEFINED_SYMBOLS=0"

if test "$debuginfo" = "yes"; then
    gpac_flags+=" --enable-debug --extra-cflags=-g"
fi
emconfigure $source_path/gpac/configure $gpac_flags
emmake make "${MAKEFLAGS}"

echo "Building gpac minimal"
mkdir -p $build_path/gpac_minimal
cd $build_path/gpac_minimal
gpac_flags="--enable-pic --disable-all --enable-fin --enable-fout --enable-writegen --enable-resample --enable-reframer --enable-log --disable-qjs --use-png=no --use-jpeg=no --use-vorbis=no --disable-ogg --use-xvid=no --disable-sdl --extra-libs=-sERROR_ON_UNDEFINED_SYMBOLS=0"

if test "$debuginfo" = "yes"; then
    # --enable-debug alone only drops optimization to -O0 and keeps
    # asserts (see gpac/configure); it never actually adds -g, so
    # libgpac_static.a ends up with zero debug symbols regardless. The
    # EMCCFLAGS="-g" set above is a dead variable (never exported/used) -
    # --extra-cflags is the actual passthrough gpac/configure supports.
    gpac_flags+=" --enable-debug --extra-cflags=-g"
fi
emconfigure $source_path/gpac/configure $gpac_flags
# "lib" only: the default "all" target also links the gpac/mp4box CLI
# tools, which need filters (http/net, isobmff writers, ...) this minimal
# build deliberately drops via --disable-all, so that link fails. We only
# need libgpac_static.a to embed into solver_minimal.
emmake make lib "${MAKEFLAGS}"

echo "Building rapidjson"
mkdir -p $build_path/rapidjson
cd $build_path/rapidjson
emcmake cmake $source_path/rapidjson $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building libpng"
mkdir -p $build_path/libpng
cd $build_path/libpng
emcmake cmake $source_path/libpng-code -DPNG_SHARED=OFF -DPNG_STATIC=ON -DPNG_EXECUTABLES=OFF -DPNG_TESTS=OFF -DPNG_FRAMEWORK=OFF -DPNG_DEBUG=OFF -DPNG_HARDWARE_OPTIMIZATIONS=OFF  -DCMAKE_C_FLAGS="-fpic" $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building libjpeg"
cd $source_path
wget -nc http://www.ijg.org/files/jpegsrc.v9e.tar.gz
tar -xf jpegsrc.v9e.tar.gz
mkdir -p $build_path/libjpeg
cd $build_path/libjpeg
emconfigure $source_path/jpeg-9e/configure --enable-static --disable-shared CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building higway"
mkdir -p $build_path/higway
cd $build_path/higway
emcmake cmake $source_path/highway -DCMAKE_C_FLAGS="-fpic" -DHWY_ENABLE_CONTRIBS=OFF -DHWY_ENABLE_EXAMPLES=OFF -DHWY_ENABLE_INSTAL=OFF -DHWY_ENABLE_TESTS=OFF  $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building brotli"
cd $source_path/brotli
sh ./bootstrap
mkdir -p $build_path/brotli
cd $build_path/brotli
emconfigure $source_path/brotli/configure --enable-static --disable-shared CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building libjxl"
cd $source_path/libjxl
#git submodule update --init --recursive
mkdir -p $build_path/libjxl
cd $build_path/libjxl
emcmake cmake $source_path/libjxl -DCMAKE_C_FLAGS="-fpic" -DBUILD_SHARED_LIBS=FALSE -DJPEGXL_ENABLE_FUZZERS=FALSE -DJPEGXL_ENABLE_DEVTOOLS=FALSE -DJPEGXL_ENABLE_TOOLS=FALSE -DJPEGXL_ENABLE_JPEGLI=FALSE -DJPEGXL_ENABLE_JPEGLI_LIBJPEG=FALSE -DJPEGXL_ENABLE_DOXYGEN=FALSE -DJPEGXL_ENABLE_MANPAGES=FALSE -DJPEGXL_ENABLE_BENCHMARK=FALSE -DJPEGXL_ENABLE_EXAMPLES=FALSE -DJPEGXL_BUNDLE_LIBPNG=FALSE -DJPEGXL_ENABLE_JNI=FALSE -DJPEGXL_ENABLE_SJPEG=FALSE -DJPEGXL_ENABLE_OPENEXR=FALSE -DJPEGXL_ENABLE_SKCMS=FALSE -DJPEGXL_BUNDLE_SKCMS=FALSE -DJPEGXL_ENABLE_VIEWERS=FALSE -DJPEGXL_ENABLE_TCMALLOC=FALSE -DJPEGXL_ENABLE_PLUGINS=FALSE -DJPEGXL_ENABLE_COVERAGE=FALSE -DJPEGXL_ENABLE_PROFILER=FALSE -DJPEGXL_ENABLE_SIZELESS_VECTORS=FALSE -DJPEGXL_ENABLE_TRANSCODE_JPEG=FALSE -DJPEGXL_ENABLE_BOXES=FALSE -DJPEGXL_STATIC=ON -DJPEGXL_WARNINGS_AS_ERRORS=FALSE -DBUILD_TESTING=FALSE $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building openjpeg"
mkdir -p $build_path/openjpeg
cd $build_path/openjpeg
emcmake cmake $source_path/openjpeg -DCMAKE_C_FLAGS="-fPIC" -DBUILD_JPIP=OFF $CMAKE_BUILD_TYPE
emmake make

echo "Building libx264"
mkdir -p $build_path/x264
cd $build_path/x264
emconfigure $source_path/x264/configure --enable-static --enable-pic --disable-cli  --disable-asm --disable-thread --host=i686-gnu --prefix="$build_path/out"
emmake make install-lib-static "${MAKEFLAGS}"


echo "Building liba52"
cd $source_path
wget -nc https://distfiles.adelielinux.org/source/a52dec/a52dec-0.8.0.tar.gz
tar -xf a52dec-0.8.0.tar.gz
mkdir -p $build_path/liba52
cd $build_path/liba52
emconfigure $source_path/a52dec-0.8.0/configure  --disable-oss CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building ogg"
mkdir -p $build_path/ogg
cd $build_path/ogg
emcmake cmake $source_path/ogg -DCMAKE_C_FLAGS="-fpic" $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building vorbis"
mkdir -p $build_path/vorbis
cd $build_path/vorbis
emcmake cmake $source_path/vorbis -DCMAKE_C_FLAGS="-fpic"  -DOGG_LIBRARY=$build_path/ogg  -DOGG_INCLUDE_DIR="$source_path/ogg/include;$build_path/ogg/include" -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DHAVE_LIBM=OFF -DBUILD_TESTING=OFF  $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building xvid"
cd $source_path
wget -nc https://downloads.xvid.com/downloads/xvidcore-1.3.7.tar.gz
tar -xf xvidcore-1.3.7.tar.gz
mkdir -p $build_path/xvidcore
cd $source_path/xvidcore/build/generic
emconfigure ./configure --disable-assembly --disable-pthread CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}" libxvidcore.a
cp $source_path/xvidcore/build/generic/=build/libxvidcore.a $build_path/xvidcore

echo "Building libmad"
cd $source_path
wget -nc ftp://ftp.mars.org/pub/mpeg//libmad-0.15.1b.tar.gz
tar -xf libmad-0.15.1b.tar.gz
mkdir -p $build_path/libmad
cd $build_path/libmad
if test "$debuginfo" = "yes"; then
    mad_flags+="--enable-debugging"
fi
emconfigure $source_path/libmad-0.15.1b/configure --enable-static --with-pic CFLAGS=-Wno-error=unused-command-line-argument --build=x86_64-unknown-linux-gnu $mad_flags
emmake make "${MAKEFLAGS}"

echo "Building h264bsd"
mkdir -p $build_path/h264bsd
cd $build_path/h264bsd
h264bsd_cflags="-fPIC -O3"
if test "$debuginfo" = "yes"; then
    h264bsd_cflags="-fPIC -O0 -g"
fi
emcc -c $h264bsd_cflags -I$source_path/h264bsd/src $source_path/h264bsd/src/*.c
emar rcs libh264bsd.a *.o

echo "Building theora"
cd $source_path/theora
./autogen.sh
mkdir -p $build_path/theora
cd $build_path/theora
emconfigure $source_path/theora/configure --disable-shared --enable-static --disable-examples --disable-encode --disable-vorbistest  --disable-oggtest --disable-asm --disable-spec --disable-doc --with-ogg-libraries=$build_path/ogg  --with-ogg-includes="$build_path/ogg/include -I$source_path/ogg/include" CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building libmpeg2"
cd $source_path/libmpeg2
mkdir -p $build_path/libmpeg2
cd $build_path/libmpeg2
emconfigure $source_path/libmpeg2/configure  --host=generic-unknown-linux-gnu --disable-sdl  --enable-static --with-pic
emmake make "${MAKEFLAGS}"


echo "Building libfaad"
cd $source_path/libfaad
mkdir -p $build_path/libfaad
cd $build_path/libfaad
emcmake cmake $source_path/faad2 $CMAKE_BUILD_TYPE -DCMAKE_C_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=OFF -DFAAD2_BUILD_PROGRAMS=OFF -DFAAD2_BUILD_TESTS=OFF -DFAAD2_BUILD_EXAMPLES=OFF -DFAAD2_ENABLE_STATIC=ON -DFAAD2_ENABLE_PIC=ON
emmake make "${MAKEFLAGS}"

echo "Building libraw"
# The submodule is LibRaw; "libraw" only resolves on a case-insensitive file
# system (macOS), not on the Linux CI.
cd $source_path/LibRaw
autoreconf --install
mkdir -p $build_path/libraw
cd $build_path/libraw
emconfigure $source_path/LibRaw/configure --disable-examples --disable-jasper --disable-openmp CFLAGS="-fPIC -fvisibility=hidden" CXXFLAGS="-fPIC -fvisibility=hidden -fvisibility-inlines-hidden"
emmake make "${MAKEFLAGS}"

echo "Building libde265"
mkdir -p $build_path/libde265
cd $build_path/libde265
emcmake cmake $source_path/libde265  $CMAKE_BUILD_TYPE -DBUILD_SHARED_LIBS=OFF
emmake make "${MAKEFLAGS}"


echo "Building libheif"
mkdir -p $build_path/libheif
cd $build_path/libheif
# de265.h includes <libde265/de265-version.h>, which libde265 generates in its
# build directory, not next to its sources: hence the extra -I.
CONFIGURE_ARGS="-DENABLE_MULTITHREADING_SUPPORT=OFF -DWITH_GDK_PIXBUF=OFF -DWITH_EXAMPLES=OFF -DBUILD_SHARED_LIBS=OFF -DENABLE_PLUGIN_LOADING=OFF -DWITH_LIBDE265=ON -DBUILD_TESTING=OFF -DLIBDE265_INCLUDE_DIR=$source_path/libde265 -DLIBDE265_LIBRARY=$build_path/libde265/libde265/libde265.a"
emcmake cmake $source_path/libheif  $CONFIGURE_ARGS $CMAKE_BUILD_TYPE  -DCMAKE_C_FLAGS="-fpic -D__EMSCRIPTEN_STANDALONE_WASM__ -I$build_path/libde265" -DCMAKE_CXX_FLAGS="-fpic -D__EMSCRIPTEN_STANDALONE_WASM__ -I$build_path/libde265"
emmake make "${MAKEFLAGS}"

echo "Building libaom"
mkdir -p $build_path/libaom
cd $build_path/libaom
emcmake cmake $source_path/libaom  $CMAKE_BUILD_TYPE -DAOM_TARGET_CPU=generic -DENABLE_DOCS=OFF -DENABLE_TESTS=OFF -DENABLE_EXAMPLES=OFF -DENABLE_TOOLS=OFF -DBUILD_SHARED_LIBS=OFF -DCMAKE_C_FLAGS="-fpic"
emmake make "${MAKEFLAGS}"

# echo "Building dav1d"
# mkdir -p $build_path/dav1d
# cd $build_path/dav1d
# meson setup build \
#   --cross-file cross_wasm.txt \
#   -Ddefault_library=static \
#   -Denable_asm=false \
#   -Denable_tools=false \
#   -Denable_tests=false \
#   --buildtype release

# ninja -C build


echo "Building timidity"
cd $source_path/timidity
autoreconf -fiv
mkdir -p $build_path/timidity
cd $build_path/timidity
emconfigure $source_path/timidity/configure CFLAGS="-std=gnu89 -Wno-implicit-function-declaration -Wno-implicit-int -fPIC"
# TiMidity's Makefiles set "AR = ar" themselves, which overrides the emar that
# emmake exports; only a command-line assignment wins over it. On macOS the
# system ar cannot index WebAssembly objects and silently writes an empty
# archive - libarc.a and libunimod.a came out at 96 bytes, libmidi linked
# against nothing, and the browser then refused it for ten missing symbols.
emmake make "${MAKEFLAGS}" AR=emar -C libarc
emmake make "${MAKEFLAGS}" AR=emar -C libunimod
for a in libarc/libarc.a libunimod/libunimod.a; do
  n=$("$EMSDK/upstream/bin/llvm-ar" t "$a" 2>/dev/null | wc -l)
  if [ "$n" -eq 0 ]; then echo "FATAL: $a is empty - the archiver did not take the wasm objects" >&2; exit 1; fi
done


echo "Building libtiff"
# Without JPEG: the filter has its own codec for it, which leaves the strips and
# tiles to another filter, and takes the place of libjpeg under the old-style JPEG
# (LIBJPEG_ENCAP_EXTERNAL). Zstandard is given by hand: the filter brings zstd's
# decoder in a single file, that configure would not find.
cd $source_path/libtiff
./autogen.sh
mkdir -p $build_path/libtiff
cd $build_path/libtiff
emconfigure $source_path/libtiff/configure --disable-shared --disable-tools --disable-tests --disable-contrib --disable-docs --disable-cxx --disable-jpeg --disable-zstd --disable-webp --disable-lzma --disable-lerc --disable-jbig --disable-libdeflate --with-pic \
  CFLAGS="-O2 -fPIC -DOJPEG_SUPPORT=1 -DLIBJPEG_ENCAP_EXTERNAL=1 -DZSTD_SUPPORT=1 -DNDEBUG -I$source_path/../libtiff/include/jpeg -I$source_path/../libtiff"
emmake make "${MAKEFLAGS}" -C port
emmake make "${MAKEFLAGS}" -C libtiff libtiff.la

echo "Building libaiff"
cd $source_path/libaiff
./autogen.sh
mkdir -p $build_path/libaiff
cd $build_path/libaiff
emconfigure $source_path/libaiff/configure --disable-shared --enable-static --disable-tools --disable-tests --disable-docs CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building flac"
cd $source_path/flac
./autogen.sh
mkdir -p $build_path/flac
cd $build_path/flac
CFLAGS="-fPIC" emconfigure $source_path/flac/configure --disable-shared --enable-static --disable-programs --disable-examples --disable-ogg PANDOC=no
CFLAGS="-fPIC" emmake make "${MAKEFLAGS}"

echo "Building opus"
cd $source_path/opus
mkdir -p $build_path/opus
cd $build_path/opus
emcmake cmake $source_path/opus  $CMAKE_BUILD_TYPE -DCMAKE_POSITION_INDEPENDENT_CODE=ON
emmake make "${MAKEFLAGS}"


echo "Building mpg123"
cd $source_path/mpg123
touch aclocal.m4 configure Makefile.in src/config.h.in
mkdir -p $build_path/mpg123
cd $build_path/mpg123
emconfigure $source_path/mpg123/configure CFLAGS="-fPIC -O2" --disable-shared --enable-static --disable-modules --disable-audiolibs --disable-mpg123-surround --with-cpu=generic --disable-aesl
emmake make "${MAKEFLAGS}"

echo "Building nestegg"
cd $source_path/nestegg
autoreconf -ivf
mkdir -p $build_path/nestegg
cd $build_path/nestegg
emconfigure $source_path/nestegg/configure --disable-shared --enable-static CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building libvpx"
cd $source_path/libvpx
mkdir -p $build_path/libvpx
cd $build_path/libvpx
CFLAGS="-fPIC" CXXFLAGS="-fPIC"  emconfigure $source_path/libvpx/configure --target=generic-gnu --enable-static --disable-shared --enable-pic --disable-multithread --disable-runtime-cpu-detect --disable-examples --disable-tools --disable-unit-tests --disable-docs --disable-vp8-encoder --disable-vp9-encoder
CFLAGS="-fPIC" CXXFLAGS="-fPIC"  emmake make "${MAKEFLAGS}"


echo "Building poppler"
cd $source_path/poppler
PATCH_FILE_POPPLER="$source_path/poppler.patch"
echo $PATCH_FILE_POPPLER
if git apply --check "$PATCH_FILE_POPPLER" >/dev/null 2>&1; then
    echo "Applying poppler patch"
    git apply "$PATCH_FILE_POPPLER"
fi

mkdir -p $build_path/poppler
cd $build_path/poppler
emcmake cmake $source_path/poppler  $CMAKE_BUILD_TYPE -DFONT_CONFIGURATION=generic -DENABLE_LIBOPENJPEG=OFF -DENABLE_CMS=none -DENABLE_DCTDECODER=OFF -DENABLE_NSS3=OFF -DENABLE_GPGME=OFF -DENABLE_LIBTIFF=OFF -DENABLE_QT5=OFF -DENABLE_QT6=OFF -DENABLE_LCMS=OFF -DENABLE_LIBCURL=OFF -DENABLE_BOOST=OFF -DBUILD_SHARED_LIBS=OFF -DENABLE_LIBJPEG=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON
emmake make "${MAKEFLAGS}"

echo "Building libbpg"
cp $source_path/libbpg-CMakeLists.txt $source_path/libbpg/CMakeLists.txt
mkdir -p $build_path/libbpg
cd $build_path/libbpg
emcmake cmake $source_path/libbpg $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building libavif"
cd $source_path/libavif
mkdir -p $build_path/libavif
cd $build_path/libavif
emcmake cmake $source_path/libavif  $CMAKE_BUILD_TYPE -DBUILD_SHARED_LIBS=OFF -DAVIF_CODEC_AOM=OFF -DAVIF_LIBYUV=OFF -DAVIF_LIBSHARPYUV=OFF -DAVIF_JPEG=OFF -DAVIF_ZLIBPNG=OFF -DAVIF_BUILD_APPS=OFF
emmake make "${MAKEFLAGS}"

echo "Building libx265"
cd $source_path/x265_git
mkdir -p $build_path/x265_git
cd $build_path/x265_git
emcmake cmake $source_path/x265_git/source $CMAKE_BUILD_TYPE -DENABLE_ASSEMBLY=OFF -DENABLE_SHARED=OFF -DENABLE_CLI=OFF -DX64=1 -DX86_64=1
emmake make "${MAKEFLAGS}"

echo "Building lame"
cd $source_path
wget -nc https://downloads.sourceforge.net/project/lame/lame/4.0/lame-4.0.tar.gz
tar -xf lame-4.0.tar.gz
mkdir -p $build_path/lame-4.0
cd $build_path/lame-4.0
CFLAGS="-fPIC -O3" emconfigure $source_path/lame-4.0/configure --enable-static --disable-shared --disable-decoder --disable-frontend --disable-nasm --host=generic-unknown-linux-gnu
emmake make "${MAKEFLAGS}"

echo "Building fdk-aac"
cd $source_path/fdk-aac
mkdir -p $build_path/fdk-aac
cd $build_path/fdk-aac
# -fPIC on both languages: the sources are C++, and libfdkaac links the
# archive into a side module (wasm-ld: "relocation R_WASM_MEMORY_ADDR_LEB
# cannot be used against symbol `BitMask`; recompile with -fPIC").
emcmake cmake $source_path/fdk-aac $CMAKE_BUILD_TYPE -DBUILD_SHARED_LIBS=OFF \
  -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC" -DBUILD_PROGRAMS=OFF
emmake make "${MAKEFLAGS}"

echo "Building mpeghdec"
# Fraunhofer MPEG-H 3D Audio decoder (C++). Library only: the demo tools
# fetch ilo and mmtisobmff from GitHub and are not needed by the filter.
# The symbol prefix (default ON) keeps it apart from libfdk-aac.
mkdir -p $build_path/mpeghdec
cd $build_path/mpeghdec
emcmake cmake $source_path/mpeghdec $CMAKE_BUILD_TYPE -DBUILD_SHARED_LIBS=OFF \
  -DCMAKE_CXX_FLAGS="-fPIC" -Dmpeghdec_BUILD_BINARIES=OFF -Dmpeghdec_BUILD_DOC=OFF
emmake make "${MAKEFLAGS}"

echo "Building vgmstream"
# vgmstream (ISC): hundreds of game audio formats. Only its built-in decoders
# (ADPCM families, HCA, ATRAC9, G.719, G.722.1...): mpg123, Vorbis, FFmpeg,
# CELT and Speex are left out, so formats that need them are not decoded.
mkdir -p $build_path/vgmstream
cd $build_path/vgmstream
emcmake cmake $source_path/vgmstream $CMAKE_BUILD_TYPE -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC -Wno-error=pass-failed" \
  -DUSE_MPEG=OFF -DUSE_VORBIS=OFF -DUSE_FFMPEG=OFF -DUSE_CELT=OFF -DUSE_SPEEX=OFF -DBUILD_CLI=OFF
emmake make "${MAKEFLAGS}" libvgmstream

echo "Building libg722"
# libg722 (Sippy; CMU / public domain / BSD-2): ITU G.722, bit-exact at 64, 56
# and 48 kbit/s. Only the decoder is needed, and its CMake turns LTO on when
# the toolchain allows it, so the one file is compiled directly.
mkdir -p $build_path/libg722
cd $build_path/libg722
emcc -O3 -fPIC -I$source_path/libg722 -c $source_path/libg722/g722_decode.c -o g722_decode.o
emar rcs libg722.a g722_decode.o

echo "Building snappy"
# snappy (Google, BSD-3): the second-stage compressor of Hap frames. Only the
# library target - no tests, no benchmarks (they want googletest and the
# benchmark submodules, which are not checked out). It is C++; the Hap filter
# only calls it through snappy-c.h. Its CMake builds with -Werror, and clang
# reports the vectorisation hints it cannot honour for wasm as warnings, hence
# -Wno-error=pass-failed.
mkdir -p $build_path/snappy
cd $build_path/snappy
emcmake cmake $source_path/snappy $CMAKE_BUILD_TYPE \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC -Wno-error=pass-failed" \
  -DBUILD_SHARED_LIBS=OFF -DSNAPPY_BUILD_TESTS=OFF -DSNAPPY_BUILD_BENCHMARKS=OFF \
  -DSNAPPY_INSTALL=OFF
emmake make "${MAKEFLAGS}" snappy

echo "Building hap"
# hap (Vidvox, BSD-2): the reference Hap frame reader. One C file, which turns
# a Hap frame into its DXT1/DXT5/RGTC1 texture(s); the texture decode itself
# is bcdec, in the filter.
mkdir -p $build_path/hap
cd $build_path/hap
emcc -O3 -fPIC -I$source_path/hap/source -I$source_path/snappy \
  -c $source_path/hap/source/hap.c -o hap.o
emar rcs libhap.a hap.o

echo "Building cineform-sdk"
# GoPro's CineForm SDK (Apache-2.0 or MIT), decoder half only
# (BUILD_SEPARATED, target CFHDDecoderStatic).
# cineform.patch, every change but the first set under __EMSCRIPTEN__ only:
#  - Codec/thread.h, Codec/cpuid.c: the decoder hands its work to thread pools
#    (a START message, then a wait). A side module has no threads, so the
#    wait would never end. CFHD_INLINE_POOL runs a pool's procedure on the
#    caller's thread when START is sent, and the processor count is reported
#    as 1 - the decoder splits some work by that count, one share per thread
#    index. Output identical to the stock SDK limited to one thread (the stock
#    SDK with several threads is not even deterministic on some formats);
#  - Codec/InvertHorizontalStrip16s.c, ConvertLib/ImageConverter.cpp: MMX
#    (__m64), which emscripten does not emulate - the first only includes the
#    header, the second already skips it for Win64;
#  - Codec/allocator.h: clang's <mm_malloc.h> redefines emscripten's
#    _mm_malloc; Codec/swap.h: a dangling extern "C" lands on <byteswap.h>.
# -D_ASMOPT=0: wasm32 is not LP64, so config.h would select the x86 __asm
# blocks of bitstream.c. -msimd128 -msse2: the SDK's SSE2 runs on
# emscripten's emulation (WebAssembly SIMD required at run time).
cd $source_path/cineform-sdk
git apply --check ../cineform.patch 2>/dev/null && git apply ../cineform.patch
mkdir -p $build_path/cineform-sdk
cd $build_path/cineform-sdk
emcmake cmake $source_path/cineform-sdk $CMAKE_BUILD_TYPE -DBUILD_TOOLS=OFF -DBUILD_SEPARATED=ON \
  -DCMAKE_C_FLAGS="-fPIC -msimd128 -msse2 -D_ASMOPT=0 -w" \
  -DCMAKE_CXX_FLAGS="-fPIC -msimd128 -msse2 -D_ASMOPT=0 -w"
emmake make "${MAKEFLAGS}" CFHDDecoderStatic

echo "Building svt-jpeg-xs"
# Intel's SVT-JPEG-XS (BSD-2-Clause-Patent), library only. From v0.10.0 an
# unknown processor - emscripten reports "x86" without ARCH_X86_64 - builds
# the portable C paths, with no SIMD tree and no nasm.
# svt-jpeg-xs.patch: the decoder's API always runs its three stages (header
# and slice cutting, slices, slice boundaries and colour transform) on worker
# threads, which never start in a side module, so get_frame() would wait
# forever. The patch adds svt_jpeg_xs_sync_decoder_open/decode/close
# (Source/Lib/Decoder/Codec/DecSync.c), the same stages called in order on the
# caller's thread, and makes the slice-cutting function non-static for it.
# Output identical to the stock threaded decoder. JPEGXS_LTO=OFF: the side
# module links plain objects. CMAKE_OUTPUT_DIRECTORY: the project otherwise
# writes into its own source tree (Bin/Release), where a native build would
# land as well.
cd $source_path/svt-jpeg-xs
git apply --check ../svt-jpeg-xs.patch 2>/dev/null && git apply ../svt-jpeg-xs.patch
mkdir -p $build_path/svt-jpeg-xs
cd $build_path/svt-jpeg-xs
emcmake cmake $source_path/svt-jpeg-xs $CMAKE_BUILD_TYPE -DBUILD_SHARED_LIBS=OFF -DBUILD_APPS=OFF \
  -DJPEGXS_LTO=OFF -DCMAKE_OUTPUT_DIRECTORY=$build_path/svt-jpeg-xs/Bin -DCMAKE_C_FLAGS="-fPIC"
emmake make "${MAKEFLAGS}" SvtJpegxsLib

echo "Building LCEVCdec"
# V-Nova's LCEVCdec (BSD-3-Clause-Clear, no patent licence), the C API and CPU
# pipeline as static libraries. LCEVCdec.patch:
#  - VN_SDK_WASM_WRAPPER (new, default ON): under emscripten the project
#    otherwise drops the C API and the CPU pipeline and builds its own
#    JavaScript wrapper; OFF builds them as for any other platform;
#  - -pthread and -msimd128 -mavx only with VN_SDK_THREADING / VN_SDK_SIMD:
#    -pthread makes objects a module without shared memory cannot link;
#  - the API's event dispatcher started a std::thread whatever
#    VN_SDK_THREADING said; without threading it now delivers events on the
#    caller's thread (the rest of the library already ran its tasks inline);
#  - two api_utility files that do not compile under emscripten.
# No SIMD: the portable C paths, as the WebAssembly runtime is not assumed to
# have SIMD. Only the targets the filter links: the sample and test harness
# need ffmpeg, CLI11 and fmt.
cd $source_path/LCEVCdec
git apply --check ../LCEVCdec.patch 2>/dev/null && git apply ../LCEVCdec.patch
mkdir -p $build_path/LCEVCdec
cd $build_path/LCEVCdec
emcmake cmake $source_path/LCEVCdec $CMAKE_BUILD_TYPE -DBUILD_SHARED_LIBS=OFF -DVN_SDK_WASM_WRAPPER=OFF \
  -DVN_SDK_THREADING=OFF -DVN_SDK_SIMD=OFF -DVN_SDK_SAMPLE_SOURCE=OFF -DVN_SDK_TRACING=OFF \
  -DVN_SDK_METRICS=OFF -DVN_SDK_SYSTEM_INSTALL=OFF -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC"
emmake make "${MAKEFLAGS}" lcevc_dec_api lcevc_dec_pipeline_cpu lcevc_dec_extract

# echo "Building dav2d"
# # dav2d est le decodeur AV2 de VideoLAN, derive de dav1d. Seule dependance du
# # depot batie avec meson : les autres passent par emcmake/emconfigure, qui
# # posent eux-memes la toolchain, alors que meson exige le fichier de
# # cross-compilation cross_wasm.txt place a cote de ce script.
# if ! command -v meson >/dev/null 2>&1; then
#     echo "ERREUR: meson est requis pour dav2d (pip install meson)" >&2
#     exit 1
# fi
# # -Denable_asm=false: les noyaux SIMD de dav2d sont en assembleur x86/ARM.
# # -Denable_tools/tests/examples=false: le CLI et les tests tirent SDL et des
# #   donnees de test dont la bibliotheque n'a pas besoin.
# rm -rf $build_path/dav2d
# meson setup $build_path/dav2d $source_path/dav2d \
#   --cross-file $source_path/cross_wasm.txt \
#   -Ddefault_library=static \
#   -Denable_asm=false \
#   -Denable_tools=false \
#   -Denable_tests=false \
#   -Denable_examples=false \
#   --buildtype release
# ninja -C $build_path/dav2d

echo "Building vvdec"
# The vvdec submodule must stay on the v3.2.0 tag. On master as of
# v3.2.0-30-g81156d6 ("make VPS, SPS, PPS shared_ptrs also" and following),
# vvdec::Picture::finalInit dereferences a null pointer and the decoder
# segfaults after ~10 pictures - reproduced with the stock upstream vvdecapp
# built natively, single- and multi-threaded, so it is not specific to this
# wasm build or to the filter driving it.
cd $source_path/vvdec
# Same idiom as poppler above: the local adaptations (C++17, making the WASM
# -pthread compile flag opt-out, and dropping the embind bindings) live in a
# patch file instead of an in-place perl rewrite, so re-running this script is
# idempotent.
PATCH_FILE_VVDEC="$source_path/vvdec.patch"
if git apply --check "$PATCH_FILE_VVDEC" >/dev/null 2>&1; then
    echo "Applying vvdec patch"
    git apply "$PATCH_FILE_VVDEC"
fi

mkdir -p $build_path/vvdec
cd $build_path/vvdec
# - VVDEC_ENABLE_WASM_PTHREADS=OFF: see vvdec.patch. The filter drives the
#   decoder with vvdecParams.threads = 0, i.e. fully in the calling thread.
# - VVDEC_ENABLE_X86_SIMD=OFF: keeps vvdec scalar. The WASM branch of vvdec's
#   CMakeLists otherwise adds -msimd128, which no other module in this player
#   is built with. Turn it back ON (and accept the simd128 requirement) if
#   decoding speed matters more than uniformity.
# - VVDEC_ENABLE_WASM_BINDINGS=OFF: see vvdec.patch. Drops vvdec's embind JS
#   bindings, which the filter does not use and which no longer compile against
#   emscripten 6.0.8's embind headers.
# - VVDEC_ENABLE_WERROR=OFF: upstream builds with -Werror, and the emscripten
#   clang warns on constructs (unused templates/functions/local typedefs) that
#   the native builds do not.
# - VVDEC_ENABLE_LINK_TIME_OPT=OFF: avoids shipping LTO bitcode in the .a that
#   is later linked into a side module.
# - VVDEC_TOPLEVEL_OUTPUT_DIRS=OFF: keeps artifacts in the build tree instead
#   of writing them back into the vvdec submodule's bin/ and lib/.
emcmake cmake $source_path/vvdec $CMAKE_BUILD_TYPE \
  -DBUILD_SHARED_LIBS=OFF \
  -DVVDEC_LIBRARY_ONLY=ON \
  -DVVDEC_ENABLE_WASM_PTHREADS=OFF \
  -DVVDEC_ENABLE_X86_SIMD=OFF \
  -DVVDEC_ENABLE_WASM_BINDINGS=OFF \
  -DVVDEC_ENABLE_WERROR=OFF \
  -DVVDEC_ENABLE_LINK_TIME_OPT=OFF \
  -DVVDEC_TOPLEVEL_OUTPUT_DIRS=OFF \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DCMAKE_CXX_FLAGS="-fPIC" \
  -DCMAKE_C_FLAGS="-fPIC"

# "vvdec" only: the default "all" target also builds tests/vvdec_unit_test,
# an executable whose link still carries vvdec's WASM -sUSE_PTHREADS link
# options and therefore fails against these non-pthread objects. Only
# libvvdec.a is needed here.
emmake make vvdec "${MAKEFLAGS}"

# ---------------------------------------------------------------------------
# Image decoders added for the still-image formats (GIF, WebP, JPEG-LS, JPEG XR,
# JBIG/JBIG2, DjVu, FLIF, ICNS, IFF/ILBM, XCF, PSD, JPEG XT, Exif).
# ---------------------------------------------------------------------------

# jbigkit and jxrlib call "ar" and "ranlib" by name in their makefiles instead
# of honouring $(AR), so a command-line AR=emar has no effect on them. Put
# emar/emranlib in front of the system ones on PATH for those two builds only.
mkdir -p $build_path/emar-shim
printf '#!/bin/sh\nexec emar "$@"\n' > $build_path/emar-shim/ar
printf '#!/bin/sh\nexec emranlib "$@"\n' > $build_path/emar-shim/ranlib
chmod +x $build_path/emar-shim/ar $build_path/emar-shim/ranlib

echo "Building giflib"
# giflib has no out-of-tree build, so build in the source tree like xvid and
# copy the result out. "libgif.a" only: the default target also builds the
# gifbuild/giftext utilities.
cd $source_path/giflib
emmake make libgif.a CC=emcc AR=emar
mkdir -p $build_path/giflib
cp $source_path/giflib/libgif.a $build_path/giflib

echo "Building libwebp"
mkdir -p $build_path/libwebp
cd $build_path/libwebp
emcmake cmake $source_path/libwebp -DCMAKE_C_FLAGS="-fpic" -DBUILD_SHARED_LIBS=OFF -DWEBP_BUILD_ANIM_UTILS=OFF -DWEBP_BUILD_CWEBP=OFF -DWEBP_BUILD_DWEBP=OFF -DWEBP_BUILD_GIF2WEBP=OFF -DWEBP_BUILD_IMG2WEBP=OFF -DWEBP_BUILD_VWEBP=OFF -DWEBP_BUILD_WEBPINFO=OFF -DWEBP_BUILD_WEBPMUX=OFF -DWEBP_BUILD_EXTRAS=OFF -DWEBP_BUILD_WEBP_JS=OFF $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building charls"
mkdir -p $build_path/charls
cd $build_path/charls
emcmake cmake $source_path/charls -DCMAKE_CXX_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=OFF -DCHARLS_BUILD_TESTS=OFF -DCHARLS_BUILD_SAMPLES=OFF -DCHARLS_BUILD_CLI=OFF -DCHARLS_INSTALL=OFF $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building jbigkit"
# In-tree again (plain handwritten makefile), and only the library: the default
# target also builds the tstcodec test program.
cd $source_path/jbig/libjbig
PATH=$build_path/emar-shim:$PATH emmake make libjbig.a CC=emcc CFLAGS="-O2 -fPIC"
mkdir -p $build_path/jbig
cp $source_path/jbig/libjbig/libjbig.a $build_path/jbig

echo "Building jbig2dec"
cd $source_path/jbig2dec
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/jbig2dec
cd $build_path/jbig2dec
# -DNDEBUG: no solver exports what assert() calls
emconfigure $source_path/jbig2dec/configure --enable-static --disable-shared --without-libpng CFLAGS="-fPIC -O3 -DNDEBUG -fvisibility=hidden"
emmake make "${MAKEFLAGS}" libjbig2dec.la

echo "Building jxrlib"
mkdir -p $build_path/jxrlib
cd $source_path/jxrlib
# jxrlib.patch: what a damaged file could make the decoder read or write out
# of bounds - a run of zeros past its 15-entry table and past the 16
# coefficients of a block, the reserved colour format 5 that leaves a plane
# without channels (and its buffers NULL, which wasm does not trap), a planar
# alpha of another size than the image, strstr on signatures read without a
# terminator - and three asserts turned into the error that follows them.
# The asserts left are caught by the filter (jxr_assertion_failed).
git apply --check ../jxrlib.patch 2>/dev/null && git apply ../jxrlib.patch
# CFLAGS has to be restated in full because the makefile assigns it
# unconditionally, and the three -Wno-error flags are needed because jxrlib
# predates C99 conformance being enforced: _byteswap_ulong is defined in
# strcodec.c but declared in no header, and JXRGlue passes typed pointers to
# void** parameters. Same relaxations Debian carries as patches.
PATH=$build_path/emar-shim:$PATH emmake make CC=emcc DIR_BUILD=$build_path/jxrlib CFLAGS="-I. -Icommon/include -Iimage/sys -D__ANSI__ -DDISABLE_PERF_MEASUREMENT -w -Wno-error=implicit-function-declaration -Wno-error=incompatible-pointer-types -Wno-error=int-conversion -fPIC -O2" $build_path/jxrlib/libjpegxr.a $build_path/jxrlib/libjxrglue.a
# the libjxr filter turns those asserts into a longjmp, with wasm exceptions:
# the two objects that implement it, which no solver exports
cd $build_path/jxrlib
embuilder build --pic libemcc-legacysjlj
emar x $(em-config CACHE)/sysroot/lib/wasm32-emscripten/pic/libemcc-legacysjlj.a emscripten_setjmp.o __c_longjmp.o
rm -f libruntime.a
emar rcs libruntime.a emscripten_setjmp.o __c_longjmp.o

echo "Building libexif"
cd $source_path/libexif
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/libexif
cd $build_path/libexif
emconfigure $source_path/libexif/configure --enable-static --disable-shared --disable-nls --disable-docs CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building libicns"
cd $source_path/libicns
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/libicns
cd $build_path/libicns
# libicns requires libpng even for the library part, and its configure link
# test has nothing to find in the emscripten sysroot, so point it at the libpng
# built above (source tree for png.h, build tree for pnglibconf.h).
emconfigure $source_path/libicns/configure --enable-static --disable-shared --without-jasper CFLAGS="-fPIC" CPPFLAGS="-I$source_path/libpng-code -I$build_path/libpng" LDFLAGS="-L$build_path/libpng" LIBS="-lpng16 -lz"
emmake make "${MAKEFLAGS}"

echo "Building libiff"
cd $source_path/libiff
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/libiff
cd $build_path/libiff
emconfigure $source_path/libiff/configure --enable-static --disable-shared --prefix=$build_path/out CFLAGS="-fPIC"
# Library subdirectory only: the iffjoin/iffpp command line tools do not
# compile out of tree (they include "iff.h" without the source include path).
# It is installed into $build_path/out because libilbm links against it.
emmake make "${MAKEFLAGS}" -C src/libiff
emmake make -C src/libiff install

echo "Building libilbm"
cd $source_path/libilbm
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/libilbm
cd $build_path/libilbm
# libilbm looks for libiff through pkg-config, which knows nothing about the
# emscripten prefix; its configure accepts these two variables instead.
LIBIFF_CFLAGS="-I$build_path/out/include" LIBIFF_LIBS="-L$build_path/out/lib -liff" emconfigure $source_path/libilbm/configure --enable-static --disable-shared --prefix=$build_path/out CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}" -C src/libilbm

echo "Building flif"
mkdir -p $build_path/flif
cd $build_path/flif
# The CMake project lives in src/, and requires libpng (used by the encoder's
# PNG input path). Only the decoder library is built here; swap the target for
# flif_lib_static to get the encoder as well.
emcmake cmake $source_path/flif/src -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON -DPNG_LIBRARY=$build_path/libpng/libpng16.a -DPNG_PNG_INCLUDE_DIR="$source_path/libpng-code" -DCMAKE_CXX_FLAGS="-fPIC -I$build_path/libpng" $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}" flif_lib_dec_static

echo "Building djvulibre"
cd $source_path/djvulibre
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/djvulibre
cd $build_path/djvulibre
emconfigure $source_path/djvulibre/configure --enable-static --disable-shared --disable-desktopfiles --disable-xmltools --disable-nls CXXFLAGS="-fPIC"
# libdjvu only: the tools/ directory builds djvused, ddjvu and friends, which
# are of no use here.
emmake make "${MAKEFLAGS}" -C libdjvu

echo "Building psd_sdk"
mkdir -p $build_path/psd_sdk
cd $build_path/psd_sdk
# Not the CMake build: it always compiles the platform NativeFile backend, and
# the Linux one includes <aio.h>, which emscripten does not have. The core
# library does not need it - a filter supplies its own psd::File implementation -
# so compile everything except those backends.
em++ -c -std=c++17 -fPIC ${EMCCFLAGS:--O3} -I$source_path/psd_sdk/src/Psd $(ls $source_path/psd_sdk/src/Psd/*.cpp | grep -v NativeFile)
emar rcs libpsd.a *.o

echo "Building libjpeg-xt"
# Thomas Richter's JPEG and JPEG XT codec (GPL-3.0). The makefile builds where
# the sources are: they are copied, from the commit, so the submodule stays
# clean.
# - ac_cv_func_setjmp/longjmp: configure's link test for them fails under emcc,
#   but emscripten does implement both, and the library refuses to compile
#   without them.
# - SETTINGS=clang: configure stores the full compiler path in SETTINGS and the
#   makefile then includes Makefile_Settings.$(SETTINGS); only the literal
#   "clang" and "gcc" variants exist.
# - its errors are setjmp/longjmp: with SUPPORT_LONGJMP=wasm, what implements
#   them stays in the module, with the two objects of libruntime.a that no
#   solver exports (as for mupdf).
# - it relies on dynamic_cast, whose implementation (__dynamic_cast and the
#   type_info classes) mm_solver_minimal_1.0.1 does not export: libruntime.a
#   carries the four objects of libc++abi it takes (std::type_info and
#   std::exception, which these classes derive from, and __abort_message).
rm -rf $build_path/libjpeg-xt
mkdir -p $build_path/libjpeg-xt/src
git -C $source_path/libjpeg-xt archive HEAD | tar x -C $build_path/libjpeg-xt/src
cd $build_path/libjpeg-xt/src
# a damaged residual no longer dereferences a missing row (the library's own
# tool crashes on such files)
patch -p1 < $source_path/libjpeg-xt.patch
ac_cv_func_longjmp=yes ac_cv_func_setjmp=yes emconfigure ./configure
emmake make "${MAKEFLAGS}" SETTINGS=clang AR=emar \
    ADDOPTS="$(sed -n 's/^ADDOPTS[[:space:]]*=[[:space:]]*//p' automakefile) -sSUPPORT_LONGJMP=wasm" libstatic
cp libjpeg.a $build_path/libjpeg-xt/
cd $build_path/libjpeg-xt
embuilder build --pic libemcc-legacysjlj
embuilder build --pic libc++abi-noexcept
emar x $(em-config CACHE)/sysroot/lib/wasm32-emscripten/pic/libemcc-legacysjlj.a emscripten_setjmp.o __c_longjmp.o
emar x $(em-config CACHE)/sysroot/lib/wasm32-emscripten/pic/libc++abi-noexcept.a private_typeinfo.o stdlib_typeinfo.o stdlib_exception.o abort_message.o
emar rcs libruntime.a emscripten_setjmp.o __c_longjmp.o private_typeinfo.o stdlib_typeinfo.o stdlib_exception.o abort_message.o

echo "Building xcftools"
cd $source_path/xcftools
# In-tree as well (its handwritten Makefile.in does not support VPATH builds),
# and only the converters: the default target also runs the gettext manpage
# rules. The two -include flags work around missing declarations under
# emscripten (munmap in io-unix.c, be64toh in xcf-general.c).
emconfigure ./configure --disable-nls CFLAGS="-fPIC -O2 -D_GNU_SOURCE -include sys/mman.h -include endian.h -I$source_path/libpng-code -I$build_path/libpng" LDFLAGS="-L$build_path/libpng"
emmake make "${MAKEFLAGS}" xcf2png xcf2pnm xcfinfo
mkdir -p $build_path/xcftools
cp $source_path/xcftools/xcf2png $source_path/xcftools/xcf2png.wasm $source_path/xcftools/xcf2pnm $source_path/xcftools/xcf2pnm.wasm $source_path/xcftools/xcfinfo $source_path/xcftools/xcfinfo.wasm $build_path/xcftools

echo "Building xcftools core"
# The converters above are executables; the libxcf filter needs the decoding
# core as an archive instead. Everything except io-unix.c and the three main()
# files: the filter hands xcftools the document through its xcf_file/xcf_length
# globals, so the mmap/open/unzip layer is not wanted - and would drag in
# process spawning that does not exist under emscripten.
mkdir -p $build_path/xcftools-lib
cd $build_path/xcftools-lib
emcc -c -fPIC ${EMCCFLAGS:--O2} -D_GNU_SOURCE -include endian.h -I$source_path/xcftools \
  $source_path/xcftools/xcf-general.c $source_path/xcftools/pixels.c \
  $source_path/xcftools/flatten.c $source_path/xcftools/flatspec.c \
  $source_path/xcftools/enums.c $source_path/xcftools/palette.c \
  $source_path/xcftools/scaletab.c $source_path/xcftools/table.c \
  $source_path/xcftools/utils.c $source_path/xcftools/nlsini.c
emar rcs libxcftools.a *.o

# bcdec (DDS/BCn) is a single public-domain header, bcdec.h: include it from the
# filter with #define BCDEC_IMPLEMENTATION in one translation unit. Nothing to
# build here.

# Two submodules deliberately have no build step, neither being portable
# to wasm32 as it stands:
# - nitro: its coda-oss base aborts at configure time with "Unexpected Pointer
#   Size: 4 Bytes" - it assumes a 64-bit target.
# - vtflib: its CMake requires libtxc_dxtn, which is not vendored here. bcdec
#   above covers the same BC1-BC7 decompression if a VTF filter needs it.

# The four libraries below have no usable git remote (SVN-only or
# tarball-only upstreams, or a git tree that needs a source generator), so they
# are fetched as release tarballs the same way libjpeg, liba52, xvid, libmad
# and lame are, instead of being submodules.

echo "Building libmng"
cd $source_path
wget -nc https://downloads.sourceforge.net/project/libmng/libmng-devel/2.0.3/libmng-2.0.3.tar.gz
tar -xf libmng-2.0.3.tar.gz
# The tarball ships the maintainer's own generated config.h, which enables
# MNG_FULL_CMS. Every .c does #include "config.h", and a quoted include is
# resolved next to the including file first, so that copy would win over the one
# CMake generates and pull in lcms2. Drop it and let the -I path find CMake's.
rm -f $source_path/libmng-2.0.3/config.h
mkdir -p $build_path/libmng
cd $build_path/libmng
# JNG frames are JPEG-compressed, so libmng needs libjpeg: point it at the
# jpeg-9e tree built above the same way vorbis is pointed at the ogg build,
# since find_package(JPEG) has nothing to find in the emscripten sysroot.
# Set -DWITH_JPEG=OFF instead if MNG-without-JNG is enough.
# zlib comes from the emscripten sysroot (embuilder built it at the top of this
# script), like it does for libpng.
# -DTRUE/-DFALSE: libmng_types.h defines HAVE_BOOLEAN and its own "boolean"
# typedef to work around jpeg-9, which makes jmorecfg.h skip the enum that would
# otherwise declare TRUE and FALSE; libmng_jpeg.c uses them anyway.
emcmake cmake $source_path/libmng-2.0.3 -DCMAKE_C_FLAGS="-fpic -DTRUE=1 -DFALSE=0" -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON -DBUILD_MAN=OFF -DWITH_LCMS2=OFF -DWITH_LCMS1=OFF -DWITH_JPEG=ON -DJPEG_LIBRARY=$build_path/libjpeg/.libs/libjpeg.a -DJPEG_INCLUDE_DIR="$source_path/jpeg-9e;$build_path/libjpeg" $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building libpgf"
cd $source_path
wget -nc https://downloads.sourceforge.net/project/libpgf/libpgf/6.14.12/libpgf-src-6.14.12.tar.gz
tar -xf libpgf-src-6.14.12.tar.gz
mkdir -p $build_path/pgf
cd $build_path/pgf
# The tarball unpacks to an unversioned "libpgf" directory, hence the "pgf"
# build directory, which would otherwise collide with it when build_path and
# source_path are the same. Its autotools setup is not usable: AC_OUTPUT is
# still called with the deprecated multi-line argument list and config.status
# then fails to find its own Makefile.in. The library is six .cpp files with no
# dependencies, so compile them directly.
# - -D__POSIX__: PGFplatform.h derives it from __linux__/__APPLE__/__GLIBC__,
#   none of which emscripten defines, and falls back to the Win32 branch.
# - -std=c++14: the sources use dynamic exception specifications
#   (throw(IOException)), removed in C++17, which is emcc's default.
em++ -c -fPIC -std=c++14 ${EMCCFLAGS:--O3} -D__POSIX__ -I$source_path/libpgf/include $source_path/libpgf/src/*.cpp
emar rcs libpgf.a Decoder.o Encoder.o PGFimage.o PGFstream.o Subband.o WaveletTransform.o

echo "Building libnsgif"
cd $source_path
wget -nc https://download.netsurf-browser.org/libs/releases/libnsgif-1.0.0-src.tar.gz
tar -xf libnsgif-1.0.0-src.tar.gz
mkdir -p $build_path/libnsgif
cd $build_path/libnsgif
# libnsgif's Makefile pulls in the separate netsurf-buildsystem package and
# does its own host/toolchain detection, neither of which survives emcc. The
# library is two C files with no dependencies, so compile them directly.
emcc -c -fPIC -std=c99 ${EMCCFLAGS:--O3} -I$source_path/libnsgif-1.0.0/include -I$source_path/libnsgif-1.0.0/src $source_path/libnsgif-1.0.0/src/gif.c $source_path/libnsgif-1.0.0/src/lzw.c
emar rcs libnsgif.a gif.o lzw.o

echo "Building recoil"
cd $source_path
wget -nc https://downloads.sourceforge.net/project/recoil/recoil/6.4.5/recoil-6.4.5.tar.gz
tar -xf recoil-6.4.5.tar.gz
mkdir -p $build_path/recoil
cd $build_path/recoil
# The git tree only holds the C source (recoil.ci) plus the transpiler
# invocation; the release tarball is the one that ships the generated recoil.c.
# Its makefile builds recoil2png and GIMP/ImageMagick plugins, none of which
# apply here, so compile the two library files directly.
emcc -c -fPIC ${EMCCFLAGS:--O3} -I$source_path/recoil-6.4.5 $source_path/recoil-6.4.5/recoil.c $source_path/recoil-6.4.5/recoil-stdio.c
emar rcs librecoil.a recoil.o recoil-stdio.o

# ---------------------------------------------------------------------------
# Audio decoders: tracker modules, chiptunes, WavPack, Speex, AMR, Musepack,
# TTA. None of these formats has a decoder in the browser.
# ---------------------------------------------------------------------------

echo "Building libxmp"
mkdir -p $build_path/libxmp
cd $build_path/libxmp
emcmake cmake $source_path/libxmp -DCMAKE_C_FLAGS="-fPIC" -DBUILD_SHARED=OFF -DBUILD_STATIC=ON -DLIBXMP_PIC=ON -DWITH_UNIT_TESTS=OFF $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building game-music-emu"
mkdir -p $build_path/gme
cd $build_path/gme
# GME_ZLIB=OFF: only needed to read gzipped VGZ files, and it would add a zlib
# dependency to the filter's link line.
emcmake cmake $source_path/game-music-emu -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC" -DGME_BUILD_SHARED=OFF -DGME_BUILD_STATIC=ON -DGME_BUILD_EXAMPLES=OFF -DGME_BUILD_TESTING=OFF -DGME_ZLIB=OFF $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building wavpack"
mkdir -p $build_path/wavpack
cd $build_path/wavpack
emcmake cmake $source_path/wavpack -DCMAKE_C_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=OFF -DWAVPACK_BUILD_PROGRAMS=OFF -DWAVPACK_ENABLE_ASM=OFF -DWAVPACK_ENABLE_THREADS=OFF -DWAVPACK_BUILD_DOCS=OFF -DBUILD_TESTING=OFF $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"

echo "Building uavs3d"
# uavs3d.patch: emscripten reports CMAKE_SYSTEM_PROCESSOR as "x86", so the
# stock CMakeLists selects decore/sse and decore/avx2. Those do not build for
# wasm - emscripten emulates SSE but not MMX, and the SSE sources use __m64 -
# so the patch routes EMSCRIPTEN to the generic C path.
cd $source_path/uavs3d
git apply --check ../uavs3d.patch 2>/dev/null && git apply ../uavs3d.patch
mkdir -p $build_path/uavs3d
cd $build_path/uavs3d
emcmake cmake $source_path/uavs3d -DCMAKE_C_FLAGS="-fPIC" -DCOMPILE_10BIT=0 $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}" uavs3d

echo "Building davs2"
# davs2.patch: davs2 decodes a picture only from a thread-pool worker
# (davs2_threadpool_run queues the job and returns). A side module has no
# threads, so the pool stays empty, the queued jobs never run and
# task_get_free_task spins forever on the second picture. The patch adds
# DAVS2_SINGLE_THREAD, set automatically under __EMSCRIPTEN__, which runs each
# job inline instead - the same 50 frames a native davs2 produces.
#
# --host=i686-linux-gnu: left to itself the configure script sees Darwin,
# settles on armv7 and adds -mdynamic-no-pic. The -msse* flags are still
# needed with --disable-asm because the C sources include <xmmintrin.h>.
# They go inside --extra-cflags: configure ignores an option it does not know.
#
# CC, AR and RANLIB: with --host, configure looks for i686-linux-gnu-g++ and
# stops with "No working C compiler found". CC is em++, the sources are C++.
cd $source_path/davs2
git apply --check ../davs2.patch 2>/dev/null && git apply ../davs2.patch
cd $source_path/davs2/build/linux
CC=em++ AR=emar RANLIB=emranlib ./configure --disable-asm --disable-cli \
  --host=i686-linux-gnu \
  --extra-cflags="-fPIC -msimd128 -msse -msse2 -msse4.1"
emmake make "${MAKEFLAGS}"
mkdir -p $build_path/davs2
cp $source_path/davs2/build/linux/libdavs2.a $build_path/davs2/

echo "Building xevd"
# xevd.patch: two things emscripten breaks on.
#  - CMAKE_SYSTEM_PROCESSOR comes out as "x86", so the stock CMakeLists selects
#    the sse/ and avx/ sources; those pull in <x86intrin.h> and the SSE3/AVX
#    header set. Leaving both ARM and X86 undefined takes xevd_port.h and
#    xevd_def.h down their portable C path.
#  - the Clang branch appends -pthread unconditionally, which makes emscripten
#    emit atomics and shared memory that a side module cannot link. xevd runs
#    genuinely single-threaded with threads = 1: xevd_create only spawns
#    workers under "if (ctx->tc.max_task_cnt > 1)", and every per-task loop is
#    bounded by the task count, so the work happens inline.
cd $source_path/xevd
git apply --check ../xevd.patch 2>/dev/null && git apply ../xevd.patch
mkdir -p $build_path/xevd
cd $build_path/xevd
emcmake cmake $source_path/xevd -DCMAKE_C_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=OFF $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}" xevd

echo "Building utvideo"
# Ut Video ships only a Visual Studio solution, so there is no build system to
# drive here - the portable half of utv_core is compiled by hand. Everything
# named *_x86x64 / *_x86 / *_x64 is left out: those are inline assembly and
# SSE/AVX intrinsics, and TunedFunc.cpp already carries a complete cpp_* path
# for every tuned function. WindowsDialogUtil.cpp is the settings dialog.
#
# utvideo.patch covers four things MSVC accepted and clang does not, plus the
# threading:
#   - "auto& [a, b, c] = f()" where f returns by value: a non-const lvalue
#     reference cannot bind to a temporary. Changed to auto&&, which binds to
#     both and deduces T& for lvalues, so nothing else moves.
#   - a dependent type used without "typename" in BandParallelCodec.cpp.
#   - CDummyCodec::m_utvfCodec is a static const, not constexpr, so C++17 does
#     not make it implicitly inline - and its address is taken.
#   - <endian.h> is a glibc header; Apple keeps it under <machine/>.
#   - UTVIDEO_SINGLE_THREAD: a job submitted to CThreadManager only ever runs
#     on a pool thread, so without threads the queue is never drained and
#     WaitForJobCompletion blocks forever - the same trap davs2 sets. Under
#     __EMSCRIPTEN__ the manager keeps no threads and runs each job where it is
#     submitted; bands are independent and WaitForJobCompletion is the only
#     synchronisation point, so the result is unchanged.
#
# fse is vendored inside the Ut Video tree; lz4 is a submodule of this
# repository. utv_logl is not built - LogWriter.cpp calls getprogname(), which
# emscripten does not have - and the filter stubs the four entry points it
# declares.
cd $source_path/utvideo
git apply --check ../utvideo.patch 2>/dev/null && git apply ../utvideo.patch
mkdir -p $build_path/utvideo
cd $build_path/utvideo
for f in $(ls $source_path/utvideo/utv_core/*.cpp | grep -v "x86x64\|_x86\|_x64\|WindowsDialogUtil"); do
  em++ -std=c++17 -fPIC ${EMCCFLAGS:--O2} -w -c "$f" -o "$(basename $f .cpp).o" \
    -I$source_path/utvideo/utv_core -I$source_path/utvideo/include \
    -I$source_path/utvideo/fse/common -I$source_path/lz4/lib -I$source_path/utvideo/utv_logl
done
emcc -fPIC ${EMCCFLAGS:--O2} -w -c \
  $source_path/utvideo/fse/common/entropy_common.c \
  $source_path/utvideo/fse/common/error_private.c \
  $source_path/utvideo/fse/common/fse_decompress.c \
  $source_path/utvideo/fse/compress/fse_compress.c \
  $source_path/utvideo/fse/compress/hist.c \
  -I$source_path/utvideo/fse/common -I$source_path/utvideo/fse
emcc -fPIC ${EMCCFLAGS:--O2} -w -c $source_path/lz4/lib/lz4.c -I$source_path/lz4/lib
emar rcs libutvideo.a *.o

echo "Building schroedinger"
# schroedinger has no usable build system left for this target: its configure
# demands orc >= 0.4.16, and orc is a JIT - it emits native instructions into a
# buffer and jumps to them, which WebAssembly cannot do. So the portable half is
# compiled by hand with -DDISABLE_ORC, the branch orcc leaves in schroorc-dist.c
# for exactly this case, and schroedinger.patch supplies what that branch needs:
#
#   - orc/orc.h, a four-name stand-in (two integer typedefs, orc_memcpy,
#     orc_memset, an empty orc_init and an opaque OrcProgram for the struct
#     fields schromotion.h declares unconditionally);
#   - schroorc.h regenerated as plain prototypes - the schroorc-dist.h that
#     ships is the orc-enabled header, every entry an inline dispatcher into
#     the runtime;
#   - schroversion.h, normally written by configure;
#   - _schro_motion_ref forced on under __EMSCRIPTEN__, which selects the
#     complete C reference motion renderer in schromotionref.c instead of
#     schromotion8.c, the one that generates code at run time;
#   - schro_noorc.c, three entry points of that generated renderer, which abort
#     rather than return a silently blank frame;
#   - and the signature fixes below.
#
# The signature fixes are the interesting part. WebAssembly checks the type at
# every indirect call, so a function pointer cast to a type with a different
# number of parameters traps ("function signature mismatch") where a native
# call simply ignores the surplus argument. schroedinger does this in five
# places: SchroMemoryDomain::free is declared void(void*,int) but is assigned
# free, and its containers cast one-argument unref functions to two-argument
# free typedefs. The patch adds adapters with the declared arity.
#
# schroasync-none.c is the threading implementation: it runs each scheduled
# task inline, which is exactly what a side module needs.
cd $source_path/schroedinger
git apply --check ../schroedinger.patch 2>/dev/null && git apply ../schroedinger.patch
mkdir -p $build_path/schroedinger
cd $build_path/schroedinger
printf '#define VERSION "1.0.11"\n#define SCHRO_ENABLE_UNSTABLE_API 1\n#define HAVE_STDINT_H 1\n#define HAVE_STRING_H 1\n' > config.h
for f in $(ls $source_path/schroedinger/schroedinger/*.c | grep -vE "cuda|opengl|schroarith-i386|schroasync-pthread|schroasync-gthread|schroasync-win32|schrogpu|schromotion8|schromotionfast"); do
  emcc -fPIC ${EMCCFLAGS:--O2} -w -DDISABLE_ORC -DHAVE_CONFIG_H -DENABLE_MOTION_REF -c "$f" -o "$(basename $f .c).o" \
    -I$build_path/schroedinger -I$source_path/schroedinger -I$source_path/schroedinger/schroedinger
done
emar rcs libschroedinger.a *.o

echo "Building libilbc"
# libilbc packages WebRTC's fixed-point iLBC as a standalone CMake library, and
# it cross-builds as it stands. Two flags matter:
#   - CMAKE_POSITION_INDEPENDENT_CODE: passing -fPIC through CMAKE_C_FLAGS is
#     not enough, the per-configuration flags land after it and the objects
#     come out non-PIC. wasm-ld then refuses them with "relocation
#     R_WASM_MEMORY_ADDR_SLEB cannot be used against symbol ... recompile with
#     -fPIC" on every constant table.
#   - the abseil-cpp submodule is only used for a handful of headers, but the
#     include path needs it, so it must be checked out.
cd $source_path/libilbc
git submodule update --init --depth 1 abseil-cpp
mkdir -p $build_path/libilbc
cd $build_path/libilbc
emcmake cmake $source_path/libilbc -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DCMAKE_C_FLAGS_RELEASE="${EMCCFLAGS:--O2} -DNDEBUG -fPIC" \
  -DCMAKE_CXX_FLAGS_RELEASE="${EMCCFLAGS:--O2} -DNDEBUG -fPIC" \
  -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Release
emmake make "${MAKEFLAGS}" ilbc

echo "Building G.72x (Sun public domain, from libsndfile)"
# Only five files, and no build system needed: libsndfile carries Sun's
# public-domain reference implementation of G.721 and G.723 in src/G72x, with a
# block-oriented wrapper on top. The wrapper is what makes it usable here - the
# bit packing differs per rate (3, 4 or 5 bits per sample into a 480-bit block)
# and reimplementing it would be the only hard part of the job.
#
# The rest of libsndfile is not built: nothing here includes its headers.
mkdir -p $build_path/g72x
cd $build_path/g72x
for f in g72x g721 g723_16 g723_24 g723_40; do
  emcc -fPIC ${EMCCFLAGS:--O2} -w -c $source_path/libsndfile/src/G72x/$f.c -o $f.o \
    -I$source_path/libsndfile/src/G72x
done
emar rcs libg72x.a *.o

echo "Building libgsm"
# Only the codec objects: the upstream makefile also builds the toast/untoast
# tools and calls ar by name. SASR is the arithmetic-shift flag every modern
# compiler satisfies; WAV49 adds the Microsoft frame layout.
mkdir -p $build_path/libgsm
cd $build_path/libgsm
emcc -c -fPIC ${EMCCFLAGS:--O2} -DSASR -DWAV49 -DNeedFunctionPrototypes=1 -w \
  -I$source_path/libgsm/inc $source_path/libgsm/src/*.c
rm -f toast.o untoast.o tcat.o
emar rcs libgsm.a *.o

echo "Building sbc"
# sbc.c plus the portable primitives. The armv6/iwmmxt/neon/mmx variants are
# pulled in by #ifdef from sbc_primitives.c and must not be compiled directly.
mkdir -p $build_path/sbc
cd $build_path/sbc
emcc -c -fPIC ${EMCCFLAGS:--O2} -w -I$source_path/sbc \
  $source_path/sbc/sbc/sbc.c $source_path/sbc/sbc/sbc_primitives.c
emar rcs libsbc.a *.o

echo "Building liblc3"
mkdir -p $build_path/liblc3
cd $build_path/liblc3
emcc -c -fPIC ${EMCCFLAGS:--O2} -w -I$source_path/liblc3/include -I$source_path/liblc3/src \
  $source_path/liblc3/src/*.c
emar rcs liblc3.a *.o

echo "Building codec2"
# codec2 generates its codebooks with a helper it compiles for the host. Its
# cross-compilation branch does that by re-running CMake on itself through
# ExternalProject, and that inner configure fails under emcmake - hence
# codec2.patch, which takes the tool from -DGENERATE_CODEBOOK instead. It is
# built natively here (plain cmake, host compiler), unless
# CODEC2_GENERATE_CODEBOOK already points at one.
cd $source_path/codec2
git apply --check ../codec2.patch 2>/dev/null && git apply ../codec2.patch
if [ -z "$CODEC2_GENERATE_CODEBOOK" ]; then
  cmake -S $source_path/codec2 -B $build_path/codec2-native -DUNITTEST=OFF -DCMAKE_BUILD_TYPE=Release
  cmake --build $build_path/codec2-native --target generate_codebook
fi
mkdir -p $build_path/codec2
cd $build_path/codec2
emcmake cmake $source_path/codec2 -DCMAKE_C_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=OFF -DUNITTEST=OFF \
  -DGENERATE_CODEBOOK=${CODEC2_GENERATE_CODEBOOK:-$build_path/codec2-native/src/generate_codebook} $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}" codec2

echo "Building alac"
# Decoder half of Apple's reference implementation only: ALACDecoder plus the
# ag/dp/matrix decode helpers. The encoder is not wanted, and the
# convert-utility drags in CoreAudio.
#
# -DTARGET_RT_LITTLE_ENDIAN=1 is not optional. EndianPortable.c only sets that
# macro for __i386__, __x86_64__ or TARGET_OS_WIN32; wasm32 defines none of the
# three, so it falls through to the big-endian branch and every Swap*BtoN
# becomes a no-op. The symptom is subtle: the stream decodes, but the values
# read out of the ALACSpecificConfig are byte-reversed - a 44100 Hz file
# reports 1152122880 Hz - and the frame sizes that follow are nonsense.
mkdir -p $build_path/alac
cd $build_path/alac
em++ -c -fPIC ${EMCCFLAGS:--O3} -DTARGET_RT_LITTLE_ENDIAN=1 -I$source_path/alac/codec $source_path/alac/codec/ALACDecoder.cpp
emcc -c -fPIC ${EMCCFLAGS:--O3} -DTARGET_RT_LITTLE_ENDIAN=1 -I$source_path/alac/codec \
  $source_path/alac/codec/ALACBitUtilities.c \
  $source_path/alac/codec/EndianPortable.c \
  $source_path/alac/codec/ag_dec.c \
  $source_path/alac/codec/dp_dec.c \
  $source_path/alac/codec/matrix_dec.c
emar rcs libalac.a *.o

echo "Building speex"
cd $source_path/speex
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/speex
cd $build_path/speex
emconfigure $source_path/speex/configure --enable-static --disable-shared --disable-oggtest --disable-binaries CFLAGS="-fPIC"
emmake make "${MAKEFLAGS}"

echo "Building opencore-amr"
cd $source_path/opencore-amr
[ -f configure ] || LIBTOOLIZE=$(command -v libtoolize || command -v glibtoolize) autoreconf -fi
mkdir -p $build_path/opencore-amr
cd $build_path/opencore-amr
# --enable-compile-c: the codec sources still declare 'register' variables,
# which C++17 - emcc's default for .cpp - rejects outright. Built as C they
# compile as they always have.
emconfigure $source_path/opencore-amr/configure --enable-static --disable-shared --enable-compile-c
# CFLAGS/CXXFLAGS are repeated on the make line: the generated makefile ignores
# what configure was given, and without -fPIC the archive cannot be linked into
# a side module ("relocation R_WASM_MEMORY_ADDR_SLEB cannot be used against
# symbol ...; recompile with -fPIC").
emmake make "${MAKEFLAGS}" CFLAGS="-fPIC -O2" CXXFLAGS="-fPIC -O2"

echo "Building musepack"
cd $source_path
wget -nc https://files.musepack.net/source/musepack_src_r475.tar.gz
tar -xf musepack_src_r475.tar.gz
# Same idiom as poppler and vvdec above: the local adaptation lives in a patch
# file so re-running this script is idempotent. It adds the missing extern on
# three tables declared in libmpcdec/requant.h.
PATCH_FILE_MPC="$source_path/musepack.patch"
if patch -p1 -d $source_path/musepack_src_r475 --dry-run < "$PATCH_FILE_MPC" >/dev/null 2>&1; then
    echo "Applying musepack patch"
    patch -p1 -d $source_path/musepack_src_r475 < "$PATCH_FILE_MPC"
fi
mkdir -p $build_path/musepack
cd $build_path/musepack
# Only libmpcdec is built, and by hand: the project's own CMake configuration
# also covers mpcchap, which stops at configure time on a missing libcuefile.
# The file list is the one from libmpcdec/CMakeLists.txt.
emcc -c -fPIC ${EMCCFLAGS:--O3} -I$source_path/musepack_src_r475/include \
  $source_path/musepack_src_r475/libmpcdec/huffman.c \
  $source_path/musepack_src_r475/libmpcdec/mpc_decoder.c \
  $source_path/musepack_src_r475/libmpcdec/mpc_reader.c \
  $source_path/musepack_src_r475/libmpcdec/streaminfo.c \
  $source_path/musepack_src_r475/libmpcdec/mpc_bits_reader.c \
  $source_path/musepack_src_r475/libmpcdec/mpc_demux.c \
  $source_path/musepack_src_r475/libmpcdec/requant.c \
  $source_path/musepack_src_r475/libmpcdec/synth_filter.c \
  $source_path/musepack_src_r475/common/crc32.c
emar rcs libmpcdec.a huffman.o mpc_decoder.o mpc_reader.o streaminfo.o mpc_bits_reader.o mpc_demux.o requant.o synth_filter.o crc32.o

echo "Building libtta"
cd $source_path
wget -nc https://downloads.sourceforge.net/project/tta/tta/libtta/libtta-c-2.3.tar.gz
tar -xf libtta-c-2.3.tar.gz
mkdir -p $build_path/libtta
cd $build_path/libtta
# libtta's configure only knows x86 and ARM, and its x86 path is written
# against the SSE intrinsics, so the build goes through emscripten's SSE
# emulation: --host=i686 to get that path, then -msimd128 to let emcc accept
# -msse2/-msse4.1. The resulting module therefore needs a browser with
# WebAssembly SIMD (all current ones).
emconfigure $source_path/libtta-c-2.3/configure --enable-static --disable-shared --host=i686-pc-linux-gnu --disable-asm
# CFLAGS has to be set here rather than at configure time (the generated
# makefile overrides it), the target is the library alone (console/tta.c uses
# x86 inline asm for cpuid), and AR/RANLIB are needed because automake resolved
# them to the host ar, which writes an empty archive from wasm objects.
emmake make "${MAKEFLAGS}" CFLAGS="-fPIC -O2 -msimd128 -msse2 -msse4.1" AR=emar RANLIB=emranlib libtta.a

# Three of the audio libraries above are built but have no filter yet:
# - speex: .spx files are Speex packets inside an Ogg container, so the filter
#   also needs the Ogg page/packet layer (libogg is already built above, the
#   vorbis filter shows the idiom in dmx_ogg.c).
# - libtta: its C API is a singleton with I/O callbacks rather than a handle,
#   which does not map onto one decoder instance per filter as it stands.
# - game-music-emu: a libgme filter exists and links, but the side module never
#   registers itself in the browser - the wasm is fetched, gmedec never appears
#   in the filter graph and the session ends with "Filter not found for the
#   desired type". Moving the registering constructor to priority 101 (so it
#   runs before game-music-emu's own C++ static constructors) did not change
#   it; the next thing to check is whether one of those static constructors
#   traps and aborts the whole ctor chain.

echo "Building the SILK SDK"
# Skype's SILK SDK, not libopus. libopus carries a SILK decoder but not this
# bitstream: when SILK went into Opus its frame header moved into the Opus TOC
# byte, so libopus expects the caller to supply the internal rate and the frame
# count. A standalone .silk file still has them in the frame. Decoding one with
# libopus's SILK measures -20 dB SNR against the SDK's own decode.
# The Makefile builds in-tree; CFLAGS has to carry the include paths because
# overriding it drops the ones the Makefile sets.
cd $source_path/silk-v3-decoder/silk
emmake make lib "${MAKEFLAGS}" CC=emcc AR=emar RANLIB=emranlib CFLAGS="-fPIC -O3 -DNDEBUG -fvisibility=hidden -Iinterface -Isrc -Itest"

echo "Building iSAC"
# Vendored sources, see isac/README.Bevara.md for the WebRTC revision and why
# it is pinned. No build system upstream that survives the extraction, so the
# objects are compiled one by one here.
mkdir -p $build_path/isac
cd $build_path/isac
for f in $source_path/isac/modules/audio_coding/codecs/isac/main/source/*.c \
         $source_path/isac/common_audio/signal_processing/*.c \
         $source_path/isac/modules/third_party/fft/*.c ; do
    emcc -O3 -fPIC -I$source_path/isac -DNDEBUG -DWEBRTC_POSIX \
         -c "$f" -o "$(basename "$f" .c).o"
done
emar rcs libisac.a *.o

# --- standalone decoders for formats otherwise only found inside ffmpeg ---

echo "Building dcadec"
mkdir -p $build_path/dcadec
cd $build_path/dcadec
# Its makefile builds out of tree on its own; "lib" is libdcadec.a alone, the
# default target would also build the dcadec command line tool.
emmake make "${MAKEFLAGS}" -f $source_path/dcadec/Makefile CC=emcc AR=emar CFLAGS="-std=gnu99 -fPIC -O3 -DNDEBUG" lib

echo "Building monkeys-audio"
# monkeys-audio.patch: a damaged frame returns an error instead of raising an
# exception, which a side module cannot catch, and the header and the entropy
# decoder no longer read or allocate out of bounds.
cd $source_path/monkeys-audio
git apply --check ../monkeys-audio.patch 2>/dev/null && git apply ../monkeys-audio.patch
mkdir -p $build_path/monkeys-audio
cd $build_path/monkeys-audio
emcmake cmake $source_path/monkeys-audio -DBUILD_SHARED_LIBS=OFF -DCMAKE_C_FLAGS="-fPIC -fvisibility=hidden" -DCMAKE_CXX_FLAGS="-fPIC -fvisibility=hidden" $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}"


echo "Building faac"
# libfaac 2.x only ships a meson build. Its config.h is a handful of macros, so
# the objects are compiled one by one here, the way isac is, with an equivalent
# config.h written in the build directory: no SSE2 (the optional x86 quantizer
# is left out), no stats, MAX_CHANNELS at meson's default of 8.
mkdir -p $build_path/faac
cd $build_path/faac
cat > config.h <<'FAACCFG'
#define PACKAGE "faac"
#define PACKAGE_VERSION "2.1.0"
#define FAAC_SBR_DECIMATION 1
#define MAX_CHANNELS 8
FAACCFG
for f in $source_path/faac/libfaac/*.c ; do
    case "$f" in *quantize_sse.c) continue ;; esac
    emcc -O3 -fPIC -include $build_path/faac/config.h \
         -I$source_path/faac/include -I$source_path/faac/libfaac \
         -c "$f" -o "$(basename "$f" .c).o"
done
emar rcs libfaac.a *.o

echo "Building libsndfile"
# The whole library this time, not just the G.72x files above: the libsndfile
# filter reads VOC, 8SVX, W64, RF64, NIST SPHERE, IRCAM, AVR, PAF, XI and CAF
# through it. No external codecs (FLAC/Vorbis/Opus/MPEG would pull in their
# own libraries, and other filters already decode those), no programs, no
# tests. CMAKE_POSITION_INDEPENDENT_CODE rather than -fPIC in CMAKE_C_FLAGS,
# for the reason given at the libilbc block. SSE2 is off: the only use is an
# optional lrint path, and the portable one is what wasm wants anyway.
mkdir -p $build_path/libsndfile
cd $build_path/libsndfile
emcmake cmake $source_path/libsndfile $CMAKE_BUILD_TYPE \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_C_FLAGS="-fPIC" \
  -DBUILD_SHARED_LIBS=OFF -DENABLE_EXTERNAL_LIBS=OFF -DENABLE_MPEG=OFF \
  -DBUILD_PROGRAMS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF -DBUILD_REGTEST=OFF \
  -DENABLE_CPACK=OFF -DENABLE_PACKAGE_CONFIG=OFF -DINSTALL_PKGCONFIG_MODULE=OFF \
  -DINSTALL_MANPAGES=OFF -DENABLE_SSE2=OFF
emmake make "${MAKEFLAGS}" sndfile

echo "Building libsmacker"
# libsmacker ships configure.ac without a generated configure, and is one C
# file with no dependency: compile it directly. -DNDEBUG drops its assert()s
# (null-pointer checks only), which would otherwise import __assert_fail.
mkdir -p $build_path/libsmacker
cd $build_path/libsmacker
emcc -c -fPIC -std=c99 -DNDEBUG ${EMCCFLAGS:--O3} $source_path/libsmacker/smacker.c -o smacker.o
emar rcs libsmacker.a smacker.o

echo "Building libfreeaptx"
# libfreeaptx (LGPL-2.1+): aptX and aptX HD, the codec derived from ffmpeg 4.0
# and kept as one C file. Its Makefile builds a shared library and two command
# line tools; only the library is wanted here, so the file is compiled
# directly. No threads, no intrinsics (the -mavx2 its README suggests is an
# optional speed-up for native x86 builds).
mkdir -p $build_path/libfreeaptx
cd $build_path/libfreeaptx
emcc -c -fPIC ${EMCCFLAGS:--O3} -I$source_path/libfreeaptx $source_path/libfreeaptx/freeaptx.c -o freeaptx.o
emar rcs libfreeaptx.a freeaptx.o

echo "Building bcg729"
# bcg729 (Belledonne Communications, GPL-3.0-or-later): fixed-point ITU-T
# G.729 Annex A coder with Annex B (VAD/DTX/CNG). Its CMake build adds -Werror
# and generates a config.h that nothing in the decoder needs, so the sources
# are compiled directly. No threads, no intrinsics, no setjmp.
mkdir -p $build_path/bcg729
cd $build_path/bcg729
rm -f *.o
for f in $source_path/bcg729/src/*.c; do
  emcc -c -fPIC ${EMCCFLAGS:--O2} -I$source_path/bcg729/include -I$source_path/bcg729/src "$f" -o "$(basename "${f%.c}").o"
done
emar rcs libbcg729.a *.o

echo "Building rockbox libwma"
# Rockbox's fixed-point WMA v1/v2 decoder (lib/rbcodec/codecs/libwma, from
# ffmpeg, LGPL-2.1+). The repository is about 230 MB for the four
# directories used here, so it is fetched sparse and without blobs at a
# pinned commit rather than as a submodule. rockbox-wma.patch fixes the
# WMA v1 MDCT norm; rockbox-shim/ replaces the headers that would pull in
# the rest of Rockbox (see its README).
ROCKBOX_REV=14abb81c405c10a5d655ed4c35a255e5b87b41db
cd $source_path
if [ ! -d rockbox/.git ]; then
  git clone -q --filter=blob:none --no-checkout https://github.com/Rockbox/rockbox.git rockbox
fi
git -C rockbox sparse-checkout set lib/rbcodec/codecs/libwma lib/rbcodec/codecs/lib lib/rbcodec/codecs/libasf
git -C rockbox checkout -q -f $ROCKBOX_REV
git -C rockbox apply $source_path/rockbox-wma.patch
mkdir -p $build_path/rockbox-wma
cd $build_path/rockbox-wma
RB=$source_path/rockbox/lib/rbcodec/codecs
for f in $RB/libwma/wmadeci.c $RB/libwma/wmafixed.c $RB/lib/ffmpeg_bitstream.c $RB/lib/mdct_lookup.c \
         $RB/lib/fft-ffmpeg.c $RB/lib/mdct.c $source_path/rockbox-shim/rb_shim.c; do
  emcc -c -fPIC ${EMCCFLAGS:--O2} -include $source_path/rockbox-shim/platform.h -I$source_path/rockbox-shim \
       -I$RB/lib -I$RB -I$RB/.. -I$RB/libwma "$f" -o "$(basename "${f%.c}").o"
done
emar rcs librbwma.a wmadeci.o wmafixed.o ffmpeg_bitstream.o mdct_lookup.o fft-ffmpeg.o mdct.o rb_shim.o

echo "Building openexr"
# Only OpenEXRCore, the C library, is built. Threading is off: the side
# modules have no threads, and OpenEXRCore leaves threading to its caller
# anyway. deflate and zstd come from OpenEXR's vendored copies; Imath is
# fetched only because the configure step of the C++ libraries asks for it.
mkdir -p $build_path/openexr
cd $build_path/openexr
emcmake cmake $source_path/openexr -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=OFF \
  -DOPENEXR_ENABLE_THREADING=OFF -DOPENEXR_BUILD_TOOLS=OFF -DOPENEXR_BUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF \
  -DOPENEXR_INSTALL=OFF -DOPENEXR_INSTALL_PKG_CONFIG=OFF -DOPENEXR_FORCE_INTERNAL_DEFLATE=ON \
  -DOPENEXR_FORCE_INTERNAL_ZSTD=ON -DOPENEXR_FORCE_INTERNAL_OPENJPH=ON -DOPENEXR_FORCE_INTERNAL_IMATH=ON \
  -DCMAKE_BUILD_TYPE=Release
emmake make "${MAKEFLAGS}" OpenEXRCore

echo "Building basis_universal"
# The transcoder only: one C++ file, and the Zstandard decoder that Basis
# Universal vendors for supercompressed KTX2. No exceptions and no RTTI, so
# that the module imports none of the C++ runtime's exception machinery,
# which the solvers do not export; the transcoder uses neither. NDEBUG
# drops its assert()s, whose __assert_fail no solver exports either.
# The filter only asks for pixels (RGBA32 and RGBA half floats): the tables that
# rewrite a texture for each kind of graphics card, near half of the module, are
# left out. BC7 and ASTC textures are still read, these switches are for writing.
mkdir -p $build_path/basis_universal
cd $build_path/basis_universal
BU=$source_path/basis_universal
em++ -c -fPIC ${EMCCFLAGS:--O2} -std=c++17 -fno-exceptions -fno-rtti -DNDEBUG -DBASISD_SUPPORT_KTX2=1 \
     -DBASISD_SUPPORT_KTX2_ZSTD=1 -DBASISD_SUPPORT_DXT1=0 -DBASISD_SUPPORT_DXT5A=0 -DBASISD_SUPPORT_BC7_MODE5=0 \
     -DBASISD_SUPPORT_PVRTC1=0 -DBASISD_SUPPORT_PVRTC2=0 -DBASISD_SUPPORT_ETC2_EAC_A8=0 -DBASISD_SUPPORT_ETC2_EAC_RG11=0 \
     -DBASISD_SUPPORT_ASTC=0 -DBASISD_SUPPORT_ATC=0 -DBASISD_SUPPORT_FXT1=0 -I$BU/zstd $BU/transcoder/basisu_transcoder.cpp -o basisu_transcoder.o
emcc -c -fPIC ${EMCCFLAGS:--O2} -DNDEBUG $BU/zstd/zstddeclib.c -o zstddeclib.o
emar rcs libbasisu_transcoder.a basisu_transcoder.o zstddeclib.o

echo "Building dsd2pcm"
# dsd2pcm (Sebastian Gesemann, BSD-2-Clause): the 96-tap lowpass filter that
# takes 1-bit DSD to PCM at an eighth of its rate. One C file with no
# dependency; its command line program (main.cpp, noiseshape.c) is not built.
mkdir -p $build_path/dsd2pcm
cd $build_path/dsd2pcm
emcc -c -fPIC ${EMCCFLAGS:--O2} $source_path/dsd2pcm/dsd2pcm.c -o dsd2pcm.o
emar rcs libdsd2pcm.a dsd2pcm.o

echo "Building libdv"
# libdv 1.0.0 (LGPL-2.1+): DV at 25 Mb/s, picture and sound. Only the decoder is
# compiled, by hand: configure and the Makefiles of 2009 know neither wasm nor a
# build without the x86 assembler. Without that assembler the library fell back
# on a transform of 4096 multiplications per block, on weights rounded to
# integers; libdv.patch makes it separable and exact, and stops a damaged block
# from writing outside of its coefficients.
cd $source_path
wget -nc https://downloads.sourceforge.net/project/libdv/libdv/1.0.0/libdv-1.0.0.tar.gz
tar -xf libdv-1.0.0.tar.gz
patch -p1 -d $source_path/libdv-1.0.0 < $source_path/libdv.patch
mkdir -p $build_path/libdv
cd $build_path/libdv
rm -f *.o
for f in dv dct idct_248 weighting quant vlc place parse bitstream YUY2 YV12 rgb audio util; do
  emcc -c -fPIC ${EMCCFLAGS:--O3} -std=gnu99 -DDV_DECODER_ONLY -DHAVE_ENDIAN_H=1 \
       -I$source_path/libdv-1.0.0 -I$source_path/libdv-1.0.0/libdv $source_path/libdv-1.0.0/libdv/$f.c -o $f.o
done
emar rcs libdv.a *.o

echo "Building libcdr"
# libcdr (LibreOffice's Document Liberation Project, MPL-2.0): CorelDRAW
# documents (CDR, CDT) and exchange files (CMX). It hands the drawing to
# librevenge's callbacks; lunasvg's 2D rasterizer (plutovg, MIT) draws them and
# lcms2 (MIT) converts the colours. libcdr.patch reads what libcdr leaves out of
# CorelDRAW 1 and 2 files: the texts, the arrowheads, the corners and ends of
# the lines, and the transformations of nested groups.
#
# libcdr and librevenge throw C++ exceptions as a matter of course, and the
# solvers export nothing to throw or catch one. The module brings the whole
# runtime with it instead: everything is compiled with -fwasm-exceptions, and
# the four archives that implement them (with setjmp, used by plutovg) are
# copied next to the library. update_libs.sh links none of this to the solver.
git -C $source_path/libcdr apply --check ../libcdr.patch 2>/dev/null && git -C $source_path/libcdr apply ../libcdr.patch
# lunasvg.patch: a dash far shorter than the path it is on never ended, and a
# mask far outside of the picture was drawn on no canvas at all.
# Coordinates are kept within what its 32-bit integers hold.
git -C $source_path/lunasvg apply --check ../lunasvg.patch 2>/dev/null && git -C $source_path/lunasvg apply ../lunasvg.patch
embuilder build --pic libc++-legacyexcept libc++abi-legacyexcept libunwind-legacyexcept libemcc-legacysjlj
mkdir -p $build_path/libcdr
cd $build_path/libcdr
rm -f *.o *.a
EH="-fPIC -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -DNDEBUG ${EMCCFLAGS:--O2}"
CDR_INC="-I$source_path/libcdr/inc -I$source_path/librevenge/inc -I$source_path/librevenge/src/lib -I$source_path/lcms2/include"
for f in $source_path/libcdr/src/lib/*.cpp; do
  em++ -c $EH -std=c++17 -w $CDR_INC -sUSE_ZLIB=1 -sUSE_BOOST_HEADERS=1 "$f" -o "cdr_$(basename "${f%.cpp}").o" &
done
wait
# (only what libcdr uses of librevenge: no text, spreadsheet or HTML generator)
for f in RVNGBinaryData RVNGMemoryStream RVNGProperty RVNGPropertyList RVNGPropertyListVector RVNGString RVNGStringVector \
         RVNGStreamImplementation RVNGDirectoryStream RVNGOLEStream RVNGZipStream RVNGSVGDrawingGenerator; do
  em++ -c $EH -std=c++17 -w $CDR_INC -sUSE_ZLIB=1 -sUSE_BOOST_HEADERS=1 $source_path/librevenge/src/lib/$f.cpp -o rvng_$f.o &
done
wait
for f in $source_path/lcms2/src/*.c; do
  emcc -c $EH -w -DCMS_NO_PTHREADS -I$source_path/lcms2/include "$f" -o "lcms_$(basename "${f%.c}").o" &
done
wait
emar rcs libcdr.a cdr_*.o rvng_*.o lcms_*.o
for f in $source_path/lunasvg/plutovg/source/*.c; do
  emcc -c $EH -w -DPLUTOVG_BUILD -DPLUTOVG_BUILD_STATIC -DPLUTOVG_DISABLE_FONT_FACE_CACHE_LOAD \
       -I$source_path/lunasvg/plutovg/include "$f" -o "vg_$(basename "${f%.c}").o" &
done
for f in $source_path/lunasvg/source/*.cpp; do
  em++ -c $EH -std=c++17 -w -DLUNASVG_BUILD -DLUNASVG_BUILD_STATIC -DPLUTOVG_BUILD_STATIC -I$source_path/lunasvg/include \
       -I$source_path/lunasvg/plutovg/include "$f" -o "svg_$(basename "${f%.cpp}").o" &
done
wait
emar rcs liblunasvg.a vg_*.o svg_*.o
# the runtime: exceptions, setjmp, and iconv, which no solver exports either
# (musl's, on a locale of its own: its own one is the solver's)
PIC=$(em-config CACHE)/sysroot/lib/wasm32-emscripten/pic
MUSL=$(dirname $(which emcc))/system/lib/libc/musl
cp $PIC/libc++-legacyexcept.a $PIC/libc++abi-legacyexcept.a $PIC/libunwind-legacyexcept.a .
emar x $PIC/libemcc-legacysjlj.a emscripten_setjmp.o __c_longjmp.o
mkdir -p iconv_local
cat > iconv_local/locale_impl.h <<'EOF'
#include <locale.h>
static locale_t iconv_locale;
#define CURRENT_LOCALE iconv_locale
#define UTF8_LOCALE ((locale_t)0)
EOF
emcc -c -fPIC ${EMCCFLAGS:--O2} -w -D_GNU_SOURCE -Iiconv_local $MUSL/src/locale/iconv.c -o iconv_local.o
emar rcs libruntime.a emscripten_setjmp.o __c_longjmp.o iconv_local.o
# This C++ library is the module's own, the solver has another, and a symbol
# that both define resolves to the solver's. Mixing them is silently wrong
# (std::ctype's facet number: base64 pictures lost their last bytes), so this one
# goes by another namespace, of the same length: std::_BV for std::__2. The
# sources of the filter follow with their own __config_site (update_libs.sh).
perl -pi -e 's/St3__2/St3_BV/g' *.a

echo "Building mupdf"
# MuPDF (Artifex, AGPL-3.0-or-later): XPS, CBZ, EPUB, FictionBook, Mobipocket.
# Only those readers are built: no PDF, SVG, office or Markdown, no JavaScript.
#
# fz_try is setjmp. With SUPPORT_LONGJMP=wasm, what implements it stays in the
# module, with the two objects of libruntime.a that no solver exports.
#
# MuPDF embeds 40 MB of fonts. FONTS keeps the scripts that books are printed in
# today; the other ones stay in the table without a font, as MuPDF itself does
# for those it has none for.
# (mujs is there for its regular expressions, which the text search uses)
git -C $source_path/mupdf submodule update --init --depth 1 thirdparty/freetype thirdparty/gumbo-parser thirdparty/harfbuzz \
    thirdparty/jbig2dec thirdparty/lcms2 thirdparty/libjpeg thirdparty/openjpeg thirdparty/zlib thirdparty/brotli thirdparty/mujs
mkdir -p $build_path/mupdf/table
cd $build_path/mupdf
FONTS="NotoSerif-Regular NotoNaskhArabic-Regular NotoSerifArmenian-Regular NotoSerifBengali-Regular \
       NotoSansCanadianAboriginal-Regular NotoSansCherokee-Regular NotoSerifDevanagari-Regular NotoSerifEthiopic-Regular \
       NotoSerifGeorgian-Regular NotoSerifGujarati-Regular NotoSerifGurmukhi-Regular NotoSerifHebrew-Regular \
       NotoSerifKannada-Regular NotoSerifKhmer-Regular NotoSerifLao-Regular NotoSerifMalayalam-Regular \
       NotoSansMongolian-Regular NotoSerifMyanmar-Regular NotoSansNKo-Regular NotoSerifOriya-Regular \
       NotoSerifSinhala-Regular NotoSansSyriac-Regular NotoSerifTamil-Regular NotoSerifTelugu-Regular \
       NotoSansThaana-Regular NotoSerifThai-Regular NotoSerifTibetan-Regular NotoSansTifinagh-Regular NotoSansYi-Regular \
       NotoSansMath-Regular NotoSansSymbols-Regular NotoSansSymbols2-Regular NotoEmoji-Regular"
FONT_BIN="$(cd $source_path/mupdf && ls resources/fonts/urw/*.cff resources/fonts/sil/*.cff | tr '\n' ' ') resources/fonts/droid/DroidSansFallback.ttf"
for f in $FONTS; do FONT_BIN="$FONT_BIN $(cd $source_path/mupdf && ls resources/fonts/noto/$f.?tf)"; done
MUPDF_FLAGS="-DTOFU_CJK_EXT -DFZ_ENABLE_PDF=0 -DFZ_ENABLE_SVG=0 -DFZ_ENABLE_HTML=1 -DFZ_ENABLE_MD=0 -DFZ_ENABLE_TXT=0 \
             -DFZ_ENABLE_OFFICE=0 -DFZ_ENABLE_OCR_OUTPUT=0 -DFZ_ENABLE_ODT_OUTPUT=0 -DFZ_ENABLE_DOCX_OUTPUT=0 -DFZ_ENABLE_HYPHEN_ALL=0"
MUPDF_CC="-fPIC -sSUPPORT_LONGJMP=wasm"
emmake make -C $source_path/mupdf "${MAKEFLAGS:--j4}" libs OS=wasm build=release OUT=$build_path/mupdf HAVE_OBJCOPY=no HAVE_PTHREAD=no \
       mujs=no extract=no USE_CMARK_GFM=no FONT_BIN="$FONT_BIN" XCFLAGS="$MUPDF_CC $MUPDF_FLAGS"
rm -f $source_path/mupdf/generated/resources/hyphen/hyph-std.zip.c
# the font table, with an empty entry for each script whose font is left out
awk -v keep=" $FONTS " '
  /^(FONT|ALIAS)\(noto,|^DEFNOTO\(Noto/ {
    font = $0; sub(/^[A-Z]+\((noto,[ \t]*)?/, "", font); sub(/_[ot]tf.*/, "", font); gsub(/_/, "-", font)
    if (!index(keep, " " font " ")) {
      if (match($0, /UCDN_SCRIPT_[A-Z_]+/) && $0 !~ /FZ_LANG_ur/) print "EMPTY(" substr($0, RSTART, RLENGTH) ")"
      next
    }
  }
  { print }' $source_path/mupdf/source/fitz/font-table.h > table/font-table.h
cp $source_path/mupdf/source/fitz/noto.c table/noto.c
emcc -c $MUPDF_CC ${EMCCFLAGS:--O2} -DNDEBUG $MUPDF_FLAGS -I$source_path/mupdf/include table/noto.c -o source/fitz/noto.o
emar r libmupdf.a source/fitz/noto.o
embuilder build --pic libemcc-legacysjlj
emar x $(em-config CACHE)/sysroot/lib/wasm32-emscripten/pic/libemcc-legacysjlj.a emscripten_setjmp.o __c_longjmp.o
rm -f libruntime.a
emar rcs libruntime.a emscripten_setjmp.o __c_longjmp.o

echo "Building edge264"
# One translation unit (src/edge264.c includes the others). Built here rather
# than through its Makefile, which links a standalone wasm module with its own
# exports. Pinned at the pre-1.0 tag, the last release of the old API: the
# filter is called with n_threads = 0, the mode the library documents for
# now, which never starts a thread and decodes in place.
mkdir -p $build_path/edge264
cd $build_path/edge264
emcc -c -std=gnu11 -O3 -flax-vector-conversions -Wno-override-init -msimd128 -fPIC -DNDEBUG \
     $source_path/edge264/src/edge264.c -o edge264.o
rm -f libedge264.a
emar rcs libedge264.a edge264.o

echo "Building openh264"
# The decoder half only (codec/common and codec/decoder), compiled directly:
# the upstream Makefile has no emscripten platform, and its assembly is x86,
# ARM or LoongArch. Its worker threads stay off (DECODER_OPTION_NUM_OF_THREADS
# defaults to 0), so the thread code is linked but never runs.
mkdir -p $build_path/openh264
cd $build_path/openh264
rm -f *.o libopenh264dec.a
for f in $source_path/openh264/codec/common/src/*.cpp $source_path/openh264/codec/decoder/core/src/*.cpp \
         $source_path/openh264/codec/decoder/plus/src/welsDecoderExt.cpp; do
    em++ -c -O3 -DNDEBUG -fPIC -fno-exceptions -fno-rtti \
         -I$source_path/openh264/codec/api/wels -I$source_path/openh264/codec/common/inc \
         -I$source_path/openh264/codec/decoder/core/inc -I$source_path/openh264/codec/decoder/plus/inc \
         $f -o $(basename $f .cpp).o
done
emar rcs libopenh264dec.a *.o

echo "Building xz"
# liblzma, decoders only, for the 7z archives of libarchive.
mkdir -p $build_path/xz
cd $build_path/xz
emcmake cmake $source_path/xz -DCMAKE_C_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=OFF -DXZ_THREADS=no -DXZ_ENCODERS= \
    -DXZ_MICROLZMA_ENCODER=OFF -DXZ_MICROLZMA_DECODER=OFF -DXZ_LZIP_DECODER=OFF -DXZ_NLS=OFF -DXZ_DOC=OFF -DXZ_SANDBOX=no \
    -DXZ_TOOL_XZ=OFF -DXZ_TOOL_XZDEC=OFF -DXZ_TOOL_LZMADEC=OFF -DXZ_TOOL_LZMAINFO=OFF -DXZ_TOOL_SCRIPTS=OFF $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}" liblzma

echo "Building libarchive"
# The comic book archives (RAR5, 7z, and ZIP or TAR files named .cbr). Only the
# compressions that 7z files use: LZMA, bzip2, deflate; PPMd is its own.
embuilder build --pic zlib bzip2
EM_SYSROOT=$(em-config CACHE)/sysroot
mkdir -p $build_path/libarchive
cd $build_path/libarchive
emcmake cmake $source_path/libarchive -DCMAKE_C_FLAGS="-fPIC -DLZMA_API_STATIC" -DBUILD_SHARED_LIBS=OFF -DENABLE_WERROR=OFF \
    -DENABLE_TEST=OFF -DENABLE_TAR=OFF -DENABLE_CPIO=OFF -DENABLE_CAT=OFF -DENABLE_UNZIP=OFF -DENABLE_INSTALL=OFF \
    -DENABLE_OPENSSL=OFF -DENABLE_MD=OFF -DENABLE_LIBB2=OFF -DENABLE_LZ4=OFF -DENABLE_ZSTD=OFF -DENABLE_LIBXML2=OFF \
    -DENABLE_BSDXML=OFF -DENABLE_EXPAT=OFF -DENABLE_PCREPOSIX=OFF -DENABLE_PCRE2POSIX=OFF -DENABLE_XATTR=OFF \
    -DENABLE_ACL=OFF -DENABLE_ICONV=OFF \
    -DLIBLZMA_INCLUDE_DIR=$source_path/xz/src/liblzma/api -DLIBLZMA_LIBRARY=$build_path/xz/liblzma.a \
    -DLIBLZMA_HAS_AUTO_DECODER=1 -DLIBLZMA_HAS_EASY_ENCODER=1 -DLIBLZMA_HAS_LZMA_PRESET=1 \
    -DZLIB_INCLUDE_DIR=$EM_SYSROOT/include -DZLIB_LIBRARY=$EM_SYSROOT/lib/wasm32-emscripten/pic/libz.a \
    -DBZIP2_INCLUDE_DIR=$EM_SYSROOT/include -DBZIP2_LIBRARIES=$EM_SYSROOT/lib/wasm32-emscripten/pic/libbz2.a \
    -DBZIP2_LIBRARY_RELEASE=$EM_SYSROOT/lib/wasm32-emscripten/pic/libbz2.a $CMAKE_BUILD_TYPE
emmake make "${MAKEFLAGS}" archive_static

echo "Building unarr"
# The RAR archives up to version 4: libarchive stops at the second file of a
# solid one, and does not read the compression of RAR 2.x. Only the RAR reader.
# unarr.patch: the low bits of a distance are not repeated from one table of
# codes to the next.
git -C $source_path/unarr apply --check ../unarr.patch 2>/dev/null && git -C $source_path/unarr apply ../unarr.patch
mkdir -p $build_path/unarr
cd $build_path/unarr
sed -e 's/@unarr_VERSION_MAJOR@/1/; s/@unarr_VERSION_MINOR@/2/; s/@unarr_VERSION_PATCH@/1/; s/@unarr_VERSION@/1.2.1/' $source_path/unarr/unarr.h.in > unarr.h
rm -f *.o libunarr.a
for f in $source_path/unarr/common/{conv,crc32,stream,unarr}.c $source_path/unarr/rar/*.c $source_path/unarr/lzmasdk/Ppmd7.c $source_path/unarr/lzmasdk/Ppmd7Dec.c \
         $source_path/unarr/lzmasdk/Ppmd7aDec.c $source_path/unarr/lzmasdk/CpuArch.c; do
    emcc -c -O3 -fPIC -DNDEBUG -D_FILE_OFFSET_BITS=64 -I. -I$source_path/unarr $f -o $(basename $f .c).o || exit 1
done
emar rcs libunarr.a *.o

echo "Building libaec"
# The szip compression of HDF5, read by its decoder. Two sources of the library
# and its szip interface; the encoder comes along because the interface names it.
cd $source_path
wget -nc https://github.com/MathisRosenhauer/libaec/releases/download/v1.1.6/libaec-1.1.6.tar.gz
tar -xf libaec-1.1.6.tar.gz
mkdir -p $build_path/libaec
cd $build_path/libaec
echo '/* nothing to declare for wasm32: little-endian, no bsr64, no snprintf check */' > config.h
rm -f *.o libaec.a
for f in decode encode encode_accessors vector sz_compat; do
    emcc -c -O3 -fPIC -fvisibility=hidden -DNDEBUG -ffile-prefix-map=$source_path/= -I. -I$source_path/libaec-1.1.6/include $source_path/libaec-1.1.6/src/$f.c -o $f.o || exit 1
done
emar rcs libaec.a *.o

echo "Building hdf5"
# The library alone, for reading: no high-level interface, no tools, no threads.
# - deflate through emscripten's zlib; szip through libaec, built above, which
#   the definitions and the include path below are enough to turn on;
# - every allocation goes through h5_malloc, h5_calloc and h5_realloc, which the
#   libhdf5 filter defines: the sizes come from the file, and a damaged file
#   asks for gigabytes;
# - hdf5.patch leaves out, with H5_NO_HARD_CONVERSIONS, the conversions between
#   numbers that have a general form besides: a quarter of the module. It
#   also mends five faults found with damaged files: a fill value or an
#   attribute shorter than its type, an object larger than its heap, a list of
#   free blocks that loops, and a library that cannot close itself after losing
#   some memory, and was unusable when opened again;
# - the prefix and the prefix map keep the paths of the build machine out of
#   the module (HDF5 names its source files in its error records).
cd $source_path
wget -nc https://github.com/HDFGroup/hdf5/releases/download/2.3.1/hdf5-2.3.1.tar.gz
tar -xf hdf5-2.3.1.tar.gz
patch -p1 -d $source_path/hdf5-2.3.1 < $source_path/hdf5.patch
embuilder build --pic zlib
EM_SYSROOT=$(em-config CACHE)/sysroot
mkdir -p $build_path/hdf5
cd $build_path/hdf5
emcmake cmake $source_path/hdf5-2.3.1 -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS_RELEASE="-Oz -DNDEBUG" -DCMAKE_INSTALL_PREFIX=/usr/local \
    -DCMAKE_C_FLAGS="-fPIC -fvisibility=hidden -DH5_NO_HARD_CONVERSIONS -DH5_HAVE_FILTER_SZIP=1 -DH5_HAVE_SZLIB_H=1 -I$source_path/libaec-1.1.6/include -Dmalloc=h5_malloc -Dcalloc=h5_calloc -Drealloc=h5_realloc -ffile-prefix-map=$source_path/hdf5-2.3.1/=" \
    -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DHDF5_BUILD_HL_LIB=OFF -DHDF5_BUILD_TOOLS=OFF -DHDF5_BUILD_EXAMPLES=OFF \
    -DHDF5_ENABLE_THREADS=OFF -DHDF5_ENABLE_PLUGIN_SUPPORT=OFF -DHDF5_ENABLE_SZIP_SUPPORT=OFF -DHDF5_USE_FILE_LOCKING=OFF \
    -DHDF5_ENABLE_NONSTANDARD_FEATURE_FLOAT16=OFF -DHDF5_NO_PACKAGES=ON \
    -DHDF5_ENABLE_ZLIB_SUPPORT=ON -DZLIB_INCLUDE_DIR=$EM_SYSROOT/include -DZLIB_LIBRARY=$EM_SYSROOT/lib/wasm32-emscripten/pic/libz.a
# the summary of the configuration, with its paths, would be in the module
echo 'const char H5build_settings[] = "";' > src/H5build_settings.c
emmake make "${MAKEFLAGS}" hdf5-static

echo "Building verovio"
# Verovio (RISM Digital Center, LGPL-3.0): sheet music, engraved as SVG. Only
# the readers of MusicXML and MEI; the filter opens the .mxl packages itself.
# verovio.patch, for what a module of the player lacks:
# - the fonts come from the program instead of a directory
#   (VRV_EMBEDDED_RESOURCES), and nothing goes to the console;
# - a file Verovio did not expect ends in an exception - its assertions throw,
#   and it does not call exit() - and so does a layout without end: the program
#   is told of the work done (SpendWork);
# - numbers out of range in a damaged file no longer loop for ever, take all the
#   memory or read out of an array.
#
# Compiled as libcdr is, above, whose copy of the C++ library it is linked to
# (std::_BV, see there). Hidden symbols, or the module exports all its names and
# is 1.2 MB larger; no thread-local variables, whose initialization would be a
# symbol that nothing resolves.
cd $source_path
wget -nc -O verovio-6.5.0.tar.gz https://github.com/rism-digital/verovio/archive/refs/tags/version-6.5.0.tar.gz
rm -rf verovio-version-6.5.0
tar -xf verovio-6.5.0.tar.gz
patch -p1 -d $source_path/verovio-version-6.5.0 < $source_path/verovio.patch
embuilder build --pic zlib
mkdir -p $build_path/verovio
cd $source_path/verovio-version-6.5.0
rm -f $build_path/verovio/*.o $build_path/verovio/*.a
VEROVIO_FLAGS="-fPIC -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -fvisibility=hidden -fvisibility-inlines-hidden -Dthread_local= -Os -fwrapv -w \
  -Iinclude -Iinclude/vrv -Ilibmei/dist -Ilibmei/addons -Iexternal/crc -Iexternal/json -Iexternal/midifile/include -Iexternal/pugixml/src \
  -Iexternal/tuning-library/include -Iexternal/harfbuzz/src -Iexternal/woff2/include -Iexternal/woff2/src -Iexternal/brotli/c/include \
  -DNDEBUG -DVRV_EMBEDDED_RESOURCES -DBROTLI_STATIC -DNO_HUMDRUM_SUPPORT -DNO_PAE_SUPPORT -DNO_ABC_SUPPORT -DNO_GABC_SUPPORT \
  -DNO_DARMS_SUPPORT -DNO_CMME_SUPPORT -DNO_MXL_SUPPORT -DNO_EDIT_SUPPORT -DNO_RUNTIME"
VEROVIO_HARFBUZZ="-DHB_LEAN -DHB_MINI -DHB_OPTIMIZE_SIZE_MORE -DHB_NO_PRAGMA_GCC_DIAGNOSTIC_ERROR -DHB_NO_PRAGMA_GCC_DIAGNOSTIC_WARNING"
verovio_object() { echo "$build_path/verovio/$(echo "${1%.*}" | tr / _).o"; }
for f in src/*.cpp libmei/dist/*.cpp libmei/addons/*.cpp external/midifile/src/*.cpp external/crc/*.cpp external/pugixml/src/pugixml.cpp \
         external/woff2/src/verovio-woff2.cc tools/c_wrapper.cpp; do
  # what the definitions above leave out
  case $f in *filereader*|*iohumdrum*|*iopae*|*ioabc*|*iogabc*|*iocmme*|*iodarms*|*editortoolkit*|*iomusxmloutput*|*featureextractor*) continue;; esac
  while [ $(jobs -r | wc -l) -ge ${VEROVIO_JOBS:-8} ]; do sleep 0.2; done
  em++ -c -std=c++20 $VEROVIO_FLAGS "$f" -o "$(verovio_object $f)" &
done
em++ -c -std=c++20 $VEROVIO_FLAGS $VEROVIO_HARFBUZZ '-DHB_CONFIG_OVERRIDE_H="verovio-hb-config.h"' external/harfbuzz/src/verovio-harfbuzz.cc \
     -o $build_path/verovio/harfbuzz.o &
emcc -c $VEROVIO_FLAGS external/brotli/c/verovio-brotli.c -o $build_path/verovio/brotli.o &
wait
cd $build_path/verovio
emar rcs libverovio.a *.o
perl -pi -e 's/St3__2/St3_BV/g' libverovio.a

echo "Building libiamf"
# The Alliance for Open Media's reference decoder of IAMF (immersive audio) and
# its renderer, oar, both BSD-3-Clause-Clear, in one static library, without the
# codecs: the substreams are decoded by other filters.
# - the repository holds 3 GB of test files: only its code is fetched;
# - the binaural renderer is left out, its filters weigh tens of megabytes;
# - libiamf.patch adds bevara/, with the codec of the substreams decoded outside,
#   and bounds what is read from a
#   damaged file: counts of items, lengths of strings and packets, sizes of
#   frames, numbers of channels and sampling rates were taken as they came.
LIBIAMF_COMMIT=67eaf127c78e4ca02f84c187a1511e731a459ad4
OAR_COMMIT=a7a5cc890ee088e71ff6dc13628e6e7fe74a1481
cd $source_path
if [ ! -d libiamf ]; then
  git clone --filter=blob:none --no-checkout https://github.com/AOMediaCodec/libiamf.git libiamf
  git -C libiamf sparse-checkout set code
fi
[ -d oar ] || git clone https://github.com/AOMediaCodec/oar.git oar
git -C libiamf checkout -f $LIBIAMF_COMMIT
git -C libiamf clean -fdq
git -C oar checkout -f $OAR_COMMIT
patch -p1 -d $source_path/libiamf < $source_path/libiamf.patch
mkdir -p $build_path/libiamf
cd $build_path/libiamf
emcmake cmake $source_path/libiamf/bevara -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="-fPIC -w" \
    -DIAMF_SOURCE=$source_path/libiamf -DOAR_SOURCE=$source_path/oar
emmake make "${MAKEFLAGS}"

echo "Building mpeg-pcc-tmc13"
# MPEG's test model of G-PCC (ISO/IEC 23090-9), point clouds, BSD-3-Clause: its
# decoder only, without the program around it. Compiled as libcdr is, above,
# whose copy of the C++ library it is linked to (std::_BV, see there): it throws.
# The two encoder files hold templates that the decoder uses.
# mpeg-pcc-tmc13.patch:
# - adds bevara/, that silences its messages and turns its assert() into
#   exceptions, so that a damaged file is refused;
# - bounds what was taken from the file as it came: numbers of points, nodes,
#   edges, lasers and streams, lengths of codes, sizes of slices, and what is
#   read past the end of the data;
# - refuses a first cloud that is predicted from another one.
git -C $source_path/mpeg-pcc-tmc13 checkout -f HEAD
git -C $source_path/mpeg-pcc-tmc13 clean -fdq
patch -p1 -d $source_path/mpeg-pcc-tmc13 < $source_path/mpeg-pcc-tmc13.patch
mkdir -p $build_path/tmc13
cd $source_path/mpeg-pcc-tmc13
rm -f $build_path/tmc13/*.o $build_path/tmc13/*.a
TMC13_FLAGS="-fPIC -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -fvisibility=hidden -fvisibility-inlines-hidden -DNDEBUG -O2 -w \
  -Ibevara -I. -Itmc3 -Idependencies/nanoflann"
for f in AttributeCommon AttributeDecoder DualLutCoder FixedPoint OctreeNeighMap RAHT attribute_raw_decoder coordinate_conversion decoder \
         entropydirac frame geometry_intra_pred geometry_octree geometry_octree_decoder geometry_octree_encoder geometry_predictive_decoder \
         geometry_trisoup_decoder geometry_trisoup_encoder io_hls io_tlv misc motionWip osspecific pointset_processing quantization tables; do
  while [ $(jobs -r | wc -l) -ge ${TMC13_JOBS:-6} ]; do sleep 0.2; done
  em++ -c -std=c++14 $TMC13_FLAGS -include bevara/quiet.h tmc3/$f.cpp -o $build_path/tmc13/$f.o &
done
emcc -c $TMC13_FLAGS dependencies/schroedinger/schroarith.c -o $build_path/tmc13/schroarith.o &
wait
cd $build_path/tmc13
emar rcs libtmc13dec.a *.o
perl -pi -e 's/St3__2/St3_BV/g' libtmc13dec.a

echo "Building libde265 for the filter libde265"
# The same source as above, unmodified, compiled as libcdr is: with WebAssembly
# exceptions, and linked to libcdr's copy of the C++ library (std::_BV, see there),
# so that what it throws on a damaged video stays inside the module.
mkdir -p $build_path/libde265-vpcc
cd $build_path/libde265-vpcc
emcmake cmake $source_path/libde265 -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DENABLE_SDL=OFF -DENABLE_DECODER=OFF \
    "-DCMAKE_CXX_FLAGS=-fPIC -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -fvisibility=hidden -DNDEBUG" -DCMAKE_C_FLAGS=-fPIC
emmake make "${MAKEFLAGS}" de265
perl -pi -e 's/St3__2/St3_BV/g' libde265/libde265.a

echo "Building web-ifc"
# Building models of IFC (ISO 16739), MPL-2.0, with manifold (Apache-2.0) that it
# cuts openings with, and header-only libraries: its CMakeLists.txt pins them all
# and downloads them. The repository weighs half a gigabyte: only its C++ is
# taken. Compiled as libcdr is, above, whose copy of the C++ library it is linked
# to (std::_BV, see there): it throws. One thread.
# web-ifc.patch:
# - geometry/depth.h: a file whose elements refer to themselves loses one product
#   instead of the stack;
# - a point too far away has a cell all the same;
# - the hook that lets a page replace the boolean engine is left out: a side
#   module has no JavaScript of its own.
WEB_IFC=44429747f6d4037c481681b0e3ed94b712f8e9fb
if [ ! -d $source_path/web-ifc ]; then
  git init -q $source_path/web-ifc
  git -C $source_path/web-ifc remote add origin https://github.com/ThatOpen/engine_web-ifc
  git -C $source_path/web-ifc sparse-checkout set src/cpp
fi
git -C $source_path/web-ifc fetch -q --depth 1 --filter=blob:none origin $WEB_IFC
git -C $source_path/web-ifc checkout -q -f $WEB_IFC
git -C $source_path/web-ifc clean -fdq
patch -p1 -d $source_path/web-ifc < $source_path/web-ifc.patch
mkdir -p $build_path/web-ifc
cd $build_path/web-ifc
emcmake cmake $source_path/web-ifc/src/cpp -DCMAKE_BUILD_TYPE=Release
rm -f *.o libwebifc.a
WEB_IFC_DEPS=$build_path/web-ifc/_deps
WEB_IFC_FLAGS="-std=c++20 -O2 -fPIC -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -msimd128 -DNDEBUG -DMANIFOLD_PAR=-1 -w \
  -fvisibility=hidden -fvisibility-inlines-hidden -isystem $source_path/../libcdr/include -I$source_path/web-ifc/src/cpp \
  -I$WEB_IFC_DEPS/glm-src -I$WEB_IFC_DEPS/glm-src/glm -I$WEB_IFC_DEPS/tinynurbs-src/include -I$WEB_IFC_DEPS/fastfloat-src/include \
  -I$WEB_IFC_DEPS/cdt-src/CDT/include -I$WEB_IFC_DEPS/earcut-src/include -I$WEB_IFC_DEPS/spdlog-src/include -I$WEB_IFC_DEPS/stduuid-src/include \
  -I$WEB_IFC_DEPS/unordered_dense-src/include -I$WEB_IFC_DEPS/manifold-src/include -I$WEB_IFC_DEPS/manifold-build/include"
for f in $(cd $source_path/web-ifc/src/cpp/web-ifc && find . -name '*.cpp' | sed 's|^\./||' | sort); do
  while [ $(jobs -r | wc -l) -ge ${WEB_IFC_JOBS:-6} ]; do sleep 0.2; done
  em++ -c $WEB_IFC_FLAGS $source_path/web-ifc/src/cpp/web-ifc/$f -o $(echo ${f%.cpp} | tr / _).o &
done
for f in boolean3 boolean_result constructors csg_tree edge_op execution_impl face_op impl manifold minkowski polygon properties quickhull \
         sdf smoothing sort subdivision tree2d; do
  while [ $(jobs -r | wc -l) -ge ${WEB_IFC_JOBS:-6} ]; do sleep 0.2; done
  em++ -c $WEB_IFC_FLAGS $WEB_IFC_DEPS/manifold-src/src/$f.cpp -o m_$f.o &
done
wait
emar rcs libwebifc.a *.o
perl -pi -e 's/St3__2/St3_BV/g' libwebifc.a

echo "Building libadm and libear"
# Sound described by the Audio Definition Model (ITU-R BS.2076) and its rendering
# (ITU-R BS.2127), of the EBU, both Apache-2.0, with Eigen (MPL-2.0), KissFFT and
# xsimd (BSD-3-Clause), RapidXML (Boost licence or MIT) and the headers of Boost,
# from Emscripten's port. Compiled as libcdr is, above, whose copy of the C++
# library they are linked to (std::_BV, see there): both throw.
git -C $source_path/libear submodule update --init --depth 1 submodules/eigen submodules/kissfft submodules/xsimd
embuilder build boost_headers
ADM_FLAGS="-O2 -fPIC -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -sUSE_BOOST_HEADERS=1 -DNDEBUG -w -fvisibility=hidden -fvisibility-inlines-hidden -isystem $source_path/../libcdr/include"
ADM_BOOST=$(em-config CACHE)/sysroot/include
for lib in adm ear; do
  up=$(echo $lib | tr a-z A-Z)
  mkdir -p $build_path/lib$lib
  cd $build_path/lib$lib
  emcmake cmake $source_path/lib$lib $CMAKE_BUILD_TYPE -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DBoost_INCLUDE_DIR=$ADM_BOOST -DBoost_NO_BOOST_CMAKE=ON \
    -D${up}_UNIT_TESTS=OFF -D${up}_EXAMPLES=OFF -D${up}_PACKAGE_AND_INSTALL=OFF -DEAR_SIMD=OFF -DCMAKE_C_FLAGS="$ADM_FLAGS" -DCMAKE_CXX_FLAGS="$ADM_FLAGS"
  emmake make $lib "${MAKEFLAGS}"
  perl -pi -e 's/St3__2/St3_BV/g' src/lib$lib.a
done

echo "Building thorvg"
# ThorVG (MIT): the Lottie loader, with those of PNG and JPEG for the pictures in
# an animation, and the software renderer. No GPU engine, SVG, font or video
# loader, thread, file access nor Lottie expression (they need a JavaScript
# interpreter). It uses neither exceptions nor type information.
# thorvg.patch: files older than Lottie 4.4.18 (colours from 0 to 255, paths
# closed by their shape), and an index that a damaged base64 picture made negative.
git -C $source_path/thorvg apply --check ../thorvg.patch 2>/dev/null && git -C $source_path/thorvg apply ../thorvg.patch
mkdir -p $build_path/thorvg
cd $build_path/thorvg
rm -f *.o libthorvg.a
cat > config.h <<'EOF'
#pragma once
#define THORVG_VERSION_STRING "1.1.4"
#define THORVG_CPU_ENGINE_SUPPORT 1
#define THORVG_LOTTIE_LOADER_SUPPORT 1
#define THORVG_PNG_LOADER_SUPPORT 1
#define THORVG_JPG_LOADER_SUPPORT 1
EOF
TVG=$source_path/thorvg/src
TVG_FLAGS="-std=c++14 -O2 -fPIC -DNDEBUG -fno-exceptions -fno-rtti -fno-math-errno -fvisibility=hidden -w -DTVG_STATIC -I. -I$source_path/thorvg/inc"
for d in common renderer renderer/cpu_engine modules modules/lottie modules/raw modules/png/static modules/jpg/static; do
  TVG_FLAGS="$TVG_FLAGS -I$TVG/$d"
done
for f in $TVG/common/*.cpp $TVG/renderer/*.cpp $TVG/renderer/cpu_engine/*.cpp $TVG/modules/{lottie,raw,png/static,jpg/static}/*.cpp; do
  while [ $(jobs -r | wc -l) -ge 6 ]; do sleep 0.2; done
  em++ -c $TVG_FLAGS "$f" &
done
wait
emar rcs libthorvg.a *.o

echo "Building draco"
# Draco (Apache-2.0): the decoder of meshes only, for the glTF models that use it.
# It uses neither exceptions nor type information.
DRACO=$source_path/draco/src
mkdir -p $build_path/draco/draco
cd $build_path/draco
rm -f *.o libdraco.a
cat > draco/draco_features.h <<'EOH'
#ifndef DRACO_FEATURES_H_
#define DRACO_FEATURES_H_
#define DRACO_MESH_COMPRESSION_SUPPORTED
#define DRACO_NORMAL_ENCODING_SUPPORTED
#define DRACO_STANDARD_EDGEBREAKER_SUPPORTED
#define DRACO_PREDICTIVE_EDGEBREAKER_SUPPORTED
#define DRACO_BACKWARDS_COMPATIBILITY_SUPPORTED
#endif
EOH
for f in $(find $DRACO/draco/{attributes,compression,core,mesh,metadata,point_cloud} -name '*.cc' | grep -vE '_test|encode|encoding|test_utils|expert|mesh_stripifier|triangle_soup|/pmc/'); do
  while [ $(jobs -r | wc -l) -ge 6 ]; do sleep 0.2; done
  em++ -c -std=c++17 -Os -fPIC -DNDEBUG -fno-exceptions -fno-rtti -fvisibility=hidden -w -I. -I$DRACO $f -o $(echo ${f#$DRACO/draco/} | tr / _).o &
done
wait
emar rcs libdraco.a *.o

echo "Building meshoptimizer"
# meshoptimizer (MIT): the decoders of buffers, for the glTF models that use them.
mkdir -p $build_path/meshoptimizer
cd $build_path/meshoptimizer
rm -f *.o libmeshoptimizer.a
for f in vertexcodec indexcodec vertexfilter; do
  em++ -c -O3 -fPIC -DNDEBUG -fno-exceptions -fno-rtti -fvisibility=hidden -w $source_path/meshoptimizer/src/$f.cpp -o $f.o &
done
wait
emar rcs libmeshoptimizer.a *.o

# OpenAPV, its decoder only: the scalar code, which the compiler turns into
# WebAssembly SIMD. The encoder is in the same files and the linker leaves it out.
echo "Building openapv"
mkdir -p $build_path/openapv
cd $build_path/openapv
rm -f *.o liboapv.a
for f in oapv oapv_blk oapv_bs oapv_metadata oapv_param oapv_port oapv_rc oapv_sad oapv_tbl oapv_tpool oapv_tq oapv_util oapv_vlc; do
	emcc -c -O3 -msimd128 -fPIC -fvisibility=hidden -DNDEBUG -DOAPV_STATIC_DEFINE -DLINUX -I$source_path/openapv/inc -I$source_path/openapv/src $source_path/openapv/src/$f.c -o $f.o
done
emar rcs liboapv.a *.o
