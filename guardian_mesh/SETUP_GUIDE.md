# Flutter Environment Setup Guide

It appears that the **Flutter SDK** is either not installed or not added to your system's `PATH`. You need to fix this to run the GuardianMesh application.

## Option 1: If Flutter is ALREADY installed
If you have downloaded Flutter but the command fails:
1.  Locate your `flutter` directory (e.g., `C:\src\flutter`).
2.  Press **Windows Key**, type **"env"**, and select **"Edit the system environment variables"**.
3.  Click **"Environment Variables"**.
4.  Under **"User variables"**, find **`Path`** and click **Edit**.
5.  Click **New** and add the path to the `bin` folder (e.g., `C:\src\flutter\bin`).
6.  Click **OK** on all windows.
7.  **Restart your Terminal** (PowerShell/CMD).

## Option 2: If Flutter is NOT installed
1.  **Download Flutter**:
    *   Go to [flutter.dev/install/windows](https://docs.flutter.dev/get-started/install/windows).
    *   Download the zip file.
2.  **Extract**:
    *   Extract the `flutter` folder to `C:\src\flutter` (do not put it in "Program Files").
3.  **Update Path**:
    *   Follow the steps in "Option 1" to add `C:\src\flutter\bin` to your Path.
4.  **Verify**:
    *   Open a new PowerShell window and run:
        ```powershell
        flutter doctor
        ```

## Once Installed
Return to the `guardian_mesh` folder and run:
```powershell
flutter create .
flutter pub get
flutter run
```
