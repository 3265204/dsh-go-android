package dsh.app.phone.background

/**
 * A released display owns its activities: it must not move a background app to the visible
 * screen, and an automatic teardown must be able to finish with tasks still on the display.
 * This is the Android counterpart of MaaFramework's DESTROY_CONTENT_ON_REMOVAL display flag.
 */
internal enum class BackgroundDisplayPurpose {
    TASK, INPUT_PROBE, TARGET_SELF_CHECK;

    fun flags(resolve: (String) -> Int): Int {
        val flags = listOf("PUBLIC", "OWN_CONTENT_ONLY", "SUPPORTS_TOUCH", "TRUSTED", "OWN_FOCUS",
            "STEAL_TOP_FOCUS_DISABLED", "DESTROY_CONTENT_ON_REMOVAL").fold(0) { bits, name -> bits or resolve(name) }
        return if (this == INPUT_PROBE) flags or resolve("PRESENTATION") else flags
    }
}
