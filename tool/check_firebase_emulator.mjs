import assert from 'node:assert/strict';

const project = 'demo-buscapet';
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts';
const db = `http://127.0.0.1:8085/v1/projects/${project}/databases/(default)/documents`;
const discriminator = crypto.randomUUID();
const now = Date.now();

async function call(url, { method = 'GET', body, token } = {}) {
  return fetch(url, {
    method,
    headers: {
      ...(body && { 'Content-Type': 'application/json' }),
      ...(token && { Authorization: `Bearer ${token}` }),
    },
    body: body && JSON.stringify(body),
  });
}

async function newUser(name) {
  const response = await call(`${auth}:signUp?key=fake-api-key`, {
    method: 'POST',
    body: { email: `${name}+${discriminator}@example.invalid`, password: 'Test-password-42', returnSecureToken: true },
  });
  assert.equal(response.status, 200, await response.clone().text());
  const { localId: uid, idToken: token, email } = await response.json();
  return { uid, token, email };
}

function value(input) {
  if (typeof input === 'string') return { stringValue: input };
  if (typeof input === 'boolean') return { booleanValue: input };
  if (Number.isInteger(input)) return { integerValue: String(input) };
  if (typeof input === 'number') return { doubleValue: input };
  if (input === null) return { nullValue: null };
  if (Array.isArray(input)) return { arrayValue: { values: input.map(value) } };
  return { mapValue: { fields: fields(input) } };
}

function fields(data) {
  return Object.fromEntries(Object.entries(data).map(([key, val]) => [key, value(val)]));
}

async function write(path, data, user, expected, mask = []) {
  const params = mask.map(key => `updateMask.fieldPaths=${key}`).join('&');
  const response = await call(`${db}/${path}${params ? '?' + params : ''}`, {
    method: 'PATCH',
    token: user.token,
    body: { fields: fields(data) },
  });
  assert.equal(response.status, expected, await response.text());
}

const ana = await newUser('ana');
const leo = await newUser('leo');
const response = await call(`${auth}:signInWithPassword?key=fake-api-key`, {
  method: 'POST',
  body: { email: ana.email, password: 'Test-password-42', returnSecureToken: true },
});
assert.equal(response.status, 200);
assert.equal((await response.json()).localId, ana.uid);
const p = `profiles/${ana.uid}`;
const profile = { id: ana.uid, name: 'Ana', city: 'João Pessoa', bio: '', photo: '' };
await write(p, { ...profile, password: 'test-only' }, ana, 403);
await write(p, profile, ana, 200);
await write(p, { ...profile, name: 'Outro' }, leo, 403);
assert.equal((await call(`${db}/${p}`)).status, 403);
assert.equal((await call(`${db}/${p}`, { token: leo.token })).status, 200);
const id = discriminator;
const pet = {
  id, ownerId: ana.uid, name: 'Pingo teste', species: 'Outro', breed: '',
  description: 'Anúncio do teste', city: 'João Pessoa', lastSeen: 'Rua de teste',
  phone: '', photo: '', color: '', size: '', sex: '', age: '', collar: '',
  eventTime: null, latitude: -7.12, longitude: -34.88, sightings: [], status: 'lost', time: now,
};
const petPath = `pets/${id}`;
await write(petPath, pet, leo, 403);
await write(petPath, pet, ana, 200);
await write(petPath, { status: 'found' }, leo, 403, ['status']);
await write(petPath, { status: 'found' }, ana, 200, ['status']);
const sighting = { id, authorId: leo.uid, location: 'Rua de teste', note: '', time: now, latitude: null, longitude: null };
await write(petPath, { sightings: [{ ...sighting, authorId: ana.uid }] }, leo, 403, ['sightings']);
await write(petPath, { sightings: [sighting] }, leo, 200, ['sightings']);
await write(petPath, { sightings: [] }, ana, 403, ['sightings']);
const postPath = `posts/${id}`;
const photo = 'data:image/jpeg;base64,/9j/2Q==';
const post = { id, authorId: ana.uid, time: now, isPetGallery: true, text: 'Foto do teste', photo, likes: [], comments: [] };
await write(postPath, { ...post, photo: '' }, ana, 403);
await write(postPath, post, ana, 200);
const visible = await call(`${db}/${postPath}`, { token: leo.token });
assert.equal(visible.status, 200);
assert.equal((await visible.json()).fields.photo.stringValue, photo);
await write(postPath, { likes: [ana.uid] }, leo, 403, ['likes']);
await write(postPath, { likes: [leo.uid] }, leo, 200, ['likes']);
await write(postPath, { likes: [] }, ana, 403, ['likes']);
await write(postPath, { comments: [{ id, authorId: leo.uid, text: 'Olá!', time: now }] }, leo, 200, ['comments']);
const privatePath = `privateUsers/${leo.uid}`;
await write(privatePath, { favorites: [id] }, leo, 200);
assert.equal((await call(`${db}/${privatePath}`, { token: ana.token })).status, 403);
await write(`following/${leo.uid}`, { following: [ana.uid] }, leo, 200);
assert.equal((await call(`${db}/${postPath}`, { method: 'DELETE', token: leo.token })).status, 403);
console.log('Firebase Emulator: contas, leitura compartilhada, fotos, avistamentos, interações, favoritos e regras verificados.');
