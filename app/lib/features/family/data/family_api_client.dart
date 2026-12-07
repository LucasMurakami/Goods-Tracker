import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

const String defaultFamilyApiBaseUrl = String.fromEnvironment(
  'FAMILY_API_BASE_URL',
  defaultValue: 'https://despensa-api.pinckmax.com.br',
);

class FamilyApiException implements Exception {
  final int statusCode;
  final String? errorCode;
  final String message;

  const FamilyApiException({
    required this.statusCode,
    this.errorCode,
    required this.message,
  });

  bool get isRetryable => statusCode == 429 || statusCode >= 500;
  bool get isFamilyFull => statusCode == 409 || errorCode == 'family_full';
  bool get isInviteExpired => statusCode == 410 || errorCode == 'invite_expired';
  bool get isInvalidInvite => statusCode == 404 || errorCode == 'invalid_invite';

  @override
  String toString() =>
      'FamilyApiException(statusCode: $statusCode, errorCode: $errorCode, message: $message)';
}

class CreateFamilyResponse {
  final String familyId;
  final String familyName;
  final String memberId;
  final String displayName;
  final String sessionToken;
  final String inviteCode;
  final int inviteExpiresAt;

  const CreateFamilyResponse({
    required this.familyId,
    required this.familyName,
    required this.memberId,
    required this.displayName,
    required this.sessionToken,
    required this.inviteCode,
    required this.inviteExpiresAt,
  });

  factory CreateFamilyResponse.fromJson(Map<String, dynamic> json) {
    return CreateFamilyResponse(
      familyId: json['familyId'] as String,
      familyName: json['familyName'] as String,
      memberId: json['memberId'] as String,
      displayName: json['displayName'] as String,
      sessionToken: json['sessionToken'] as String,
      inviteCode: json['inviteCode'] as String,
      inviteExpiresAt: (json['inviteExpiresAt'] as num).toInt(),
    );
  }
}

class JoinFamilyResponse {
  final String familyId;
  final String familyName;
  final String memberId;
  final String displayName;
  final String sessionToken;

  const JoinFamilyResponse({
    required this.familyId,
    required this.familyName,
    required this.memberId,
    required this.displayName,
    required this.sessionToken,
  });

  factory JoinFamilyResponse.fromJson(Map<String, dynamic> json) {
    return JoinFamilyResponse(
      familyId: json['familyId'] as String,
      familyName: json['familyName'] as String,
      memberId: json['memberId'] as String,
      displayName: json['displayName'] as String,
      sessionToken: json['sessionToken'] as String,
    );
  }
}

class RotateInviteResponse {
  final String inviteCode;
  final int inviteExpiresAt;

  const RotateInviteResponse({
    required this.inviteCode,
    required this.inviteExpiresAt,
  });

  factory RotateInviteResponse.fromJson(Map<String, dynamic> json) {
    return RotateInviteResponse(
      inviteCode: json['inviteCode'] as String,
      inviteExpiresAt: (json['inviteExpiresAt'] as num).toInt(),
    );
  }
}

class LeaveFamilyResponse {
  final String familyId;
  final String memberId;
  final int remainingMembersCount;

  const LeaveFamilyResponse({
    required this.familyId,
    required this.memberId,
    required this.remainingMembersCount,
  });

  factory LeaveFamilyResponse.fromJson(Map<String, dynamic> json) {
    return LeaveFamilyResponse(
      familyId: json['familyId'] as String,
      memberId: json['memberId'] as String,
      remainingMembersCount: (json['remainingMembersCount'] as num).toInt(),
    );
  }
}

class SyncResponse {
  final int newCursor;
  final List<Map<String, dynamic>> products;
  final List<Map<String, dynamic>> items;
  final List<Map<String, dynamic>> events;
  final List<String> appliedIds;

  const SyncResponse({
    required this.newCursor,
    required this.products,
    required this.items,
    required this.events,
    required this.appliedIds,
  });

