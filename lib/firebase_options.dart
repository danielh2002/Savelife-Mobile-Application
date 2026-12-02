import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    // For web
    return const FirebaseOptions(
      apiKey: "AIzaSyA4_EO060tWauvKVEDeAGvAwhFXSvEY8nk",
      authDomain: "savelifeplus-7cd3e.firebaseapp.com",
      projectId: "savelifeplus-7cd3e",
      storageBucket: "savelifeplus-7cd3e.firebasestorage.app",
      messagingSenderId: "993004589639",
      appId:
          "1:993004589639:web:1:993004589639:android:85330acef550f1bd981762", // Get this from Firebase console after adding web app
    );
  }
}
