// Deploy only to Supabase Edge Functions, never to the static website.
import { createClient } from 'npm:@supabase/supabase-js@2.120.0';
const origin='https://worldroot-rgnk.vercel.app';
const allowedRoles=new Set(['author','editor','developer','producer','musician','artist','contributor']);
const allowedDivisions=new Set(['worldroot','publishing','gaming','productions','records','art','skadiworx']);
const cors={'Access-Control-Allow-Origin':origin,'Access-Control-Allow-Headers':'authorization, apikey, content-type, x-client-info','Access-Control-Allow-Methods':'POST, OPTIONS','Vary':'Origin'};
const reply=(status:number, body:Record<string,unknown>)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json','Cache-Control':'no-store'}});
function key(modern:string,legacy:string){try{const value=JSON.parse(Deno.env.get(modern)||'{}').default;if(typeof value==='string'&&value)return value;}catch{/* fall back */}return Deno.env.get(legacy)||'';}
const auth={persistSession:false,autoRefreshToken:false,detectSessionInUrl:false};
Deno.serve(async(req:Request)=>{
  if(req.headers.get('Origin') && req.headers.get('Origin')!==origin)return reply(403,{message:'Origin not permitted.'});
  if(req.method==='OPTIONS')return new Response(null,{status:204,headers:cors});
  if(req.method!=='POST')return reply(405,{message:'POST required.'});
  const token=req.headers.get('Authorization')?.match(/^Bearer (\S+)$/i)?.[1];
  if(!token)return reply(401,{message:'Sign in first.'});
  try{
    const url=Deno.env.get('SUPABASE_URL')||'';
    const publicKey=key('SUPABASE_PUBLISHABLE_KEYS','SUPABASE_ANON_KEY');
    if(!url||!publicKey)return reply(503,{message:'Invitation service is not configured.'});
    const caller=createClient(url,publicKey,{auth,global:{headers:{Authorization:`Bearer ${token}`}}});
    const {data:identity,error:identityError}=await caller.auth.getUser(token);
    if(identityError||!identity.user)return reply(401,{message:'Sign in again.'});
    const raw=await req.text();if(raw.length>4096)return reply(413,{message:'Request too large.'});
    let input;try{input=JSON.parse(raw);}catch{return reply(400,{message:'Invalid request.'});}
    const email=typeof input?.email==='string'?input.email.trim().toLowerCase():'';
    const displayName=typeof input?.display_name==='string'?input.display_name.trim():'';
    const division=input?.division,role=input?.role;
    if(!email||email.length>254||!/^\S+@[^\s@]+\.[^\s@]+$/.test(email)||email.split('@').length!==2||!displayName||displayName.length>120||!allowedRoles.has(role)||!allowedDivisions.has(division))return reply(400,{message:'Provide a valid email, name, division and non-administrative role.'});
    // Database-enforced founder check before any privileged operation or account lookup.
    const {error:check}=await caller.rpc('wr_admin_invite_preflight',{p_email:email});
    if(check){if(check.code==='42501')return reply(403,{message:'Founder access required.'});if(check.message==='Account already exists')return reply(409,{message:'Account already exists. Manage it in Creator Directory.'});return reply(503,{message:'Invitation preflight failed. Verify the v0.4.1 migration.'});}
    if(Deno.env.get('WORLDROOT_INVITATIONS_ENABLED')!=='true')return reply(503,{message:'Invitations are disabled. Verify the Resend sending domain before enabling them.'});
    const secret=key('SUPABASE_SECRET_KEYS','SUPABASE_SERVICE_ROLE_KEY');
    if(!secret)return reply(503,{message:'Invitation service is not configured.'});
    const admin=createClient(url,secret,{auth});
    const {data,error}=await admin.auth.admin.inviteUserByEmail(email,{redirectTo:origin+'/password.html'});
    if(error||!data?.user?.id){return reply(502,{message:'Supabase could not confirm the invitation. Check Auth and Resend logs, then refresh Creator Directory before retrying.'});}
    const {error:finish}=await caller.rpc('wr_admin_finish_invite',{p_user_id:data.user.id,p_email:email,p_display_name:displayName,p_division:division,p_role:role});
    if(finish)return reply(200,{ok:false,partial:true,message:'Invitation issued, but profile provisioning failed. Refresh Creator Directory and provision this account manually. Do not send a duplicate invitation.'});
    return reply(200,{ok:true,message:'Invitation issued and creator provisioned. Delivery and acceptance are not yet confirmed.'});
  }catch{return reply(500,{message:'Could not confirm invitation. Refresh Creator Directory and check Auth and Resend logs before retrying.'});}
});
