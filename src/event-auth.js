import './styles.css';import './evento.css';import {db} from './api.js';import {entrarConClave} from './login.js';
export {db};
export const message=(text)=>{const e=document.querySelector('#error');e.textContent=text;e.hidden=!text;};
export async function gate(start,stop=()=>{}){
 let active=false;
 async function check(){
  const {data:{session}}=await db.auth.getSession();
  const {data:allowed,error}=session?await db.rpc('es_coordinador'):{data:false};
  const ok=!!session&&allowed===true&&!error;
  document.querySelector('#login').hidden=ok;document.querySelector('#workspace').hidden=!ok;
  if(ok&&!active){active=true;await start();}
  if(!ok&&active){active=false;stop();}
  if(session&&!ok)message('Esta cuenta no está autorizada para coordinar el evento.');
 }
 if(!db){message('Falta configurar Supabase.');return;}
 document.querySelector('#auth').onsubmit=async e=>{e.preventDefault();message('');const form=e.currentTarget,button=form.querySelector('button');button.disabled=true;try{const f=new FormData(form);await entrarConClave(f.get('password'));form.reset();await check();}catch{message('No se pudo iniciar sesión. Revisa la clave y la conexión. Si hiciste varios intentos, espera un minuto.');}finally{button.disabled=false;}};
 document.querySelector('#logout').onclick=async()=>{stop();await db.auth.signOut();location.reload();};
 db.auth.onAuthStateChange(()=>setTimeout(()=>check().catch(()=>message('No se pudo comprobar la sesión.')),0));
 await check();
}
