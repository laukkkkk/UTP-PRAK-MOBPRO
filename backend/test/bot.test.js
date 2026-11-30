import test from 'node:test';
import assert from 'node:assert/strict';

import { createReminderHandler } from '../api/reminder.js';
import { createTelegramHandler } from '../api/telegram.js';
import { createRouter } from '../src/bot/router.js';
import { daysLeftWIB, deadlineLabelWIB, parseTanggalWIB } from '../src/utils/date.js';

function createMockRes() {
  return {
    statusCode: 0,
    body: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.body = payload;
      return this;
    },
  };
}

test('parseTanggalWIB mendukung DD/MM/YYYY, YYYY-MM-DD, jam opsional, dan konversi WIB ke UTC', () => {
  const d1 = parseTanggalWIB('01/12/2026 14:30');
  assert.equal(d1.toISOString(), '2026-12-01T07:30:00.000Z');

  const d2 = parseTanggalWIB('01/12/2026');
  assert.equal(d2.toISOString(), '2026-12-01T16:59:00.000Z');

  const d3 = parseTanggalWIB('2026-12-01 08:00');
  assert.equal(d3.toISOString(), '2026-12-01T01:00:00.000Z');

  const d4 = parseTanggalWIB('2026-12-01');
  assert.equal(d4.toISOString(), '2026-12-01T16:59:00.000Z');

  assert.equal(parseTanggalWIB('31/02/2026'), null);
  assert.equal(parseTanggalWIB('bukan tanggal'), null);
});

test('api/telegram menolak secret salah/kosong (401) dan membalas 200 saat valid', async () => {
  let called = false;
  const handler = createTelegramHandler({
    secretToken: 'rahasia-123',
    handleUpdate: async () => {
      called = true;
    },
  });

  const res401 = createMockRes();
  await handler({ method: 'POST', headers: {}, body: {} }, res401);
  assert.equal(res401.statusCode, 401);
  assert.equal(called, false);

  const res200 = createMockRes();
  await handler(
    {
      method: 'POST',
      headers: { 'x-telegram-bot-api-secret-token': 'rahasia-123' },
      body: { update_id: 1 },
    },
    res200,
  );
  assert.equal(res200.statusCode, 200);
  assert.deepEqual(res200.body, { ok: true });
  assert.equal(called, true);
});

test('router menolak chat selain pemilik dan melayani /start, /help, /batal, serta flow tanya-jawab', async () => {
  const sent = [];
  let session = null;
  let completedData = null;

  const sampleFlow = {
    name: 'contoh',
    steps: [
      {
        key: 'nama',
        prompt: 'Masukkan nama:',
        validate: (t) =>
          t.trim()
            ? { ok: true, value: t.trim() }
            : { ok: false, error: 'Nama tidak boleh kosong.' },
      },
      {
        key: 'deadline',
        prompt: 'Masukkan deadline (DD/MM/YYYY HH:mm):',
        validate: (t) => {
          const parsed = parseTanggalWIB(t);
          return parsed
            ? { ok: true, value: parsed.toISOString() }
            : { ok: false, error: 'Format tanggal tidak valid.' };
        },
      },
    ],
    onComplete: async (chatId, data) => {
      completedData = data;
      sent.push({ chatId, text: `Selesai: ${data.nama}` });
    },
  };

  const router = createRouter({
    ownerChatId: '1391136103',
    sendMessage: async (chatId, text) => {
      sent.push({ chatId, text });
    },
    answerCallbackQuery: async () => {},
    getBotSession: async () => session,
    setBotSession: async (_chatId, state) => {
      session = state;
    },
    clearBotSession: async () => {
      session = null;
    },
    flows: { contoh: sampleFlow },
    commands: {
      contoh: async (_chatId, _args, { startFlow }) => {
        await startFlow(sampleFlow);
      },
    },
  });

  // Bukan pemilik
  await router({
    message: { chat: { id: 999999 }, text: '/start' },
  });
  assert.equal(sent.at(-1).text, 'Bot ini bersifat pribadi.');

  // Pemilik: /start
  await router({
    message: { chat: { id: 1391136103 }, text: '/start' },
  });
  assert.match(sent.at(-1).text, /Daftar Perintah/);

  // Flow tanya-jawab
  await router({
    message: { chat: { id: 1391136103 }, text: '/contoh' },
  });
  assert.equal(session.step, 0);

  await router({
    message: { chat: { id: 1391136103 }, text: 'Tugas Simulasi' },
  });
  assert.equal(session.step, 1);

  // Jawaban tanggal invalid tetap di step 1
  await router({
    message: { chat: { id: 1391136103 }, text: 'salah' },
  });
  assert.equal(session.step, 1);

  // Jawaban valid menyelesaikan flow
  await router({
    message: { chat: { id: 1391136103 }, text: '01/12/2026 23:59' },
  });
  assert.equal(session, null);
  assert.equal(completedData.nama, 'Tugas Simulasi');
  assert.equal(completedData.deadline, '2026-12-01T16:59:00.000Z');
});

