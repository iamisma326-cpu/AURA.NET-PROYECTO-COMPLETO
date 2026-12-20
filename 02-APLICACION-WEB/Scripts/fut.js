document.querySelectorAll("article form").forEach(function(form){
    form.addEventListener("submit",function(e){
        var file=form.querySelector("input[type=file]");
        if(file && file.files.length && file.files[0].size>2097152){
            e.preventDefault();
            window.alert("El justificante supera los 2 MiB.");
        }else if(form.dataset.confirmar && !window.confirm(form.dataset.confirmar)){
            e.preventDefault();
        }else if(form.dataset.enviado){
            e.preventDefault();
        }else{
            form.dataset.enviado="1";
            form.setAttribute("aria-busy","true");
        }
    });
});
