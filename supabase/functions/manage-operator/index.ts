import { createClient } from '@supabase/supabase-js';
import { type Dependencies, handleOperatorRequest, type Operator } from './handler.ts';

const admin = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
);

const dependencies: Dependencies = {
  async callerRole(token: string) {
    const { data: caller, error: authError } = await admin.auth.getUser(token);

    if (authError || caller.user === null) return null;

    const { data, error } = await admin.from('users').select('role')
      .eq('id', caller.user.id).eq('active', true).maybeSingle();

    if (error) throw error;

    return data?.role ?? null;
  },

  async activeAdminExists() {
    const { count, error } = await admin.from('users').select('id', { count: 'exact', head: true })
      .eq('role', 2).eq('active', true);

    if (error) throw error;

    return (count ?? 0) > 0;
  },

  async usernameExists(username: string) {
    const { data, error } = await admin.from('users').select('id')
      .eq('identifier', username).maybeSingle();

    if (error) throw error;

    return data !== null;
  },

  async operatorCpfExists(cpf: string) {
    const { data, error } = await admin.from('profiles').select('user_id')
      .eq('cpf', cpf).is('person_type', null).maybeSingle();

    if (error) throw error;

    return data !== null;
  },

  async createAuthUser(email: string, password: string) {
    const { data, error } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });

    if (error) throw error;

    return data.user.id;
  },

  async createOperator(id: string, operator: Operator) {
    const { error } = await admin.rpc('create_operator', {
      p_user_id: id,
      p_username: operator.username,
      p_name: operator.name,
      p_cpf: operator.cpf,
      p_role: operator.role,
    });

    return error === null;
  },

  async deleteAuthUser(id: string) {
    await admin.auth.admin.deleteUser(id);
  },
};

Deno.serve((request) => handleOperatorRequest(request, dependencies));
