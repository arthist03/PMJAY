{{flutter_js}}
{{flutter_build_config}}

// ── PWA Auto-Update System ──
// Ensures home-screen users always get the latest version

(function setupAutoUpdate() {
  if (!('serviceWorker' in navigator)) return;

  // Check for updates every 60 seconds while the app is open
  var UPDATE_CHECK_INTERVAL = 60 * 1000;

  navigator.serviceWorker.addEventListener('controllerchange', function () {
    // New service worker has taken over — reload to get fresh content
    window.location.reload();
  });

  // When a waiting service worker is found, tell it to activate immediately
  function promptUpdate(registration) {
    if (registration.waiting) {
      registration.waiting.postMessage('skipWaiting');
    }
  }

  navigator.serviceWorker.ready.then(function (registration) {
    // If there's already a waiting worker on page load, activate it
    if (registration.waiting) {
      promptUpdate(registration);
    }

    // Listen for new service workers becoming available
    registration.addEventListener('updatefound', function () {
      var newWorker = registration.installing;
      if (!newWorker) return;

      newWorker.addEventListener('statechange', function () {
        if (newWorker.state === 'installed' && navigator.serviceWorker.controller) {
          // New version is ready — tell it to take over
          promptUpdate(registration);
        }
      });
    });

    // Periodically check for updates in the background
    setInterval(function () {
      registration.update().catch(function () {
        // Silently ignore update check failures (offline, etc.)
      });
    }, UPDATE_CHECK_INTERVAL);

    // Force update check when the app becomes visible again
    document.addEventListener('visibilitychange', function() {
      if (document.visibilityState === 'visible') {
        registration.update().catch(function() {});
      }
    });
  });
})();

// ── Load Flutter App ──
_flutter.loader.load({
  serviceWorker: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
  onEntrypointLoaded: async function (engineInitializer) {
    var appRunner = await engineInitializer.initializeEngine({
      renderer: "canvaskit",
      useColorEmoji: true,
    });
    await appRunner.runApp();
  }
});

