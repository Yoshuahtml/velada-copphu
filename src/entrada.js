import {asistio} from './domain.js';
import {gate,db,message} from './event-auth.js';import {parseToken,token,mostrarPase} from './pases.js';import jsQR from 'jsqr';
const result=document.querySelector('#result'),video=document.querySelector('#video');let stream,timer,busy=false,last='',lastTime=0;
function stop(){if(stream)document.querySelector('#camera-status').textContent='Cámara detenida.';clearTimeout(timer);stream?.getTracks().forEach(t=>t.stop());stream=null;video.srcObject=null;video.hidden=true;}
async function scan(value){if(busy)return;let code;try{code=parseToken(value);}catch(e){result.textContent=e.message;return;}
 if(code===last&&Date.now()-lastTime<5000)return;busy=true;result.textContent='Validando con el servidor…';
 try{const {data,error}=await db.rpc('escanear_pase',{p_token:code});if(error)throw error;last=code;lastTime=Date.now();result.textContent=({registrado:'Entrada registrada: '+data.apellidos,repetido:'Este pase ya ingresó. No se repetirá el anuncio.',invalido:'Pase no reconocido.'}[data.estado]||'Respuesta inesperada')+(data.demo?' · DEMOSTRACIÓN':'');}
 catch{result.textContent='No se confirmó la entrada. Revisa Internet y vuelve a escanear.';}finally{busy=false;}}
const canvas=document.createElement('canvas'),ctx=canvas.getContext('2d',{willReadFrequently:true});
function frame(){if(!stream)return;if(!busy&&video.readyState>=2){canvas.width=640;canvas.height=Math.round(640*video.videoHeight/video.videoWidth);ctx.drawImage(video,0,0,canvas.width,canvas.height);const data=ctx.getImageData(0,0,canvas.width,canvas.height);const qr=jsQR(data.data,data.width,data.height,{inversionAttempts:'dontInvert'});if(qr)scan(qr.data);}timer=setTimeout(frame,250);}
document.querySelector('#camera').onclick=async()=>{stop();try{stream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'},width:{ideal:640}},audio:false});video.srcObject=stream;video.hidden=false;await video.play();document.querySelector('#camera-status').textContent='Cámara activa. Centra el QR dentro de la imagen.';frame();}catch{stop();message('No se pudo abrir la cámara. Permite su uso o introduce el código manualmente.');}};
document.querySelector('#stop').onclick=stop;document.querySelector('#manual').onsubmit=e=>{e.preventDefault();scan(document.querySelector('#token').value);};
window.addEventListener('pagehide',stop);document.addEventListener('visibilitychange',()=>{if(document.hidden)stop();});gate(()=>{},stop).catch(()=>message('No se pudo conectar.'));

const recovery=document.querySelector('#recovery'),recoverStatus=document.querySelector('#recover-status'),recoverResults=document.querySelector('#recover-results');
recovery.addEventListener('toggle',()=>{if(recovery.open)stop();});
let recovering=false;
document.querySelector('#recover-search').onsubmit=async e=>{
 e.preventDefault();if(recovering)return;const term=document.querySelector('#recover-name').value.trim();if(term.length<2)return;
 recovering=true;const button=document.querySelector('#recover-submit');button.disabled=true;recoverResults.replaceChildren();document.querySelector('#issued').replaceChildren();document.querySelector('#issued-family').textContent='';recoverStatus.textContent='Buscando…';
 try{
  const pattern='%'+term.replace(/[\\%_]/g,'\\$&')+'%';
  const {data,error}=await db.from('familias').select('id,apellidos,representante,hijos(nombre,grado),llegadas(id,demo)').ilike('apellidos',pattern).order('apellidos').limit(30);
  if(error)throw error;
  recoverStatus.textContent=data.length?data.length+' familias encontradas.'+(data.length===30?' Afina la búsqueda si no aparece la tuya.':''):'No encontramos familias con esos apellidos.';
  for(const family of data){
   const row=document.createElement('article');row.className='recovery-family';const heading=document.createElement('h2');heading.textContent=family.apellidos;const info=document.createElement('p');info.textContent=(family.representante||'Sin representante indicado')+' · '+family.hijos.map(h=>h.nombre+(h.grado?' ('+h.grado+')':'')).join(', ');row.append(heading,info);
   const action=document.createElement('button');action.type='button';action.className='secondary';action.disabled=asistio(family);action.textContent=asistio(family)?'Ya ingresó':'Reemitir pase';
   action.onclick=async()=>{
    if(recovering||!confirm('¿Reemitir el pase de '+family.apellidos+'? El QR anterior dejará de funcionar.'))return;
    recovering=true;button.disabled=true;action.disabled=true;recoverStatus.textContent='Emitiendo pase…';
    try{const value=token();const {error}=await db.rpc('emitir_pase',{p_token:value,p_familia:family.id});if(error)throw error;document.querySelector('#issued-family').textContent='Pase de la familia '+family.apellidos;await mostrarPase(value,document.querySelector('#issued'));recoverStatus.textContent='Pase emitido. Entrégalo a la familia para que lo guarde y úsalo en el escáner para registrar su entrada.';document.querySelector('#issued-family').scrollIntoView({block:'start'});}
    catch{recoverStatus.textContent='No se pudo completar la emisión. Comprueba la conexión y si la familia ya ingresó; vuelve a buscarla antes de intentarlo.';}
    finally{recovering=false;button.disabled=false;action.disabled=false;}
   };row.append(action);recoverResults.append(row);
  }
 }catch{recoverStatus.textContent='No pudimos buscar las familias. Revisa Internet e inténtalo de nuevo.';}
 finally{recovering=false;button.disabled=false;}
};
