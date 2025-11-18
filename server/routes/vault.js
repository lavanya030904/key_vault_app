// import express from 'express';
// import VaultSecret from '../models/VaultSecret.js';
// import auth from '../middleware/auth.js';
// import role from '../middleware/role.js';
// import { encrypt, decrypt } from '../utils/encryption.js';
// import AuditLog from '../models/AuditLog.js';
// import { body, validationResult, query } from "express-validator";

// const router = express.Router();

// // List secrets - decrypt on backend
// router.get('/', auth, async (req, res) => {
//   const secrets = await VaultSecret.find({ user: req.user.id });
//   const result = secrets.map(s => ({
//     id: s._id,
//     tags: s.tags,
//     value: decrypt(s.encryptedSecret),
//     createdAt: s.createdAt
//   }));
//   await AuditLog.create({ user: req.user.id, action: 'vault-list' });
//   res.json(result);
// });

// // Search secrets by tag or decrypted secret content (case insensitive)
// router.get('/search', 
//   auth,
//   query('q').notEmpty().withMessage('Query parameter q is required'),
//   async (req, res) => {
//   const errors = validationResult(req);
//   if(!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

//   const q = req.query.q;
//   const tagRegex = new RegExp(q, 'i');

//   // Search by tags only (encrypted secrets cannot be searched easily)
//   const secrets = await VaultSecret.find({
//     user: req.user.id,
//     tags: tagRegex
//   });

//   // Optional: Decrypt and filter by secret content (less efficient)
//   const filteredSecrets = secrets.filter(s => {
//     const decrypted = decrypt(s.encryptedSecret);
//     return decrypted.toLowerCase().includes(q.toLowerCase());
//   });

//   const result = filteredSecrets.map(s => ({
//     id: s._id,
//     tags: s.tags,
//     value: decrypt(s.encryptedSecret),
//     createdAt: s.createdAt
//   }));

//   await AuditLog.create({ user: req.user.id, action: 'vault-search', metadata: { query: q } });

//   res.json(result);
// });

// // Add new secret with input validation
// router.post('/',
//   auth,
//   body('value').notEmpty(),
//   body('tags').isArray().optional(),
//   async (req, res) => {
//     const errors = validationResult(req);
//     if(!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

//   const { value, tags = [] } = req.body;
//   const encryptedSecret = encrypt(value);
//   const newSecret = await VaultSecret.create({ user: req.user.id, encryptedSecret, tags });

//   await AuditLog.create({
//     user: req.user.id,
//     action: 'vault-create',
//     target: newSecret._id.toString(),
//     metadata: { tags }
//   });

//   res.status(201).json({ msg: "Secret stored", id: newSecret._id });
// });

// // Delete secret (admins only can delete others' secrets, users only own secrets)
// router.delete('/:id', auth, async (req, res) => {
//   const secret = await VaultSecret.findById(req.params.id);
//   if (!secret) return res.status(404).json({ msg: "Secret not found" });

//   // User owns secret or admin
//   if (secret.user.toString() !== req.user.id && req.user.role !== 'admin') {
//     return res.status(403).json({ msg: "Forbidden: cannot delete others' secrets" });
//   }

//   await VaultSecret.deleteOne({ _id: req.params.id });

//   await AuditLog.create({
//     user: req.user.id,
//     action: 'vault-delete',
//     target: req.params.id
//   });

//   res.json({ msg: "Secret deleted" });
// });

// export default router;

import { Router } from 'express';
import VaultSecret from '../models/VaultSecret.js';
import AuditLog from '../models/AuditLog.js';
// Make sure you have this middleware from your plan
// import { verifyJwt } from '../middleware/auth.js'; 

const router = Router();

