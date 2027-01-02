// The installed ELF is the entry point for aliases that need extra arguments.
// DSH removes DSH_* variables from subprocesses, and argv[0] can be just "pnpm".
#include <elf.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/auxv.h>
#include <unistd.h>

int main(int argc, char **argv) {
    const char *alias = (const char *)getauxval(AT_EXECFN);
    if (!alias || !argc) return 126;
    const char *name = strrchr(alias, '/');
    if (!name) return 126;
    name++;

    // Resolve the interpreter next to this executable in nativeLibraryDir.
    char installed[PATH_MAX];
    if (!realpath(alias, installed)) return 126;
    char *leaf = strrchr(installed, '/');
    if (!leaf || strcmp(leaf + 1, "libdshcmd.so")) return 126;
    *leaf = 0;
    char program[PATH_MAX];
    char entry[PATH_MAX];
    char **args = calloc((size_t)argc + 3, sizeof(*args));
    if (!args) return 126;
    int n = 0;
    args[n++] = program;
    const char *interpreter;
    if (!strcmp(name, "pip") || !strcmp(name, "pip3")) {
        interpreter = "libdshpython.so";
        args[n++] = "-m";
        args[n++] = "pip";
    } else {
        interpreter = "libdshnode.so";
        const char *script;
        args[n++] = entry;
        if (!strcmp(name, "pnpm")) {
            script = "pnpm.mjs";
            args[n++] = "--config.package-import-method=copy";
        } else if (!strcmp(name, "dsoffice")) {
            script = "office.js";
            if (setenv("XDG_DATA_DIRS", "/system", 1)) return 126;
        } else {
            return 126;
        }
        int len = snprintf(entry, sizeof(entry), "%.*s../commands/%s", (int)(name - alias), alias, script);
        if (len < 0 || (size_t)len >= sizeof(entry)) return 126;
    }
    int len = snprintf(program, sizeof(program), "%s/%s", installed, interpreter);
    if (len < 0 || (size_t)len >= sizeof(program)) return 126;
    for (int i = 1; i < argc; i++) args[n++] = argv[i];
    execv(program, args);
    perror("Cannot start bundled interpreter");
    return 126;
}
