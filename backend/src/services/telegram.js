import { assertRequiredEnv, config } from '../config.js';

const TELEGRAM_API_BASE = 'https://api.telegram.org';

async function callTelegram(method, payload) {
  assertRequiredEnv(['TELEGRAM_BOT_TOKEN']);

  const response = await fetch(
    `${TELEGRAM_API_BASE}/bot${config.telegramBotToken}/${method}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    },
  );

  const data = await response.json();
  if (!response.ok || !data.ok) {
    throw new Error(
      `Telegram API error (${method}): ${data.description ?? response.statusText}`,
    );
  }
  return data.result;
}

/**
 * Mengirim pesan Telegram dengan default parse_mode HTML.
 */
export function sendMessage(chatId, text, options = {}) {
  return callTelegram('sendMessage', {
    chat_id: chatId,
    text,
    parse_mode: 'HTML',
    ...options,
  });
}

/**
 * Menjawab callback query dari inline keyboard Telegram.
 */
export function answerCallbackQuery(callbackQueryId, options = {}) {
  return callTelegram('answerCallbackQuery', {
    callback_query_id: callbackQueryId,
    ...options,
  });
}

/**
 * Mendaftarkan daftar command bot Telegram.
 */
export function setMyCommands(commands) {
  return callTelegram('setMyCommands', { commands });
}
