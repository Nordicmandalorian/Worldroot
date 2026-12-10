(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const config = window.WORLDROOT_PORTAL || {};
  const status = msg => { $('password-status').textContent = msg; };
  const callback = new URLSearchParams(location.hash.slice(1));
  const query = new URLSearchParams(location.search);
  const recoveryCallback = ['recovery','invite'].includes(callback.get('type')) && !!callback.get('access_token') && !!callback.get('refresh_token');
  const hasCallbackError = callback.has('error') || callback.has('error_code') || query.has('error') || query.has('error_code');
  const unexpectedCallback = !!location.hash && location.hash !== '#' && !recoveryCallback;
  let client = null, mode = recoveryCallback ? 'checking' : 'request', busy = false, verifiedUser = null;
  const genericSent = 'If this email belongs to an eligible Worldroot account, a password setup or reset link has been requested. Check your inbox and spam folder. If it does not arrive, contact your administrator.';
  function validConfig() {
    try { const u = new URL(config.url); return u.protocol === 'https:' && u.hostname.endsWith('.supabase.co') && u.pathname === '/' && !u.search && !u.hash && /^sb_publishable_[A-Za-z0-9_-]+$/.test(config.publishableKey); } catch { return false; }
  }
  function stripCallback() { if (location.hash || location.search) history.replaceState(null, '', location.pathname); }
  function render() {
    for (const name of ['request', 'checking', 'reset', 'complete']) $(name+'-panel').hidden = name !== mode;
    for (const id of ['recovery-email', 'request-submit']) $(id).disabled = !client || busy || mode !== 'request';
    for (const id of ['new-password', 'confirm-password', 'reset-submit']) $(id).disabled = !client || busy || mode !== 'reset' || !verifiedUser;
  }
  function clearPasswords() { $('new-password').value = ''; $('confirm-password').value = ''; }
  function requestMode(message) {
    verifiedUser = null; clearPasswords(); $('recovery-account').textContent = ''; mode = 'request'; stripCallback(); render(); status(message);
  }
  function acceptRecovery(session) {
    // Only a fresh invite or recovery callback on this separate, non-persistent client may open the reset form.
    if (mode !== 'checking' || !recoveryCallback || !session?.user?.id) return;
    verifiedUser = session.user.id; $('recovery-account').textContent = session.user.email || 'Verified account';
    mode = 'reset'; stripCallback(); render(); status('Email link verified. Choose your new password.');
  }
  function loadSDK() {
    return new Promise((resolve,reject) => {
      const script = document.createElement('script');
      script.src = 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.120.0';
      script.crossOrigin = 'anonymous'; script.referrerPolicy = 'no-referrer';
      script.onload = resolve; script.onerror = reject; document.head.append(script);
    });
  }
  $('request-form').addEventListener('submit', async e => {
    e.preventDefault(); if (!client || busy || mode !== 'request') return;
    const email = $('recovery-email').value.trim(); if (!email) return;
    busy = true; render(); status('Requesting a secure email link…');
    try {
      const redirectTo = new URL('password.html', location.href).href;
      await client.auth.resetPasswordForEmail(email, {redirectTo});
      // Identical response for known/unknown addresses and service-side errors.
      status(genericSent);
    } catch { status(genericSent); }
    finally { busy = false; render(); }
  });
  $('reset-form').addEventListener('submit', async e => {
    e.preventDefault(); if (!client || busy || mode !== 'reset' || !verifiedUser) return;
    const password = $('new-password').value;
    if (password.length < 12 || new TextEncoder().encode(password).length > 72) { status('Choose a password of at least 12 characters and no more than 72 UTF-8 bytes.'); return; }
    if (password !== $('confirm-password').value) { status('The passwords do not match. Please try again.'); return; }
    busy = true; render(); status('Saving your new password…');
    let updated = false;
    try {
      const {data:sessionData,error:sessionError} = await client.auth.getSession();
      if (sessionError || sessionData?.session?.user?.id !== verifiedUser) { requestMode('Your recovery session is no longer valid. Request another email link.'); return; }
      const {error} = await client.auth.updateUser({password});
      if (error) {
        if (['session_not_found','session_expired','refresh_token_not_found','bad_jwt'].includes(error.code) || error.status === 401) requestMode('Your recovery session has expired. Request a fresh email link.');
        else if (error.code === 'same_password') status('Choose a password different from your existing password.');
        else if (error.code === 'weak_password') status('This password does not meet the account security requirements. Choose a stronger password.');
        else status('The password could not be updated. Try a stronger password or request a fresh email link. If the issue continues, contact your administrator.');
        return;
      }
      updated = true;
      // Clear this tab's regular portal session, so returning to the portal requires a new sign-in.
      // The regular v0.3.1 client uses the Supabase default key in sessionStorage.
      try { const key = 'sb-' + new URL(config.url).hostname.split('.')[0] + '-auth-token'; window.sessionStorage.removeItem(key); } catch { /* Storage may be unavailable. */ }
      verifiedUser = null; clearPasswords(); $('recovery-account').textContent = ''; mode = 'complete'; render();
      // Revoke refresh tokens for this user's other sessions as well as the recovery session.
      const {error:signoutError} = await client.auth.signOut({scope:'global'});
      status(signoutError ? 'Password saved. Other sessions could not be confirmed signed out; sign out of other devices manually.' : 'Password saved. Refresh tokens for existing sessions have been revoked. Some existing access tokens may remain valid until they expire.');
    } catch {
      status(updated ? 'Password saved. Other sessions could not be confirmed signed out; sign out of other devices manually.' : 'The password update could not be confirmed. Try signing in with your new password or request another link.');
    } finally { busy = false; render(); }
  });
  (async () => {
    if (hasCallbackError || unexpectedCallback) requestMode('This email link is invalid or expired. Request a new password setup or reset link.');
    else render();
    if (!validConfig()) { stripCallback(); status('Worldroot authentication is not configured. Contact your administrator.'); return; }
    try {
      await loadSDK();
      client = window.supabase.createClient(config.url, config.publishableKey, {auth:{persistSession:false,autoRefreshToken:false,storageKey:'worldroot-password-recovery',detectSessionInUrl:mode==='checking',flowType:'implicit'}});
      client.auth.onAuthStateChange((event, session) => {
        // Do not call other auth methods inside the event callback.
        if (mode === 'checking' && (event === 'PASSWORD_RECOVERY' || (callback.get('type')==='invite' && event==='SIGNED_IN'))) acceptRecovery(session);
        if (mode === 'checking' && event === 'INITIAL_SESSION') {
          // This client has no persisted session. A session at initialization can only originate from the recovery callback.
          if (session?.user) acceptRecovery(session);
          else requestMode('This email link is invalid or expired. Request a fresh link.');
        }
        if (mode === 'reset' && event === 'SIGNED_OUT') requestMode('Your recovery session ended. Request another email link.');
      });
      render();
      if (mode === 'request' && !hasCallbackError && !unexpectedCallback && !recoveryCallback) status('Enter your registered email address.');
    } catch { client = null; stripCallback(); mode = 'request'; render(); status('The authentication service is unavailable. Please try again later.'); }
  })();
})();
