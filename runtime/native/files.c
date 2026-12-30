#define _GNU_SOURCE
#include <errno.h>
#include <node_api.h>
#include <sys/file.h>
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <string.h>
#include <sys/syscall.h>
#include <unistd.h>

// Match @deepseek-ai/node-addon-system/flock. The caller owns the descriptor.
static napi_value try_lock(napi_env env, napi_callback_info info) {
    size_t count = 2;
    napi_value args[2], receiver, result, error;
    int32_t fd;
    if (napi_get_cb_info(env, info, &count, args, NULL, NULL) != napi_ok ||
        count != 2 || napi_get_value_int32(env, args[0], &fd) != napi_ok) {
        napi_throw_type_error(env, NULL, "expected fd and callback");
        return NULL;
    }
    int rc;
    do {
        rc = flock(fd, LOCK_EX | LOCK_NB);
    } while (rc < 0 && errno == EINTR);
    int code = rc < 0 ? errno : 0;
    if (napi_create_int32(env, code, &error) != napi_ok ||
        napi_get_undefined(env, &receiver) != napi_ok ||
        napi_call_function(env, receiver, args[1], 1, &error, &result) != napi_ok) {
        return NULL;
    }
    return result;
}

static int path_arg(napi_env env, napi_value value, char *path) {
    size_t len, written;
    return napi_get_value_string_utf8(env, value, NULL, 0, &len) == napi_ok &&
        len < PATH_MAX &&
        napi_get_value_string_utf8(env, value, path, PATH_MAX, &written) == napi_ok &&
        written == len && !memchr(path, 0, len);
}

// Android denies hard links in app storage. A same-filesystem exclusive rename
// publishes the fsynced stage atomically without clobbering an existing session.
static napi_value publish(napi_env env, napi_callback_info info) {
    size_t count = 2;
    napi_value args[2], result;
    char source[PATH_MAX], target[PATH_MAX];
    if (napi_get_cb_info(env, info, &count, args, NULL, NULL) != napi_ok ||
        count != 2 || !path_arg(env, args[0], source) || !path_arg(env, args[1], target)) {
        napi_throw_type_error(env, NULL, "expected two valid paths");
        return NULL;
    }
    // Bionic exposes the libc wrapper only from API 30.
    long rc = syscall(__NR_renameat2, AT_FDCWD, source, AT_FDCWD, target, RENAME_NOREPLACE);
    int code = rc < 0 ? errno : 0;
    return napi_create_int32(env, code, &result) == napi_ok ? result : NULL;
}

NAPI_MODULE_INIT() {
    napi_property_descriptor methods[] = {
        { .utf8name = "tryLock", .method = try_lock },
        { .utf8name = "publish", .method = publish },
    };
    return napi_define_properties(env, exports, 2, methods) == napi_ok ? exports : NULL;
}
