import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AuthStatus { authenticating, unauthenticated, authenticated }

enum SessionStep { selectEstablishment, selectSection, ready }

const _baseUrl = AppConfig.apiBase;

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.authenticating;
  SessionStep _sessionStep = SessionStep.selectEstablishment;
  String? _token;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _selectedEstablishment;
  Map<String, dynamic>? _selectedSection;
  Map<String, dynamic>? _selectedLocation;
  String? _errorMessage;

  /// True only during the initial session-restore at app start.
  /// Distinct from [isLoggingIn] so AuthWrapper doesn't replace the
  /// LoginScreen while a login attempt is in progress.
  bool _initializing = true;

  /// True while a login HTTP call is in flight.
  bool _isLoggingIn = false;

  AuthStatus get status => _status;
  SessionStep get sessionStep => _sessionStep;
  bool get isInitializing => _initializing;
  bool get isLoggingIn => _isLoggingIn;
  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  Map<String, dynamic>? get selectedEstablishment => _selectedEstablishment;
  Map<String, dynamic>? get selectedSection => _selectedSection;
  Map<String, dynamic>? get selectedLocation => _selectedLocation;
  String? get errorMessage => _errorMessage;

  // Convenience getters
  String get userName => _user?['name'] ?? 'User';
  String get userEmail => _user?['email'] ?? '';
  String get establishmentName => _selectedEstablishment?['name'] ?? '';
  String get establishmentAddress => _selectedEstablishment?['address'] ?? '';
  String get sectionName => _selectedSection?['name'] ?? '';
  String get locationName => _selectedLocation?['location'] ?? '';

  /// All role names the user holds for the active establishment
  /// e.g. ['Admin', 'Manager']
  /// The roles table uses a column named "role" (not "name")
  List<String> get userRoles {
    final raw = _user?['roles'];
    if (raw == null) return [];
    if (raw is List) {
      return raw.map((r) {
        // Role objects look like { "id": 1, "role": "Admin", "estb_id": 2 }
        return (r is Map ? (r['role'] ?? r['name']) : r).toString();
      }).toList();
    }
    return [];
  }

  /// Returns true if the user has the given role (case-insensitive)
  bool hasRole(String role) =>
      userRoles.any((r) => r.toLowerCase() == role.toLowerCase());

  bool get isAdmin => hasRole('admin');
  bool get isManager => hasRole('manager');

  AuthProvider() {
    _restoreSession();
  }

  // ── Session restore ──────────────────────────────────────────────────────

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      _status = AuthStatus.unauthenticated;
      _initializing = false;
      notifyListeners();
      return;
    }

    _token = token;

    final userJson = prefs.getString('user');
    if (userJson != null) {
      _user = jsonDecode(userJson) as Map<String, dynamic>;
    }

    final estJson = prefs.getString('establishment');
    if (estJson != null) {
      _selectedEstablishment = jsonDecode(estJson) as Map<String, dynamic>;
    }

    final sectionJson = prefs.getString('section');
    if (sectionJson != null) {
      _selectedSection = jsonDecode(sectionJson) as Map<String, dynamic>;
    }

    final locationJson = prefs.getString('location');
    if (locationJson != null) {
      _selectedLocation = jsonDecode(locationJson) as Map<String, dynamic>;
    }

    _status = AuthStatus.authenticated;
    _initializing = false;
    _updateSessionStep();
    notifyListeners();
  }

  void _updateSessionStep() {
    if (_selectedEstablishment == null) {
      _sessionStep = SessionStep.selectEstablishment;
    } else if (_selectedSection == null) {
      _sessionStep = SessionStep.selectSection;
    } else {
      _sessionStep = SessionStep.ready;
    }
  }

  // ── Login ────────────────────────────────────────────────────────────────

  Future<bool> login(String username, String password) async {
    _isLoggingIn = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Accept': 'application/json'},
        body: {'email': username, 'password': password},
      );

      debugPrint('[AUTH] status: ${response.statusCode}');
      debugPrint('[AUTH] body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        // Support both "token" and "access_token" field names
        final rawToken = data['token'] ?? data['access_token'];
        if (rawToken == null) {
          _errorMessage = 'Login response is missing a token.';
          _isLoggingIn = false;
          notifyListeners();
          return false;
        }
        _token = rawToken.toString();
        _user = data['user'] as Map<String, dynamic>?;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', _token!);
        if (_user != null) {
          await prefs.setString('user', jsonEncode(_user));
        }

        // Clear any previously saved establishment/section/location on fresh login
        await prefs.remove('establishment');
        await prefs.remove('section');
        await prefs.remove('location');
        _selectedEstablishment = null;
        _selectedSection = null;
        _selectedLocation = null;

        _isLoggingIn = false;
        _status = AuthStatus.authenticated;
        _sessionStep = SessionStep.selectEstablishment;
        notifyListeners();
        return true;
      } else {
        final body = jsonDecode(response.body);
        _errorMessage = body['message'] ?? 'Invalid credentials';
        _isLoggingIn = false;
        notifyListeners();
        return false;
      }
    } catch (e, stack) {
      debugPrint('[AUTH] Exception: $e');
      debugPrint('[AUTH] Stack: $stack');
      _errorMessage = 'Error: $e';
      _isLoggingIn = false;
      notifyListeners();
      return false;
    }
  }

  // ── Establishment selection ──────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchEstablishments() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/establishments'),
      headers: _authHeaders,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final list = data is List ? data : (data['data'] as List? ?? []);
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load establishments');
  }

  /// Go back to establishment picker without clearing the saved establishment
  void backToEstablishmentPicker() {
    _selectedEstablishment = null;
    _selectedSection = null;
    _sessionStep = SessionStep.selectEstablishment;
    notifyListeners();
  }

  Future<void> selectEstablishment(Map<String, dynamic> establishment) async {
    _selectedEstablishment = establishment;
    _selectedSection = null;
    _sessionStep = SessionStep.selectSection;

    // Merge establishment-scoped roles into the user object so hasRole() works
    final roles = establishment['roles'];
    if (roles != null && _user != null) {
      _user = {..._user!, 'roles': roles};
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user', jsonEncode(_user));
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('establishment', jsonEncode(establishment));
    await prefs.remove('section');

    notifyListeners();
  }

  // ── Section selection ────────────────────────────────────────────────────

  /// Returns only the sections the authenticated user is assigned to
  /// for the given establishment (via user_section pivot).
  Future<List<Map<String, dynamic>>> fetchSections(int establishmentId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/user/sections'),
      headers: {
        ..._authHeaders,
        'X-Establishment-ID': establishmentId.toString(),
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final list = data is List ? data : (data['data'] as List? ?? []);
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load sections');
  }

  /// Creates a new section under the currently selected establishment.
  Future<Map<String, dynamic>?> createSection({
    required String name,
    String? description,
  }) async {
    final estId = _selectedEstablishment?['id'];
    if (estId == null) return null;

    final response = await http.post(
      Uri.parse('$_baseUrl/sections'),
      headers: {
        ..._authHeaders,
        'Content-Type': 'application/json',
        'X-Establishment-ID': estId.toString(),
      },
      body: jsonEncode({
        'name': name,
        if (description != null && description.isNotEmpty)
          'description': description,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>?;
    }
    final body = jsonDecode(response.body);
    throw Exception(body['message'] ?? 'Failed to create section');
  }

  Future<void> selectSection(Map<String, dynamic> section) async {
    _selectedSection = section;
    _sessionStep = SessionStep.ready;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('section', jsonEncode(section));

    notifyListeners();

    // Auto-select location if the user is assigned to exactly one
    await _autoSelectLocation();
  }

  /// Fetches the user's assigned locations and auto-selects if there is only one.
  /// Does nothing if a location is already selected.
  Future<void> _autoSelectLocation() async {
    if (_selectedLocation != null) return;
    final estId = _selectedEstablishment?['id'];
    if (estId == null) return;

    try {
      final locations = await fetchLocations(int.parse(estId.toString()));
      if (locations.length == 1) {
        await _persistLocation(locations.first);
        _selectedLocation = locations.first;
        notifyListeners();
      }
    } catch (_) {
      // Non-fatal — user can still pick manually from the drawer
    }
  }

  // ── Location selection ───────────────────────────────────────────────────

  /// Returns only the locations the authenticated user is assigned to
  /// for the given establishment (via user_location pivot).
  Future<List<Map<String, dynamic>>> fetchLocations(int establishmentId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/user/locations'),
      headers: {
        ..._authHeaders,
        'X-Establishment-ID': establishmentId.toString(),
      },
    );
    debugPrint('[LOCATIONS] status: ${response.statusCode}');
    debugPrint('[LOCATIONS] body: ${response.body}');
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final list = data is List ? data : (data['data'] as List? ?? []);
      return list.cast<Map<String, dynamic>>();
    }
    throw Exception('${response.statusCode}: ${response.body}');
  }

  Future<void> selectLocation(Map<String, dynamic>? location) async {
    _selectedLocation = location;
    if (location != null) {
      await _persistLocation(location);
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('location');
    }
    notifyListeners();
  }

  Future<void> _persistLocation(Map<String, dynamic> location) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('location', jsonEncode(location));
  }

  // ── Profile ───────────────────────────────────────────────────────────────

  /// Fetches the latest profile from GET /api/profile and refreshes cached user.
  Future<void> fetchProfile() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/profile'),
        headers: _authHeaders,
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final data = body['data'] as Map<String, dynamic>?;
        if (data != null) {
          // Preserve establishment-scoped roles already merged into _user
          final existingRoles = _user?['roles'];
          _user = {...?_user, ...data};
          if (existingRoles != null) _user!['roles'] = existingRoles;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user', jsonEncode(_user));
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  /// Updates name and/or email via PUT /api/profile.
  /// Returns null on success, error string on failure.
  Future<String?> updateProfile({String? name, String? email}) async {
    final payload = <String, dynamic>{
      if (name != null) 'name': name,
      if (email != null) 'email': email,
    };
    if (payload.isEmpty) return null;

    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/profile'),
        headers: {
          ..._authHeaders,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final updated = body['data'] as Map<String, dynamic>?;
        if (updated != null) {
          final existingRoles = _user?['roles'];
          _user = {...?_user, ...updated};
          if (existingRoles != null) _user!['roles'] = existingRoles;
        } else {
          if (name != null) _user = {...?_user, 'name': name};
          if (email != null) _user = {...?_user, 'email': email};
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user', jsonEncode(_user));
        notifyListeners();
        return null;
      }

      return _parseProfileError(response.body);
    } catch (_) {
      return 'Network error. Please try again.';
    }
  }

  /// Changes password via PUT /api/profile.
  /// Returns null on success, error string on failure.
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/profile'),
        headers: {
          ..._authHeaders,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': confirmPassword,
        }),
      );

      if (response.statusCode == 200) return null;
      return _parseProfileError(response.body);
    } catch (_) {
      return 'Network error. Please try again.';
    }
  }

  String _parseProfileError(String body) {
    try {
      final j = jsonDecode(body) as Map;
      if (j['errors'] != null) {
        final errors = j['errors'] as Map;
        final first = errors.values.first;
        return first is List ? first.first.toString() : first.toString();
      }
      return j['message']?.toString() ?? 'An error occurred.';
    } catch (_) {
      return 'An error occurred.';
    }
  }

  // ── Forgot password ──────────────────────────────────────────────────────

  /// Sends a password-reset link to [email].
  /// Returns null on success, or an error message string on failure.
  Future<String?> forgotPassword(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/forgot-password'),
        headers: {'Accept': 'application/json'},
        body: {'email': email},
      );

      if (response.statusCode == 200) return null;

      try {
        final body = jsonDecode(response.body);
        return body['message']?.toString() ??
            'Failed to send reset link. Please try again.';
      } catch (_) {
        return 'Failed to send reset link. Please try again.';
      }
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('socketexception') ||
          msg.contains('connection refused') ||
          msg.contains('network')) {
        return 'Unable to connect. Check your internet connection.';
      }
      return 'An error occurred. Please try again.';
    }
  }

  // ── Logout ───────────────────────────────────────────────────────────────

  Future<void> logout() async {
    // Tell the server to revoke the token (fire-and-forget)
    if (_token != null) {
      http
          .post(Uri.parse('$_baseUrl/auth/logout'), headers: _authHeaders)
          .ignore();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    await prefs.remove('establishment');
    await prefs.remove('section');
    await prefs.remove('location');

    _token = null;
    _user = null;
    _selectedEstablishment = null;
    _selectedSection = null;
    _selectedLocation = null;
    _status = AuthStatus.unauthenticated;
    _sessionStep = SessionStep.selectEstablishment;
    notifyListeners();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  /// Basic auth headers — use for establishment/section fetch calls
  Map<String, String> get _authHeaders => {
    'Authorization': 'Bearer $_token',
    'Accept': 'application/json',
  };

  /// Full headers for context-scoped routes (products, stock, categories, etc.)
  /// Includes X-Establishment-ID, X-Section-ID, and optionally X-Location-ID
  Map<String, String> get contextHeaders => {
    'Authorization': 'Bearer $_token',
    'Accept': 'application/json',
    if (_selectedEstablishment != null)
      'X-Establishment-ID': _selectedEstablishment!['id'].toString(),
    if (_selectedSection != null)
      'X-Section-ID': _selectedSection!['id'].toString(),
    if (_selectedLocation != null)
      'X-Location-ID': _selectedLocation!['id'].toString(),
  };
}
