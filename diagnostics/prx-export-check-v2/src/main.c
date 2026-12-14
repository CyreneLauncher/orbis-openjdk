#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdarg.h>
#include <sys/stat.h>
#include <orbis/libkernel.h>

static const char *const k_prx_path =
    "/data/orbisboid/java/runtime/jdk25/lib/server/libjvm.prx";
static const char *const k_log_path =
    "/data/orbisboid/logs/prx-export-check-v2.log";
static FILE *g_log;

static void log_line(const char *format, ...)
{
    va_list args;
    va_start(args, format);
    vprintf(format, args);
    va_end(args);
    if (g_log != NULL) {
        va_start(args, format);
        vfprintf(g_log, format, args);
        va_end(args);
        fflush(g_log);
    }
}

static void keep_alive(void)
{
    log_line("Diagnostic complete. Process remains alive. Close this application manually from the PS4 interface.\n");
    fflush(stdout);
    if (g_log != NULL) fflush(g_log);
    for (;;) {
        /* Verified OpenOrbis API; avoids a busy loop and normal main return. */
        sceKernelSleep(1);
    }
}

static void open_log(void)
{
    if (mkdir("/data/orbisboid/logs", 0777) < 0 && errno != EEXIST)
        printf("log directory creation failed: errno=%d\n", errno);
    g_log = fopen(k_log_path, "w");
    if (g_log == NULL)
        printf("log file open failed: path=%s errno=%d\n", k_log_path, errno);
}

static void check_symbol(int32_t module, const char *name)
{
    void *address = NULL;
    int32_t result = sceKernelDlsym(module, name, &address);
    if (result == 0 && address != NULL)
        log_line("%s: FOUND address=%p result=%d\n", name, address, result);
    else
        log_line("%s: NOT FOUND address=%p result=%d\n", name, address, result);
}

int main(void)
{
    setvbuf(stdout, NULL, _IONBF, 0);
    open_log();
    log_line("PRX export diagnostic v2 start\n");
    log_line("Target PRX: %s\n", k_prx_path);
    log_line("Expected runtime: Java 25.0.4\n");

    int32_t start_result = 0;
    uint32_t raw_handle = sceKernelLoadStartModule(
        k_prx_path, 0, NULL, 0, NULL, &start_result);
    int32_t module = (int32_t)raw_handle;
    log_line("PRX load: %s\n", module < 0 ? "FAILURE" : "SUCCESS");
    log_line("Module handle: %d (raw=0x%08x)\n", module, raw_handle);
    log_line("Module start result: %d (0x%08x)\n", start_result,
             (uint32_t)start_result);

    if (module >= 0) {
        log_line("Symbol lookup phase: no resolved function will be called\n");
        check_symbol(module, "orbis_set_debug_log");
        check_symbol(module, "orbis_configure_runtime_v2");
        check_symbol(module, "orbis_run_initializers");
        check_symbol(module, "JNI_CreateJavaVM");
    } else {
        log_line("Symbol lookup skipped because PRX load failed\n");
    }
    keep_alive();
}
