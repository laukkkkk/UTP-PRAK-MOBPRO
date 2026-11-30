const JAKARTA_TIMEZONE = 'Asia/Jakarta';
const JAKARTA_OFFSET_MS = 7 * 60 * 60 * 1000;

/**
 * Memformat tanggal ke zona waktu WIB (Asia/Jakarta) dalam bahasa Indonesia.
 */
export function formatTanggalWIB(dateInput) {
  const date = dateInput instanceof Date ? dateInput : new Date(dateInput);
  return new Intl.DateTimeFormat('id-ID', {
    timeZone: JAKARTA_TIMEZONE,
    weekday: 'short',
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
  }).format(date);
}

/**
 * Mem-parsing input tanggal WIB dengan format:
 * - `DD/MM/YYYY HH:mm` atau `DD/MM/YYYY` (default 23:59)
 * - `YYYY-MM-DD HH:mm` atau `YYYY-MM-DD` (default 23:59)
 * Mengembalikan Date (UTC) atau `null` jika tidak valid.
 */
export function parseTanggalWIB(input) {
  const text = String(input ?? '').trim();
  if (!text) return null;

  let year;
  let month;
  let day;
  let hour = 23;
  let minute = 59;

  const dmyMatch = text.match(
    /^(\d{1,2})\/(\d{1,2})\/(\d{4})(?:\s+(\d{1,2}):(\d{2}))?$/,
  );
  const ymdMatch = text.match(
    /^(\d{4})-(\d{1,2})-(\d{1,2})(?:\s+(\d{1,2}):(\d{2}))?$/,
  );

  if (dmyMatch) {
    day = Number(dmyMatch[1]);
    month = Number(dmyMatch[2]);
    year = Number(dmyMatch[3]);
    if (dmyMatch[4] !== undefined) {
      hour = Number(dmyMatch[4]);
      minute = Number(dmyMatch[5]);
    }
  } else if (ymdMatch) {
    year = Number(ymdMatch[1]);
    month = Number(ymdMatch[2]);
    day = Number(ymdMatch[3]);
    if (ymdMatch[4] !== undefined) {
      hour = Number(ymdMatch[4]);
      minute = Number(ymdMatch[5]);
    }
  } else {
    return null;
  }

  if (
    month < 1 ||
    month > 12 ||
    day < 1 ||
    day > 31 ||
    hour < 0 ||
    hour > 23 ||
    minute < 0 ||
    minute > 59
  ) {
    return null;
  }

  // Validasi tanggal kalender yang sah (mis. menolak 31/02/2026)
  const utcCheck = new Date(Date.UTC(year, month - 1, day, hour, minute, 0, 0));
  if (
    utcCheck.getUTCFullYear() !== year ||
    utcCheck.getUTCMonth() !== month - 1 ||
    utcCheck.getUTCDate() !== day
  ) {
    return null;
  }

  // Konversi WIB (UTC+7) ke UTC
  return new Date(utcCheck.getTime() - JAKARTA_OFFSET_MS);
}

/**
 * Meng-escape karakter khusus HTML untuk pesan Telegram `parse_mode: 'HTML'`.
 */
export function escapeHtml(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function getWibDateParts(dateInput) {
  const date = dateInput instanceof Date ? dateInput : new Date(dateInput);
  const wib = new Date(date.getTime() + JAKARTA_OFFSET_MS);
  return {
    year: wib.getUTCFullYear(),
    month: wib.getUTCMonth(),
    day: wib.getUTCDate(),
  };
}

/**
 * Menghitung selisih hari kalender WIB antara deadline dan hari ini.
 */
export function daysLeftWIB(deadlineInput, now = new Date()) {
  const d = getWibDateParts(deadlineInput);
  const n = getWibDateParts(now);
  const dUtc = Date.UTC(d.year, d.month, d.day);
  const nUtc = Date.UTC(n.year, n.month, n.day);
  return Math.round((dUtc - nUtc) / (24 * 60 * 60 * 1000));
}

/**
 * Label sisa hari deadline dalam bahasa Indonesia.
 */
export function deadlineLabelWIB(daysLeft) {
  if (daysLeft < 0) return `Terlambat ${Math.abs(daysLeft)} hari`;
  if (daysLeft === 0) return 'Hari ini';
  if (daysLeft === 1) return 'Besok';
  return `Sisa ${daysLeft} hari`;
}
