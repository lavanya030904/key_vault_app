import express from 'express';
import auth from '../middleware/auth.js';
import AuditLog from '../models/AuditLog.js';

const router = express.Router();

// Get user audit logs, most recent 100
router.get('/', auth, async (req, res) => {
  const logs = await AuditLog.find({ user: req.user.id })
    .sort({ timestamp: -1 })
    .limit(100);
  res.json(logs);
});

export default router;
