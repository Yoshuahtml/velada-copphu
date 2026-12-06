import './evento.css';
import QRCode from 'qrcode';
export function token(){return [...crypto.getRandomValues(new Uint8Array(32))].map(n=>n.toString(16).padStart(2,'0')).join('');}
export function parseToken(value){const text=value.trim().replace(/^COPPHU:/,'');if(!/^[a-f0-9]{64}$/.test(text))throw Error('Este código no es un pase COPPHU válido.');return text;}
export async function mostrarPase(value,root){
 root.replaceChildren();
 const image=document.createElement('img');image.alt='Pase QR familiar';image.width=300;image.height=300;
 image.src=await QRCode.toDataURL('COPPHU:'+value,{width:900,margin:4,errorCorrectionLevel:'M'});
 const download=document.createElement('a');download.textContent='Descargar mi pase QR';download.className='primary';download.href=image.src;download.download='pase-copphu.png';
 const print=document.createElement('button');print.type='button';print.className='secondary';print.textContent='Imprimir pase';print.onclick=()=>window.print();
 const note=document.createElement('p');note.textContent='Guarda este QR y muéstralo en la entrada. Es un pase para toda tu familia; no lo compartas públicamente.';
 const title=document.createElement('h3');title.textContent='Antes de cerrar, guarda tu pase';const steps=document.createElement('p');steps.textContent='Descárgalo ahora o haz una captura. El día de la velada, muéstralo en la puerta para registrar la asistencia de tu familia.';root.append(title,steps,image,download,print,note);
}
