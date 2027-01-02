package dsh.app.files.saf

data class SafDocumentInfo(
    val id: String,
    val name: String,
    val mimeType: String,
    val directory: Boolean,
    val size: Long,
    val modifiedAtMs: Long,
    val readable: Boolean,
    val regularOrDirectory: Boolean,
    val writable: Boolean,
    val canDelete: Boolean,
    val canRename: Boolean,
    val canMove: Boolean,
    val canCopy: Boolean,
    val canCreate: Boolean,
) {
    companion object {
        // Standard metadata follows links. Cross-package import must skip them.
        const val IMPORT_COLUMN = "dsh_importable_v1"
        const val IMPORT_CAPABILITY = "dsh.home_import_v1"
    }
}
