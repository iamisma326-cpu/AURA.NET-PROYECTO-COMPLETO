(function () {
    var form = document.getElementById("registro");
    var salida = document.getElementById("resultado");
    var aviso = document.getElementById("cargando");
    var buscar = document.querySelector(".buscar");
    window.addEventListener("pageshow", function (e) {
        aviso.hidden = true;
        if (e.persisted && salida) location.reload();
    });
    if (!form || !salida) {
        window.addEventListener("beforeunload", function () { aviso.hidden = false; });
        return;
    }
    var filas = Array.from(form.querySelectorAll(".alumno"));
    var guardar = form.querySelector("button");
    var editado = false;
    var enviando = false;
    function estado(texto, error) {
        salida.textContent = texto;
        salida.classList.toggle("error", error);
    }
    function ajustar(fila) {
        var nota = fila.querySelector(".observacion");
        if (!nota) return;
        var tardanza = fila.querySelector('input[value="T"]:checked');
        nota.hidden = nota.disabled = !tardanza;
        if (!tardanza) nota.value = "";
    }
    filas.forEach(ajustar);
    if (sessionStorage.getItem("auraGuardado") === location.pathname) {
        estado("Asistencias guardadas.", false);
        sessionStorage.removeItem("auraGuardado");
    }
    form.addEventListener("input", function (e) {
        ajustar(e.target.closest("tr"));
        editado = true;
        estado("Cambios sin guardar", false);
    });
    window.addEventListener("beforeunload", function (e) {
        if (editado) { e.preventDefault(); e.returnValue = ""; }
    });
    function filtrar() {
        var q = buscar.elements.buscar.value.trim().toLocaleLowerCase();
        var cantidad = 0;
        filas.forEach(function (fila) {
            var nombre = (fila.cells[1].textContent + " " + fila.cells[2].textContent).toLocaleLowerCase();
            fila.hidden = !nombre.includes(q) && fila.cells[3].textContent !== q;
            if (!fila.hidden) cantidad++;
        });
        estado(q ? (cantidad ? cantidad + " coincidencias. Se guarda todo el grupo." : "Sin coincidencias en este grupo.") :
            (editado ? "Cambios sin guardar" : ""), false);
    }
    buscar.addEventListener("submit", function (e) { e.preventDefault(); filtrar(); });
    buscar.elements.buscar.addEventListener("input", filtrar);
    form.addEventListener("submit", async function (e) {
        e.preventDefault();
        if (enviando) return;
        var falta = filas.find(function (f) { return f.querySelector(".marcas") && !f.querySelector(":checked"); });
        if (falta) {
            buscar.elements.buscar.value = "";
            filtrar();
            falta.querySelector("input[type=radio]").focus();
            estado("Falta marcar a " + falta.cells[1].textContent + " " + falta.cells[2].textContent + ".", true);
            return;
        }
        var cuerpo = new FormData(form);
        enviando = true;
        var controles = Array.from(form.querySelectorAll("input:enabled, button"));
        controles.forEach(function (c) { c.disabled = true; });
        estado("Guardando…", false);
        try {
            var r = await fetch(form.action, { method: "POST", body: cuerpo, redirect: "error" });
            var datos = await r.json();
            if (!r.ok) { estado(datos.mensaje, true); return; }
            editado = false;
            sessionStorage.setItem("auraGuardado", location.pathname);
            location.reload();
        } catch (error) {
            estado("No se pudo confirmar el guardado. Comprueba tu sesión y la versión guardada antes de reintentar.", true);
        } finally {
            enviando = false;
            controles.forEach(function (c) { c.disabled = false; });
        }
    });
}());
