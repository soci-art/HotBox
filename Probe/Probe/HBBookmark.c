//
//  HBBookmark.c
//  HotBox
//
//  Port of blobswap's bookmark.m (rooootdev, GPL-3.0). Rewritten for HotBox:
//  identical on-disk semantics, additional readers, bounds checks kept.
//

#include "HBBookmark.h"

#include <stdlib.h>
#include <string.h>

#define HB_KEY_FPID 0x2070u
#define HB_RECORD_LIST 0x0601u
#define HB_RECORD_DATA 0x0101u
#define HB_MAX_TABLES 8u
#define HB_MAX_ENTRIES 256u
#define HB_MAX_DEPTH 64u

typedef struct {
    uint8_t *bytes;
    size_t len;
    size_t cap;
} hb_buf;

typedef struct {
    uint32_t key;
    uint32_t off;
} hb_entry;

typedef struct {
    uint32_t id;
    uint32_t count;
    hb_entry *entries;
} hb_table;

typedef struct {
    uint32_t old_off;
    uint32_t new_off;
} hb_memo;

static uint32_t hb_read32(const uint8_t *bytes, size_t len, size_t off, bool *ok) {
    if (!ok || off > len || len - off < 4) {
        if (ok) *ok = false;
        return 0;
    }
    return (uint32_t)bytes[off]
         | ((uint32_t)bytes[off + 1] << 8)
         | ((uint32_t)bytes[off + 2] << 16)
         | ((uint32_t)bytes[off + 3] << 24);
}

static bool hb_buf_reserve(hb_buf *buf, size_t extra) {
    if (extra <= buf->cap - buf->len) return true;

    size_t needed = buf->len + extra;
    size_t cap = buf->cap ? buf->cap : 256;
    while (cap < needed) {
        if (cap > SIZE_MAX / 2) return false;
        cap *= 2;
    }

    uint8_t *bytes = realloc(buf->bytes, cap);
    if (!bytes) return false;

    buf->bytes = bytes;
    buf->cap = cap;
    return true;
}

static bool hb_buf_append(hb_buf *buf, const void *bytes, size_t len) {
    if (!hb_buf_reserve(buf, len)) return false;
    if (len) memcpy(buf->bytes + buf->len, bytes, len);
    buf->len += len;
    return true;
}

static bool hb_buf_u32(hb_buf *buf, uint32_t val) {
    uint8_t bytes[4] = {
        (uint8_t)val, (uint8_t)(val >> 8), (uint8_t)(val >> 16), (uint8_t)(val >> 24)
    };
    return hb_buf_append(buf, bytes, sizeof(bytes));
}

static bool hb_buf_align4(hb_buf *buf) {
    static const uint8_t zero = 0;
    while (buf->len & 3u) {
        if (!hb_buf_append(buf, &zero, 1)) return false;
    }
    return true;
}

static bool hb_buf_record(hb_buf *body, uint32_t type, const uint8_t *bytes,
                          uint32_t len, uint32_t *out_off) {
    if (!hb_buf_align4(body) || body->len > UINT32_MAX) return false;
    *out_off = (uint32_t)body->len;
    return hb_buf_u32(body, len)
        && hb_buf_u32(body, type)
        && hb_buf_append(body, bytes, len)
        && hb_buf_align4(body);
}

static bool hb_memo_find(const hb_memo *map, size_t count, uint32_t old_off, uint32_t *new_off) {
    for (size_t i = 0; i < count; i++) {
        if (map[i].old_off == old_off) {
            *new_off = map[i].new_off;
            return true;
        }
    }
    return false;
}

static bool hb_memo_add(hb_memo **map, size_t *count, size_t *cap,
                        uint32_t old_off, uint32_t new_off) {
    if (*count == *cap) {
        size_t next = *cap ? *cap * 2 : 32;
        hb_memo *grown = realloc(*map, next * sizeof(**map));
        if (!grown) return false;
        *map = grown;
        *cap = next;
    }
    (*map)[*count] = (hb_memo){ old_off, new_off };
    (*count)++;
    return true;
}

static bool hb_copy_record(const uint8_t *source, size_t source_len, uint32_t header,
                           uint32_t old_off, hb_buf *body,
                           hb_memo **map, size_t *map_count, size_t *map_cap,
                           uint32_t replace_off, const uint8_t *replacement,
                           uint32_t replacement_len, uint32_t *new_off, unsigned depth) {
    if (depth > HB_MAX_DEPTH) return false;
    if (old_off == replace_off) {
        return hb_buf_record(body, HB_RECORD_DATA, replacement, replacement_len, new_off);
    }
    if (hb_memo_find(*map, *map_count, old_off, new_off)) return true;

    size_t base = (size_t)header + old_off;
    bool ok = true;
    uint32_t len = hb_read32(source, source_len, base, &ok);
    uint32_t type = hb_read32(source, source_len, base + 4, &ok);
    if (!ok || base > source_len || source_len - base < 8 || len > source_len - base - 8) {
        return false;
    }

    if (type == HB_RECORD_LIST) {
        hb_buf children = { 0 };
        for (uint32_t i = 0; i + 4 <= len; i += 4) {
            uint32_t child = hb_read32(source, source_len, base + 8 + i, &ok);
            uint32_t copied = 0;
            if (!ok
                || !hb_copy_record(source, source_len, header, child, body, map, map_count,
                                   map_cap, replace_off, replacement, replacement_len,
                                   &copied, depth + 1)
                || !hb_buf_u32(&children, copied)) {
                free(children.bytes);
                return false;
            }
        }
        ok = hb_buf_record(body, type, children.bytes, (uint32_t)children.len, new_off);
        free(children.bytes);
        if (!ok) return false;
    } else if (!hb_buf_record(body, type, source + base + 8, len, new_off)) {
        return false;
    }

    return hb_memo_add(map, map_count, map_cap, old_off, *new_off);
}

