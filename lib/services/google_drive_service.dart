import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:inventory_management/utils/constants.dart';

class GoogleDriveService {
  static final GoogleDriveService instance = GoogleDriveService._();
  GoogleDriveService._();

  GoogleSignInAccount? _currentUser;
  drive.DriveApi? _driveApi;

  bool get isConnected => _currentUser != null && _driveApi != null;
  String? get userEmail => _currentUser?.email;

  final _googleSignIn = GoogleSignIn(
    scopes: ['https://www.googleapis.com/auth/drive.file'],
  );

  Future<bool> connect() async {
    try {
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser == null) return false;

      final authHeaders = await _currentUser!.authHeaders;
      final client = _GoogleAuthClient(authHeaders);
      _driveApi = drive.DriveApi(client);
      return true;
    } catch (e) {
      _currentUser = null;
      _driveApi = null;
      return false;
    }
  }

  Future<void> disconnect() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    _driveApi = null;
  }

  Future<String?> _getOrCreateFolder() async {
    if (_driveApi == null) return null;
    final folderName = AppConstants.driveBackupFolder;

    // Search for existing folder
    final list = await _driveApi!.files.list(
      q: "name='$folderName' and mimeType='application/vnd.google-apps.folder' and trashed=false",
      spaces: 'drive',
    );
    if (list.files != null && list.files!.isNotEmpty) {
      return list.files!.first.id;
    }

    // Create new folder
    final folder = drive.File()
      ..name = folderName
      ..mimeType = 'application/vnd.google-apps.folder';
    final created = await _driveApi!.files.create(folder);
    return created.id;
  }

  Future<Map<String, dynamic>?> uploadBackup(String localZipPath) async {
    if (_driveApi == null) return null;
    final folderId = await _getOrCreateFolder();
    if (folderId == null) return null;

    final file = File(localZipPath);
    final fileName = file.uri.pathSegments.last;

    final driveFile = drive.File()
      ..name = fileName
      ..parents = [folderId];

    final media = drive.Media(file.openRead(), file.lengthSync());
    final result = await _driveApi!.files.create(
      driveFile,
      uploadMedia: media,
    );

    // Prune old backups
    await _pruneBackups(folderId);

    return {
      'id': result.id,
      'name': result.name,
    };
  }

  Future<String> downloadBackup(String fileId, String destPath) async {
    if (_driveApi == null) throw Exception('Not connected to Google Drive');

    final media = await _driveApi!.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final outFile = File(destPath);
    final sink = outFile.openWrite();
    await for (final chunk in media.stream) {
      sink.add(chunk);
    }
    await sink.close();
    return destPath;
  }

  Future<List<Map<String, dynamic>>> listBackups() async {
    if (_driveApi == null) return [];
    final folderId = await _getOrCreateFolder();
    if (folderId == null) return [];

    final list = await _driveApi!.files.list(
      q: "'$folderId' in parents and trashed=false",
      orderBy: 'createdTime desc',
      $fields: 'files(id, name, createdTime, size)',
    );

    return (list.files ?? []).map((f) => {
      'id': f.id,
      'name': f.name,
      'date': f.createdTime?.toIso8601String() ?? '',
      'size_mb': f.size != null
          ? (int.parse(f.size!) / (1024 * 1024)).toStringAsFixed(2)
          : '0',
    }).toList();
  }

  Future<void> _pruneBackups(String folderId) async {
    if (_driveApi == null) return;
    final list = await _driveApi!.files.list(
      q: "'$folderId' in parents and trashed=false",
      orderBy: 'createdTime desc',
    );

    final files = list.files ?? [];
    if (files.length > AppConstants.maxAutoBackups) {
      for (var i = AppConstants.maxAutoBackups; i < files.length; i++) {
        await _driveApi!.files.delete(files[i].id!);
      }
    }
  }
}

class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}
