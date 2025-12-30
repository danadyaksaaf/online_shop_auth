# Firebase Setup Guide

This guide will help you set up Firebase for the Online Shopping App.

## Prerequisites

1. A Google account
2. Flutter project already created
3. Flutter CLI installed

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add Project"
3. Enter project name: `online-shopping-app`
4. Choose your account
5. Enable Google Analytics (optional)
6. Click "Create Project"

## Step 2: Add Firebase to Your App

### Option A: Using FlutterFire CLI (Recommended)

1. Install FlutterFire CLI:
   ```bash
   dart pub global activate flutterfire_cli
   ```

2. Login to Firebase:
   ```bash
   flutterfire login
   ```

3. Configure Firebase:
   ```bash
   flutterfire configure
   ```
   - Select your Firebase project
   - Choose platforms to include (iOS, Android, Web, macOS)
   - This will update `lib/firebase_options.dart`

### Option B: Manual Setup

1. Go to Firebase Console → Project Settings → General
2. Under "Your apps", click the web icon (</>)
3. Register your app with nickname: `online-shopping-web`
4. Copy the configuration object
5. Update `lib/firebase_options.dart` with your config

## Step 3: Enable Authentication

1. Go to Authentication → Sign-in method
2. Enable Email/Password provider
3. (Optional) Enable Google provider

## Step 4: Set up Firestore Database

1. Go to Firestore Database → Create Database
2. Choose "Start in test mode"
3. Select a location (choose closest to your users)

## Step 5: Set up Storage

1. Go to Storage → Get started
2. Choose "Start in test mode"
3. Select the same location as Firestore

## Step 6: Configure Security Rules

### Firestore Security Rules

```javascript
// Firestore Rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Products are readable by all, writable by admins only
    match /products/{productId} {
      allow read: if true;
      allow write: if request.auth != null && 
        exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Orders - users can read their own, admins can read all
    match /orders/{orderId} {
      allow read: if request.auth != null && (
        request.auth.uid == resource.data.userId ||
        exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin'
      );
      allow create: if request.auth != null;
      allow update: if request.auth != null && 
        request.auth.uid == resource.data.userId;
    }
    
    // Carts - users can read/write their own
    match /carts/{cartId} {
      allow read, write: if request.auth != null && request.auth.uid == cartId;
    }
  }
}
```

### Storage Security Rules

```javascript
// Storage Rules
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Product images - readable by all, uploadable by admins
    match /products/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null && 
        exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Profile images - users can upload their own
    match /profiles/{userId}/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## Step 7: Create Admin User

After setting up Firebase, create an admin user:

1. Deploy the app
2. Register a new user account
3. In Firebase Console → Firestore → users collection
4. Update the user's document:
   ```json
   {
     "role": "admin"
   }
   ```

## Step 8: Enable App Check (Optional but Recommended)

1. Go to App Check
2. Enable reCAPTCHA v3 for web
3. Configure for your app platforms

## Environment Variables

Create `.env` file for local development (do not commit to version control):

```env
FIREBASE_API_KEY=your_api_key
FIREBASE_PROJECT_ID=your_project_id
FIREBASE_APP_ID=your_app_id
```

## Testing

1. Run the app:
   ```bash
   flutter run
   ```

2. Test authentication:
   - Register a new account
   - Sign in/sign out
   - Reset password

3. Test Firestore:
   - Add test products
   - Test order creation
   - Verify data persistence

## Troubleshooting

### Common Issues:

1. **Firebase not initialized**: Ensure `flutterfire configure` ran successfully
2. **Permission denied**: Check Firestore and Storage rules
3. **Build errors**: Run `flutter clean && flutter pub get`

### Debug Commands:

```bash
# Check Firebase project
flutterfire projects:list

# Update Firebase configuration
flutterfire configure

# Test Firestore connection
flutterfire doctor

# Clean and rebuild
flutter clean && flutter pub get && flutter run
```

## Next Steps

1. Set up Analytics (optional)
2. Configure Push Notifications
3. Set up Crashlytics for error reporting
4. Enable Performance Monitoring

## Resources

- [Firebase Documentation](https://firebase.google.com/docs)
- [FlutterFire Documentation](https://firebase.flutter.dev/)
- [Firebase Console](https://console.firebase.google.com/)
