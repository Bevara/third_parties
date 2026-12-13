/* Stand-in for Rockbox's platform.h: a hosted 32-bit target with no IRAM,
 * no CPU-specific assembly and plain libc. */
#ifndef RB_SHIM_PLATFORM_H
#define RB_SHIM_PLATFORM_H
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <stdlib.h>
#include <stdbool.h>
#include <inttypes.h>

#define ROCKBOX_LITTLE_ENDIAN 1
#define MEMORYSIZE 64
#define CONFIG_CPU 0
#define CONFIG_PLATFORM 0
#define PLATFORM_HOSTED 0

#define ICODE_ATTR
#define ICONST_ATTR
#define IDATA_ATTR
#define IBSS_ATTR
#define NO_PROF_ATTR
#define MEM_ALIGN_ATTR __attribute__((aligned(16)))
#define MEM_ALIGN_SIZE 16
#define MEM_ALIGN_UP(x) (((x) + MEM_ALIGN_SIZE - 1) & ~(MEM_ALIGN_SIZE - 1))
#define CACHEALIGN_ATTR
#define ICODE_ATTR_TREMOR_MDCT
#define IBSS_ATTR_WMAPRO_VLC_TABLES
#define IBSS_ATTR_WMAPRO_LARGE_IRAM
#define ICONST_ATTR_WMAPRO_LARGE_IRAM
#define ICODE_ATTR_WMAPRO_LARGE_IRAM
#define ICONST_ATTR_WMAPRO_WIN_VS_TMP

#define DEBUGF(...) do {} while (0)
#define LOGF(...) do {} while (0)

#define LIKELY(x) __builtin_expect(!!(x), 1)
#define UNLIKELY(x) __builtin_expect(!!(x), 0)
#define swap16(x) __builtin_bswap16(x)
#define swap32(x) __builtin_bswap32(x)

#ifndef MIN
#define MIN(a, b) ((a) < (b) ? (a) : (b))
#endif
#ifndef MAX
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#endif
#endif
