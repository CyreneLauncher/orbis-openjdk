#include <errno.h>
#include <orbis/libkernel.h>
#include <jni.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/stat.h>

static const char *JAVA_HOME = "/data/orbisboid/java/runtime/jdk25";
static const char *WORK_DIR = "/data/orbisboid/java/lwjgl-version";
static const char *TMP_DIR = "/data/orbisboid/java/tmp";
static const char *RUNNER_LOG = "/data/orbisboid/logs/pz-lwjgl-version-runner.log";
static FILE *log_file;

typedef int (*set_debug_log_fn)(const char *);
typedef int (*configure_runtime_fn)(const char *, const char *, const char *);
typedef int (*run_initializers_fn)(void);
typedef jint (*create_vm_fn)(JavaVM **, void **, void *);

static void log_line(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt); vprintf(fmt, ap); va_end(ap);
    if (log_file) {
        va_start(ap, fmt); vfprintf(log_file, fmt, ap); va_end(ap);
        fflush(log_file);
    }
}

static int lookup(int32_t module, const char *name, void **address) {
    *address = NULL;
    int32_t rc = sceKernelDlsym(module, name, address);
    log_line("dlsym %s rc=%d address=%p\n", name, rc, *address);
    return rc == 0 && *address != NULL ? 0 : -1;
}

static int invoke_probe(JNIEnv *env) {
    log_line("JVM startup result: SUCCESS\n");
    log_line("Initializing class: org.lwjgl.Version\n");
    jclass cls = (*env)->FindClass(env, "PzLwjglVersionDiagnostic");
    if (!cls || (*env)->ExceptionCheck(env)) goto java_error;
    jmethodID main_method = (*env)->GetStaticMethodID(
        env, cls, "main", "([Ljava/lang/String;)V");
    if (!main_method || (*env)->ExceptionCheck(env)) goto java_error;
    (*env)->CallStaticVoidMethod(env, cls, main_method, NULL);
    if ((*env)->ExceptionCheck(env)) goto java_error;
    log_line("Diagnostic Java main returned\n");
    return 0;

java_error:
    log_line("JNI exception while locating/running diagnostic Java main\n");
    (*env)->ExceptionDescribe(env);
    (*env)->ExceptionClear(env);
    return -1;
}

int main(void) {
    int diagnostic_success = 0;
    setvbuf(stdout, NULL, _IONBF, 0);
    mkdir("/data/orbisboid/logs", 0777);
    log_file = fopen(RUNNER_LOG, "w");
    if (!log_file) printf("runner log open failed: errno=%d\n", errno);
    log_line("LWJGL Version diagnostic runner start\n");

    int32_t start_result = 0;
    int32_t module = (int32_t)sceKernelLoadStartModule(
        "/data/orbisboid/java/runtime/jdk25/lib/server/libjvm.prx",
        0, NULL, 0, NULL, &start_result);
    log_line("JVM PRX load module=%d start_result=%d\n", module, start_result);
    if (module < 0) goto hold;

    void *address = NULL;
    if (lookup(module, "orbis_set_debug_log", &address) < 0) goto hold;
    int rc = ((set_debug_log_fn)address)(RUNNER_LOG);
    log_line("orbis_set_debug_log rc=%d\n", rc);
    if (rc < 0) goto hold;

    address = NULL;
    if (lookup(module, "orbis_configure_runtime_v2", &address) < 0) goto hold;
    rc = ((configure_runtime_fn)address)(JAVA_HOME, WORK_DIR, TMP_DIR);
    log_line("orbis_configure_runtime_v2 rc=%d\n", rc);
    if (rc < 0) goto hold;

    address = NULL;
    if (lookup(module, "orbis_run_initializers", &address) < 0) goto hold;
    rc = ((run_initializers_fn)address)();
    log_line("orbis_run_initializers rc=%d\n", rc);
    if (rc < 0) goto hold;

    address = NULL;
    if (lookup(module, "JNI_CreateJavaVM", &address) < 0) goto hold;
    JavaVMOption options[3] = {
        { .optionString = "-Djava.class.path=/app0/java/lwjgl-version/pz-lwjgl-version-diagnostic.jar:/data/orbisboid/projectzomboid/projectzomboid.jar", .extraInfo = NULL },
        { .optionString = "-Duser.dir=/data/orbisboid/java/lwjgl-version", .extraInfo = NULL },
        { .optionString = "-Djava.io.tmpdir=/data/orbisboid/java/tmp", .extraInfo = NULL }
    };
    JavaVMInitArgs args = {
        .version = JNI_VERSION_24,
        .nOptions = 3,
        .options = options,
        .ignoreUnrecognized = JNI_FALSE
    };
    JavaVM *vm = NULL;
    JNIEnv *env = NULL;
    rc = ((create_vm_fn)address)(&vm, (void **)&env, &args);
    log_line("JNI_CreateJavaVM rc=%d vm=%p env=%p\n", rc, vm, env);
    if (rc == JNI_OK && vm && env) diagnostic_success = invoke_probe(env) == 0;
    else log_line("JVM startup result: FAILURE rc=%d\n", rc);

hold:
    log_line("Diagnostic final status: %s\n", diagnostic_success ? "PASS" : "FAIL");
    log_line("Runner remains alive; close manually from PS4 interface\n");
    if (log_file) fflush(log_file);
    for (;;) sceKernelSleep(1);
}
