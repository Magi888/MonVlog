/* global tizen */
(function () {
  'use strict';

  var START_URL = 'https://monvlog.promon-solutions.com/tv?src=tizen';
  var statusEl = document.getElementById('status');
  var retryEl = document.getElementById('retry');
  var redirected = false;

  function setStatus(text) {
    if (statusEl) statusEl.textContent = text;
  }

  function exitApp() {
    try {
      if (window.tizen && tizen.application) {
        tizen.application.getCurrentApplication().exit();
        return;
      }
    } catch (err) {
      console.log('exit failed: ' + err);
    }
    window.close();
  }

  function registerRemoteKeys() {
    if (!window.tizen || !tizen.tvinputdevice) return;
    var keys = [
      'MediaPlayPause',
      'MediaPlay',
      'MediaPause',
      'MediaStop',
      'MediaFastForward',
      'MediaRewind'
    ];
    try {
      if (tizen.tvinputdevice.registerKeyBatch) {
        tizen.tvinputdevice.registerKeyBatch(keys);
        return;
      }
    } catch (err) {
      console.log('registerKeyBatch failed: ' + err);
    }
    for (var i = 0; i < keys.length; i++) {
      try {
        tizen.tvinputdevice.registerKey(keys[i]);
      } catch (e) {
        console.log('registerKey ' + keys[i] + ' failed: ' + e);
      }
    }
  }

  function openHostedApp() {
    redirected = true;
    setStatus('MonVlog ачаалж байна…');
    window.location.replace(START_URL);
  }

  function showRetry(message) {
    redirected = false;
    setStatus(message);
    if (retryEl) {
      retryEl.hidden = false;
      retryEl.focus();
    }
  }

  function probeThenOpen() {
    setStatus('Сүлжээ шалгаж байна…');
    if (retryEl) retryEl.hidden = true;

    var finished = false;
    var timer = setTimeout(function () {
      if (finished) return;
      finished = true;
      // CORS / TV fetch quirks should not block launch — try the hosted URL.
      openHostedApp();
    }, 4000);

    try {
      fetch(START_URL, { method: 'GET', cache: 'no-store', mode: 'no-cors' })
        .then(function () {
          if (finished) return;
          finished = true;
          clearTimeout(timer);
          openHostedApp();
        })
        .catch(function () {
          if (finished) return;
          finished = true;
          clearTimeout(timer);
          showRetry('Сүлжээнд холбогдож чадсангүй. Интернэтээ шалгаад дахин оролдоно уу.');
        });
    } catch (err) {
      if (finished) return;
      finished = true;
      clearTimeout(timer);
      openHostedApp();
    }
  }

  document.addEventListener('keydown', function (event) {
    var code = event.keyCode;
    if (code === 10009) {
      // Return / Back on the splash: leave the app.
      event.preventDefault();
      exitApp();
      return;
    }
    if (code === 13 && retryEl && !retryEl.hidden) {
      event.preventDefault();
      probeThenOpen();
    }
  });

  document.addEventListener('tizenhwkey', function (event) {
    if (event.keyName === 'back') {
      exitApp();
    }
  });

  if (retryEl) {
    retryEl.addEventListener('click', probeThenOpen);
  }

  window.addEventListener('load', function () {
    registerRemoteKeys();
    probeThenOpen();
  });
})();