  factory SyncResponse.fromJson(Map<String, dynamic> json) {
    return SyncResponse(
      newCursor: (json['newCursor'] as num).toInt(),
      products: (json['products'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      items: (json['items'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      events: (json['events'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      appliedIds: (json['appliedIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class FamilyMemberInfo {
  final String memberId;
  final String displayName;
  final int joinedAt;
  final bool isCreator;

  const FamilyMemberInfo({
    required this.memberId,
    required this.displayName,
    required this.joinedAt,
    required this.isCreator,
  });

  factory FamilyMemberInfo.fromJson(Map<String, dynamic> json) {
    return FamilyMemberInfo(
      memberId: json['memberId'] as String,
      displayName: json['displayName'] as String,
      joinedAt: (json['joinedAt'] as num).toInt(),
      isCreator: json['isCreator'] as bool? ?? false,
    );
  }
}

class FamilyMembersResponse {
  final String familyId;
  final String? creatorMemberId;
  final String? creatorName;
  final List<FamilyMemberInfo> members;

  const FamilyMembersResponse({
    required this.familyId,
    this.creatorMemberId,
    this.creatorName,
    required this.members,
  });

  factory FamilyMembersResponse.fromJson(Map<String, dynamic> json) {
    return FamilyMembersResponse(
      familyId: json['familyId'] as String,
      creatorMemberId: json['creatorMemberId'] as String?,
      creatorName: json['creatorName'] as String?,
      members: (json['members'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(FamilyMemberInfo.fromJson)
          .toList(),
    );
  }
}

class FamilyApiClient {
  static const Duration requestTimeout = Duration(seconds: 15);
  final http.Client _httpClient;
  final bool _ownsClient;
  final String baseUrl;

  FamilyApiClient({
    http.Client? httpClient,
    this.baseUrl = defaultFamilyApiBaseUrl,
  })  : _httpClient = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Uri _uri(String path) {
    final trimmedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$trimmedBase$path');
  }

  Map<String, String> _headers([String? sessionToken]) => {
        'Content-Type': 'application/json',
        if (sessionToken != null && sessionToken.isNotEmpty)
          'Authorization': 'Bearer $sessionToken',
      };

  Map<String, dynamic> _decodeJsonObject(String body) {
    if (body.isEmpty) return const {};
    try {
      final raw = jsonDecode(body);
      if (raw is Map<String, dynamic>) return raw;
    } catch (_) {
      // Ignore non-JSON bodies (e.g. proxy 502/503 HTML)
    }
    return const {};
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    String? sessionToken,
    int expectedStatus = 200,
  }) async {
    final response = await _httpClient
        .post(
          _uri(path),
          headers: _headers(sessionToken),
          body: jsonEncode(body),
        )
        .timeout(requestTimeout);

    final decoded = _decodeJsonObject(response.body);

    if (response.statusCode != expectedStatus &&
        !(expectedStatus == 200 && response.statusCode == 201)) {
      throw FamilyApiException(
        statusCode: response.statusCode,
        errorCode: decoded['error'] as String? ?? decoded['code'] as String?,
        message: decoded['message'] as String? ??
            'Erro na comunicação com o servidor (${response.statusCode})',
      );
    }

    return decoded;
  }

  Future<Map<String, dynamic>> _requestJson(
    String method,
    String path, {
    String? sessionToken,
    int expectedStatus = 200,
  }) async {
    final uri = _uri(path);
    final headers = _headers(sessionToken);
    final http.Response response;
    if (method == 'GET') {
      response = await _httpClient.get(uri, headers: headers).timeout(requestTimeout);
    } else if (method == 'DELETE') {
      response = await _httpClient.delete(uri, headers: headers).timeout(requestTimeout);
    } else {
      throw ArgumentError('Unsupported method: $method');
    }

    final decoded = _decodeJsonObject(response.body);

    if (response.statusCode != expectedStatus) {
      throw FamilyApiException(
        statusCode: response.statusCode,
        errorCode: decoded['error'] as String? ?? decoded['code'] as String?,
        message: decoded['message'] as String? ??
            'Erro na comunicação com o servidor (${response.statusCode})',
      );
    }

    return decoded;
  }

  Future<FamilyMembersResponse> listMembers({
    required String familyId,
    required String sessionToken,
  }) async {
    final json = await _requestJson(
      'GET',
      '/v1/families/$familyId/members',
      sessionToken: sessionToken,
    );
    return FamilyMembersResponse.fromJson(json);
  }

  Future<void> removeMember({
    required String familyId,
    required String sessionToken,
    required String targetMemberId,
  }) async {
    await _requestJson(
      'DELETE',
      '/v1/families/$familyId/members/$targetMemberId',
      sessionToken: sessionToken,
    );
  }

  Future<CreateFamilyResponse> createFamily({
    required String familyName,
    required String displayName,
  }) async {
    final json = await _post(
      '/v1/families',
      {
        'familyName': familyName,
        'displayName': displayName,
      },
      expectedStatus: 201,
    );
    return CreateFamilyResponse.fromJson(json);
  }

  Future<JoinFamilyResponse> joinFamily({
    required String inviteCode,
    required String displayName,
  }) async {
    final json = await _post(
      '/v1/families/join',
      {
        'inviteCode': inviteCode,
        'displayName': displayName,
      },
    );
    return JoinFamilyResponse.fromJson(json);
  }

  Future<RotateInviteResponse> rotateInvite({
    required String familyId,
    required String sessionToken,
  }) async {
    final json = await _post(
      '/v1/families/$familyId/invite/rotate',
      const {},
      sessionToken: sessionToken,
    );
    return RotateInviteResponse.fromJson(json);
  }

  Future<LeaveFamilyResponse> leaveFamily({
    required String familyId,
    required String sessionToken,
  }) async {
    final json = await _post(
      '/v1/families/$familyId/leave',
      const {},
      sessionToken: sessionToken,
    );
    return LeaveFamilyResponse.fromJson(json);
  }

  Future<String> uploadProductPhoto({
    required String familyId,
    required String sessionToken,
    required String productSyncId,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    final response = await _httpClient
        .put(
          _uri('/v1/families/$familyId/photos/$productSyncId'),
          headers: {
            'Content-Type': contentType,
            'Authorization': 'Bearer $sessionToken',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 20));

    final decoded = _decodeJsonObject(response.body);
    if (response.statusCode != 200) {
      throw FamilyApiException(
        statusCode: response.statusCode,
        errorCode: decoded['error'] as String? ?? decoded['code'] as String?,
        message: decoded['message'] as String? ??
            'Erro ao enviar foto (${response.statusCode})',
      );
    }

    return decoded['imageUrl'] as String;
  }

  Future<SyncResponse> sync({
    required String familyId,
    required String sessionToken,
    required int cursor,
    required List<Map<String, dynamic>> mutations,
  }) async {
    final json = await _post(
      '/v1/families/$familyId/sync',
      {
        'cursor': cursor,
        'mutations': mutations,
      },
      sessionToken: sessionToken,
    );
    return SyncResponse.fromJson(json);
  }
}
