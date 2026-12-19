import test from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app';
import { pantryItemSchema } from '../src/schemas/pantryItem';
async function withServer(run:(baseUrl:string)=>Promise<void>){const server=createApp().listen(0,'127.0.0.1');await new Promise<void>(r=>server.once('listening',r));const address=server.address();if(!address||typeof address==='string')throw new Error('Test server did not bind.');try{await run(`http://127.0.0.1:${address.port}`);}finally{await new Promise<void>((resolve,reject)=>server.close(e=>e?reject(e):resolve()));}}
test('health endpoint identifies PantryPal API without exposing secrets',async()=>withServer(async url=>{const r=await fetch(`${url}/health`);const b=await r.json() as {status:string;service:string};assert.equal(r.status,200);assert.equal(b.status,'ok');assert.equal(b.service,'pantrypal-api');}));
test('unknown routes return JSON 404',async()=>withServer(async url=>{const r=await fetch(`${url}/missing`);assert.equal(r.status,404);assert.deepEqual(await r.json(),{error:'Endpoint not found.'});}));
test('pantry API requires a verified Firebase identity',async()=>withServer(async url=>{const r=await fetch(`${url}/api/pantry`);assert.equal(r.status,503);}));
test('pantry schema accepts valid item and defaults optional fields',()=>{const result=pantryItemSchema.safeParse({name:'Fresh milk',category:'Dairy',quantity:1,unit:'litre',location:'Fridge',expiryDate:'2026-12-22T00:00:00.000Z'});assert.equal(result.success,true);if(result.success){assert.equal(result.data.notes,'');assert.equal(result.data.isOpened,false);assert.equal(result.data.cost,0);}});
test('pantry schema rejects invalid quantities and unsupported categories',()=>{const result=pantryItemSchema.safeParse({name:'Milk',category:'Unknown',quantity:-2,unit:'litre',location:'Fridge',expiryDate:'2026-12-22T00:00:00.000Z'});assert.equal(result.success,false);});

test('pantry schema preserves a valid purchase cost', () => {
  const result = pantryItemSchema.safeParse({
    name: 'Basmati rice',
    category: 'Grains',
    quantity: 2,
    unit: 'kg',
    location: 'Pantry',
    expiryDate: '2026-12-22T00:00:00.000Z',
    cost: 1250.50,
  });
  assert.equal(result.success, true);
  if (result.success) assert.equal(result.data.cost, 1250.50);
});

test('pantry schema rejects negative or non-finite purchase costs', () => {
  const base = {
    name: 'Basmati rice',
    category: 'Grains',
    quantity: 2,
    unit: 'kg',
    location: 'Pantry',
    expiryDate: '2026-12-22T00:00:00.000Z',
  };
  assert.equal(pantryItemSchema.safeParse({ ...base, cost: -1 }).success, false);
  assert.equal(pantryItemSchema.safeParse({ ...base, cost: Number.NaN }).success, false);
});
