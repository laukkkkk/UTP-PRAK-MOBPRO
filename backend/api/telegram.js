import { config } from '../src/config.js';
import { handleTelegramUpdate } from '../src/bot/router.js';

export function createTelegramHandler(options = {}) {
  const secretToken =
    options.secretToken ?? config.telegramWebhookSecret;
  const processUpdate = options.handleUpdate ?? handleTelegramUpdate;

  return async function handler(req, res) {
    if (req.method !== 'POST') {
      return res.status(405).json({ ok: false, error: 'Method not allowed' });
    }

    const headerToken =
      req.headers?.['x-telegram-bot-api-secret-token'] ??
      req.headers?.['X-Telegram-Bot-Api-Secret-Token'];

    if (!secretToken || headerToken !== secretToken) {
      return res.status(401).json({ ok: false, error: 'Unauthorized' });
    }

    try {
      const update =
        typeof req.body === 'string' ? JSON.parse(req.body) : req.body;
      await processUpdate(update);
    } catch (error) {
      console.error('Telegram webhook error:', error);
    }

    return res.status(200).json({ ok: true });
  };
}

export default createTelegramHandler();
