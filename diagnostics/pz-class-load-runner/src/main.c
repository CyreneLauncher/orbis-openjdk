#include <errno.h>
#include <orbis/libkernel.h>
#include <jni.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

static const char *JAVA_HOME = "/data/orbisboid/java/runtime/jdk25";
static const char *WORK_DIR = "/data/orbisboid/java/classload";
static const char *TMP_DIR = "/data/orbisboid/java/tmp";
static const char *RUNNER_LOG = "/data/orbisboid/logs/pz-class-load-runner.log";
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

static int symbol(int32_t module, const char *name, void **out) {
    *out = NULL;
    int32_t rc = sceKernelDlsym(module, name, out);
    log_line("dlsym %-28s rc=%d address=%p\n", name, rc, *out);
    return rc == 0 && *out != NULL ? 0 : -1;
}

static int invoke_diagnostic(JNIEnv *env) {
    jclass cls = (*env)->FindClass(env, "PzClassLoadDiagnostic");
    if (!cls || (*env)->ExceptionCheck(env)) {
        log_line("FindClass(PzClassLoadDiagnostic) failed\n");
        (*env)->ExceptionDescribe(env);
        (*env)->ExceptionClear(env);
        return -1;
    }
    jmethodID main_method = (*env)->GetStaticMethodID(
        env, cls, "main", "([Ljava/lang/String;)V");
    if (!main_method || (*env)->ExceptionCheck(env)) {
        log_line("GetStaticMethodID(PzClassLoadDiagnostic.main) failed\n");
        (*env)->ExceptionDescribe(env);
        (*env)->ExceptionClear(env);
        return -1;
    }
    (*env)->CallStaticVoidMethod(env, cls, main_method, NULL);
    if ((*env)->ExceptionCheck(env)) {
        log_line("PzClassLoadDiagnostic.main threw a Java exception\n");
        (*env)->ExceptionDescribe(env);
        (*env)->ExceptionClear(env);
        return -1;
    }
    log_line("PzClassLoadDiagnostic.main returned successfully\n");
    return 0;
}

int main(void) {
    setvbuf(stdout, NULL, _IONBF, 0);
    mkdir("/data/orbisboid/logs", 0777);
    log_file = fopen(RUNNER_LOG, "w");
    if (!log_file) printf("runner log open failed: errno=%d\n", errno);
    log_line("PZ class-load diagnostic runner start\n");

    int32_t start_result = 0;
    int32_t module = (int32_t)sceKernelLoadStartModule(
        "/data/orbisboid/java/runtime/jdk25/lib/server/libjvm.prx",
        0, NULL, 0, NULL, &start_result);
    log_line("PRX load module=%d start_result=%d\n", module, start_result);
    if (module < 0) goto hold;

    void *p = NULL;
    if (symbol(module, "orbis_set_debug_log", &p) < 0) goto hold;
    int rc = ((set_debug_log_fn)p)(RUNNER_LOG);
    log_line("orbis_set_debug_log rc=%d\n", rc);
    if (rc < 0) goto hold;

    p = NULL;
    if (symbol(module, "orbis_configure_runtime_v2", &p) < 0) goto hold;
    rc = ((configure_runtime_fn)p)(JAVA_HOME, WORK_DIR, TMP_DIR);
    log_line("orbis_configure_runtime_v2 rc=%d\n", rc);
    if (rc < 0) goto hold;

    p = NULL;
    if (symbol(module, "orbis_run_initializers", &p) < 0) goto hold;
    rc = ((run_initializers_fn)p)();
    log_line("orbis_run_initializers rc=%d\n", rc);
    if (rc < 0) goto hold;

    p = NULL;
    if (symbol(module, "JNI_CreateJavaVM", &p) < 0) goto hold;
    JavaVMOption options[3] = {
        { .optionString = "-Djava.class.path=/data/orbisboid/java/classload/pz-class-load-diagnostic.jar:/data/orbisboid/projectzomboid/projectzomboid.jar", .extraInfo = NULL },
        { .optionString = "-Duser.dir=/data/orbisboid/java/classload", .extraInfo = NULL },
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
    rc = ((create_vm_fn)p)(&vm, (void **)&env, &args);
    log_line("JNI_CreateJavaVM rc=%d vm=%p env=%p\n", rc, vm, env);
    if (rc == JNI_OK && vm && env) {
        int result = invoke_diagnostic(env);
        log_line("diagnostic result=%s\n", result == 0 ? "SUCCESS" : "FAILURE");
    }

hold:
    log_line("Runner remains alive; close manually from PS4 interface\n");
    if (log_file) fflush(log_file);
    for (;;) sceKernelSleep(1);
}
