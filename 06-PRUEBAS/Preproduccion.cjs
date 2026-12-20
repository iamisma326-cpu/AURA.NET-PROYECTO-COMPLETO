const {chromium}=require(process.env.AURA_QA_PW);
const assert=require('node:assert/strict'),fs=require('fs'),crypto=require('crypto');
const out=process.env.AURA_QA_DIR,base='https://localhost:44364/aura';
const admin=process.env.AURA_QA_LOGIN;
delete process.env.AURA_QA_LOGIN;
const clave=process.env.AURA_QA_PERSONA,id=881201;delete process.env.AURA_QA_PERSONA;
const fecha=new Intl.DateTimeFormat('sv-SE',{timeZone:'America/Lima'}).format(new Date());
const visual=[],errors=[];
async function vista(p,n){
 for(const width of [320,375,768,1366]){
  await p.setViewportSize({width,height:width<500?800:900});
  await p.evaluate(async()=>{await document.fonts.ready;await Promise.all(document.getAnimations().filter(x=>x.effect.getTiming().iterations!==Infinity).map(x=>x.finished.catch(()=>{})))});
  const datos=await p.evaluate(()=>({
   codificacion:/Ã|Â·|â†/.test(document.body.innerText),ancho:document.documentElement.scrollWidth,
   idioma:document.documentElement.lang,
   contraste:(()=>{
    function lum(rgb){return rgb.slice(0,3).map(x=>x/255).map(x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4).reduce((v,x,i)=>v+x*[.2126,.7152,.0722][i],0)}
    const bajos=[];
    for(const x of document.querySelectorAll('button,a,label,th,td,p,h1,h2,small,summary')){
     if(!x.getClientRects().length||!x.textContent.trim())continue;
     const c=getComputedStyle(x);
     let parent=x,bg;
     while(parent){const st=getComputedStyle(parent);if(st.backgroundImage!=='none')break;
      const v=st.backgroundColor.match(/[\d.]+/g)?.map(Number);
      if(v?.length===3){bg=lum(v);break}
      parent=parent.parentElement;
     }
     if(bg===undefined)continue;
     const fg=lum(c.color.match(/[\d.]+/g).map(Number));
     const ratio=(Math.max(fg,bg)+.05)/(Math.min(fg,bg)+.05);
     const grande=parseFloat(c.fontSize)>=(Number(c.fontWeight)>=700?18.66:24);
     if(ratio<(grande?3:4.5))bajos.push(x.tagName+' '+x.className+' '+c.color+' '+ratio.toFixed(2));
    }
    return [...new Set(bajos)]
   })(),
   sinNombre:[...document.querySelectorAll('button,input:not([type=hidden]),select,textarea')].filter(x=>x.checkVisibility()&&x.getClientRects().length&&!x.labels?.length&&!x.innerText.trim()&&!x.getAttribute('aria-label')&&!x.getAttribute('aria-labelledby')).map(x=>x.name||x.id),
   imagenes:[...document.images].filter(x=>!x.naturalWidth||!x.hasAttribute('alt')).length,
   fuera:[...document.querySelectorAll('a[href],form[action],script[src],link[rel=stylesheet]')].filter(x=>!(x.href||x.action||x.src).startsWith(location.origin+'/aura/')).length
  }));
  visual.push({n,width,...datos});
  await p.screenshot({path:out+'/'+n+'-'+width+'.png',fullPage:true,animations:'disabled'});
 }
 console.log('VISTA',n,JSON.stringify(visual.slice(-4).filter(x=>x.codificacion||x.ancho>x.width+1||x.fuera||x.imagenes||x.sinNombre.length)));
 fs.writeFileSync(out+'/visual.json',JSON.stringify(visual,null,2));
}
async function ir(p,path){
 console.log(path);const r=await p.goto(base+path);
 if(r.status()!==200)throw Error(path+' HTTP '+r.status());
}
async function enviar(p,selector,campos={},boton='button'){
 const f=p.locator(selector).first();
 for(const [name,v] of Object.entries(campos)){
  const x=f.locator('[name="'+name+'"]').first();
  if(await x.evaluate(e=>e.tagName==='SELECT'))await x.selectOption(String(v));
  else await x.fill(String(v));
 }
 const [r]=await Promise.all([p.waitForNavigation(),f.locator(boton).first().click()]);
 if(r.status()!==200)throw Error(selector+' HTTP '+r.status());
}
async function login(p,user,pass){
 await ir(p,'/cuenta/login');
 await enviar(p,'form#login',{correo:user+'@aura.test',clave:pass});
 assert(!p.url().includes('/cuenta/login'),'login '+user);
}
(async()=>{
 const browser=await chromium.launch({channel:'msedge',headless:true});
 console.log('Edge',browser.version());
 try{
 async function pagina(){
  const p=await browser.newPage();
  p.setDefaultTimeout(90000);p.setDefaultNavigationTimeout(90000);
  p.on('dialog',d=>d.accept());
  p.on('pageerror',e=>errors.push(e.name));
  p.on('response',r=>{if(r.status()>=400)console.log('HTTP',r.status(),new URL(r.url()).pathname)});
  return p;
 }
 const a=await pagina();
 async function salir(p){
   await enviar(p,'form[action$="/cuenta/salir"]');
   assert(p.url().includes('/cuenta/login'));
   const resp=await p.request.get(base+'/api/mis-unidades',{maxRedirects:0});
   assert.equal(resp.status(),401);
   console.log('OK cierre y revocación');
 }
 if(process.env.AURA_REINICIO==='1'){
  await login(a,'admin',admin);
  await ir(a,'/admin/reportes');
  assert((await a.locator('body').innerText()).includes('Unidad QA8'));
  await ir(a,'/academia?modulo=auditoria');
  assert((await a.locator('body').innerText()).includes('881202'));
  await salir(a);
  const p=await pagina();
  await login(p,'docenteqa8',clave);
  const api=await p.request.get(base+'/api/mis-unidades');
  assert.equal(api.status(),200);
  assert((await api.json()).unidades.some(x=>x.id===id));
  await ir(p,'/docente/reportes/'+id+'/1');
  assert((await p.locator('body').innerText()).includes('QA8'));
  await salir(p);
  const q=await pagina();
  await login(q,'alumnoqa8',clave);
  await ir(q,'/alumno/asistencias/'+id+'/1');
  assert((await q.locator('body').innerText()).includes('FJ'));
  await ir(q,'/fut');
  assert((await q.locator('body').innerText()).includes('Aplicada'));
  const adj=await q.locator('a[href*="/fut/descargar/"]').first().getAttribute('href');
  assert.equal((await q.request.get(new URL(adj,base).href)).status(),200);
  await salir(q);
  console.log('OK persistencia de los tres roles tras reinicio de IIS Express');
  return;
 }
 await ir(a,'/cuenta/login');
 await vista(a,'login');
 await a.keyboard.press('Tab');
 assert(await a.evaluate(()=>document.activeElement!==document.body));
 await a.locator('form#login button').click();
 assert(await a.locator('#correo').evaluate(el=>!el.validity.valid));
 await login(a,'admin',admin);
 await vista(a,'admin');
 for(const ruta of ['/BD_AURA_PRIVADO.bak','/03-BASE-DE-DATOS/Demo012.bak','/Web.config']){
   const res=await a.request.get(base+ruta,{maxRedirects:0});
   assert([403,404].includes(res.status()),'Protección de archivos '+res.status());
 }
 console.log('OK web sin acceso a copias o Web.config');
 await ir(a,'/academia');
 await vista(a,'academia');
 if(process.env.AURA_QA_SOLO==='1')return;
 async function crear(m,datos={},codigo=id){
  if(m==='horarios'||m==='sesiones'||m==='matriculas'||m==='grupos'||m==='asignaciones'||m==='periodos'){
   const result=await a.evaluate(async ({m,datos,codigo})=>{
    const token=document.querySelector('[name=__RequestVerificationToken]').value;
    let revision=document.querySelector('[name=revision]')?.value;
    if(!window.qaRevision) {
     const response=await fetch('/aura/academia');
     revision=new DOMParser().parseFromString(await response.text(),'text/html').querySelector('[name=revision]').value;
    }
    const data=new URLSearchParams({__RequestVerificationToken:token,modulo:m,operacion:'crear',confirmar:'true',codigo,...datos,revision:window.qaRevision||revision});
    const res=await fetch('/aura/academia/guardar',{method:'POST',body:data});
    const doc=new DOMParser().parseFromString(await res.text(),'text/html');
    window.qaRevision=doc.querySelector('[name=revision]')?.value;
    return doc.querySelector('[role=status]')?.textContent||String(res.status);
   },{m,datos,codigo});
   assert(result.includes('Cambio registrado'),m+' '+result);
   console.log('OK',m,codigo);return;
  }
  await ir(a,'/academia?modulo='+m);
  await a.check('input[name=confirmar]');
  await enviar(a,'form.academia',{operacion:'crear',codigo,...datos});
  const mensaje=await a.locator('[role=status]').first().innerText();
  if(!mensaje.includes('Cambio registrado'))throw Error(m+' '+mensaje);
  console.log('OK',m,codigo);
 }
 async function alta(m,user,nombre){
  await crear(m,{nombre,correo:user+'@aura.test',...(m==='estudiantes'?{apellido:'Prueba'}:{})});
  const codigo=await a.locator('code').textContent();
  const p=await pagina();
  await ir(p,'/academia/acceso');
  await enviar(p,'form.academia',{codigo,clave,repetir:clave});
  return p;
 }
 const d=await alta('docentes','docenteqa8','Docente Ensayo');
 const e=await alta('estudiantes','alumnoqa8','Alumno');
 await crear('periodos',{nombre:'Periodo QA8',fecha});
 await ir(a,'/admin/unidades');
 await a.locator('details:has(form[action$="/admin/guardar"]) summary').click();
 await enviar(a,'form[action$="/admin/guardar"]',{codigo:id,valor:'Unidad QA8',estado:'false'});
 assert((await a.locator('body').innerText()).includes('Cambio guardado'));
 await crear('asignaciones',{vinculo:id});
 await crear('grupos',{nombre:'Grupo QA8',Programa:1,Periodo:id,Docente:id,Unidad:id});
 await crear('matriculas',{vinculo:id});
 for(let i=0;i<3;i++){
  await crear('horarios',{inicio:'0'+(i+1)+':11',fin:'0'+(i+1)+':51'},id+i);
  await crear('sesiones',{nombre:'Clase '+i,Grupo:id,Horario:id+i,fecha},id+i);
 }
 await login(d,'docenteqa8',clave);
 await vista(d,'docente');
 await ir(d,'/docente/dashboard');
 await d.locator('#consultar-api').click();
 await d.locator('#unidades-api a').first().waitFor();
 await vista(d,'api');
 const semana='/docente/unidades/'+id+'/grupo/'+id+'/semana/1';
 await ir(d,semana);
 const dia=await d.locator('a.dia').first().getAttribute('href');
 for(let i=0;i<3;i++){
  await ir(d,dia.replace('/aura','')+'/sesion/'+(id+i));
  const marca='PFT'[i];
  await d.locator('input[name=marca_'+id+'][value='+marca+']').evaluate(el=>el.click());
  if(i===2)await d.fill('[name=nota_'+id+']','Transporte de prueba');
  const [saved]=await Promise.all([d.waitForResponse(r=>r.request().method()==='POST'),d.click('form#registro button')]);
  assert(saved.ok(),'guardar '+marca+' '+saved.status());
  await d.waitForFunction(()=>document.querySelector('#resultado')?.textContent.includes('guardadas'),null,{timeout:60000});
  console.log('OK registro',marca);
 }
 await login(e,'alumnoqa8',clave);
 await vista(e,'estudiante');
 const historial='/alumno/asistencias/'+id+'/1';
 await ir(e,historial);
 let texto=await e.locator('body').innerText();
 for(const x of ['Presente','Falta','Tardanza'])assert(texto.includes(x),x);
 await vista(e,'asistencias');
 await ir(e,'/fut/nueva/'+(id+1));
 await vista(e,'fut');
 await e.setInputFiles('input[name=archivo]',require('path').join(__dirname,'..','02-APLICACION-WEB','Content','logo.png'));
 await enviar(e,'form[action*="/fut/enviar/"]',{texto:'Justificación de ensayo'});
 await ir(a,'/fut');
 await vista(a,'decision-fut');
 const archivo=await a.locator('a[href*="/fut/descargar/"]').first().getAttribute('href');
 const descargado=await a.request.get(new URL(archivo,base).href);
 assert.equal(descargado.status(),200);
 assert.equal((await descargado.body()).subarray(1,4).toString(),'PNG');
 assert.equal((await d.request.get(new URL(archivo,base).href)).status(),403);
 console.log('OK adjunto PNG titular y autorización');
 await enviar(a,'form[action*="/fut/decidir/"]',{texto:'Conforme'},'button[value=Aprobar]');
 await ir(d,'/fut');
 await vista(d,'aplicar-fj');
 await enviar(d,'form[action*="/fut/aplicar/"]');
 await ir(e,historial);
 const nuevo=await e.locator('body').innerText();
 assert(nuevo.includes('FJ')&&nuevo.includes('Justificada'));
 assert(/33[.,]33\s*%/.test(texto)&&/\b0\s*%/.test(nuevo),'estadísticas');
 console.log('Porcentajes antes/después',texto.match(/[\d.,]+\s*%/g),nuevo.match(/[\d.,]+\s*%/g));
 await ir(d,'/docente/reportes/'+id+'/1');
 await vista(d,'reportes');
 const [file]=await Promise.all([d.waitForEvent('download'),d.click('button[value=excel]')]);
 await file.saveAs(out+'/reporte.xlsx');
 await enviar(d,'form:has(button[value=enviar])',{},'button[value=enviar]');
 await ir(a,'/admin/reportes');
 assert((await a.locator('body').innerText()).includes('Unidad QA8'));
 console.log('OK bandeja',errors);
 if(process.env.AURA_QA_VISTAS!=='0'){
  async function revisar(p,rutas){
   for(const [nombre,url] of rutas){
    await ir(p,url);
    await vista(p,nombre);
   }
  }
  await Promise.all([
   revisar(a,[
    ...['docentes','estudiantes','periodos','grupos','matriculas','asignaciones','horarios','sesiones','roles','auditoria'].map(m=>['gestion-'+m,'/academia?modulo='+m]),
    ...['docentes','estudiantes','programas','unidades','grupos','asignaciones','reportes'].map(m=>['admin-'+m,'/admin/'+m]),
    ['admin-fut','/fut']]),
   revisar(d,[['unidades','/docente/unidades'],['curso','/docente/unidades/'+id],['semana',semana],['dia',dia.replace('/aura','')],['registro',dia.replace('/aura','')+'/sesion/'+id],['alertas','/fut'],['resumen','/docente/reportes']]),
   revisar(e,[['cursos','/alumno/cursos'],['calendario','/alumno/cursos/'+id],['historial','/alumno/asistencias'],['seguimiento','/fut']])
  ]);
  const acceso=await pagina();
  await ir(acceso,'/academia/acceso');
  await vista(acceso,'recuperacion');
  await ir(acceso,'/cuenta/login');
  await enviar(acceso,'form#login',{correo:'desconocido@aura.test',clave:crypto.randomUUID()});
  await vista(acceso,'error-login');
  await ir(a,'/admin/reportes');
  const href=await a.locator('a[href*="/admin/reportes/"]').first().getAttribute('href');
  await ir(a,href.replace('/aura',''));
  assert((await a.locator('body').innerText()).includes('Ningún estudiante alcanzó'));
  await vista(a,'reporte-recibido');
 }
 await Promise.all([salir(d),salir(e),salir(a)]);
 assert.equal(errors.length,0);
 }finally{await browser.close()}
})().catch(e=>{console.error(e.stack.split('Call log')[0].slice(0,300));process.exitCode=1});