// ---!! IMPORTANT: MOCK AUTH MIDDLEWARE !!---
// Replace this with your *actual* JWT verification middleware from '../middleware/auth.js'
const verifyJwt = (req, res, next) => {
  // This is a MOCK. In your real auth.js, you will:
  // 1. Get token from 'Authorization: Bearer <token>' header
  // 2. Use jwt.verify(token, process.env.JWT_SECRET)
  // 3. Find the user from the token's payload (e.g., user = await User.findById(decoded.id))
  // 4. Attach user to request: req.user = user
  
  const authHeader = req.headers.authorization;
  if (!authHeader) {
    return res.status(401).json({ msg: 'No token, authorization denied' });
  }

  // THIS IS A FAKE USER ID FOR TESTING. REPLACE IT.
  req.user = { id: 'YOUR_TEST_USER_ID_FROM_MONGODB' }; 
  console.warn('--- Using MOCK authentication. Please replace with real JWT verification. ---');
  
  next();
};
// ---!! END OF MOCK MIDDLEWARE !!---


// @route   GET /api/vault
// @desc    Get all secrets for a user
// @access  Private
router.get('/', verifyJwt, async (req, res) => {
  try {
    const secrets = await VaultSecret.find({ user: req.user.id }).sort({ updatedAt: -1 });

    // Your client-side code expects 'id' instead of '_id'
    const clientSecrets = secrets.map(s => ({
      id: s._id,
      value: s.value,
      tags: s.tags,
      createdAt: s.createdAt,
      updatedAt: s.updatedAt
    }));

    res.json(clientSecrets);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
});

// @route   POST /api/vault
// @desc    Add a new secret
// @access  Private
router.post('/', verifyJwt, async (req, res) => {
  const { value, tags } = req.body;

  if (!value) {
    return res.status(400).json({ msg: 'Secret value is required' });
  }
  
  try {
    // Your client is encrypting the data, which is great!
    // The server just stores the encrypted blob.
    const newSecret = new VaultSecret({
      user: req.user.id,
      value: value, // Storing the already-encrypted value
      tags: Array.isArray(tags) ? tags.filter(t => t.trim() !== '') : []
    });

    const secret = await newSecret.save();

    // Log the audit event
    await new AuditLog({
      user: req.user.id,
      action: 'create',
      secretId: secret._id,
      ipAddress: req.ip
    }).save();

    // Return the format the client expects
    res.status(201).json({
      id: secret._id,
      value: secret.value,
      tags: secret.tags,
      createdAt: secret.createdAt,
      updatedAt: secret.updatedAt
    });
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
});

// @route   DELETE /api/vault/:id
// @desc    Delete a secret
// @access  Private
router.delete('/:id', verifyJwt, async (req, res) => {
  try {
    const secret = await VaultSecret.findById(req.params.id);

    if (!secret) {
      return res.status(404).json({ msg: 'Secret not found' });
    }
    // Check user
    if (secret.user.toString() !== req.user.id) {
      return res.status(401).json({ msg: 'User not authorized' });
    }

    await secret.deleteOne();

    // Log the audit event
    await new AuditLog({
      user: req.user.id,
      action: 'delete',
      secretId: req.params.id,
      ipAddress: req.ip
    }).save();

    res.json({ msg: 'Secret removed' });
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
});

// @route   GET /api/vault/search
// @desc    Search secrets by tag
// @access  Private
router.get('/search', verifyJwt, async (req, res) => {
    try {
      const query = req.query.q;
      if (!query) {
        return res.status(400).json({ msg: 'Search query "q" is required' });
      }

      // This performs a text search on the 'tags' field.
      // Note: Full-text search on the *encrypted value* is not possible
      // with this architecture (which is a good thing for security).
      const secrets = await VaultSecret.find(
        { user: req.user.id, $text: { $search: query } },
        { score: { $meta: 'textScore' } } // Optional: sort by relevance
      ).sort({ score: { $meta: 'textScore' } });
      
      const clientSecrets = secrets.map(s => ({
        id: s._id,
        value: s.value,
        tags: s.tags,
        createdAt: s.createdAt,
        updatedAt: s.updatedAt
      }));

      res.json(clientSecrets);
    } catch (err) {
        console.error(err.message);
        res.status(500).send('Server Error');
    }
});

export default router;