import { existsSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

function loadLocalEnv() {
  const scriptDir = dirname(fileURLToPath(import.meta.url));
  const envPath = resolve(scriptDir, '../.env');
  if (!existsSync(envPath)) return;

  const lines = readFileSync(envPath, 'utf8').split(/\r?\n/);
  for (const line of lines) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const eqIndex = trimmed.indexOf('=');
    if (eqIndex <= 0) continue;
    const key = trimmed.slice(0, eqIndex).trim();
    const value = trimmed.slice(eqIndex + 1).trim();
    if (!(key in process.env)) {
      process.env[key] = value;
    }
  }
}

loadLocalEnv();

const { setMyCommands } = await import('../src/services/telegram.js');

const commands = [
  { command: 'start', description: 'Mulai menggunakan bot Ingatin' },
  { command: 'help', description: 'Lihat daftar perintah yang tersedia' },
  { command: 'tugas', description: 'Lihat daftar tugas aktif' },
  { command: 'tugas_baru', description: 'Tambah tugas baru' },
  { command: 'kerjaan', description: 'Lihat daftar kerjaan aktif' },
  { command: 'kerjaan_baru', description: 'Tambah kerjaan baru' },
  { command: 'note', description: 'Tambah catatan baru' },
  { command: 'notes', description: 'Lihat catatan terbaru' },
  { command: 'todo', description: 'Tambah to-do baru' },
  { command: 'todos', description: 'Lihat daftar to-do aktif' },
  { command: 'batal', description: 'Batalkan proses yang sedang berjalan' },
];

await setMyCommands(commands);
console.log(`Berhasil mendaftarkan ${commands.length} command bot Ingatin.`);
