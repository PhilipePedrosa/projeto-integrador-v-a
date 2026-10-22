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
};

Deno.serve((request) => handleSignIn(request, dependencies));
