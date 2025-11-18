// import express from 'express';
// import User from '../models/User.js';
// import bcrypt from 'bcrypt';
// import jwt from 'jsonwebtoken';
// import { body, validationResult } from 'express-validator';
// import AuditLog from '../models/AuditLog.js';
// import otplib from 'otplib';
// import QRCode from 'qrcode';
// import authMiddleware from '../middleware/auth.js';

// const router = express.Router();

// router.post('/signup',
//   body('email').isEmail(),
//   body('password').isStrongPassword({ minLength: 8 }),
//   async (req, res) => {
//     const errors = validationResult(req);
//     if (!errors.isEmpty()) {
//       return res.status(400).json({ errors: errors.array() });
//     }
//     const { email, password } = req.body;
//     if (await User.findOne({ email })) {
//       return res.status(400).json({ msg: "Email already registered" });
//     }
//     const hash = await bcrypt.hash(password, 10);
//     const user = await User.create({ email, password: hash });

//     await AuditLog.create({ user: user._id, action: 'signup', metadata: { email } });

//     res.status(201).json({ msg: "Signup successful" });
//   }
// );

// router.post('/login',
//   body('email').isEmail(),
//   body('password').exists(),
//   async (req, res) => {
//     const errors = validationResult(req);
//     if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

//     const { email, password } = req.body;
//     const user = await User.findOne({ email });
//     if (!user) return res.status(401).json({ msg: "Invalid credentials" });

//     const isValid = await bcrypt.compare(password, user.password);
//     if (!isValid) return res.status(401).json({ msg: "Invalid credentials" });

//     // Check if 2FA enabled
//     if (user.twofa.enabled) {
//       // Send response requesting OTP code
//       return res.status(206).json({ msg: "2FA enabled - provide OTP token" });
//     }

//     const token = jwt.sign({ id: user._id, role: user.role }, process.env.JWT_SECRET, { expiresIn: '1h' });
//     await AuditLog.create({ user: user._id, action: 'login' });
//     res.json({ token });
//   }
// );

// // 2FA Enable (protected route)
// router.post('/2fa/setup', authMiddleware, async (req, res) => {
//   const user = await User.findById(req.user.id);
//   if (!user) return res.status(404).json({ msg: "User not found" });

//   if (user.twofa.enabled) return res.status(400).json({ msg: "2FA already enabled" });

//   const secret = otplib.authenticator.generateSecret();
//   const otpauth = otplib.authenticator.keyuri(user.email, 'KeyVaultApp', secret);

//   const qrDataURL = await QRCode.toDataURL(otpauth);

//   user.twofa = { secret, enabled: false };
//   await user.save();

//   res.json({ qr: qrDataURL, secret });
// });

// // Verify 2FA token to enable
// router.post('/2fa/verify', authMiddleware, 
//   body('token').isLength({ min: 6, max: 6 }),
//   async (req, res) => {
//     const { token } = req.body;
//     const user = await User.findById(req.user.id);
//     if (!user) return res.status(404).json({ msg: "User not found" });

//     if (!user.twofa.secret) return res.status(400).json({ msg: "2FA not setup" });

//     const isValid = otplib.authenticator.check(token, user.twofa.secret);
//     if (!isValid) return res.status(400).json({ msg: "Invalid token" });

//     user.twofa.enabled = true;
//     await user.save();

//     await AuditLog.create({ user: user._id, action: '2fa-enabled' });

//     res.json({ msg: "2FA enabled successfully" });
// });

// // Verify 2FA OTP on login (after 206 response from /login)
// router.post('/2fa/login', 
//   body('email').isEmail(),
//   body('token').isLength({ min:6, max:6 }),
//   async (req,res) => {
//   const { email, token } = req.body;

//   const user = await User.findOne({ email });
//   if (!user) return res.status(401).json({ msg: "Invalid credentials" });

//   if (!user.twofa.enabled || !user.twofa.secret) {
//     return res.status(400).json({ msg: "2FA not enabled for this user" });
//   }

//   const validToken = otplib.authenticator.check(token, user.twofa.secret);
//   if (!validToken) return res.status(401).json({ msg: "Invalid 2FA token" });

//   // Issue JWT - user already validated password previously
//   const jwtToken = jwt.sign({ id: user._id, role: user.role }, process.env.JWT_SECRET, { expiresIn: '1h' });

//   await AuditLog.create({ user: user._id, action: '2fa-login' });

//   res.json({ token: jwtToken });
// });

// export default router;


import { Router } from 'express';
import { body, validationResult } from 'express-validator';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { authenticator } from 'otplib';
import qrcode from 'qrcode';
import User from '../model/Users.js';
import AuditLog from '../model/AuditLog.js';
import { verifyJwt } from '../middleware/auth.js'; // Your JWT middleware

const router = Router();

