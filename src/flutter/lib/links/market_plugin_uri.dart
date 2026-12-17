import '../share_hosted/hosted_config.dart' show shareHostOrigin;

/// The page of [name] in the official market, the package name encoded as
/// one path segment (`/p/%40dsh-go%2Fmedia`).
String marketPluginLink(String name) => '$shareHostOrigin/p/${Uri.encodeComponent(name)}';
