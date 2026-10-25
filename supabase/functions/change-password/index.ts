import { createClient } from '@supabase/supabase-js';
import { type Dependencies, handlePasswordChange } from './handler.ts';

const admin = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
);

const dependencies: Dependencies = {
  async caller(token: string) {
    const { data: found, error: authError } = await admin.auth.getUser(token);

    if (authError || found.user === null) return null;

    const { data, error } = await admin.from('users').select('temporary_password')
      .eq('id', found.user.id).maybeSingle();

    if (error) throw error;

    return data === null ? null : { id: found.user.id, temporaryPassword: data.temporary_password };
  },

  async updatePassword(id: string, password: string) {
    const { error } = await admin.auth.admin.updateUserById(id, { password });

    if (error) throw error;
  },

  async clearTemporaryPassword(id: string) {
    const { error } = await admin.from('users')
      .update({ temporary_password: false, updated_at: new Date().toISOString() }).eq('id', id);

    if (error) throw error;
  },
};

Deno.serve((request) => handlePasswordChange(request, dependencies));
