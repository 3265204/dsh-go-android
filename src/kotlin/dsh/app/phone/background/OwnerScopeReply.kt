package dsh.app.phone.background

/** Shared exact envelope predicates; an absent/contradictory first ACK never discharges a pin. */
internal object OwnerScopeReply {
    fun matches(expected: String, version: Any?, owner: Any?): Boolean = version is Int && version == 1 && owner == expected
    fun first(expected: String, version: Any?, owner: Any?, accepted: Any?, ok: Any?): Boolean? {
        if (!matches(expected, version, owner) || accepted !is Boolean || ok !is Boolean) return null
        if (!accepted && ok) return null
        return accepted
    }

    fun released(expected: String, displayObserved: Boolean, keys: Set<String>, read: (String) -> Any?): Boolean {
        if (!matches(expected, read(Proto.OWNER_SCOPE_VERSION), read(Proto.OWNER)) ||
            Proto.SCOPE_ACCEPTED in keys || Proto.ERROR in keys ||
            read(Proto.OK) != true || read(Proto.RELEASE_RECEIPT) != 1) return false
        return if ("neverCreated" in keys) {
            !displayObserved && read("neverCreated") == true && "released" !in keys && Proto.TASK_SCOPE_EMPTY !in keys
        } else read("released") == true && read(Proto.TASK_SCOPE_EMPTY) == true
    }
}
