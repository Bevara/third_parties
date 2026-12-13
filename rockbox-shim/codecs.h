/* Stand-in for Rockbox's codecs.h: the decoder cores only need the
 * attribute macros of platform.h; the codec API itself (struct codec_api)
 * is used by Rockbox's playback glue, which is not compiled here. */
#ifndef RB_SHIM_CODECS_H
#define RB_SHIM_CODECS_H
#include "platform.h"
struct codec_api;
struct mp3entry;
#endif
