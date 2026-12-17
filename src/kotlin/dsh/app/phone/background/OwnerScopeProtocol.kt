package dsh.app.phone.background

import android.os.Bundle

/** The three real resource callers share the envelope, not their action/release decoders. */
internal object OwnerScopeProtocol {
    fun request(source: Bundle): Bundle = Bundle(source).apply { putInt(Proto.OWNER_SCOPE_VERSION, 1) }

    fun response(owner: String, source: Bundle): Bundle {
        check(matches(owner, source)) { Reasons.of("scopeIdentityUnavailable") }
        return Bundle(source).apply { remove(Proto.OWNER_SCOPE_VERSION); remove(Proto.SCOPE_ACCEPTED) }
    }

    fun first(io: BackgroundDisplayIo<PrivilegedChannel>, peer: PrivilegedChannel, request: Bundle,
              onScopedReply: (Bundle) -> Unit = {},
              admit: ((() -> Unit) -> Boolean) = { action -> action(); true }): Bundle {
        fun accepted(reply: Bundle): Boolean? {
            val result = OwnerScopeReply.first(io.owner, reply.get(Proto.OWNER_SCOPE_VERSION),
                reply.get(Proto.OWNER), reply.get(Proto.SCOPE_ACCEPTED), reply.get(Proto.OK))
            if (result == false && (reply.get(Proto.DISPLAY_ID) as? Int)?.let { it > 0 } == true) return null
            return result
        }
        val raw = io.startResource(peer, { beforeSend ->
            peer.execute(OwnerScopeProtocol.request(request)) { check(admit(beforeSend)) { Reasons.of("deviceUnavailable") } }
        }, ::accepted)
        if (matches(io.owner, raw)) onScopedReply(raw)
        if (accepted(raw) == null) io.seal()
        check(accepted(raw) != null) { Reasons.of("scopeIdentityUnavailable") }
        return response(io.owner, raw)
    }

    fun execute(peer: PrivilegedChannel, owner: String, source: Bundle, beforeSend: () -> Unit = {}): Bundle =
        response(owner, peer.execute(request(source), beforeSend))

    /** Only this owner's strict reply or proof the original peer is gone discharges the pin. */
    fun release(peer: PrivilegedChannel, owner: String, displayObserved: Boolean): Boolean {
        if (peer.resourcesGone) return true
        val acknowledged = try {
            val reply = peer.releaseOwnedDisplay(owner)
            OwnerScopeReply.released(owner, displayObserved, reply.keySet(), reply::get)
        } catch (_: Exception) { false }
        // The Binder can die after the preflight or while the release is in flight.
        return acknowledged || peer.resourcesGone
    }

    private fun matches(owner: String, source: Bundle): Boolean = OwnerScopeReply.matches(owner, source.get(Proto.OWNER_SCOPE_VERSION), source.get(Proto.OWNER))
}
