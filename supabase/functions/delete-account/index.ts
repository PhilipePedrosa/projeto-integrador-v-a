import { createClient } from '@supabase/supabase-js';
import { type Dependencies, handleAccountDeletion } from './handler.ts';

const admin = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
);

const dependencies: Dependencies = {
  async caller(token: string) {
    const { data: found, error: authError } = await admin.auth.getUser(token);

    if (authError || found.user === null) return null;

    const { data, error } = await admin.from('users').select('role')
      .eq('id', found.user.id).maybeSingle();

    if (error) throw error;

    return data === null ? null : { id: found.user.id, role: data.role };
  },

  async deleteUser(id: string) {
    const { error } = await admin.auth.admin.deleteUser(id);

    if (error) throw error;
  },
};

Deno.serve((request) => handleAccountDeletion(request, dependencies));
