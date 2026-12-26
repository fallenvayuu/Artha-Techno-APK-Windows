import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Konfigurasi Firebase untuk target Windows (project `aplikasi-artha-techno`).
///
/// Android tetap menggunakan `android/app/google-services.json` via
/// `Firebase.initializeApp()` tanpa parameter sehingga konfigurasi Android
/// tidak berubah sama sekali.
///
/// Catatan penting:
/// - Firebase di Windows tidak membaca `google-services.json`, sehingga
///   `FirebaseOptions` eksplisit wajib diberikan saat inisialisasi.
/// - Disarankan menjalankan `flutterfire configure --platforms=windows` untuk
///   mendaftarkan Web/Windows App ID (`1:715504047173:web:...`) tersendiri di
///   Firebase Console agar tidak memakai `mobilesdk_app_id` Android.
class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static FirebaseOptions? get currentPlatformOrNull {
    if (kIsWeb) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
        return windows;
      default:
        return null;
    }
  }

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyA0nunPeq4iCTnrzwX139iu0tiQPDpm6XI',
    // TODO(windows): Ganti dengan Web/Windows App ID dari Firebase Console
    // (`flutterfire configure --platforms=windows`) bila ingin appId terpisah.
    appId: '1:715504047173:android:69aaa2dfcba3462b403f2c',
    messagingSenderId: '715504047173',
    projectId: 'aplikasi-artha-techno',
    storageBucket: 'aplikasi-artha-techno.firebasestorage.app',
  );
}
