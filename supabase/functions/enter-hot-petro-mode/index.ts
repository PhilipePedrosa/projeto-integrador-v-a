import { createClient } from '@supabase/supabase-js';
import { type Dependencies, handleHotPetroMode } from './handler.ts';

const url = Deno.env.get('SUPABASE_URL')!;
const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
const anon = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!);
const stationRole = 5;

function newPassword(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(32));

  return btoa(String.fromCharCode(...bytes));
}

const dependencies: Dependencies = {
  stationKey: Deno.env.get('STATION_KEY') ?? '',

  now: () => new Date(),

  async signInStation() {
    const { data: station, error: lookupError } = await admin.from('users').select('id')
      .eq('role', stationRole).single();

    if (lookupError) throw lookupError;

    const password = newPassword();
    const { data: updated, error: updateError } = await admin.auth.admin.updateUserById(
      station.id,
      { password },
    );

    if (updateError) throw updateError;

    const { data, error } = await anon.auth.signInWithPassword({
      email: updated.user.email!,
      password,
    });

    if (error) throw error;

    return {
      userId: station.id,
      accessToken: data.session.access_token,
      refreshToken: data.session.refresh_token,
    };
  },
};

Deno.serve((request) => handleHotPetroMode(request, dependencies));
