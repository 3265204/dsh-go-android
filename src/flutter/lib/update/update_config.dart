library;

/// This Android fork checks its own GitHub releases by default. No upstream
/// service, accelerator or beta channel is selected unless explicitly configured.
/// DSH_UPDATE_MIRROR supplies a self-hosted copy; DSH_UPDATE_FEED overrides
/// its manifest (empty disables it). DSH_UPDATE_MIRRORS is a comma-separated
/// list of GitHub accelerators. DSH_UPDATE_CHANNEL=run pins a separate feed
/// and never falls back to the standard APK. A beta build must supply both
/// DSH_BETA_CHANNEL_ORIGIN and DSH_BETA_CHANNEL_TOKEN.

/// The transition APK updates the original dsh.go.android installation.
const legacyBuild = bool.fromEnvironment('DSH_LEGACY_BUILD');

/// Latest belongs to the original Android package. Minnow has its own tag namespace.
const minnowTagPrefix = 'minnow-v';

/// GitHub repository the releases live in.
const updateRepo = 'DSH-Android-Community/dsh-android';

/// `releases/latest` of the REST API: tag, notes, assets with sizes and
/// SHA-256 digests. Unauthenticated: 60 requests per hour per IP.
final githubLatestApi = Uri.parse('https://api.github.com/repos/$updateRepo/releases/latest');

/// Published releases across both package lines, including non-Latest releases.
final githubReleasesApi = Uri.parse('https://api.github.com/repos/$updateRepo/releases?per_page=100');

/// The release list stays available even when only previews are published.
final githubReleasesPage = Uri.parse('https://github.com/$updateRepo/releases');

/// A file attached to the latest release. github.com redirects to the asset
/// CDN; not rate limited like the API and reachable through download mirrors.
Uri githubLatestAsset(String name) => Uri.parse('https://github.com/$updateRepo/releases/latest/download/$name');

/// A file attached to the release tagged [tag].
Uri githubReleaseAsset(String tag, String name) =>
    Uri.parse('https://github.com/$updateRepo/releases/download/$tag/$name');

const updateMirrorOrigin = String.fromEnvironment('DSH_BETA_CHANNEL_ORIGIN');
const updateDownloadOrigin = String.fromEnvironment('DSH_UPDATE_MIRROR');

/// Standalone preview track (`Minnow Run`, package `app.littlefish.android.run`): serves its
/// own manifest at `/run/update.json` and files under `/run/<version>/`.
const runUpdateChannel = 'run';
const runUpdateFeedPath = '/run/$updateManifestName';

/// The beta channel: `<origin>/beta/update.json` and `<origin>/beta/<version>/<file>`,
/// both behind `Authorization: Bearer <token>`. The token is compiled into beta
/// builds; it only ever goes to [origin] over HTTPS, under `/beta/` (dart:io
/// also drops it on a redirect to another origin).
class UpdateChannel {
  UpdateChannel._(this.origin, this.token);

  /// Null when [token] is empty or [origin] isn't an HTTPS origin (plain HTTP
  /// only for a loopback test server).
  static UpdateChannel? tryCreate({required String token, String origin = updateMirrorOrigin}) {
    final t = token.trim();
    final uri = Uri.tryParse(origin.trim().replaceFirst(RegExp(r'/+$'), ''));
    if (t.isEmpty || uri == null || uri.host.isEmpty || (uri.path.isNotEmpty && uri.path != '/')) return null;
    final loopback = uri.host == 'localhost' || uri.host == '127.0.0.1';
    if (uri.scheme != 'https' && !(uri.scheme == 'http' && loopback)) return null;
    return UpdateChannel._(uri.replace(path: ''), t);
  }

  final Uri origin;
  final String token;

  static const endpointId = 'beta';

  Uri get manifest => origin.replace(path: '/beta/$updateManifestName');

  /// Whether [url] is one of the channel's files, i.e. may carry the token.
  bool covers(Uri url) =>
      url.scheme == origin.scheme &&
      url.host == origin.host &&
      url.port == origin.port &&
      url.path.startsWith('/beta/') &&
      !url.path.contains('/../');

  Map<String, String> get headers => {'authorization': 'Bearer $token'};

  @override
  String toString() => 'UpdateChannel <$origin>';
}

/// A way to reach github.com release files. [prefix] null is GitHub itself;
/// otherwise a "prefix + full URL" accelerator.
/// With [releases] it is a copy of the release files instead:
/// `…/releases/download/v<version>/<file>` → `<releases><version>/<file>`.
class UpdateMirror {
  const UpdateMirror({required this.id, required this.label, this.prefix, this.releases});

  final String id;

  /// Shown under the download progress.
  final String label;
  final String? prefix;