// --- (Existing) Signup Route ---
router.post(
  '/signup',
  [
    body('email', 'Please include a valid email').isEmail(),
    body('password', 'Password must be 6 or more characters').isLength({ min: 6 }),
  ],
  async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }

    const { email, password } = req.body;

    try {
      let user = await User.findOne({ email });
      if (user) {
        return res.status(400).json({ msg: 'User already exists' });
      }

      const salt = await bcrypt.genSalt(10);
      const hashedPassword = await bcrypt.hash(password, salt);

      user = new User({
        email,
        password: hashedPassword,
      });

      await user.save();
      res.status(201).json({ msg: 'User registered successfully' });
    } catch (err) {
      console.error(err.message);
      res.status(500).send('Server error');
    }
  },
);

// --- (Updated) Login Route ---
// This now checks if 2FA is enabled.
router.post(
  '/login',
  [
    body('email', 'Please include a valid email').isEmail(),
    body('password', 'Password is required').exists(),
  ],
  async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ errors: errors.array() });
    }

    const { email, password } = req.body;

    try {
      const user = await User.findOne({ email });
      if (!user) {
        return res.status(400).json({ msg: 'Invalid credentials' });
      }

      const isMatch = await bcrypt.compare(password, user.password);
      if (!isMatch) {
        // Log failed login attempt
        await new AuditLog({ user: user._id, action: 'login_fail', ipAddress: req.ip }).save();
        return res.status(400).json({ msg: 'Invalid credentials' });
      }

      // Check if 2FA is enabled for this user
      if (user.twofa.enabled) {
        // --- 2FA is REQUIRED ---
        // Send a 206 Partial Content status.
        // The client-side (login.dart) already handles this!
        // It will show the OTP input field.
        return res.status(206).json({ msg: '2FA required' });
      }

      // --- 2FA is NOT enabled ---
      // Log in user directly and send JWT
      const payload = {
        user: {
          id: user.id,
          role: user.role,
        },
      };

      const token = jwt.sign(payload, process.env.JWT_SECRET, {
        expiresIn: '7d', // Or your desired expiration
      });

      await new AuditLog({ user: user._id, action: 'login_success', ipAddress: req.ip }).save();
      res.json({ token });
    } catch (err) {
      console.error(err.message);
      res.status(500).send('Server error');
    }
  },
);

// --- (New) 2FA Verification for Login ---
// Called *after* /login returns 206
router.post('/2fa/login', [
  body('email', 'Email is required').isEmail(),
  body('token', 'OTP token is required').isLength({ min: 6, max: 6 }),
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }

  const { email, token } = req.body;

  try {
    const user = await User.findOne({ email });
    if (!user || !user.twofa.enabled || !user.twofa.secret) {
      return res.status(401).json({ msg: '2FA not enabled or user not found' });
    }

    // Verify the OTP token
    const isValid = authenticator.verify({
      token,
      secret: user.twofa.secret,
    });

    if (!isValid) {
      await new AuditLog({ user: user._id, action: 'login_fail', ipAddress: req.ip }).save();
      return res.status(400).json({ msg: 'Invalid 2FA token' });
    }

    // Token is valid, grant access
    const payload = {
      user: {
        id: user.id,
        role: user.role,
      },
    };

    const jwtToken = jwt.sign(payload, process.env.JWT_SECRET, {
      expiresIn: '7d',
    });

    await new AuditLog({ user: user._id, action: 'login_success', ipAddress: req.ip }).save();
    res.json({ token: jwtToken });

  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server error');
  }
});

// --- (New) Generate 2FA Secret ---
// User must be logged in (verifyJwt) to generate a new secret
router.get('/2fa/generate', verifyJwt, async (req, res) => {
  try {
    const user = await User.findById(req.user.id);
    if (!user) {
      return res.status(404).json({ msg: 'User not found' });
    }

    // Generate a new 2FA secret
    const secret = authenticator.generateSecret();
    const serviceName = 'YourApp Vault'; // Or your app's name
    const otpauth = authenticator.keyuri(user.email, serviceName, secret);

    // Temporarily save the secret to the user's record but keep it disabled
    user.twofa.secret = secret;
    user.twofa.enabled = false; 
    await user.save();

    // Generate QR code data URL
    const qrCodeDataUrl = await qrcode.toDataURL(otpauth);

    res.json({
      secret, // Send the secret for manual entry
      qrCodeDataUrl, // Send the QR code for scanning
    });
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server error');
  }
});

// --- (New) Enable 2FA ---
// User must be logged in (verifyJwt) and provide a valid OTP to enable
router.post('/2fa/enable', [
  verifyJwt,
  body('token', 'OTP token is required').isLength({ min: 6, max: 6 }),
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }

  const { token } = req.body;
  
  try {
    const user = await User.findById(req.user.id);
    if (!user || !user.twofa.secret) {
      return res.status(400).json({ msg: 'User not found or 2FA secret not generated' });
    }

    // Verify the OTP token against the *temporarily saved* secret
    const isValid = authenticator.verify({
      token,
      secret: user.twofa.secret,
    });

    if (!isValid) {
      return res.status(400).json({ msg: 'Invalid 2FA token. Please try again.' });
    }

    // Token is valid, permanently enable 2FA
    user.twofa.enabled = true;
    await user.save();

    res.json({ msg: '2FA enabled successfully' });
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server error');
  }
});

export default router;