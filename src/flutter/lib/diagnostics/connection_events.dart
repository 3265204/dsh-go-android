// Technical descriptions for the exported report only. Never echo a native error message.
const _connectionReasons = {
  'connected': 'Channel established.',
  'serviceUnavailable': 'Provider is not running.',
  'providerChanged': 'Selected provider no longer matches the live provider.',
  'permissionDenied': 'Provider permission is missing or revoked.',
  'permissionRequired': 'Waiting for user authorization.',
  'bindTimeout': 'UserService did not bind within 15 seconds.',
  'unbindTimeout': 'Previous UserService cleanup timed out.',
  'bindingBusy': 'A previous channel is binding or being released.',
  'unbindFailed': 'UserService cleanup failed.',
  'unbindDispatchFailed': 'UserService cleanup could not be scheduled.',
  'bindFailed': 'UserService binding failed.',
  'bindDispatchFailed': 'UserService binding could not be scheduled.',
  'mainThread': 'A blocking bind was rejected on the main thread.',
  'noBinder': 'UserService returned an empty Binder.',
  'binderDied': 'The Binder died during a request.',
  'serverChanged': 'The Shizuku API server went away or was replaced.',
  'serviceDisconnected': 'Android disconnected the bound UserService.',
  'probeFailed': 'The service probe failed.',
  'probeRejected': 'The service rejected the probe.',
  'serviceRejected': 'The provider rejected the request.',
  'muxFailed': 'Transport negotiation failed.',
  'noResponse': 'The service did not reply.',
  'protocolMismatch': 'The service revision does not match this app.',
  'cancelled': 'The connection request was cancelled.',
  'interrupted': 'The connection worker was interrupted.',
  'unavailable': 'No usable channel was available.',
  'exchangeFailed': 'A Binder exchange failed; its result is unknown.',
  'identityChanged': 'The reply did not match this connection.',
  'transactionTooLarge': 'The Binder transaction exceeded its size limit.',
  'modeChanged': 'A different connection mode was selected.',
  'disabled': 'Background mode was turned off.',
  'screenOff': 'The app closed the channel on screen off.',
  'keepDisabled': 'Keep connected is off.',
  'notForeground': 'Recovery deferred until the app is in the foreground.',
  'inactive': 'Phone control is unavailable or the device is locked.',
  'locked': 'The phone is locked or the screen is off.',
  'taskBound': 'The previous task still owns this channel.',
  'restoreBusy': 'Another connection or cleanup is in progress.',
  'connectFailed': 'The channel could not be restored.',
  'notPaired': 'ADB is not paired.',
  'networkUnavailable': 'The required network is unavailable.',
  'rootTimeout': 'The Root connection timed out.',
  'rootCancelled': 'The Root connection was cancelled.',
  'rootIdentityMismatch': 'Root service identity or revision did not match.',
  'rootStartFailed': 'The Root service failed to start.',
  'rootDisconnected': 'The Root service disconnected.',
  'displayCreated': 'The app received a valid virtual display ID.',
  'displayUnsupported': 'Android could not create the requested display.',
  'releasePending': 'The previous display is still being released.',
  'releaseUnconfirmed': 'The service did not confirm display release.',
  'scopeBusy': 'The display resource is currently busy.',
  'scopeCapacity': 'The service has no free display slots.',
  'scopeModeMismatch': 'The display ownership protocol does not match.',
  'notLaunchable': 'The requested application cannot be launched.',
  'deadlineReached': 'The display request exceeded its deadline.',
  'displayOpenFailed': 'The display could not be opened.',
  'deviceUnavailable': 'The device channel is unavailable.',
  'treeUnavailable': 'The display UI tree is unavailable.',
  'targetUnavailable': 'The requested display target is unavailable.',
  'checkFailed': 'The connection check failed.',
  'selfCheckCleanup': 'The app discarded a channel after an unconfirmed self-check release.',
};

String diagnosticConnectionReason(Object? code) => _connectionReasons[code] ?? 'Unrecognized connection event.';

/// Native records can survive updates. Recheck the vocabulary and drop any extra fields.
List<Map<String, Object?>> diagnosticConnectionEvents(Object? raw) {
  if (raw is! List) return const [];
  const modes = {'shizuku', 'sui', 'adb', 'root', 'off'};
  const phases = {'connect', 'disconnect', 'recover', 'display'};
  const outcomes = {'ok', 'failed', 'skipped', 'closed'};
  final events = <Map<String, Object?>>[];
  for (final row in raw.skip(raw.length > 40 ? raw.length - 40 : 0)) {
    if (row is! Map) continue;
    final at = row['at'];
    if (at is! int || at < 0 || at > 253402300799999) continue;
    if (!modes.contains(row['mode']) || !phases.contains(row['phase'])) continue;
    if (!outcomes.contains(row['outcome']) || !_connectionReasons.containsKey(row['reason'])) continue;
    events.add({
      'at': at,
      'mode': row['mode'],
      'phase': row['phase'],
      'reason': row['reason'],
      'outcome': row['outcome'],
    });
  }
  return events;
}