test('daysLeftWIB & deadlineLabelWIB menghitung sisa hari kalender WIB', () => {
  const now = new Date('2026-12-01T16:50:00.000Z'); // 01 Des 23:50 WIB
  assert.equal(daysLeftWIB('2026-12-01T17:05:00.000Z', now), 1); // 02 Des 00:05 WIB
  assert.equal(deadlineLabelWIB(1), 'Besok');
  assert.equal(deadlineLabelWIB(0), 'Hari ini');
  assert.equal(deadlineLabelWIB(-2), 'Terlambat 2 hari');
});

test('perintah /tugas_baru shortcut, /tugas, dan tombol Selesai bekerja', async () => {
  const sent = [];
  const rows = [];

  const mockSupabase = {
    from(table) {
      assert.equal(table, 'tugas');
      return {
        insert(payload) {
          const inserted = { id: 'tugas-1', ...payload };
          rows.push(inserted);
          return {
            select() {
              return {
                single: async () => ({ data: inserted, error: null }),
              };
            },
          };
        },
        select() {
          return {
            eq(_col, val) {
              return {
                order: async () => ({
                  data: rows.filter((r) => r.selesai === val),
                  error: null,
                }),
              };
            },
          };
        },
        update(patch) {
          return {
            eq(_col, id) {
              const target = rows.find((r) => r.id === id);
              Object.assign(target, patch);
              return {
                select() {
                  return {
                    single: async () => ({ data: target, error: null }),
                  };
                },
              };
            },
          };
        },
      };
    },
  };

  const router = createRouter({
    ownerChatId: '1391136103',
    getSupabaseClient: () => mockSupabase,
    sendMessage: async (chatId, text, extra) => {
      sent.push({ chatId, text, extra });
    },
    answerCallbackQuery: async () => {},
    getBotSession: async () => null,
    clearBotSession: async () => {},
  });

  // Shortcut invalid tipe
  await router({
    message: {
      chat: { id: 1391136103 },
      text: '/tugas_baru Laporan | Mobile | bertiga | - | 05/12/2026 14:00',
    },
  });
  assert.match(sent.at(-1).text, /individu.*kelompok/);

  // Shortcut valid
  await router({
    message: {
      chat: { id: 1391136103 },
      text: '/tugas_baru Laporan | Mobile | individu | https://example.com | 05/12/2026 14:00',
    },
  });
  assert.equal(rows.length, 1);
  assert.match(sent.at(-1).text, /Tugas berhasil ditambahkan/);

  // /tugas menampilkan item dengan tombol inline Selesai
  await router({
    message: { chat: { id: 1391136103 }, text: '/tugas' },
  });
  assert.equal(
    sent.at(-1).extra.reply_markup.inline_keyboard[0][0].callback_data,
    'tugas_selesai:tugas-1',
  );

  // Klik tombol inline Selesai
  await router({
    callback_query: {
      id: 'cq-1',
      data: 'tugas_selesai:tugas-1',
      message: { chat: { id: 1391136103 } },
    },
  });
  assert.equal(rows[0].selesai, true);
  assert.match(sent.at(-1).text, /ditandai selesai/);
});

