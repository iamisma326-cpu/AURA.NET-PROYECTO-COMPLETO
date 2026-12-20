(function () {
    var form = document.getElementById("login");
    if (!form) return;
    var button = form.querySelector("button");
    form.addEventListener("submit", function () {
        button.disabled = true;
        button.textContent = "Ingresando…";
        form.setAttribute("aria-busy", "true");
    });
    window.addEventListener("pageshow", function () {
        button.disabled = false;
        button.textContent = "Ingresar";
        form.removeAttribute("aria-busy");
    });
}());
