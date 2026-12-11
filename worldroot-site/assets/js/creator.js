(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const config = window.WORLDROOT_PORTAL || {};
  const labels = {worldroot:'Worldroot',publishing:'Worldroot Publishing',gaming:'Nidhogg Gaming',productions:'Worldroot Productions',records:'Worldroot Records',art:"The Artisan's Corner",skadiworx:'Skadiworx',administrator:'Administrator',author:'Author',editor:'Editor',developer:'Developer',producer:'Producer',musician:'Musician',artist:'Artist',contributor:'Contributor'};
  const label = value => labels[value] || String(value || '—');
  const date = value => value ? new Intl.DateTimeFormat('en-US',{dateStyle:'medium',timeZone:'UTC'}).format(new Date(value+'T00:00:00Z')) : 'Not scheduled';
  const el = (tag, value, cls) => { const n = document.createElement(tag); if(value != null) n.textContent=String(value); if(cls)n.className=cls; return n; };
  let client, currentUser = null, generation = 0;
  const loginStatus = msg => $('login-status').textContent=msg;
  const workspaceStatus = msg => $('workspace-status').textContent=msg;
  function clearPrivate(){
    generation++;
    window.WRProfile?.clear(); window.WRPrivacy.clear(); window.WRStudio.clear();
    $('private-content').hidden=true; $('admin-link').hidden=true;
    $('project-list').replaceChildren(); $('role-list').replaceChildren();
    $('project-count').textContent='0'; $('role-count').textContent='0'; $('next-milestone').textContent='—';
    $('workspace-title').textContent='Your dashboard'; $('account-email').textContent='';
  }
  function showLogin(message='Enter your Worldroot email address and password.'){
    currentUser=null; clearPrivate(); $('workspace').hidden=true; $('login-panel').hidden=false;
    $('password').value=''; setLoginBusy(false); loginStatus(message);
  }
  async function showWorkspace(user){
    currentUser=user; clearPrivate(); const turn=generation;
    $('login-panel').hidden=true; $('workspace').hidden=false; $('account-email').textContent=user.email || '';
    workspaceStatus('Loading your private workspace…'); $('refresh').disabled=true;
    try{
      if(!await window.WRPrivacy.check(client,user,()=>turn===generation,()=>showWorkspace(user),()=>$('logout').click()))return;
      if(turn!==generation)return;
      const profile=await client.from('wr_creators').select('display_name,active').eq('user_id',user.id).maybeSingle();
      if(turn!==generation)return;
      if(profile.error)throw profile.error;
      if(!profile.data || !profile.data.active){workspaceStatus('Your account is signed in, but workspace access has not been activated. Contact your administrator.');return;}
      const [roles,projects]=await Promise.all([
        client.from('wr_roles').select('division,role').eq('user_id',user.id).order('division'),
        client.from('wr_projects').select('id,title,division,stage,summary,milestone_date,archived').order('milestone_date',{ascending:true,nullsFirst:false}).order('title')
      ]);
      if(turn!==generation)return;
      if(roles.error||projects.error)throw roles.error||projects.error;
      const r=roles.data||[],p=projects.data||[];
      $('workspace-title').textContent='Welcome, '+profile.data.display_name+'.';
      $('project-count').textContent=p.length; $('role-count').textContent=r.length;
      const today=new Date().toISOString().slice(0,10);const next=p.find(item=>!item.archived && item.milestone_date && item.milestone_date>=today);$('next-milestone').textContent=next?date(next.milestone_date):'—';
      if(!p.length)$('project-list').append(el('p','No projects yet. Create one in My Projects or ask an administrator for an assignment.','small-note'));
      p.forEach(item=>{const card=el('article',null,'portal-project');card.append(el('span',label(item.division),'tag'),el('h4',item.title),el('p','Stage: '+item.stage),el('p',item.summary||'No project summary provided.'),el('p','Milestone: '+date(item.milestone_date)));$('project-list').append(card);});
      if(!r.length)$('role-list').append(el('p','No roles assigned yet.','small-note'));
      r.forEach(item=>$('role-list').append(el('span',label(item.division)+' · '+label(item.role),'role-chip')));
      $('private-content').hidden=false; workspaceStatus('');
      $('admin-link').hidden = !r.some(item=>item.division==='worldroot' && item.role==='administrator');
      window.WRProfile?.attach(client,user,profile.data,r.map(item=>label(item.division)+' · '+label(item.role))); window.WRPrivacy.attach(); window.WRStudio.attach(client,user,r,()=>turn===generation); if(location.hash==='#studio')window.WRStudio.open('project'); 
    }catch(e){if(turn===generation)workspaceStatus('Unable to verify privacy acknowledgement or load workspace data. Refresh or contact Worldroot Administration.');}
    finally{if(turn===generation)$('refresh').disabled=false;}
  }
  function publicConfigValid(){try{const u=new URL(config.url);return u.protocol==='https:' && u.hostname.endsWith('.supabase.co') && u.pathname==='/' && !u.search && !u.hash && /^sb_publishable_[A-Za-z0-9_-]+$/.test(config.publishableKey);}catch{return false;}}
  function loadSDK(){return new Promise((resolve,reject)=>{const s=document.createElement('script');s.src='https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.120.0';s.crossOrigin='anonymous';s.onload=resolve;s.onerror=reject;document.head.append(s);});}
  let loginBusy=false;
  function setLoginBusy(busy){
    loginBusy=busy;
    for(const id of ['email','password','login-submit','login-link']) $(id).disabled=busy||!client;
  }
  $('login-form').addEventListener('submit',async e=>{
    e.preventDefault();if(!client||loginBusy)return;
    const email=$('email').value.trim(), password=$('password').value;
    if(!email||!password)return;
    setLoginBusy(true);loginStatus('Signing in…');
    try{
      const {data,error}=await client.auth.signInWithPassword({email,password});
      if(error||!data?.session?.user){loginStatus('Unable to sign in. Check your email and password, or use Forgot password to set or reset it.');return;}
      $('password').value='';
      loginStatus('Opening your workspace…');
      // The existing auth state listener loads the private workspace.
    }catch{loginStatus('Unable to sign in right now. Please try again.');}
    finally{setLoginBusy(false);}
  });
  $('login-link').addEventListener('click',async()=>{
    if(!client||loginBusy)return;
    if(!$('email').reportValidity())return;
    const email=$('email').value.trim();if(!email)return;
    $('password').value='';setLoginBusy(true);loginStatus('Requesting your sign-in link…');
    try{
      const redirect=new URL(location.pathname,location.origin).href;
      await client.auth.signInWithOtp({email,options:{shouldCreateUser:false,emailRedirectTo:redirect}});
    }catch{/* Do not disclose account eligibility. */}
    finally{loginStatus('If this address is eligible, check your inbox for a sign-in link. If nothing arrives, contact your administrator.');setLoginBusy(false);}
  });
  $('logout').addEventListener('click',async()=>{const user=currentUser;clearPrivate();$('logout').disabled=true;workspaceStatus('Signing out…');try{const {error}=await client.auth.signOut({scope:'local'});if(error)throw error;showLogin('You have been signed out.');}catch{if(currentUser&&user)await showWorkspace(user);workspaceStatus('Sign-out failed. Try again or close this browser tab.');}finally{$('logout').disabled=false;}});
  $('refresh').addEventListener('click',()=>{if(currentUser)showWorkspace(currentUser);});
  (async()=>{
    if(!publicConfigValid()){showLogin('Invitation-only access is not active yet. Account setup is in progress.');return;}
    loginStatus('Connecting to the creator workspace…');
    try{
      // Only load the auth SDK when the owner has configured a real project.
      await loadSDK();
      client=window.supabase.createClient(config.url,config.publishableKey,{auth:{persistSession:true,storage:window.sessionStorage,autoRefreshToken:true,detectSessionInUrl:true,flowType:'implicit'}});
      const callbackError=new URLSearchParams(location.hash.slice(1)).get('error') || new URLSearchParams(location.search).get('error');
      client.auth.onAuthStateChange((event,session)=>{setTimeout(()=>{if(event==='SIGNED_OUT'){showLogin('You have been signed out.');return;}if(event==='PASSWORD_RECOVERY'){showLogin('This recovery link opened the wrong page. Use Forgot password to request a fresh link.');void client.auth.signOut({scope:'local'});return;}if(event==='INITIAL_SESSION'||event==='SIGNED_IN'||event==='USER_UPDATED'){if(session?.user){if(currentUser?.id!==session.user.id||event==='USER_UPDATED')showWorkspace(session.user);}else showLogin(callbackError?'This email link could not be used. Request a fresh sign-in or password reset link.':undefined);}},0);});
      // Initial auth event waits for SDK URL/session initialization. Do not render private data until it completes.
    }catch{client=null;showLogin('The authentication service is unavailable. Please try again later.');}
  })();
})();
