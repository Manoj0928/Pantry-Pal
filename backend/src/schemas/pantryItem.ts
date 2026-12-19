import { z } from 'zod';

export const pantryItemSchema = z.object({
  name: z.string().trim().min(2).max(100),
  category: z.enum(['Fruits', 'Vegetables', 'Dairy', 'Grains', 'Meat', 'Other']),
  quantity: z.number().finite().positive().max(100000),
  unit: z.enum(['pcs', 'kg', 'g', 'litre', 'ml', 'pack']),
  location: z.enum(['Fridge', 'Freezer', 'Pantry', 'Counter']),
  expiryDate: z.string().datetime(),
  notes: z.string().max(500).default(''),
  isOpened: z.boolean().default(false),
  // PantryPal's budget tracker records the total purchase cost per item.
  cost: z.number().finite().nonnegative().default(0),
});
