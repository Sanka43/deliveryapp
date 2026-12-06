/* Applies the saved light/dark theme before first paint (no flash). Shared by index.html and dashboard.html. */
(function () {
  var theme = "light";
  try {
    var stored = localStorage.getItem("mnd_admin_theme");
    if (stored === "dark" || stored === "light") theme = stored;
  } catch (_) {}
  document.documentElement.setAttribute("data-theme", theme);
  var meta = document.querySelector('meta[name="theme-color"]');
  if (meta) meta.setAttribute("content", theme === "dark" ? "#061826" : "#e8f0f9");
})();
