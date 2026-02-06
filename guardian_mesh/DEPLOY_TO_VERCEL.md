# Vercel Deployment Guide for GuardianMesh

## 1. Prerequisites
- **Firebase Config**: You MUST run `flutterfire configure` to generate `lib/firebase_options.dart`. Without this, the Web App will NOT load.

## 2. Build for Web
I have automatically refactored the code to ignore Native-only features (Bluetooth Mesh, Background Audio) when running on Web.

Run:
```bash
flutter build web --release --no-tree-shake-icons
```

## 3. Deploy
```bash
vercel deploy --prod
```

## Troubleshooting
- **404 Not Found**: Ensure `.vercelignore` allows the `build/` folder (I have already fixed this).
- **Blank Screen**: Open Browser Console (F12). If you see "No Firebase App", you missed Step 1.
- **"Missing Target"**: Ensure you run commands from the project root.
