package dsh.app.files

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class GuestFilesTest {
    @get:Rule val tmp = TemporaryFolder()

    @Test fun importedImagesResolveInsideTheCurrentHome() {
        val root = tmp.newFolder("rootfs")
        val path = "/root/workspace/中文 图片.png"
        val image = root.resolve(path.drop(1)).apply {
            parentFile!!.mkdirs()
            writeText("image")
        }
        for (prefix in listOf("", root.absolutePath, "/data/user/10/dsh.go.android/files/runtime/rootfs",
            "/data/data/dsh.go.android/files/runtime/rootfs")) {
            assertEquals(image, GuestFiles.resolve(root, prefix + path, "/sdcard"))
        }
    }

    @Test fun unrelatedPackagesAndPathsOutsideTheOldHomeAreNotRemapped() {
        val root = tmp.newFolder("rootfs")
        root.resolve("root").mkdir()
        root.resolve("root/file").writeText("local")
        root.resolve("other").writeText("outside")
        val old = "/data/user/0/dsh.go.android/files/runtime/rootfs"
        for (path in listOf(
            "$old/other",
            "$old/root/../other",
            "/data/user/0/dsh.go.android.test/files/runtime/rootfs/root/file",
            "/data/user/0/example.app/files/runtime/rootfs/root/file",
        )) assertNull(GuestFiles.resolve(root, path, "/sdcard"))
    }
}
