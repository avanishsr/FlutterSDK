class ReelsSdkConfig {
  const ReelsSdkConfig({
    required this.baseUrl,
    this.apiVersion = 'v1',
    this.connectTimeout = const Duration(seconds: 15),
    this.readTimeout = const Duration(seconds: 20),
    this.enableComments = true,
    this.enableBookmarks = false,
    this.enableFollow = false,
    this.enableDebugLogs = false,
    this.defaultPageSize = 20,
    this.apiKey,
    this.missingUserConfig = const MissingUserConfig.disabled(),
  });

  final String baseUrl;
  final String apiVersion;
  final Duration connectTimeout;
  final Duration readTimeout;
  final bool enableComments;
  final bool enableBookmarks;
  final bool enableFollow;
  final bool enableDebugLogs;
  final int defaultPageSize;
  final String? apiKey;
  final MissingUserConfig missingUserConfig;

  String buildPath(String endpoint, {bool includeApiVersion = true}) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedVersion =
        apiVersion.startsWith('/') ? apiVersion.substring(1) : apiVersion;
    final normalizedEndpoint =
        endpoint.startsWith('/') ? endpoint.substring(1) : endpoint;
    if (!includeApiVersion || normalizedVersion.isEmpty) {
      return '$normalizedBase/$normalizedEndpoint';
    }
    return '$normalizedBase/$normalizedVersion/$normalizedEndpoint';
  }
}

typedef ReelsUserContextProvider = Future<Map<String, dynamic>?> Function();

class MissingUserConfig {
  const MissingUserConfig({
    required this.enabled,
    required this.createUserEndpoint,
    required this.errorStatusCodes,
    required this.errorMessageContains,
    required this.userContextProvider,
    required this.frsUserIdCandidateKeys,
    required this.nameCandidateKeys,
    this.userName = '',
    this.image = '',
    this.email = '',
  });

  const MissingUserConfig.disabled()
      : enabled = false,
        createUserEndpoint = '/api/client/frs/create-user',
        errorStatusCodes = const [404],
        errorMessageContains = 'no user found',
        userContextProvider = null,
        frsUserIdCandidateKeys = const ['userId', '_id', 'id'],
        nameCandidateKeys = const ['name', 'fullName', 'displayName'],
        userName = '',
        image = '',
        email = '';

  final bool enabled;
  final String createUserEndpoint;
  final List<int> errorStatusCodes;
  final String errorMessageContains;
  final ReelsUserContextProvider? userContextProvider;
  final List<String> frsUserIdCandidateKeys;
  final List<String> nameCandidateKeys;
  final String userName;
  final String image;
  final String email;
}
