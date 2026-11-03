import { createClient } from '@supabase/supabase-js';
import { type Dependencies, handleSignIn } from './handler.ts';

const url = Deno.env.get('SUPABASE_URL')!;
const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
const anon = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!);

const dependencies: Dependencies = {
  async lockedUntil(identifier: string) {
    const { data, error } = await admin.from('login_attempts').select('locked_until')
      .eq('identifier', identifier).maybeSingle();

    if (error) throw error;

    return data?.locked_until ? new Date(data.locked_until) : null;
  },

  async findAccount(identifier: string) {
    const { data, error } = await admin.from('users')
      .select('id, role, active, temporary_password').eq('identifier', identifier).maybeSingle();

    if (error) throw error;

    return data === null ? null : {
      id: data.id,
      role: data.role,
      active: data.active,
      temporaryPassword: data.temporary_password,
    };
  },

  async signIn(userId: string, password: string) {
    const { data: found, error: lookupError } = await admin.auth.admin.getUserById(userId);

    if (lookupError) throw lookupError;

    const { data, error } = await anon.auth.signInWithPassword({
      email: found.user.email!,
      password,
    });

    if (error?.code === 'invalid_credentials') return null;
    if (error) throw error;

    return {
      accessToken: data.session.access_token,
      refreshToken: data.session.refresh_token,
    };
  },

  async recordFailure(identifier: string) {
    const { data, error } = await admin.rpc('record_failed_sign_in', {
      p_identifier: identifier,
    });

    if (error) throw error;

    return data === null ? null : new Date(data);
  },

  async clearFailures(identifier: string) {
    const { error } = await admin.from('login_attempts').delete().eq('identifier', identifier);

    if (error) throw error;
  },

  now: () => new Date(),

  stationKey: Deno.env.get('STATION_KEY') ?? '',

  newCredential() {
    const bytes = crypto.getRandomValues(new Uint8Array(32));

    return btoa(String.fromCharCode(...bytes)).replaceAll('+', '-').replaceAll('/', '_')
      .replaceAll('=', '');
  },

  async isTrustedDevice(userId: string, credentialHash: string) {
    const { data, error } = await admin.from('trusted_devices').select('id')
      .eq('user_id', userId).eq('credential_hash', credentialHash)
      .gt('expires_at', new Date().toISOString()).maybeSingle();

    if (error) throw error;

    return data !== null;
  },

  async renewTrustedDevice(userId: string, credentialHash: string, expiresAt: Date) {
    const { data, error } = await admin.from('trusted_devices')
      .update({ validated_at: new Date().toISOString(), expires_at: expiresAt.toISOString() })
      .eq('user_id', userId).eq('credential_hash', credentialHash).select('id');

    if (error) throw error;

    return data.length > 0;
  },

  async trustDevice(userId: string, credentialHash: string, expiresAt: Date) {
    const { error } = await admin.from('trusted_devices').insert({
      user_id: userId,
      credential_hash: credentialHash,
      expires_at: expiresAt.toISOString(),
    });

    if (error) throw error;
  },

  async activeAdminExists() {
    const { count, error } = await admin.from('users').select('id', { count: 'exact', head: true })
      .eq('role', 2).eq('active', true);

    if (error) throw error;

    return (count ?? 0) > 0;
  },

  async signInSystem() {
    const { data: system, error: lookupError } = await admin.from('users').select('id')
      .eq('role', 1).single();

    if (lookupError) throw lookupError;

    const password = dependencies.newCredential();
    const { data: updated, error: updateError } = await admin.auth.admin.updateUserById(
      system.id,
      { password },
    );

    if (updateError) throw updateError;

    const { data, error } = await anon.auth.signInWithPassword({
      email: updated.user.email!,
      password,
    });

    if (error) throw error;

    return {
      userId: system.id,
      accessToken: data.session.access_token,
      refreshToken: data.session.refresh_token,
    };
  },

  async endSession(accessToken: string) {
    const { error } = await admin.auth.admin.signOut(accessToken);

    if (error) throw error;
  },
};

Deno.serve((request) => handleSignIn(request, dependencies));