test('perintah /kerjaan_baru shortcut, /kerjaan, dan tombol Selesai bekerja', async () => {
  const sent = [];
  const rows = [];

  const mockSupabase = {
    from(table) {
      assert.equal(table, 'kerjaan');
      return {
        insert(payload) {
          const inserted = { id: 'kerjaan-1', ...payload };
          rows.push(inserted);
          return {
            select() {
              return {
                single: async () => ({ data: inserted, error: null }),
              };
            },
          };
        },
        select() {
          return {
            eq(_col, val) {
              return {
                order: async () => ({
                  data: rows.filter((r) => r.selesai === val),
                  error: null,
                }),
              };
            },
          };
        },
        update(patch) {
          return {
            eq(_col, id) {
              const target = rows.find((r) => r.id === id);
              Object.assign(target, patch);
              return {
                select() {
                  return {
                    single: async () => ({ data: target, error: null }),
                  };
                },
              };
            },
          };
        },
      };
    },
  };

  const router = createRouter({
    ownerChatId: '1391136103',
    getSupabaseClient: () => mockSupabase,
    sendMessage: async (chatId, text, extra) => {
      sent.push({ chatId, text, extra });
    },
    answerCallbackQuery: async () => {},
    getBotSession: async () => null,
    clearBotSession: async () => {},
  });

  await router({
    message: {
      chat: { id: 1391136103 },
      text: '/kerjaan_baru Landing Page | Revisi hero section | 06/12/2026 18:00',
    },
  });
  assert.equal(rows.length, 1);
  assert.equal(rows[0].deskripsi, 'Revisi hero section');
  assert.match(sent.at(-1).text, /Kerjaan berhasil ditambahkan/);

  await router({
    message: { chat: { id: 1391136103 }, text: '/kerjaan' },
  });
  assert.equal(
    sent.at(-1).extra.reply_markup.inline_keyboard[0][0].callback_data,
    'kerjaan_selesai:kerjaan-1',
  );

  await router({
    callback_query: {
      id: 'cq-2',
      data: 'kerjaan_selesai:kerjaan-1',
      message: { chat: { id: 1391136103 } },
    },
  });
  assert.equal(rows[0].selesai, true);
  assert.match(sent.at(-1).text, /ditandai selesai/);
});

test('perintah /note, /notes, /todo, /todos, dan tombol Selesai to-do bekerja', async () => {
  const sent = [];
  const notes = [];
  const todos = [];

  const mockSupabase = {
    from(table) {
      if (table === 'notes') {
        return {
          insert(payload) {
            const inserted = {
              id: `note-${notes.length + 1}`,
              created_at: '2026-12-01T10:00:00.000Z',
              ...payload,
            };
            notes.push(inserted);
            return {
              select() {
                return {
                  single: async () => ({ data: inserted, error: null }),
                };
              },
            };
          },
          select() {
            return {
              order() {
                return {
                  limit: async (n) => ({
                    data: [...notes].reverse().slice(0, n),
                    error: null,
                  }),
                };
              },
            };
          },
        };
      }

      assert.equal(table, 'todos');
      return {
        insert(payload) {
          const inserted = {
            id: `todo-${todos.length + 1}`,
            created_at: '2026-12-01T10:00:00.000Z',
            ...payload,
          };
          todos.push(inserted);
          return {
            select() {
              return {
                single: async () => ({ data: inserted, error: null }),
              };
            },
          };
        },
        select() {
          return {
            eq(_col, val) {
              return {
                order: async () => ({
                  data: todos.filter((t) => t.selesai === val),
                  error: null,
                }),
              };
            },
          };
        },
        update(patch) {
          return {
            eq(_col, id) {
              const target = todos.find((t) => t.id === id);
              Object.assign(target, patch);
              return {
                select() {
                  return {
                    single: async () => ({ data: target, error: null }),
                  };
                },
              };
            },
          };
        },
      };
    },
  };

  const router = createRouter({
    ownerChatId: '1391136103',
    getSupabaseClient: () => mockSupabase,
    sendMessage: async (chatId, text, extra) => {
      sent.push({ chatId, text, extra });
    },
    answerCallbackQuery: async () => {},
    getBotSession: async () => null,
    clearBotSession: async () => {},
  });

  await router({
    message: { chat: { id: 1391136103 }, text: '/note Rapat jam 19.00' },
  });
  assert.equal(notes.length, 1);
  assert.match(sent.at(-1).text, /Catatan disimpan/);

  await router({
    message: { chat: { id: 1391136103 }, text: '/notes' },
  });
  assert.match(sent.at(-1).text, /10 Catatan Terbaru/);
  assert.match(sent.at(-1).text, /Rapat jam 19\.00/);

  await router({
    message: { chat: { id: 1391136103 }, text: '/todo Beli materai' },
  });
  assert.equal(todos.length, 1);
  assert.match(sent.at(-1).text, /To-do ditambahkan/);

  await router({
    message: { chat: { id: 1391136103 }, text: '/todos' },
  });
  assert.equal(
    sent.at(-1).extra.reply_markup.inline_keyboard[0][0].callback_data,
    'todo_selesai:todo-1',
  );

  await router({
    callback_query: {
      id: 'cq-3',
      data: 'todo_selesai:todo-1',
      message: { chat: { id: 1391136103 } },
    },
  });
  assert.equal(todos[0].selesai, true);
  assert.match(sent.at(-1).text, /ditandai selesai/);
});

