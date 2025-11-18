// import mongoose from 'mongoose';

// const auditLogSchema = new mongoose.Schema({
//   user: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
//   action: { type: String, required: true }, // e.g. "create", "delete", "login", "2fa-enabled"
//   target: { type: String }, // e.g. ID of secret or general
//   metadata: { type: mongoose.Schema.Types.Mixed },
//   timestamp: { type: Date, default: Date.now }
// });

// export default mongoose.model('AuditLog', auditLogSchema);

import mongoose from 'mongoose';

const auditLogSchema = new mongoose.Schema({
  user: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: 'User',
    required: true,
    index: true
  },
  action: {
    type: String,
    enum: ['create', 'read', 'update', 'delete', 'login_success', 'login_fail'],
    required: true
  },
  secretId: { // Optional: The secret that was acted upon
    type: mongoose.Schema.Types.ObjectId,
    ref: 'VaultSecret'
  },
  ipAddress: { // You can get this from req.ip
    type: String
  },
  timestamp: { 
    type: Date, 
    default: Date.now 
  }
});

export default mongoose.model('AuditLog', auditLogSchema);