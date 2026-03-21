# MediPackages - Admin Dashboard

A complete production-ready Admin Dashboard for the "MediPackages" medical app, built with React + Vite + Firebase.

## Features

- **Authentication**: Secure login/logout with Admin role verification.
- **Dashboard**: Real-time statistics, charts (Users by Dept, Feedback Ratings), and recent activity.
- **User Management**: View, filter, edit, activate/deactivate users. Export to Excel.
- **Feedback Management**: View anonymous feedback, filter by rating/department, export to Excel.
- **Responsive Design**: Fully responsive layout for desktop and tablet.
- **Premium UI**: Medical blue theme with polished components.

## Setup Instructions

### 1. Installation

```bash
cd find_n_claim_admin
npm install
```

### 2. Configuration

1. Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication** (Email/Password provider).
3. Enable **Firestore Database**.
4. Create a `.env` file in the root directory (copy from `.env.example`) and fill in your Firebase configuration:

```env
VITE_FIREBASE_API_KEY=your_api_key
VITE_FIREBASE_AUTH_DOMAIN=your_project_id.firebaseapp.com
VITE_FIREBASE_PROJECT_ID=your_project_id
VITE_FIREBASE_STORAGE_BUCKET=your_project_id.appspot.com
VITE_FIREBASE_MESSAGING_SENDER_ID=your_sender_id
VITE_FIREBASE_APP_ID=your_app_id
```

### 3. Creating the First Admin

Since the dashboard requires an admin account to login, you must manually create the first admin in Firestore:

1. Go to Firebase Console > Authentication > Users using the "Add user" button. created an account (e.g., `admin@medipackages.com`).
2. Go to Firestore Database.
3. Start a collection named `users`.
4. Add a document with the **Document ID** equal to the **UID** of the user you just created in Authentication.
5. Add the following fields to the user document:
   - `email` (string): `admin@medipackages.com`
   - `role` (string): `admin`
   - `fullName` (string): `Super Admin`
   - `isActive` (boolean): `true`

### 4. Running Locally

```bash
npm run dev
```

Open [http://localhost:5173](http://localhost:5173) in your browser.

## Deployment (Vercel)

1. Push this code to a GitHub repository.
2. Log in to Vercel and import the project.
3. In the deployment settings, add the Environment Variables exactly as they are in your `.env` file.
4. Click **Deploy**.

## Security Rules (Firestore)

Ensure your Firestore security rules allow read/write access for authenticated admins. Example:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
       // Allow users to read their own doc (optional, depends on app needs)
    }
    match /feedback/{feedbackId} {
      allow read, write: if request.auth != null && get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
  }
}
```