test('api/reminder memvalidasi Bearer CRON_SECRET, mengirim 2 pesan gabungan, dan escape HTML', async () => {
  const sent = [];
  let queriedTables = [];

  const createMockDb = (tugasData, kerjaanData) => ({
    from(table) {
      queriedTables.push(table);
      const dataset = table === 'tugas' ? tugasData : kerjaanData;
      return {
        select() {
          return {
            eq() {
              return {
                order: async () => ({ data: dataset, error: null }),
              };
            },
          };
        },
      };
    },
  });

  // 401 saat secret salah/kosong
  const unauthHandler = createReminderHandler({
    cronSecret: 'cron-secret-123',
    chatId: '1391136103',
    getSupabaseClient: () => createMockDb([], []),
    sendMessage: async () => {},
  });
  const res401 = createMockRes();
  await unauthHandler({ method: 'GET', headers: {} }, res401);
  assert.equal(res401.statusCode, 401);

  // Kosong: query tetap berjalan, tidak kirim pesan
  queriedTables = [];
  const emptyHandler = createReminderHandler({
    cronSecret: 'cron-secret-123',
    chatId: '1391136103',
    getSupabaseClient: () => createMockDb([], []),
    sendMessage: async (chatId, text) => sent.push({ chatId, text }),
  });
  const resEmpty = createMockRes();
  await emptyHandler(
    { method: 'GET', headers: { authorization: 'Bearer cron-secret-123' } },
    resEmpty,
  );
  assert.equal(resEmpty.statusCode, 200);
  assert.deepEqual(resEmpty.body, { sent: { tugas: 0, kerjaan: 0 } });
  assert.deepEqual(queriedTables.sort(), ['kerjaan', 'tugas']);
  assert.equal(sent.length, 0);

  // Ada tugas & kerjaan: kirim 2 pesan terpisah + escape HTML
  const fullHandler = createReminderHandler({
    cronSecret: 'cron-secret-123',
    chatId: '1391136103',
    getSupabaseClient: () =>
      createMockDb(
        [
          {
            judul: 'Tugas <A & B>',
            matkul: 'Simulasi',
            tipe: 'individu',
            link: 'https://example.com',
            deadline: '2026-12-05T07:00:00.000Z',
          },
        ],
        [
          {
            judul: 'Kerjaan <Klien>',
            deskripsi: 'Perbaiki & rapikan UI',
            deadline: '2026-12-06T11:00:00.000Z',
          },
        ],
      ),
    sendMessage: async (chatId, text) => sent.push({ chatId, text }),
  });
  const resFull = createMockRes();
  await fullHandler(
    { method: 'POST', headers: { authorization: 'Bearer cron-secret-123' } },
    resFull,
  );
  assert.equal(resFull.statusCode, 200);
  assert.deepEqual(resFull.body, { sent: { tugas: 1, kerjaan: 1 } });
  assert.equal(sent.length, 2);
  assert.match(sent[0].text, /Reminder Tugas Aktif \(1\)/);
  assert.match(sent[0].text, /Tugas &lt;A &amp; B&gt;/);
  assert.match(sent[1].text, /Reminder Kerjaan Aktif \(1\)/);
  assert.match(sent[1].text, /Kerjaan &lt;Klien&gt;/);
  assert.match(sent[1].text, /Perbaiki &amp; rapikan UI/);
});
