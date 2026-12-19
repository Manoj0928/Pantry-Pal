import { Router, type Response } from 'express';
import { randomUUID } from 'node:crypto';
import { firestore, isFirebaseReady } from '../config/firebase';
import { requireAuth, type AuthenticatedRequest } from '../middleware/auth';
import { pantryItemSchema } from '../schemas/pantryItem';

const router = Router();

// Stored as ISO strings (not Firestore Timestamps) so the Flutter client can
// read documents written by the API exactly like ones it wrote itself.
const nowIso = () => new Date().toISOString();

function serialize(id: string, data: FirebaseFirestore.DocumentData) {
  const out: Record<string, unknown> = { id };
  for (const [key, value] of Object.entries(data)) {
    out[key] = value && typeof value.toDate === 'function' ? value.toDate().toISOString() : value;
  }
  return out;
}
router.use(requireAuth);

function cloudUnavailable(res: Response): boolean {
  if (isFirebaseReady()) return false;
  res.status(503).json({ error: 'Cloud database is not configured.' });
  return true;
}

router.get('/', async (req: AuthenticatedRequest, res) => {
  if (cloudUnavailable(res)) return;
  try {
    const snapshot = await firestore().collection('pantry_items')
      .where('ownerId', '==', req.user!.uid).limit(300).get();
    res.status(200).json(snapshot.docs.map((doc) => serialize(doc.id, doc.data())));
  } catch (error) {
    console.error('[pantry] List failed:', error);
    res.status(500).json({ error: 'Unable to retrieve pantry items.' });
  }
});

router.get('/:id', async (req: AuthenticatedRequest, res) => {
  if (cloudUnavailable(res)) return;
  try {
    const snapshot = await firestore().collection('pantry_items').doc(req.params.id).get();
    if (!snapshot.exists || snapshot.data()?.ownerId !== req.user!.uid) {
      res.status(404).json({ error: 'Pantry item not found.' });
      return;
    }
    res.status(200).json(serialize(snapshot.id, snapshot.data()!));
  } catch (error) {
    console.error('[pantry] Read failed:', error);
    res.status(500).json({ error: 'Unable to retrieve pantry item.' });
  }
});

router.post('/', async (req: AuthenticatedRequest, res) => {
  if (cloudUnavailable(res)) return;
  const parsed = pantryItemSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid pantry item.', details: parsed.error.flatten() });
    return;
  }
  try {
    // The Flutter client creates UUIDs locally so an offline item keeps the
    // same ID when it is later uploaded through this API.
    const requestedId = req.body?.id;
    if (requestedId !== undefined &&
        (typeof requestedId !== 'string' ||
         !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(requestedId))) {
      res.status(400).json({ error: 'Item id must be a valid UUID.' });
      return;
    }
    const id = requestedId ?? randomUUID();
    const now = nowIso();
    const item = { ...parsed.data, ownerId: req.user!.uid, createdAt: now, updatedAt: now };
    await firestore().collection('pantry_items').doc(id).create(item);
    res.status(201).json({ id, ...item });
  } catch (error) {
    const firebaseCode = (error as { code?: string | number })?.code;
    if (firebaseCode === 6 || firebaseCode === 'already-exists') {
      res.status(409).json({ error: 'A pantry item with this id already exists.' });
      return;
    }
    console.error('[pantry] Create failed:', error);
    res.status(500).json({ error: 'Unable to create pantry item.' });
  }
});

router.put('/:id', async (req: AuthenticatedRequest, res) => {
  if (cloudUnavailable(res)) return;
  const parsed = pantryItemSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid pantry item.', details: parsed.error.flatten() });
    return;
  }
  try {
    const ref = firestore().collection('pantry_items').doc(req.params.id);
    const snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?.ownerId !== req.user!.uid) {
      res.status(404).json({ error: 'Pantry item not found.' });
      return;
    }
    const updatedAt = nowIso();
    await ref.update({ ...parsed.data, updatedAt });
    res.status(200).json({ id: ref.id, ...parsed.data, updatedAt, ownerId: req.user!.uid });
  } catch (error) {
    console.error('[pantry] Update failed:', error);
    res.status(500).json({ error: 'Unable to update pantry item.' });
  }
});

router.delete('/:id', async (req: AuthenticatedRequest, res) => {
  if (cloudUnavailable(res)) return;
  try {
    const ref = firestore().collection('pantry_items').doc(req.params.id);
    const snapshot = await ref.get();
    if (!snapshot.exists) {
      res.status(204).send();
      return;
    }
    if (snapshot.data()?.ownerId !== req.user!.uid) {
      res.status(404).json({ error: 'Pantry item not found.' });
      return;
    }
    await ref.delete();
    res.status(204).send();
  } catch (error) {
    console.error('[pantry] Delete failed:', error);
    res.status(500).json({ error: 'Unable to delete pantry item.' });
  }
});

export default router;
