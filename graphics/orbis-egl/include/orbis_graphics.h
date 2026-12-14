#ifndef ORBISBOID_ORBIS_GRAPHICS_H
#define ORBISBOID_ORBIS_GRAPHICS_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* This backend creates an EGL window surface backed by OpenOrbis Piglet.
 * Its current context is OpenGL ES 2.0, not desktop OpenGL.
 */
typedef struct OrbisGraphicsContext {
    int32_t piglet_module;
    void *display;
    void *surface;
    void *context;
    uint32_t width;
    uint32_t height;
    uint32_t initialized;
} OrbisGraphicsContext;

typedef struct OrbisGraphicsConfig {
    uint32_t width;
    uint32_t height;
    uint64_t system_shared_memory_size;
    uint64_t video_shared_memory_size;
    uint64_t max_mapped_flexible_memory;
} OrbisGraphicsConfig;

enum OrbisGraphicsResult {
    ORBIS_GRAPHICS_OK = 0,
    ORBIS_GRAPHICS_INVALID_ARGUMENT = -1,
    ORBIS_GRAPHICS_MODULE_PATH_ERROR = -2,
    ORBIS_GRAPHICS_MODULE_LOAD_ERROR = -3,
    ORBIS_GRAPHICS_PIGLET_CONFIG_ERROR = -4,
    ORBIS_GRAPHICS_EGL_DISPLAY_ERROR = -5,
    ORBIS_GRAPHICS_EGL_INIT_ERROR = -6,
    ORBIS_GRAPHICS_EGL_API_ERROR = -7,
    ORBIS_GRAPHICS_EGL_CONFIG_ERROR = -8,
    ORBIS_GRAPHICS_EGL_SURFACE_ERROR = -9,
    ORBIS_GRAPHICS_EGL_CONTEXT_ERROR = -10,
    ORBIS_GRAPHICS_EGL_CURRENT_ERROR = -11
};

/* Defaults follow the OpenOrbis Piglet sample's 1920x1080 memory setup.
 * The sample values are exposed for caller review and tuning.
 */
void orbis_graphics_default_config(OrbisGraphicsConfig *config);

/* Must be called on the thread that will own and use the context. */
int orbis_graphics_initialize(OrbisGraphicsContext *state,
                              const OrbisGraphicsConfig *config,
                              int32_t *loader_result,
                              int32_t *egl_error);

int orbis_graphics_swap_buffers(OrbisGraphicsContext *state,
                               int32_t *egl_error);

/* Returns the EGL resolver's function pointer. It is intentionally not a
 * desktop-GL compatibility shim; callers must check the exposed GL profile.
 */
void (*orbis_graphics_get_proc_address(const char *name))(void);

const char *orbis_graphics_gl_string(uint32_t name);
int orbis_graphics_shutdown(OrbisGraphicsContext *state,
                            int32_t *egl_error);

#ifdef __cplusplus
}
#endif

#endif
