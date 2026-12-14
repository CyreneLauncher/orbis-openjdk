#include "orbis_zink_backend.h"

#include <stdbool.h>
#include <stdlib.h>

/* Supplied by the OpenCE-PS4 Mesa frontend build.  Do not replace these with
 * local prototypes: compile against that build's ps4_gl.h.
 */
#include <ps4_gl.h>

struct OrbisZinkWindow {
    struct ps4gl_window *mesa_window;
};

struct OrbisZinkContext {
    struct ps4gl_context *mesa_context;
};

static OrbisZinkVkProcProvider active_vk_provider;
static bool create_attempted;

/* Mesa's PS4 Zink patch calls this application hook while creating its
 * Vulkan screen.  ps4-kit supplies the RADV + VideoOut WSI implementation.
 */
void *zink_ps4_vk_get_instance_proc_addr(void) {
    return active_vk_provider == NULL ? NULL : active_vk_provider();
}

int orbis_zink_create(const OrbisZinkConfig *config,
                      OrbisZinkWindow **window_out,
                      OrbisZinkContext **context_out,
                      const char **error_out) {
    OrbisZinkWindow *window;
    OrbisZinkContext *context;

    if (error_out != NULL) {
        *error_out = NULL;
    }
    if (config == NULL || window_out == NULL || context_out == NULL ||
        config->width == 0 || config->height == 0 ||
        config->gl_major < 1 || config->gl_minor < 0 ||
        config->vulkan_proc_provider == NULL) {
        return ORBIS_ZINK_INVALID_ARGUMENT;
    }
    *window_out = NULL;
    *context_out = NULL;
    if (create_attempted) {
        return ORBIS_ZINK_ALREADY_INITIALIZED;
    }

    active_vk_provider = config->vulkan_proc_provider;
    if (!ps4gl_initialize()) {
        if (error_out != NULL) {
            *error_out = ps4gl_error();
        }
        active_vk_provider = NULL;
        return ORBIS_ZINK_INIT_FAILED;
    }
    window = (OrbisZinkWindow *)malloc(sizeof(*window));
    context = (OrbisZinkContext *)malloc(sizeof(*context));
    if (window == NULL || context == NULL) {
        free(window);
        free(context);
        return ORBIS_ZINK_WINDOW_FAILED;
    }
    window->mesa_window = ps4gl_create_window(config->width, config->height,
                                               config->depth_bits,
                                               config->stencil_bits);
    if (window->mesa_window == NULL) {
        free(window);
        free(context);
        if (error_out != NULL) {
            *error_out = ps4gl_error();
        }
        return ORBIS_ZINK_WINDOW_FAILED;
    }
    create_attempted = true;

    /* `es=false` requests desktop OpenGL.  The Mesa overlay changes that
     * frontend's desktop profile from CORE to COMPAT for Project Zomboid.
     */
    context->mesa_context = ps4gl_create_context(
        window->mesa_window, false, config->gl_major, config->gl_minor, false);
    if (context->mesa_context == NULL) {
        if (error_out != NULL) {
            *error_out = ps4gl_error();
        }
        return ORBIS_ZINK_CONTEXT_FAILED;
    }
    if (!ps4gl_make_current(context->mesa_context)) {
        if (error_out != NULL) {
            *error_out = ps4gl_error();
        }
        return ORBIS_ZINK_MAKE_CURRENT_FAILED;
    }

    *window_out = window;
    *context_out = context;
    return ORBIS_ZINK_OK;
}

int orbis_zink_make_current(OrbisZinkContext *context,
                            const char **error_out) {
    if (error_out != NULL) {
        *error_out = NULL;
    }
    if (context == NULL || context->mesa_context == NULL) {
        return ORBIS_ZINK_INVALID_ARGUMENT;
    }
    if (!ps4gl_make_current(context->mesa_context)) {
        if (error_out != NULL) {
            *error_out = ps4gl_error();
        }
        return ORBIS_ZINK_MAKE_CURRENT_FAILED;
    }
    return ORBIS_ZINK_OK;
}

int orbis_zink_swap_buffers(OrbisZinkContext *context) {
    if (context == NULL || context->mesa_context == NULL) {
        return ORBIS_ZINK_INVALID_ARGUMENT;
    }
    ps4gl_swap_buffers(context->mesa_context);
    return ORBIS_ZINK_OK;
}

void *orbis_zink_get_proc_address(const char *name) {
    return name == NULL ? NULL : ps4gl_get_proc_address(name);
}

void orbis_zink_set_swap_interval(OrbisZinkContext *context, int interval) {
    if (context != NULL && context->mesa_context != NULL) {
        ps4gl_set_swap_interval(context->mesa_context, interval);
    }
}
