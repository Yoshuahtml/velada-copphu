import {db} from './api.js';
// Public account identifier only. The access key is verified by Supabase Auth.
export async function entrarConClave(clave){
 const {error}=await db.auth.signInWithPassword({email:'25-0881@copphu.unphu.edu.do',password:clave});
 if(error)throw error;
}
