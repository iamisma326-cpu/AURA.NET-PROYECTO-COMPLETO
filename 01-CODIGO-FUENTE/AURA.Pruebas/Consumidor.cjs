// Ejecutar el mismo script del panel con DOM mínimo y fetch real contra IIS Express.
const assert = require("node:assert/strict");
const cookie = require("fs").readFileSync(0, "utf8").trim();
const solicitar = global.fetch;
function nodo() {
    return { hijos: [], append(x){this.hijos.push(x)}, replaceChildren(){this.hijos=[]},
        addEventListener(nombre, fn){this[nombre]=fn} };
}
const boton=nodo(), lista=nodo(), estado=nodo();
const elementos={"consultar-api":boton,"unidades-api":lista,"estado-api":estado};
global.document={getElementById:id=>elementos[id],createElement:nodo};
global.fetch=(ruta,opciones)=>{
    assert.equal(ruta,"/api/mis-unidades");
    assert.equal(opciones.credentials,"same-origin");
    return solicitar("https://localhost:44361"+ruta,
        {...opciones,headers:{...opciones.headers,Cookie:cookie}});
};
require("../AURA.Presentacion/Scripts/mis-unidades.js");
(async()=>{
    await boton.click();
    assert.match(estado.textContent,/HTTP 200/);
    assert.ok(lista.hijos.some(f=>f.hijos[0].href==="/docente/unidades/101" && f.hijos[0].textContent.includes("Programaci")));
    assert.ok(!lista.hijos.some(f=>f.hijos[0].href==="/docente/unidades/202"));
    global.fetch=async()=>new Response(null,{status:401});
    await boton.click();
    assert.match(estado.textContent,/sesión venció/);
    assert.equal(lista.hijos.length,0);
    global.fetch=async()=>{throw new Error()};
    await boton.click();
    assert.match(estado.textContent,/intentarlo/);
    assert.equal(boton.disabled,false);
})().catch(e=>{console.error(e.message);process.exitCode=1});
