#include "orbis_graphics.h"

#include <stdbool.h>
#include <stdio.h>
#include <string.h>

#include <orbis/libkernel.h>

#define __PIGLET__ 1
#define EGL_EGLEXT_PROTOTYPES 1
#define GL_GLES_PROTOTYPES 1
#define GL_GLEXT_PROTOTYPES 1
#include <orbis/Pigletv2VSH.h>

static EGLDisplay as_display(void *value) { return (EGLDisplay)value; }
static EGLSurface as_surface(void *value) { return (EGLSurface)value; }
static EGLContext as_context(void *value) { return (EGLContext)value; }

void orbis_graphics_default_config(OrbisGraphicsConfig *config) {
    if (config == NULL) return;
    config->width = 1920;
    config->height = 1080;
    config->system_shared_memory_size = 250u * 1024u * 1024u;
    config->video_shared_memory_size = 512u * 1024u * 1024u;
    config->max_mapped_flexible_memory = 170u * 1024u * 1024u;
}

static int cleanup_partial(OrbisGraphicsContext *state, int32_t *egl_error) {
    EGLDisplay display = as_display(state->display);
    if (display != EGL_NO_DISPLAY) {
        if (as_context(state->context) != EGL_NO_CONTEXT &&
            !eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE,
                            EGL_NO_CONTEXT) && egl_error != NULL) {
            *egl_error = eglGetError();
        }
        if (as_surface(state->surface) != EGL_NO_SURFACE) {
            (void)eglDestroySurface(display, as_surface(state->surface));
        }
        if (as_context(state->context) != EGL_NO_CONTEXT) {
            (void)eglDestroyContext(display, as_context(state->context));
        }
        (void)eglTerminate(display);
    }
    state->display = NULL;
    state->surface = NULL;
    state->context = NULL;
    state->initialized = 0;
    return ORBIS_GRAPHICS_OK;
}