static void hb_free_tables(hb_table *tables, size_t count) {
    if (!tables) return;
    for (size_t i = 0; i < count; i++) free(tables[i].entries);
    free(tables);
}

/// Walks the TOC chain and copies it into a flat array.
/// Returns the number of tables, or 0 when the bookmark is malformed.
static size_t hb_read_tables(const uint8_t *source, size_t source_len, uint32_t header,
                             hb_table **out_tables) {
    *out_tables = NULL;

    bool ok = true;
    uint32_t toc = hb_read32(source, source_len, header, &ok);
    hb_table *tables = NULL;
    size_t count = 0;

    while (toc && ok && count < HB_MAX_TABLES) {
        size_t base = (size_t)header + toc;
        uint32_t id = hb_read32(source, source_len, base + 8, &ok);
        uint32_t next = hb_read32(source, source_len, base + 12, &ok);
        uint32_t n = hb_read32(source, source_len, base + 16, &ok);
        if (!ok || n > HB_MAX_ENTRIES || base > source_len
            || source_len - base < 20 + (size_t)n * 12) {
            hb_free_tables(tables, count);
            return 0;
        }

        hb_table *grown = realloc(tables, (count + 1) * sizeof(*tables));
        if (!grown) {
            hb_free_tables(tables, count);
            return 0;
        }
        tables = grown;
        tables[count] = (hb_table){
            .id = id,
            .count = n,
            .entries = n ? calloc(n, sizeof(hb_entry)) : NULL,
        };
        if (n && !tables[count].entries) {
            hb_free_tables(tables, count + 1);
            return 0;
        }

        for (uint32_t i = 0; i < n; i++) {
            size_t entry = base + 20 + (size_t)i * 12;
            tables[count].entries[i].key = hb_read32(source, source_len, entry, &ok);
            tables[count].entries[i].off = hb_read32(source, source_len, entry + 4, &ok);
            if (!ok) {
                hb_free_tables(tables, count + 1);
                return 0;
            }
        }

        count++;
        toc = next;
    }

    if (!ok || count == 0) {
        hb_free_tables(tables, count);
        return 0;
    }

    *out_tables = tables;
    return count;
}

static uint32_t hb_find_fpid_offset(const hb_table *tables, size_t count) {
    for (size_t t = 0; t < count; t++) {
        for (uint32_t i = 0; i < tables[t].count; i++) {
            if (tables[t].entries[i].key == HB_KEY_FPID) {
                return tables[t].entries[i].off;
            }
        }
    }
    return UINT32_MAX;
}

bool hb_bookmark_is_bookmark(const uint8_t *bm, size_t bm_len) {
    if (!bm || bm_len < 16) return false;
    if (memcmp(bm, "book", 4) != 0) return false;

    bool ok = true;
    uint32_t size = hb_read32(bm, bm_len, 4, &ok);
    uint32_t header = hb_read32(bm, bm_len, 12, &ok);
    if (!ok || header < 16 || header > bm_len) return false;
    if (size < 16 || size > bm_len) return false;
    return true;
}

bool hb_bookmark_get_fpid(const uint8_t *bm, size_t bm_len, char **out_fpid) {
    if (!out_fpid) return false;
    *out_fpid = NULL;
    if (!hb_bookmark_is_bookmark(bm, bm_len)) return false;

    bool ok = true;
    uint32_t header = hb_read32(bm, bm_len, 12, &ok);

    hb_table *tables = NULL;
    size_t count = hb_read_tables(bm, bm_len, header, &tables);
    if (!count) return false;

    uint32_t off = hb_find_fpid_offset(tables, count);
    hb_free_tables(tables, count);
    if (off == UINT32_MAX) return false;

    size_t base = (size_t)header + off;
    if (base > bm_len || bm_len - base < 8) return false;

    uint32_t len = hb_read32(bm, bm_len, base, &ok);
    uint32_t type = hb_read32(bm, bm_len, base + 4, &ok);
    if (!ok || type != HB_RECORD_DATA || len > bm_len - base - 8) return false;

    char *copy = calloc(1, (size_t)len + 1);
    if (!copy) return false;
    memcpy(copy, bm + base + 8, len);
    *out_fpid = copy;
    return true;
}

