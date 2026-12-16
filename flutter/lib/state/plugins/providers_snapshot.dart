import 'package:dsh_client/dsh_client.dart';

import '../../l10n/l10n.dart';

/// A custom provider (自定义渠道) as the app shows it: one `llm-pi-ai` route
/// of the **active** engine. The engine's settings are the source of truth;
/// this is a read-back, rebuilt on every change.
class CustomProvider {
  const CustomProvider({
    required this.id,
    required this.displayName,
    this.api,
    this.baseUrl = '',
    this.models = const [],
    this.headers = const {},
    this.apiKeyEnv,
    this.editable = true,
    this.removable = true,
    this.defaults = const ModelDefaults(),
  });

  factory CustomProvider.fromProfile(ProviderProfile profile, {bool removable = true}) => CustomProvider(
    id: profile.route,
    displayName: profile.label,
    api: profile.protocol,
    baseUrl: profile.baseUrl ?? '',
    models: profile.models,
    headers: profile.headers,
    apiKeyEnv: profile.apiKeyEnv,
    editable: profile.handDeclared,
    removable: removable,
    defaults: ModelDefaults.of(profile),
  );

  /// Route id: `custom-<slug>` for the ones this app creates; any id for a
  /// route declared elsewhere (the web Models page, a settings file).
  final String id;
  final String displayName;
  final ProviderApi? api;
  final String baseUrl;
  final List<ProviderModelSpec> models;

  /// Extra request headers read back from the engine.
  final Map<String, String> headers;

  /// Credential reference the key lives under; null for a keyless route.
  final String? apiKeyEnv;

  /// Endpoint, protocol and models are all declared in the profile, so the
  /// form can edit it. A catalog route narrowed in the web page is not.
  final bool editable;

  /// In the user layer only (a home patch would bring it back).
  final bool removable;

  /// What the engine assumes for a model that leaves a field empty.
  final ModelDefaults defaults;

  /// Where a newly typed key goes.
  String get keyRef => apiKeyEnv ?? deriveProviderKeyRef(id);

  /// `gw.example.com` from the Base URL.
  String get host => Uri.tryParse(baseUrl)?.host ?? baseUrl;
}

/// What a route assumes for a model entry that leaves a field empty: the
/// route's `defaultContextWindow` / `defaultMaxTokens` / `defaultInput`, else
/// the adapter's own (1M, 128K, text only).
class ModelDefaults {
  const ModelDefaults({
    this.contextWindow = piAiDefaultContextWindow,
    this.maxTokens = piAiDefaultMaxTokens,
    this.input = const ['text'],
  });

  factory ModelDefaults.of(ProviderProfile profile) => ModelDefaults(
    contextWindow: profile.defaultContextWindow ?? piAiDefaultContextWindow,
    maxTokens: profile.defaultMaxTokens ?? piAiDefaultMaxTokens,
    input: (profile.defaultInput?.isNotEmpty ?? false) ? profile.defaultInput! : const ['text'],
  );

  final int contextWindow;
  final int maxTokens;
  final List<String> input;
}

enum ProviderHealth {
  /// Registered, key stored.
  ready,

  /// The profile names a key the engine does not have.
  missingKey,

  /// The engine reports a configuration problem.
  misconfigured,

  /// Not registered (another adapter owns the route, or it is still loading).
  inactive,
}

/// The custom providers of the active engine, with what the engine knows
/// about each: stored key, registration, diagnostics.
class ProvidersSnapshot {
  const ProvidersSnapshot({
    required this.supported,
    this.writable = true,
    this.revision = 0,
    this.providers = const [],
    this.credentials = const {},
    this.registered,
    this.diagnostics = const {},
    this.local = true,
    this._hostLabel,
  });

  /// The engine mounts the pi-ai adapter.
  final bool supported;

  /// The engine's settings accept writes.
  final bool writable;

  /// Revision of the pi-ai section, sent back on edits.
  final int revision;
  final List<CustomProvider> providers;

  /// `credentials/describe` by reference.
  final Map<String, CredentialStatus> credentials;

  /// Registered routes; null when unknown.
  final Set<String>? registered;

  /// Configuration diagnostics by route.
  final Map<String, String> diagnostics;
  final bool local;
  final String? _hostLabel;
  String get hostLabel => _hostLabel ?? appL10n.commonThisPhone;

  CustomProvider? byId(String id) {
    for (final p in providers) {
      if (p.id == id) return p;
    }
    return null;
  }

  Set<String> get takenIds => {for (final p in providers) p.id};

  ProviderHealth healthOf(CustomProvider p) {
    if (diagnostics[p.id] != null) return ProviderHealth.misconfigured;
    final ref = p.apiKeyEnv;
    if (ref != null && credentials[ref]?.configured != true) return ProviderHealth.missingKey;
    final registered = this.registered;
    if (registered != null && !registered.contains(p.id)) return ProviderHealth.inactive;
    return ProviderHealth.ready;
  }

  bool keyStored(CustomProvider p) => p.apiKeyEnv != null && credentials[p.apiKeyEnv]?.configured == true;
}
