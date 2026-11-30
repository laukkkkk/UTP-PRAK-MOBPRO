const JAKARTA_TIMEZONE = 'Asia/Jakarta';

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
