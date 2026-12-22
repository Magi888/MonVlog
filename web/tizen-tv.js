/* Samsung Tizen TV remote helpers for the hosted Flutter web shell.
   Loaded from web/index.html. No-ops in desktop Chrome / phones. */
(function () {
  'use strict';

  var ua = navigator.userAgent || '';
  var search = window.location.search || '';
  var isTizen =
    /Tizen/i.test(ua) ||
    /SMART-TV/i.test(ua) ||
    search.indexOf('src=tizen') !== -1;

  if (!isTizen) return;

  document.documentElement.classList.add('tizen-tv');

  var viewport = document.querySelector('meta[name="viewport"]');
  if (viewport) {
    viewport.setAttribute(
      'content',
      'width=1920, initial-scale=1.0, maximum-scale=1.0, user-scalable=no'
    );
  }

  function isRootTvPath() {
    var path = (location.pathname || '/').replace(/\/+$/, '') || '/';
    return path === '/' || path === '/tv' || path === '/home' || path === '/splash';
  }

  function onBack(event) {
    if (isRootTvPath()) {
      // Let the TV runtime close the app from the home rail.
      return;
    }
    event.preventDefault();
    if (window.history.length > 1) {
      window.history.back();
    }
  }

  document.addEventListener(
    'keydown',
    function (event) {
      if (event.keyCode === 10009 || event.key === 'XF86Back') {
        onBack(event);
      }
    },
    true
  );

  document.addEventListener('tizenhwkey', function (event) {
    if (event.keyName === 'back') {
      if (!isRootTvPath() && window.history.length > 1) {
        window.history.back();
      }
    }
  });
})();
