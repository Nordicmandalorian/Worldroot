// Deploy ONLY as a Supabase Edge Function. Never put service keys in the website.
import { createClient } from 'npm:@supabase/supabase-js@2.120.0';
const origin='https://theworldroot.com';
const cors={'Access-Control-Allow-Origin':origin,'Access-Control-Allow-Headers':'authorization, apikey, content-type, x-client-info','Access-Control-Allow-Methods':'POST, OPTIONS','Vary':'Origin','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'};
const reply=(status:number,body:Record<string,unknown>)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json'}});
function key(modern:string,legacy:string){try{const v=JSON.parse(Deno.env.get(modern)||'{}').default;if(typeof v==='string'&&v)return v;}catch{/* legacy fallback */}return Deno.env.get(legacy)||'';}
const auth={persistSession:false,autoRefreshToken:false,detectSessionInUrl:false};
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
Deno.serve(async(req:Request)=>{
 if(req.headers.get('Origin')!==origin)return reply(403,{message:'Use the official Worldroot domain.'});
 if(req.method==='OPTIONS')return new Response(null,{status:204,headers:cors});
 if(req.method!=='POST')return reply(405,{message:'POST required.'});
 const token=req.headers.get('Authorization')?.match(/^Bearer (\S+)$/i)?.[1];
 if(!token)return reply(401,{message:'Sign in first.'});
 try{
  const url=Deno.env.get('SUPABASE_URL')||'',publicKey=key('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
  if(!url||!publicKey)return reply(503,{message:'Account service not configured.'});
  const caller=createClient(url,publicKey,{auth,global:{headers:{Authorization:`Bearer ${token}`}}});
  const {data:identity,error:identityError}=await caller.auth.getUser(token);
  if(identityError||!identity.user)return reply(401,{message:'Sign in again.'});
  const raw=await req.text();if(raw.length>8192)return reply(413,{message:'Request too large.'});
  let input;try{input=JSON.parse(raw);}catch{return reply(400,{message:'Invalid request.'});}
  const target=input?.user_id,action=input?.action;
  if(typeof target!=='string'||!uuid.test(target)||!['avatar','reset','delete','cancel'].includes(action))return reply(400,{message:'Invalid account action.'});
  if(action==='avatar'){
   const {data:allowed,error}=await caller.rpc('wr_avatar_access',{p_user_id:target});
   if(error||allowed!==true)return reply(403,{message:'Photo unavailable.'});
   const secret=key('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');if(!secret)return reply(503,{message:'Photo service not configured.'});
   const admin=createClient(url,secret,{auth});
   const {data:photo,error:photoError}=await admin.storage.from('wr-creator-avatars').download(target+'/avatar');
   if(photoError||!photo)return reply(404,{message:'Photo unavailable.'});
   const {data:stillAllowed,error:checkError}=await caller.rpc('wr_avatar_access',{p_user_id:target});
   if(checkError||stillAllowed!==true)return reply(403,{message:'Photo unavailable.'});
   if(!['image/jpeg','image/png','image/webp'].includes(photo.type)||photo.size>5242880)return reply(415,{message:'Photo unavailable.'});
   return new Response(photo,{headers:{...cors,'Content-Type':photo.type}});
  }
  // Read-only founder authorization before password verification or privileged operations.
  const {data:profile,error:profileError}=await caller.rpc('wr_admin_profile',{p_user_id:target});
  if(profileError||!profile)return reply(403,{message:'Founder access and current policies required.'});
  if(target.toLowerCase()===identity.user.id.toLowerCase())return reply(403,{message:'Founder account is protected. Use your own password page for recovery.'});
  const email=typeof input.email==='string'?input.email.trim():'';
  if(!email||email.length>254||email.toLowerCase()!==String(profile.email||'').toLowerCase())return reply(400,{message:'Account confirmation does not match.'});
  // Explicitly disabled until owner configures the destructive-action service.
  if(action!=='reset'&&Deno.env.get('WORLDROOT_ACCOUNT_DELETION_ENABLED')!=='true')return reply(503,{message:'Permanent deletion is not enabled. Complete release testing first.'});
  const secret=key('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');
  if(action!=='reset'&&!secret)return reply(503,{message:'Account service not configured.'});
  if(action!=='reset'){
   // Reauthenticate the verified founder, not the selected creator. Never store or log passwords.
   if(input.confirm!==true||typeof input.password!=='string'||!input.password||input.password.length>1024||!identity.user.email)return reply(400,{message:'Email confirmation and founder password required.'});
   const reauth=createClient(url,publicKey,{auth});
   const {data:verified,error:verificationError}=await reauth.auth.signInWithPassword({email:identity.user.email,password:input.password});
   if(verificationError||verified.user?.id!==identity.user.id||!verified.session)return reply(401,{message:'Founder password could not be verified. No deletion started.'});
   const {error:logoutError}=await reauth.auth.signOut({scope:'local'});
   if(logoutError)return reply(503,{message:'Could not close verification session. No deletion started.'});
  }
  const {data:prepared,error:prepareError}=await caller.rpc('wr_account_prepare',{p_user_id:target,p_email:email,p_action:action});
  if(prepareError||!prepared)return reply(409,{message:prepareError?.message||'Account action rejected.'});
  const audit=async(outcome:string)=>{try{const {error}=await caller.rpc('wr_account_audit',{p_user_id:target,p_action:action,p_outcome:outcome});return !error;}catch{return false;}};
  if(action==='reset'){
   const reset=createClient(url,publicKey,{auth});
   const {error}=await reset.auth.resetPasswordForEmail(prepared.email,{redirectTo:origin+'/password.html'});
   const logged=await audit(error?'failed':'completed');
   if(error)return reply(error.status===429?429:502,{message:error.status===429?'Email rate limit reached. Wait before trying again.':'Reset could not be confirmed. Check Auth and Resend logs.'});
   return reply(200,{ok:true,message:'Password reset requested. Delivery is not confirmed.'+(logged?'':' Audit completion could not be recorded.')});
  }
  const admin=createClient(url,secret,{auth});
  // After prepare, private access is disabled and reactivation is blocked until deletion completes.
  // Recheck unused-invite status after the initial database check to reduce acceptance races.
  const {data:current,error:currentError}=await admin.auth.admin.getUserById(target);
  if(currentError||!current?.user||current.user.email?.toLowerCase()!==email.toLowerCase()||(action==='cancel'&&(!current.user.invited_at||current.user.email_confirmed_at||current.user.last_sign_in_at))){await audit('failed');return reply(409,{partial:true,message:'Account changed or could not be verified. Access is disabled; review the account before retrying permanent deletion.'});}
  const {error:removeError}=await admin.storage.from('wr-creator-avatars').remove([target+'/avatar']);
  if(removeError){await audit('failed');return reply(502,{partial:true,message:'Access disabled, but photograph cleanup failed. Review and retry permanent deletion.'});}
  const {error:deleteError}=await admin.auth.admin.deleteUser(target,false);
  if(deleteError){await audit('failed');return reply(502,{partial:true,message:'Access disabled; account deletion could not be confirmed. Refresh the directory and retry only if the account remains.'});}
  const logged=await audit('completed');
  return reply(200,{ok:true,message:'Account permanently deleted. Shared projects retained.'+(logged?'':' Audit completion could not be recorded; initial action remains logged.')});
 }catch{return reply(500,{message:'Account action could not be confirmed. Refresh the directory before retrying; inspect Auth and function logs.'});}
});
