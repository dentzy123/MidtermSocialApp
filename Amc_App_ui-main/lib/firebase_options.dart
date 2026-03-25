import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default Firebase configuration options for the app.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // Firebase configuration for instavibe project
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB-x-9CglNpn8P-Q6-Hgu_wf3i4RvVQGII',
    appId: '1:956295283579:web:722866920d0cc891e8f3de',
    messagingSenderId: '956295283579',
    projectId: 'instavibe-54ed9',
    authDomain: 'instavibe-54ed9.firebaseapp.com',
    storageBucket: 'instavibe-54ed9.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB-x-9CglNpn8P-Q6-Hgu_wf3i4RvVQGII',
    appId: '1:956295283579:android:722866920d0cc891e8f3de',
    messagingSenderId: '956295283579',
    projectId: 'instavibe-54ed9',
    storageBucket: 'instavibe-54ed9.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB-x-9CglNpn8P-Q6-Hgu_wf3i4RvVQGII',
    appId: '1:956295283579:ios:722866920d0cc891e8f3de',
    messagingSenderId: '956295283579',
    projectId: 'instavibe-54ed9',
    storageBucket: 'instavibe-54ed9.firebasestorage.app',
    iosBundleId: 'com.example.socmed',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyB-x-9CglNpn8P-Q6-Hgu_wf3i4RvVQGII',
    appId: '1:956295283579:macos:722866920d0cc891e8f3de',
    messagingSenderId: '956295283579',
    projectId: 'instavibe-54ed9',
    storageBucket: 'instavibe-54ed9.firebasestorage.app',
    iosBundleId: 'com.example.socmed',
  );
}

