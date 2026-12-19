(function () {
  var STORAGE_KEY = "toolverse_theme";
  var root = document.documentElement;
  var frame = document.getElementById("tool-frame");

  function getPreferredTheme() {
    try {
      var saved = localStorage.getItem(STORAGE_KEY);
      if (saved === "light" || saved === "dark") return saved;
    } catch (_) {}
    return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches
      ? "dark"
      : "light";
  }

  function sendTheme(theme) {
    if (frame && frame.contentWindow) {
      try {
        frame.contentWindow.postMessage({ type: "toolverse-theme", theme: theme }, window.location.origin);
      } catch (_) {}
    }
  }

  function applyTheme(theme) {
    root.setAttribute("data-theme", theme);
    var btn = document.getElementById("theme-toggle");
    if (btn) {
      btn.setAttribute("aria-label", theme === "dark" ? "Switch to light mode" : "Switch to dark mode");
      btn.textContent = theme === "dark" ? "Light" : "Dark";
    }
    sendTheme(theme);
  }

  var currentTheme = getPreferredTheme();
  applyTheme(currentTheme);

  if (frame) {
    frame.addEventListener("load", function () {
      sendTheme(root.getAttribute("data-theme") || currentTheme);
    });
  }

  var themeBtn = document.getElementById("theme-toggle");
  if (themeBtn) {
    themeBtn.addEventListener("click", function () {
      var next = (root.getAttribute("data-theme") === "dark") ? "light" : "dark";
      try { localStorage.setItem(STORAGE_KEY, next); } catch (_) {}
      applyTheme(next);
    });
  }

  var menuBtn = document.getElementById("menu-toggle");
  var nav = document.getElementById("site-nav");
  if (menuBtn && nav) {
    menuBtn.addEventListener("click", function () {
      var open = nav.classList.toggle("open");
      menuBtn.setAttribute("aria-expanded", open ? "true" : "false");
    });
  }

  var fsBtn = document.getElementById("fullscreen-toggle");
  var wrap = document.getElementById("tool-frame-wrap");
  if (fsBtn && wrap) {
    fsBtn.addEventListener("click", function () {
      if (!document.fullscreenElement) {
        if (wrap.requestFullscreen) wrap.requestFullscreen();
      } else if (document.exitFullscreen) {
        document.exitFullscreen();
      }
    });
  }
})();
