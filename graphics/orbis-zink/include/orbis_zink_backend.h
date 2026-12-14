#ifndef ORBISBOID_ORBIS_ZINK_BACKEND_H
#define ORBISBOID_ORBIS_ZINK_BACKEND_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Opaque handles are owned by Mesa's PS4 frontend.  That frontend currently
 * has no public destroy API, so this bridge is process-lifetime only.
 */
typedef struct OrbisZinkWindow OrbisZinkWindow;
typedef struct OrbisZinkContext OrbisZinkContext;

typedef void *(*OrbisZinkVkProcProvider)(void);

typedef struct OrbisZinkConfig {
    uint32_t width;
    uint32_t height;
    int depth_bits;
    int stencil_bits;
    int gl_major;
    int gl_minor;
    OrbisZinkVkProcProvider vulkan_proc_provider;
} OrbisZinkConfig;

enum OrbisZinkResult {
    ORBIS_ZINK_OK = 0,
    ORBIS_ZINK_INVALID_ARGUMENT = -1,
    ORBIS_ZINK_ALREADY_INITIALIZED = -2,
    ORBIS_ZINK_INIT_FAILED = -3,
    ORBIS_ZINK_WINDOW_FAILED = -4,
    ORBIS_ZINK_CONTEXT_FAILED = -5,
    ORBIS_ZINK_MAKE_CURRENT_FAILED = -6
};

/* Creates a single desktop OpenGL compatibility context. Requires the
 * Orbisboid Mesa overlay in mesa-patches/ to be applied to the PS4 frontend.
 * The suggested Project Zomboid request is compatibility OpenGL 4.3; the
 * driver must still be queried at runtime for its actual version/extensions.
 */
int orbis_zink_create(const OrbisZinkConfig *config,
                      OrbisZinkWindow **window_out,
                      OrbisZinkContext **context_out,
                      const char **error_out);

int orbis_zink_make_current(OrbisZinkContext *context,
                            const char **error_out);
int orbis_zink_swap_buffers(OrbisZinkContext *context);
void *orbis_zink_get_proc_address(const char *name);
void orbis_zink_set_swap_interval(OrbisZinkContext *context, int interval);

#ifdef __cplusplus
}
#endif

#endif
