const {chromium}=require(process.env.AURA_QA_PW);
const assert=require('node:assert/strict'),fs=require('fs'),crypto=require('crypto');
const out=process.env.AURA_QA_DIR,base='https://localhost:44364/aura';
const admin=process.env.AURA_QA_LOGIN;
delete process.env.AURA_QA_LOGIN;
const clave=crypto.randomBytes(24).toString('hex'),id=881201;
const fecha=new Intl.DateTimeFormat('sv-SE',{timeZone:'America/Lima'}).format(new Date());
const visual=[],errors=[];
async function vista(p,n){
 for(const width of [320,375,768,1366]){
  await p.setViewportSize({width,height:width<500?800:900});
  await p.evaluate(()=>document.fonts.ready);
  const datos=await p.evaluate(()=>({
   codificacion:/Ã|Â·|â†/.test(document.body.innerText),ancho:document.documentElement.scrollWidth,
   idioma:document.documentElement.lang,
   sinNombre:[...document.querySelectorAll('button,input:not([type=hidden]),select,textarea')].filter(x=>x.checkVisibility()&&x.getClientRects().length&&!x.labels?.length&&!x.innerText.trim()&&!x.getAttribute('aria-label')&&!x.getAttribute('aria-labelledby')).map(x=>x.name||x.id),
   imagenes:[...document.images].filter(x=>!x.naturalWidth||!x.hasAttribute('alt')).length,
   fuera:[...document.querySelectorAll('a[href],form[action],script[src],link[rel=stylesheet]')].filter(x=>!(x.href||x.action||x.src).startsWith(location.origin+'/aura/')).length
  }));
  visual.push({n,width,...datos});
  await p.screenshot({path:out+'/'+n+'-'+width+'.png',fullPage:true});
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
 await ir(a,'/cuenta/login');
 await vista(a,'login');
 await a.locator('form#login button').click();
 assert(await a.locator('#correo').evaluate(el=>!el.validity.valid));
 await login(a,'admin',admin);
 await vista(a,'admin');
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
  const codigo=await a.locator('code').innerText();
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
 await enviar(e,'form[action*="/fut/enviar/"]',{texto:'Justificación de ensayo'});
 await ir(a,'/fut');
 await enviar(a,'form[action*="/fut/decidir/"]',{texto:'Conforme'},'button[value=Aprobar]');
 await ir(d,'/fut');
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
 assert.equal(errors.length,0);
 }finally{await browser.close()}
})().catch(e=>{console.error(e.stack.slice(0,500));process.exitCode=1});