  /// Base URL of a self-hosted copy of tagged release files, ending in `/`.
  final String? releases;

  static const github = UpdateMirror(id: 'github', label: 'GitHub');

  /// The app's own mirror at [origin] (default [updateDownloadOrigin]).
  static UpdateMirror selfHosted([String origin = updateDownloadOrigin]) {
    final base = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
    return UpdateMirror(id: 'dshgo', label: Uri.tryParse(base)?.host ?? base, releases: '$base/download/');
  }

  /// Rewrites a github.com URL to go through this mirror. URLs on other hosts
  /// (a self-hosted CDN) are not touched: the result is null. A copy of the
  /// release files only has tagged releases' files (not `releases/latest`).
  Uri? rewrite(Uri url) {
    if (url.host != 'github.com') return null;
    if (releases case final base?) {
      final segments = url.pathSegments;
      final repo = updateRepo.split('/');
      final tagged =
          segments.length == 6 &&
          segments[0] == repo[0] &&
          // A cached release can still contain the pre-rename asset URL.
          (segments[1] == repo[1] || segments[1] == 'dsh-go-android') &&
          segments[2] == 'releases' &&
          segments[3] == 'download';
      if (!tagged) return null;
      final tag = segments[4];
      final prefix = tag.startsWith(minnowTagPrefix) ? minnowTagPrefix : 'v';
      if (!tag.startsWith(prefix) || tag.length <= prefix.length) return null;
      return Uri.parse('$base${Uri.encodeComponent(tag.substring(prefix.length))}/${Uri.encodeComponent(segments[5])}');
    }
    if (prefix == null) return url;
    return Uri.parse('$prefix$url');
  }
}

const _channelDefine = String.fromEnvironment('DSH_UPDATE_CHANNEL');

/// The configuration the app ships with (see the library comment for overrides).
UpdateSources defaultUpdateSources() => buildUpdateSources(
  feed: const bool.hasEnvironment('DSH_UPDATE_FEED') ? const String.fromEnvironment('DSH_UPDATE_FEED') : null,
  accelerators: const String.fromEnvironment('DSH_UPDATE_MIRRORS'),
  appTrack: const String.fromEnvironment('DSH_APP_TRACK'),
  updateChannel: _channelDefine,
  channelToken: const String.fromEnvironment('DSH_BETA_CHANNEL_TOKEN'),
);

/// [defaultUpdateSources] from the defines' values: [mirror] is the origin of
/// a copy of the release files ('' = none); [feed] another manifest to ask
/// (null = the mirror's, '' = none); [accelerators] is a comma-separated
/// list of explicitly enabled proxies. [appTrack] or [updateChannel] 'run' pins updates
/// strictly to `<mirror>/run/update.json` (no GitHub, no mirrors, no beta
/// token); [channelToken] turns on the beta channel at [channelOrigin] ('' = off).
UpdateSources buildUpdateSources({
  bool legacy = legacyBuild,
  String mirror = updateDownloadOrigin,
  String? feed,
  String accelerators = '',
  String appTrack = '',
  String updateChannel = '',
  String channelToken = '',
  String channelOrigin = updateMirrorOrigin,
}) {
  final origin = mirror.trim().replaceFirst(RegExp(r'/+$'), '');
  if (appTrack == runUpdateChannel || updateChannel.trim().toLowerCase() == runUpdateChannel) {
    final runFeedUrl = feed ?? (origin.isEmpty ? '' : '$origin$runUpdateFeedPath');
    return UpdateSources(
      legacy: legacy,
      channel: null,
      feed: runFeedUrl.isEmpty ? null : Uri.tryParse(runFeedUrl),
      useGithubApi: false,
      mirrors: const [],
    );
  }
  final own = origin.isEmpty ? null : UpdateMirror.selfHosted(origin);
  final custom = [
    for (final (i, prefix) in accelerators.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).indexed)
      UpdateMirror(id: 'custom$i', label: Uri.tryParse(prefix)?.host ?? prefix, prefix: prefix),
  ];
  final feedUrl = feed ?? (origin.isEmpty ? '' : '$origin/$updateManifestName');
  return UpdateSources(
    legacy: legacy,
    channel: UpdateChannel.tryCreate(token: channelToken, origin: channelOrigin),
    feed: feedUrl.isEmpty ? null : Uri.tryParse(feedUrl),
    mirrors: [?own, UpdateMirror.github, ...custom],
  );
}

/// How a metadata endpoint answers.
enum EndpointKind {
  /// GitHub REST release list for Minnow, `releases/latest` for the transition APK.
  githubApi,

  /// An `update.json` manifest (release asset or self-hosted feed).
  manifest,
}

