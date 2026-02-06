# Security and Encryption Protocol for GuardianMesh

**Scope:** This rule is ALWAYS ON for all development related to the SOS, Voice Edge AI, and Digital Witness modules.

## 1. Zero-Local-Storage Policy (Digital Witness)
- **Constraint:** NO video or audio files from the Digital Witness stream shall be saved to public directories (e.g., /DCIM, /Gallery, /Documents).
- **Implementation:** Use `path_provider` to access the temporary internal app directory only. Files must be deleted immediately after a successful upload fragment to Firebase.
- **Verification:** Before any file write operation, check that the destination is private internal storage.

## 2. Mandatory Data Encryption
- **In-Transit:** All streaming to Firebase and P2P Mesh communication MUST use TLS 1.3. For Mesh (Nearby Connections), payloads must be encrypted with AES-256 before transmission using the `encrypt` package.
- **At-Rest:** Any temporary metadata or credentials (API keys, user tokens) must be stored using `flutter_secure_storage` (Keychain for iOS / EncryptedSharedPreferences for Android).
- **No Plaintext Logging:** Never log PII, raw audio samples, or precise location coordinates to the console.

## 3. Persistent Background Operations
- **Requirement:** Use `flutter_foreground_task` to wrap the Nearby Connections advertiser and TFLite audio listener.
- **Persistence:** Ensure the service is configured with `START_STICKY` so the Android OS restarts the safety monitors if killed due to memory pressure.

## 4. Edge AI Privacy Guard
- **Constraint:** The TFLite Mel Spectrogram analysis must happen in a separate isolate to prevent UI thread blocking.
- **Privacy:** Raw audio buffers must be cleared from memory every 10 seconds unless a 'Scream Pattern' is identified.
