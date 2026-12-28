import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// Dev-only: point Auth, Firestore, Functions and Storage at local emulators.
///
/// Off unless built with `--dart-define=USE_EMULATORS=true`, and never in
/// release mode. Default host 127.0.0.1 expects `adb reverse` for ports
/// 9099, 8080, 5001 and 9199 (works on a USB phone and on an emulator).
/// Override with `--dart-define=EMULATOR_HOST=10.0.2.2`.
const bool kUseEmulators = bool.fromEnvironment('USE_EMULATORS');
const String kEmulatorHost = String.fromEnvironment(
  'EMULATOR_HOST',
  defaultValue: '127.0.0.1',
);

Future<void> connectFirebaseEmulatorsIfEnabled() async {
  if (!kUseEmulators || kReleaseMode) {
    return;
  }
  await FirebaseAuth.instance.useAuthEmulator(
    kEmulatorHost,
    9099,
    automaticHostMapping: false,
  );
  // The plugins rewrite 127.0.0.1 to 10.0.2.2 on Android, which only
  // reaches the PC from an emulator. Set the host directly so a USB phone with
  // `adb reverse tcp:8080 tcp:8080` works too.
  FirebaseFirestore.instance.settings = const Settings(
    host: '$kEmulatorHost:8080',
    sslEnabled: false,
    persistenceEnabled: false,
  );
  FirebaseFunctions.instanceFor(
    region: 'asia-south1',
  ).useFunctionsEmulator(kEmulatorHost, 5001, automaticHostMapping: false);
  await FirebaseStorage.instance.useStorageEmulator(
    kEmulatorHost,
    9199,
    automaticHostMapping: false,
  );
  debugPrint('Firebase emulators enabled at $kEmulatorHost');
}
