import { createClient } from '@supabase/supabase-js';
import { assertRequiredEnv, config } from '../config.js';

let cachedClient = null;

/**
 * Mengembalikan client Supabase dengan secret key (hanya untuk backend).
 */
export function getSupabaseClient() {
  if (cachedClient) return cachedClient;

  assertRequiredEnv(['SUPABASE_URL', 'SUPABASE_SECRET_KEY']);
  cachedClient = createClient(config.supabaseUrl, config.supabaseSecretKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });
  return cachedClient;
}
