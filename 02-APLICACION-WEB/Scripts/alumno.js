(function () {
    var aviso = document.getElementById("cargando");
    document.querySelectorAll("aside nav a.actual, .selector a.elegida").forEach(function (link) {
        link.setAttribute("aria-current", "page");
    });
    window.addEventListener("beforeunload", function () { aviso.hidden = false; });
    window.addEventListener("pageshow", function (event) {
        aviso.hidden = true;
        if (event.persisted) window.location.reload();
    });
}());
