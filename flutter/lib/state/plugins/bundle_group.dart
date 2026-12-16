import 'package:dsh_client/dsh_client.dart' show PluginBundle;

/// How a bundle shows up on 「已安装」.
enum BundleGroup {
  /// Third-party bundles the profile depends on (and selected names with a
  /// problem).
  installed,

  /// Official optional bundles shipped with DSH: switch only.
  official,

  /// Official on-demand entries not installed yet.
  onDemand,

  /// Installation-provided infrastructure (dsh-base, web-app, ...): hidden.
  hidden,
}

BundleGroup bundleGroup(PluginBundle bundle) {
  if (bundle.installed) {
    return bundle.official ? BundleGroup.official : BundleGroup.installed;
  }
  if (bundle.optional) return BundleGroup.official;
  if (bundle.isOnDemand) return BundleGroup.onDemand;
  // Selected but broken names (`not-bundle`, unreadable files) stay visible.
  if (bundle.error != null && bundle.enabled && !bundle.official) {
    return BundleGroup.installed;
  }
  return BundleGroup.hidden;
}
