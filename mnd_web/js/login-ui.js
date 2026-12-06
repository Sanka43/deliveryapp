(function () {
  var eye = document.getElementById("login-eye");
  var pass = document.getElementById("login-pass");
  if (!eye || !pass) return;
  eye.addEventListener("click", function () {
    var show = pass.type === "password";
    pass.type = show ? "text" : "password";
    eye.textContent = show ? "Hide" : "Show";
    eye.setAttribute("aria-label", show ? "Hide password" : "Show password");
  });
})();
