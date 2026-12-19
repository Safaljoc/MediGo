import { Client } from '../models/client.js';

export async function listClients(req, res) {
  const clients = await Client.find({ name: { $type: 'string', $ne: '' } })
    .select('name reference')
    .sort({ _id: -1 })
    .limit(100)
    .lean();
  res.json(clients);
}
