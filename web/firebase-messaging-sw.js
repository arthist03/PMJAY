// Give the service worker access to Firebase Messaging.
// Note: this is the Firebase Messaging service worker required for FCM on web.
// Version should match or be compatible with the Firebase JS SDK used by FlutterFire.
importScripts("https://www.gstatic.com/firebasejs/11.6.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/11.6.1/firebase-messaging-compat.js");

// Initialize the Firebase app in the service worker
firebase.initializeApp({
  apiKey: "AIzaSyD0XmbN5RffFyO2G4ZmgR6ki-w9KpLYJ_0",
  appId: "1:75260101878:web:0dcbaeb578028ff8c658d7",
  messagingSenderId: "75260101878",
  projectId: "findnclaim",
  authDomain: "findnclaim.firebaseapp.com",
  storageBucket: "findnclaim.firebasestorage.app",
});

// Retrieve an instance of Firebase Messaging so that it can handle background messages.
const messaging = firebase.messaging();

// Handle background messages
messaging.onBackgroundMessage((payload) => {
  const notificationTitle = payload.notification?.title || "MediPackages";
  const notificationOptions = {
    body: payload.notification?.body || "",
    icon: "/icons/Icon-192.png",
    badge: "/icons/Icon-192.png",
  };
  return self.registration.showNotification(notificationTitle, notificationOptions);
});
