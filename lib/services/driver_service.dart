import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../utils/storage_helper.dart';

/// Handles driver-specific data: dashboard, online status, rides, earnings.
class DriverService extends ChangeNotifier {
  bool _isOnline = false;
  bool _isLoading = false;
  Map<String, dynamic>? _dashboard;
  List<dynamic> _rideRequests = [];
  List<dynamic> _earnings = [];

  bool get isOnline => _isOnline;
  bool get isLoading => _isLoading;
  Map<String, dynamic>? get dashboard => _dashboard;
  List<dynamic> get rideRequests => _rideRequests;
  List<dynamic> get earnings => _earnings;

  Future<Map<String, String>> _authHeaders() async {
    final token = await StorageHelper.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Fetch driver dashboard (stats, earnings, online status, pending rides).
  Future<void> fetchDashboard() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/drivers/dashboard'),
        headers: await _authHeaders(),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        _dashboard = data['dashboard'];
        _isOnline = data['dashboard']?['isOnline'] ?? false;
      }
    } catch (e) {
      debugPrint('fetchDashboard error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Toggle online/offline status on the backend.
  Future<void> toggleOnlineStatus() async {
    final newStatus = !_isOnline;
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/drivers/toggle-status'),
        headers: await _authHeaders(),
        body: jsonEncode({'isOnline': newStatus}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        _isOnline = data['isOnline'] ?? newStatus;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('toggleOnlineStatus error: $e');
    }
  }

  /// Fetch open requests (any driver can accept) plus this driver's own rides.
  Future<void> fetchRideRequests() async {
    _isLoading = true;
    notifyListeners();
    try {
      final headers = await _authHeaders();
      final merged = <dynamic>[];
      final seen = <String>{};

      void addAll(dynamic rides) {
        if (rides is! List) return;
        for (final r in rides) {
          final id = r['rideId']?.toString();
          if (id != null && seen.add(id)) merged.add(r);
        }
      }

      // Open requests: failure here must not hide the driver's own rides.
      try {
        final open = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/rides/available'),
          headers: headers,
        );
        final openData = jsonDecode(open.body);
        if (open.statusCode == 200 && openData['success'] == true) {
          addAll(openData['rides']);
        }
      } catch (e) {
        debugPrint('fetch available rides error: $e');
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/rides/my-rides'),
        headers: headers,
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        addAll(data['rides']);
        _rideRequests = merged;
      }
    } catch (e) {
      debugPrint('fetchRideRequests error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Accept a ride by its rideId.
  Future<bool> acceptRide(String rideId) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/rides/$rideId/accept'),
        headers: await _authHeaders(),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        await fetchRideRequests();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('acceptRide error: $e');
      return false;
    }
  }

  /// Last error message from [updateRideStatus] (e.g. wrong OTP).
  String? lastStatusError;

  /// Update ride status (started, completed, etc.).
  /// Starting a ride requires the customer's 4-digit [otp].
  Future<bool> updateRideStatus(String rideId, String status, {String? otp}) async {
    lastStatusError = null;
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/rides/$rideId/status'),
        headers: await _authHeaders(),
        body: jsonEncode({'status': status, if (otp != null) 'otp': otp}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        await fetchRideRequests();
        if (status == 'completed') await fetchDashboard();
        return true;
      }
      lastStatusError = data['message']?.toString() ?? 'Failed to update ride';
      return false;
    } catch (e) {
      debugPrint('updateRideStatus error: $e');
      lastStatusError = 'Network error';
      return false;
    }
  }

  /// Fetch earnings history.
  Future<void> fetchEarnings() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/drivers/earnings'),
        headers: await _authHeaders(),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        _earnings = data['earnings'] ?? [];
      }
    } catch (e) {
      debugPrint('fetchEarnings error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Map<String, dynamic>? _driverProfile;
  Map<String, dynamic>? get driverProfile => _driverProfile;

  Future<void> fetchProfile() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/drivers/profile'),
        headers: await _authHeaders(),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        _driverProfile = data['driver'];
      }
    } catch (e) {
      debugPrint('fetchProfile error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String? lastProfileError;

  /// Upload (or replace) the image for a document: license, aadhaar, rc, insurance.
  Future<bool> uploadDocument(String docKey, List<int> bytes, String filename) async {
    lastProfileError = null;
    try {
      final token = await StorageHelper.getToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/drivers/documents/$docKey'),
      );
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
      final response = await http.Response.fromStream(await request.send());
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        _driverProfile = data['driver'];
        notifyListeners();
        return true;
      }
      lastProfileError = data['message']?.toString() ?? 'Upload failed';
      return false;
    } catch (e) {
      debugPrint('uploadDocument error: $e');
      lastProfileError = 'Network error';
      return false;
    }
  }

  /// Download the captain's own uploaded document image (null if none).
  Future<Uint8List?> fetchDocumentImage(String docKey) async {
    try {
      final token = await StorageHelper.getToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/drivers/documents/$docKey'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
      return response.statusCode == 200 ? response.bodyBytes : null;
    } catch (e) {
      debugPrint('fetchDocumentImage error: $e');
      return null;
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    lastProfileError = null;
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/drivers/profile'),
        headers: await _authHeaders(),
        body: jsonEncode(updates),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        _driverProfile = data['driver'];
        notifyListeners();
        return true;
      }
      lastProfileError = data['message']?.toString() ?? 'Update failed';
      return false;
    } catch (e) {
      debugPrint('updateProfile error: $e');
      lastProfileError = 'Network error';
      return false;
    }
  }
}
