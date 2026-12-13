# rockbox-shim

Stand-ins for the Rockbox headers and helpers that its codec libraries
expect (`platform.h`, `codecs.h`, `codeclib.c`), so that the decoder cores
under `lib/rbcodec/codecs/` build on their own, without the rest of Rockbox:
a hosted 32-bit target with no IRAM sections, no CPU-specific assembly, and
plain libc behind `codec_malloc` and friends. The playback glue (`wma.c`,
`libasf/asf.c` and the other files that call Rockbox's codec API through
`ci->`) is not compiled.

Used by `build_thirdparties.sh` for `libwma`.
