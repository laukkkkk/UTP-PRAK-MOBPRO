import { parseTanggalWIB } from '../utils/date.js';

export function validateNonEmpty(text, label) {
  const trimmed = String(text ?? '').trim();
  if (!trimmed) {
    return { ok: false, error: `${label} wajib diisi.` };
  }
  return { ok: true, value: trimmed };
}

export function validateOptionalText(text) {
  const trimmed = String(text ?? '').trim();
  if (!trimmed || trimmed === '-' || trimmed.toLowerCase() === 'skip') {
    return { ok: true, value: null };
  }
  return { ok: true, value: trimmed };
}

export function validateDeadline(text) {
  const parsed = parseTanggalWIB(text);
  if (!parsed) {
    return {
      ok: false,
      error:
        'Format deadline tidak valid. Gunakan <code>DD/MM/YYYY HH:mm</code> atau <code>YYYY-MM-DD HH:mm</code> (jam opsional, default 23:59).',
    };
  }
  return { ok: true, value: parsed.toISOString() };
}