int orbis_graphics_initialize(OrbisGraphicsContext *state,
                              const OrbisGraphicsConfig *config,
                              int32_t *loader_result,
                              int32_t *egl_error) {
    char module_path[256];
    const char *sandbox;
    int32_t start_result = 0;
    OrbisPglConfig piglet_config;
    OrbisPglWindow window;
    EGLConfig egl_config = NULL;
    EGLint config_count = 0;
    EGLint major = 0;
    EGLint minor = 0;

    const EGLint config_attributes[] = {
        EGL_RED_SIZE, 8,
        EGL_GREEN_SIZE, 8,
        EGL_BLUE_SIZE, 8,
        EGL_ALPHA_SIZE, 8,
        EGL_DEPTH_SIZE, 24,
        EGL_STENCIL_SIZE, 8,
        EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
        EGL_SURFACE_TYPE, EGL_WINDOW_BIT,
        EGL_NONE
    };
    const EGLint context_attributes[] = {
        EGL_CONTEXT_CLIENT_VERSION, 2,
        EGL_NONE
    };
    const EGLint surface_attributes[] = {
        EGL_RENDER_BUFFER, EGL_BACK_BUFFER,
        EGL_NONE
    };

    if (state == NULL || config == NULL || config->width == 0 ||
        config->height == 0) {
        return ORBIS_GRAPHICS_INVALID_ARGUMENT;
    }
    memset(state, 0, sizeof(*state));
    state->piglet_module = -1;
    if (loader_result != NULL) *loader_result = 0;
    if (egl_error != NULL) *egl_error = EGL_SUCCESS;

    sandbox = sceKernelGetFsSandboxRandomWord();
    if (sandbox == NULL ||
        snprintf(module_path, sizeof(module_path),
                 "/%s/common/lib/libScePigletv2VSH.sprx", sandbox) >=
            (int)sizeof(module_path)) {
        return ORBIS_GRAPHICS_MODULE_PATH_ERROR;
    }

    state->piglet_module = (int32_t)sceKernelLoadStartModule(
        module_path, 0, NULL, 0, NULL, &start_result);
    if (loader_result != NULL) *loader_result = start_result;
    if (state->piglet_module < 0) return ORBIS_GRAPHICS_MODULE_LOAD_ERROR;

    memset(&piglet_config, 0, sizeof(piglet_config));
    piglet_config.size = sizeof(piglet_config);
    piglet_config.flags = ORBIS_PGL_FLAGS_USE_COMPOSITE_EXT |
                          ORBIS_PGL_FLAGS_USE_FLEXIBLE_MEMORY;
    piglet_config.processOrder = 1;
    piglet_config.systemSharedMemorySize = config->system_shared_memory_size;
    piglet_config.videoSharedMemorySize = config->video_shared_memory_size;
    piglet_config.maxMappedFlexibleMemory =
        config->max_mapped_flexible_memory;
    piglet_config.drawCommandBufferSize = 1u * 1024u * 1024u;
    piglet_config.lcueResourceBufferSize = 1u * 1024u * 1024u;
    if (!scePigletSetConfigurationVSH(&piglet_config)) {
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_PIGLET_CONFIG_ERROR;
    }

    EGLDisplay display = eglGetDisplay(EGL_DEFAULT_DISPLAY);
    state->display = display;
    if (display == EGL_NO_DISPLAY) {
        if (egl_error != NULL) *egl_error = eglGetError();
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_EGL_DISPLAY_ERROR;
    }
    if (!eglInitialize(display, &major, &minor)) {
        if (egl_error != NULL) *egl_error = eglGetError();
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_EGL_INIT_ERROR;
    }
    if (!eglBindAPI(EGL_OPENGL_ES_API)) {
        if (egl_error != NULL) *egl_error = eglGetError();
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_EGL_API_ERROR;
    }
    if (!eglChooseConfig(display, config_attributes, &egl_config, 1,
                         &config_count) || config_count < 1) {
        if (egl_error != NULL) *egl_error = eglGetError();
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_EGL_CONFIG_ERROR;
    }

    window.uID = 0;
    window.uWidth = config->width;
    window.uHeight = config->height;
    window.uPadding = 0;
    EGLSurface surface = eglCreateWindowSurface(
        display, egl_config, &window, surface_attributes);
    state->surface = surface;
    if (surface == EGL_NO_SURFACE) {
        if (egl_error != NULL) *egl_error = eglGetError();
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_EGL_SURFACE_ERROR;
    }

    EGLContext context = eglCreateContext(display, egl_config,
                                           EGL_NO_CONTEXT,
                                           context_attributes);
    state->context = context;
    if (context == EGL_NO_CONTEXT) {
        if (egl_error != NULL) *egl_error = eglGetError();
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_EGL_CONTEXT_ERROR;
    }
    if (!eglMakeCurrent(display, surface, surface, context)) {
        if (egl_error != NULL) *egl_error = eglGetError();
        (void)cleanup_partial(state, egl_error);
        return ORBIS_GRAPHICS_EGL_CURRENT_ERROR;
    }

    state->width = config->width;
    state->height = config->height;
    state->initialized = 1;
    return ORBIS_GRAPHICS_OK;
}

int orbis_graphics_swap_buffers(OrbisGraphicsContext *state,
                               int32_t *egl_error) {
    if (state == NULL || !state->initialized) {
        return ORBIS_GRAPHICS_INVALID_ARGUMENT;
    }
    if (!eglSwapBuffers(as_display(state->display), as_surface(state->surface))) {
        if (egl_error != NULL) *egl_error = eglGetError();
        return ORBIS_GRAPHICS_EGL_CURRENT_ERROR;
    }
    return ORBIS_GRAPHICS_OK;
}

void (*orbis_graphics_get_proc_address(const char *name))(void) {
    if (name == NULL) return NULL;
    return eglGetProcAddress(name);
}

const char *orbis_graphics_gl_string(uint32_t name) {
    return (const char *)glGetString((GLenum)name);
}

int orbis_graphics_shutdown(OrbisGraphicsContext *state,
                            int32_t *egl_error) {
    if (state == NULL) return ORBIS_GRAPHICS_INVALID_ARGUMENT;
    if (egl_error != NULL) *egl_error = EGL_SUCCESS;
    (void)cleanup_partial(state, egl_error);
    /* Keep Piglet loaded for process lifetime. Unloading a graphics system
     * module while SDK-owned driver state may still exist is avoided here.
     */
    return ORBIS_GRAPHICS_OK;
}