/// One place to ask "what is the latest release?".
class UpdateEndpoint {
  const UpdateEndpoint({
    required this.id,
    required this.kind,
    required this.url,
    required this.mirrorId,
    this.headers = const {},
  });

  /// Stable id, used to remember a working accelerator for equal versions.
  final String id;
  final EndpointKind kind;
  final Uri url;

  /// Mirror the endpoint goes through; downloads prefer the same one.
  final String? mirrorId;

  /// Sent with the request (the beta channel's token). Never printed.
  final Map<String, String> headers;

  bool get isAccelerator => mirrorId != null && mirrorId != UpdateMirror.github.id;

  @override
  String toString() => '$id <$url>';
}

/// The ordered list of update sources.
///
/// Metadata ties prefer the beta channel, then our feed, then GitHub, then
/// accelerators. A previously selected accelerator wins ties among accelerators.
/// Downloads use the asset URL and its configured mirrors as before.
class UpdateSources {
  const UpdateSources({
    this.legacy = legacyBuild,
    this.channel,
    this.feed,
    this.useGithubApi = true,
    this.mirrors = const [UpdateMirror.github],
  });

  final bool legacy;
  final UpdateChannel? channel;
  final Uri? feed;
  final bool useGithubApi;
  final List<UpdateMirror> mirrors;

  List<UpdateEndpoint> metadataEndpoints({String? preferred}) {
    final github = [
      if (legacy)
        for (final mirror in mirrors)
          if (mirror.rewrite(githubLatestAsset(updateManifestName)) case final url?)
            UpdateEndpoint(id: 'manifest:${mirror.id}', kind: EndpointKind.manifest, url: url, mirrorId: mirror.id),
      if (useGithubApi)
        UpdateEndpoint(
          id: 'api',
          kind: EndpointKind.githubApi,
          url: legacy ? githubLatestApi : githubReleasesApi,
          mirrorId: UpdateMirror.github.id,
        ),
      if (useGithubApi && !legacy)
        for (final mirror in mirrors)
          if (mirror.prefix case final prefix?)
            UpdateEndpoint(
              id: 'api:${mirror.id}',
              kind: EndpointKind.githubApi,
              url: Uri.parse('$prefix$githubReleasesApi'),
              mirrorId: mirror.id,
            ),
    ];
    return [
      if (channel case final channel?)
        UpdateEndpoint(
          id: UpdateChannel.endpointId,
          kind: EndpointKind.manifest,
          url: channel.manifest,
          mirrorId: null,
          headers: channel.headers,
        ),
      if (feed case final feed?) UpdateEndpoint(id: 'feed', kind: EndpointKind.manifest, url: feed, mirrorId: null),
      ...github.where((e) => !e.isAccelerator),
      ..._preferFirst(github.where((e) => e.isAccelerator).toList(), (e) => e.id == preferred),
    ];
  }

  /// Where to download [urls] from (the asset's own URL first, then any
  /// fallbacks), expanded through the mirrors with [preferredMirror] first.
  /// Non-GitHub URLs are used as they are; the beta channel's carry its token.
  List<DownloadUrl> downloadUrls(List<Uri> urls, {String? preferredMirror}) {
    final ordered = _preferFirst(mirrors, (m) => m.id == preferredMirror);
    final seen = <Uri>{};
    final out = <DownloadUrl>[];
    for (final url in urls) {
      if (url.host != 'github.com') {
        if (seen.add(url)) {
          final channel = this.channel;
          final headers = channel != null && channel.covers(url) ? channel.headers : const <String, String>{};
          out.add(DownloadUrl(url, mirrorId: null, label: url.host, headers: headers));
        }
        continue;
      }
      for (final mirror in ordered) {
        final rewritten = mirror.rewrite(url);
        if (rewritten != null && seen.add(rewritten)) {
          out.add(DownloadUrl(rewritten, mirrorId: mirror.id, label: mirror.label));
        }
      }
    }
    return out;
  }

  static List<T> _preferFirst<T>(List<T> list, bool Function(T) test) {
    final i = list.indexWhere(test);
    if (i <= 0) return List.of(list);
    return [list[i], ...list.sublist(0, i), ...list.sublist(i + 1)];
  }
}

/// One candidate URL for a file download.
class DownloadUrl {
  const DownloadUrl(this.url, {required this.mirrorId, required this.label, this.headers = const {}});

  final Uri url;
  final String? mirrorId;
  final String label;

  /// Sent with every request for it (the beta channel's token). Never printed.
  final Map<String, String> headers;

  @override
  String toString() => url.toString();
}

/// Release asset names (docs/release.md).
const updateManifestName = 'update.json';
const checksumsName = 'SHA256SUMS';
