// Each worker opens its own SQLite connection. No shared JS lock or DB handle.
import { parentPort, workerData, threadId } from 'node:worker_threads';
import { DatabaseSync } from 'node:sqlite';
import { store3 } from '../../src/v3/store.mjs';
import { adapter25 } from '../../scripts/lib/astra25-synthetic.mjs';

const { file, id, version } = workerData;
const db = new DatabaseSync(file);
try {
  db.exec('PRAGMA busy_timeout=5000; PRAGMA foreign_keys=ON');
  const owner = await store3({ DB: adapter25(db), ASTRA_BONUS_FENCE_KEY: 'FAKE_TEST_ONLY_BONUS_FENCE_0000000000',
    v3Clock: { updateId: 1000 + threadId },
    [Symbol.for('astra251.storage-admission')]: async () => {} }, 12);
  parentPort.postMessage('ready');
  await new Promise(resolve => parentPort.once('message', resolve));
  parentPort.postMessage(await owner.confirm(id, version));
} finally {
  db.close();
}
