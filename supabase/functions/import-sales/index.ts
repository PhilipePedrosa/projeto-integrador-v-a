import { createClient } from '@supabase/supabase-js';
import { type Dependencies, handleImport } from './handler.ts';

const admin = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
);

const dependencies: Dependencies = {
  async caller(token: string) {
    const { data: caller, error: authError } = await admin.auth.getUser(token);

    if (authError || caller.user === null) return null;

    const { data, error } = await admin.from('users').select('id, role')
      .eq('id', caller.user.id).eq('active', true).maybeSingle();

    if (error) throw error;

    return data;
  },

  async fuelNames() {
    const { data, error } = await admin.from('fuels').select('name').is('deleted_at', null);

    if (error) throw error;

    return data.map((fuel) => fuel.name);
  },

  async importSales(adminId, fileName, rows) {
    const { data, error } = await admin.rpc('import_sales', {
      p_admin_id: adminId,
      p_file_name: fileName,
      p_rows: rows,
    });

    if (error) throw error;

    return data;
  },
};

Deno.serve((request) => handleImport(request, dependencies));
