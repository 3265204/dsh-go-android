// Appended to node-addon-system/flock so file and session plugins share one binding.
export function publishExclusive(source, target) {
    const errno = loadBinding().publish(source, target);
    if (errno) {
        const code = getSystemErrorName(-errno);
        throw Object.assign(new Error(code + ': exclusive publish failed'), {
            code, errno, syscall: 'renameat2',
        });
    }
}

// Attachment aliases retain the original object. Sync a private sibling before publication.
export async function publishAlias(source, target) {
    const { randomUUID } = await import('node:crypto');
    const { copyFile, constants, open, rm } = await import('node:fs/promises');
    const temporary = target + '.' + randomUUID() + '.tmp';
    await copyFile(source, temporary, constants.COPYFILE_EXCL);
    try {
        const handle = await open(temporary, 'r');
        try {
            await handle.sync();
        } finally {
            await handle.close();
        }
        publishExclusive(temporary, target);
    } finally {
        await rm(temporary, { force: true });
    }
}
