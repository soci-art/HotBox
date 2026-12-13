//
//  HBBookmark.h
//  HotBox
//
//  CFURL bookmark (the "book" binary format) rewriting.
//
//  Derived from blobswap by rooootdev <https://github.com/rooootdev/blobswap>
//  (bookmark.m, GPL-3.0). HotBox is AGPL-3.0, which is compatible with GPL-3.0
//  for a combined work; see the Credits section of README.md.
//
//  A bookmark produced for a FileProvider item carries a record keyed 0x2070
//  whose value is the item id:
//
//      fp:/<blob>/<provider>/<domain>/<path>
//
//  <blob> is an HMAC we cannot compute, so we borrow a genuine one and only
//  rewrite the provider + path. The record graph is re-serialised with every
//  offset fixed up, the TOC is rebuilt, and the header size field is patched.
//

#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/// Rewrites the FileProvider id record (key 0x2070) of a bookmark.
/// On success *out_bm receives a malloc'd buffer the caller must free().
bool hb_bookmark_replace_fpid(const uint8_t *bm, size_t bm_len,
                              const char *fpid,
                              uint8_t **out_bm, size_t *out_len);

/// Reads the current FileProvider id out of a bookmark.
/// On success *out_fpid receives a malloc'd NUL-terminated string; free() it.
bool hb_bookmark_get_fpid(const uint8_t *bm, size_t bm_len, char **out_fpid);

/// Cheap sanity check: "book" magic, sane header and size field.
bool hb_bookmark_is_bookmark(const uint8_t *bm, size_t bm_len);

/// True when the bookmark carries a 0x2070 record, i.e. it is usable as a
/// carrier for hb_bookmark_replace_fpid.
bool hb_bookmark_has_fpid(const uint8_t *bm, size_t bm_len);
