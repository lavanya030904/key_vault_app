import mongoose from 'mongoose';

const vaultSecretSchema = new mongoose.Schema({
  user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  encryptedSecret: { type: String, required: true },
  tags: [{ type: String }],
  createdAt: { type: Date, default: Date.now }
});

vaultSecretSchema.index({ tags: 1 }); // For efficient tag search

export default mongoose.model('VaultSecret', vaultSecretSchema);