bool hb_bookmark_has_fpid(const uint8_t *bm, size_t bm_len) {
    char *fpid = NULL;
    bool ok = hb_bookmark_get_fpid(bm, bm_len, &fpid);
    free(fpid);
    return ok;
}

bool hb_bookmark_replace_fpid(const uint8_t *source, size_t source_len, const char *fpid,
                             uint8_t **out_bm, size_t *out_len) {
    if (!source || !fpid || !out_bm || !out_len || source_len < 16) return false;
    *out_bm = NULL;
    *out_len = 0;

    bool ok = true;
    uint32_t header = hb_read32(source, source_len, 12, &ok);
    if (!ok || header < 16 || header > source_len) return false;

    hb_table *tables = NULL;
    size_t table_count = hb_read_tables(source, source_len, header, &tables);
    if (!table_count) return false;

    uint32_t replace_off = hb_find_fpid_offset(tables, table_count);
    if (replace_off == UINT32_MAX) {
        hb_free_tables(tables, table_count);
        return false;
    }

    hb_buf body = { 0 };
    hb_memo *map = NULL;
    size_t map_count = 0;
    size_t map_cap = 0;
    hb_entry **rewritten = NULL;
    size_t *toc_offs = NULL;
    bool result = false;

    // Offset 0 of the record body is the TOC offset, patched at the very end.
    if (!hb_buf_u32(&body, 0)) goto cleanup;

    rewritten = calloc(table_count, sizeof(*rewritten));
    if (!rewritten) goto cleanup;

    const uint8_t *replacement = (const uint8_t *)fpid;
    uint32_t replacement_len = (uint32_t)strlen(fpid);

    for (size_t t = 0; t < table_count; t++) {
        rewritten[t] = calloc(tables[t].count, sizeof(hb_entry));
        if (tables[t].count && !rewritten[t]) goto cleanup;

        for (uint32_t i = 0; i < tables[t].count; i++) {
            rewritten[t][i].key = tables[t].entries[i].key;
            if (!hb_copy_record(source, source_len, header, tables[t].entries[i].off,
                                &body, &map, &map_count, &map_cap,
                                replace_off, replacement, replacement_len,
                                &rewritten[t][i].off, 0)) {
                goto cleanup;
            }
        }
    }

    toc_offs = calloc(table_count, sizeof(*toc_offs));
    if (!toc_offs) goto cleanup;

    for (size_t t = 0; t < table_count; t++) {
        if (!hb_buf_align4(&body)) goto cleanup;
        toc_offs[t] = body.len;

        // Table header: total size, next table offset (patched below), table id,
        // reserved, entry count.
        if (!hb_buf_u32(&body, (uint32_t)(12 + tables[t].count * 12))
            || !hb_buf_u32(&body, 0xfffffffEu)
            || !hb_buf_u32(&body, tables[t].id)
            || !hb_buf_u32(&body, 0)
            || !hb_buf_u32(&body, tables[t].count)) {
            goto cleanup;
        }

        for (uint32_t i = 0; i < tables[t].count; i++) {
            if (!hb_buf_u32(&body, rewritten[t][i].key)
                || !hb_buf_u32(&body, rewritten[t][i].off)
                || !hb_buf_u32(&body, 0)) {
                goto cleanup;
            }
        }
    }

    for (size_t t = 0; t + 1 < table_count; t++) {
        uint32_t next = (uint32_t)toc_offs[t + 1];
        body.bytes[toc_offs[t] + 12] = (uint8_t)next;
        body.bytes[toc_offs[t] + 13] = (uint8_t)(next >> 8);
        body.bytes[toc_offs[t] + 14] = (uint8_t)(next >> 16);
        body.bytes[toc_offs[t] + 15] = (uint8_t)(next >> 24);
    }

    uint32_t first = (uint32_t)toc_offs[0];
    body.bytes[0] = (uint8_t)first;
    body.bytes[1] = (uint8_t)(first >> 8);
    body.bytes[2] = (uint8_t)(first >> 16);
    body.bytes[3] = (uint8_t)(first >> 24);

    if (header > SIZE_MAX - body.len) goto cleanup;

    size_t total = (size_t)header + body.len;
    if (total > UINT32_MAX) goto cleanup;

    uint8_t *forged = malloc(total);
    if (!forged) goto cleanup;

    memcpy(forged, source, header);
    memcpy(forged + header, body.bytes, body.len);

    uint32_t total32 = (uint32_t)total;
    forged[4] = (uint8_t)total32;
    forged[5] = (uint8_t)(total32 >> 8);
    forged[6] = (uint8_t)(total32 >> 16);
    forged[7] = (uint8_t)(total32 >> 24);

    *out_bm = forged;
    *out_len = total;
    result = true;

cleanup:
    if (rewritten) {
        for (size_t t = 0; t < table_count; t++) free(rewritten[t]);
        free(rewritten);
    }
    free(toc_offs);
    free(map);
    free(body.bytes);
    hb_free_tables(tables, table_count);
    return result;
}
