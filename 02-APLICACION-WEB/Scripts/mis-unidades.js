(() => {
    const boton = document.getElementById("consultar-api");
    const raiz = boton.dataset?.raiz || "/";
    const estado = document.getElementById("estado-api");
    const lista = document.getElementById("unidades-api");

    boton.addEventListener("click", async () => {
        boton.disabled = true;
        lista.replaceChildren();
        estado.textContent = "Consultando…";
        const control = new AbortController();
        const limite = setTimeout(() => control.abort(), 15000);
        try {
            const respuesta = await fetch(raiz + "api/mis-unidades", {
                credentials: "same-origin", cache: "no-store", redirect: "error",
                headers: { Accept: "application/json" }, signal: control.signal
            });
            if (respuesta.status === 401) {
                estado.textContent = "La sesión venció. Vuelve a iniciar sesión.";
                return;
            }
            if (respuesta.status === 403) {
                estado.textContent = "Tu cuenta no tiene acceso a esta consulta.";
                return;
            }
            if (!respuesta.ok) throw new Error();
            const { unidades } = await respuesta.json();
            if (!Array.isArray(unidades) || !unidades.every(u =>
                Number.isInteger(u.id) && u.id > 0 && typeof u.nombre === "string")) throw new Error();
            for (const unidad of unidades) {
                const fila = document.createElement("li");
                const enlace = document.createElement("a");
                enlace.href = raiz + "docente/unidades/" + unidad.id;
                enlace.textContent = unidad.nombre;
                fila.append(enlace);
                lista.append(fila);
            }
            estado.textContent = unidades.length ? "HTTP 200 · Unidades recibidas: " + unidades.length
                : "No tienes unidades asignadas.";
        } catch {
            estado.textContent = "No se pudo completar la consulta. Vuelve a intentarlo.";
        } finally {
            clearTimeout(limite);
            boton.disabled = false;
        }
    });
})();

