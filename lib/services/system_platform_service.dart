import 'package:flutter/services.dart';

class OwnerAccountData {
  final bool isRegistered;
  final String stationName;
  final String managerName;
  final String ownerPhone;
  final String email;
  final String uid;
  final String idToken;
  final String refreshToken;

  const OwnerAccountData({
    required this.isRegistered,
    this.stationName = '',
    this.managerName = '',
    this.ownerPhone = '',
    this.email = '',
    this.uid = '',
    this.idToken = '',
    this.refreshToken = '',
  });
}

class SystemPlatformService {
  static const MethodChannel _channel =
      MethodChannel('diesel_generator_app/system');

  static Future<OwnerAccountData> loadOwnerAccount() async {
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('loadOwnerAccount');
      if (res == null) {
        return const OwnerAccountData(isRegistered: false);
      }
      return OwnerAccountData(
        isRegistered: (res['isRegistered'] as bool?) ?? false,
        stationName: (res['stationName'] as String?) ?? '',
        managerName: (res['managerName'] as String?) ?? '',
        ownerPhone: (res['ownerPhone'] as String?) ?? '',
        email: (res['email'] as String?) ?? '',
        uid: (res['uid'] as String?) ?? '',
        idToken: (res['idToken'] as String?) ?? '',
        refreshToken: (res['refreshToken'] as String?) ?? '',
      );
    } catch (_) {
      return const OwnerAccountData(isRegistered: false);
    }
  }

  static Future<void> saveOwnerAccount({
    required String stationName,
    required String managerName,
    required String ownerPhone,
    String email = '',
    String uid = '',
    String idToken = '',
    String refreshToken = '',
    bool isRegistered = true,
  }) async {
    try {
      await _channel.invokeMethod<void>(
        'saveOwnerAccount',
        <String, dynamic>{
          'isRegistered': isRegistered,
          'stationName': stationName,
          'managerName': managerName,
          'ownerPhone': ownerPhone,
          'email': email,
          'uid': uid,
          'idToken': idToken,
          'refreshToken': refreshToken,
        },
      );
    } catch (_) {}
  }

  /// Automatically saves a complete JSON backup file to the phone's internal storage
  /// and mirrors a visible copy to `Documents/DieselGenerator/<fileName>`.
  static Future<String?> saveLocalBackup({
    required String fileName,
    required String content,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'saveLocalBackup',
        <String, dynamic>{
          'fileName': fileName,
          'content': content,
        },
      );
      if (res == null || res['saved'] != true) return null;
      return (res['path'] as String?) ?? 'Documents/DieselGenerator/$fileName';
    } catch (_) {
      return null;
    }
  }

  /// Loads the local JSON backup file from the phone (internal or `Documents/DieselGenerator/`).
  static Future<String?> loadLocalBackup({
    required String fileName,
  }) async {
    try {
      final content = await _channel.invokeMethod<String>(
        'loadLocalBackup',
        <String, dynamic>{'fileName': fileName},
      );
      if (content == null || content.trim().isEmpty) return null;
      return content;
    } catch (_) {
      return null;
    }
  }

  /// Opens the phone's system file-save dialog so the user can export a backup file anywhere.
  static Future<bool> exportBackupToPhoneFile({
    required String fileName,
    required String content,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'exportBackupToPhoneFile',
        <String, dynamic>{
          'fileName': fileName,
          'content': content,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the phone's system file picker so the user can import & restore a `.json` backup file.
  static Future<String?> importBackupFromPhoneFile({
    String fileName = 'diesel_station_backup.json',
  }) async {
    try {
      final text = await _channel.invokeMethod<String>(
        'importBackupFromPhoneFile',
        <String, dynamic>{'fileName': fileName},
      );
      if (text == null || text.trim().isEmpty) return null;
      return text;
    } catch (_) {
      return null;
    }
  }

  /// Opens the phone's native Google account chooser and returns the selected email.
  static Future<String?> pickGoogleAccount() async {
    try {
      final email = await _channel.invokeMethod<String>('pickGoogleAccount');
      if (email == null || email.trim().isEmpty) return null;
      return email.trim();
    } catch (_) {
      return null;
    }
  }

  static Future<bool> checkNotificationPermission() async {
    try {
      final granted =
          await _channel.invokeMethod<bool>('checkNotificationPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestNotificationPermission() async {
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Sends a native OS notification. If permission is not yet granted,
  /// the native side automatically prompts for permission every time.
  static Future<bool> sendNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'sendNotification',
        <String, dynamic>{
          'id': id,
          'title': title,
          'body': body,
        },
      );
      return (res?['permissionGranted'] as bool?) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } catch (_) {}
  }

  static Future<void> openStoreListing() async {
    try {
      await _channel.invokeMethod<void>('openStoreListing');
    } catch (_) {}
  }
}
