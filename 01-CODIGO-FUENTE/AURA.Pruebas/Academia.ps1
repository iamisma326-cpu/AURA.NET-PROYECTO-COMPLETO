if(!$Ensayo -or !$Regresion){throw 'Solo ensayo aislado'}
foreach($modulo in 'docentes','estudiantes','periodos','grupos','matriculas','asignaciones','horarios','sesiones'){
    $consulta=Solicitar "/academia?modulo=$modulo"
    Verificar ($consulta.StatusCode -eq 200 -and $consulta.Content.Contains('name="revision"')) "Listado $modulo"
}
Verificar ((Solicitar '/academia/guardar' @{modulo='docentes'}).StatusCode -eq 400) 'Academia exige token'
$alta=@{modulo='docentes';operacion='crear';codigo=887766;nombre='Docente Ensayo';correo='alta887766@aura.test';confirmar='true'
    revision=[regex]::Match($consulta.Content,'name="revision" value="(\d+)"').Groups[1].Value
    __RequestVerificationToken=(Token $consulta)}
$creado=Solicitar '/academia/guardar' $alta
$unico=[regex]::Match($creado.Content,'<code>([A-F0-9]{64})</code>').Groups[1].Value
Verificar ($unico.Length -eq 64) 'Alta docente con código privado'
Verificar ((Solicitar '/academia/guardar' $alta).Content.Contains('Otro administrador')) 'Rechaza revisión anterior'
$original=$script:sesion
try {
 $script:sesion=New-Object Microsoft.PowerShell.Commands.WebRequestSession
 $acceso=Solicitar '/academia/acceso'
 $claveQA=[guid]::NewGuid().ToString()
 $datos=@{codigo=$unico;clave=$claveQA;repetir=$claveQA;__RequestVerificationToken=(Token $acceso)}
 Verificar ((Solicitar '/academia/acceso' $datos).StatusCode -eq 302) 'Canje anónimo con token'
 Verificar ((Solicitar '/academia/acceso' $datos).StatusCode -eq 200) 'Código no reutilizable'
 $loginQA=Solicitar '/cuenta/login'
 $altaLogin=Solicitar '/cuenta/login' @{correo=$alta.correo;clave=$claveQA;__RequestVerificationToken=(Token $loginQA)}
 Verificar ($altaLogin.StatusCode -eq 302 -and (Solicitar '/academia').StatusCode -eq 403) 'Inicio Identity sin escalamiento'
} finally { $script:sesion=$original }
$paginaQA=Solicitar '/academia'
foreach($filaQA in @(
 @{modulo='periodos';nombre='Periodo de ensayo';fecha='2031-01-01'},
 @{modulo='horarios';inicio='01:17';fin='02:17'},
 @{modulo='asignaciones';vinculo=101},
 @{modulo='grupos';nombre='Sección de prueba';programa=1;periodo=887766;docente=887766;unidad=101},
 @{modulo='grupos';operacion='desactivar';programa='';periodo='';docente='';unidad=''},
 @{modulo='grupos';operacion='activar'},
 @{modulo='estudiantes';nombre='Estudiante';apellido='Ensayo';correo='est887766@aura.test'},
 @{modulo='matriculas';vinculo=887766},
 @{modulo='sesiones';nombre='Sesión de prueba';grupo=887766;horario=887766;fecha='2031-01-02'},
 @{modulo='sesiones';operacion='editar';nombre='Tema actualizado';grupo='';horario=''},
 @{modulo='estudiantes';operacion='recuperar'}
)){
 $filaQA.codigo=887766
 if(!$filaQA.operacion){$filaQA.operacion='crear'}
 $filaQA.confirmar='true'
 $filaQA.revision=[regex]::Match($paginaQA.Content,'name="revision" value="(\d+)"').Groups[1].Value
 $filaQA.__RequestVerificationToken=Token $paginaQA
 $paginaQA=Solicitar '/academia/guardar' $filaQA
 Verificar ($paginaQA.Content.Contains('Cambio registrado.')) "Formulario $($filaQA.modulo) $($filaQA.operacion)"
}

foreach($apartado in 'roles','auditoria'){
 $lectura=Solicitar "/academia?modulo=$apartado"
 Verificar ($lectura.StatusCode -eq 200 -and !$lectura.Content.Contains('action="/academia/guardar"')) "Consulta protegida $apartado"
 Verificar ((Solicitar '/academia/guardar' @{modulo=$apartado;__RequestVerificationToken=(Token $lectura)}).StatusCode -eq 403) "Sin edición directa $apartado"
}
