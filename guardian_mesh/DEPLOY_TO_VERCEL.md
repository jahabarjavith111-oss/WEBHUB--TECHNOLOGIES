# Vercel Deployment Guide for GuardianMesh

## 1. Install Vercel CLI
Run the following command in your terminal:
```bash
npm install -g vercel
```

## 2. Login to Vercel
```bash
vercel login
```

## 3. Build & Deploy
Run these commands from the project root (`c:\Users\Admin\WEBHUB  TECHNOLOGIES\guardian_mesh`):

```bash
# 1. Build Flutter for Web
flutter build web --release

# 2. Deploy to Vercel
vercel deploy
```

## Configuration Notes
- I have already created a `vercel.json` file for you that points Vercel to the `build/web` output directory.
- Ensure your `firebase_options.dart` (or config) handles Web API keys correctly.

## 4. Production
When ready for production (custom domain):
```bash
vercel --prod
```
