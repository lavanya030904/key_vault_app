// import jwt from 'jsonwebtoken';

// export default function (req, res, next) {
//   const authHeader = req.headers.authorization;
//   if (!authHeader) return res.status(401).json({ msg: "Authorization header missing" });

//   const token = authHeader.split(" ")[1];
//   if (!token) return res.status(401).json({ msg: "Token missing" });

//   try {
//     const decoded = jwt.verify(token, process.env.JWT_SECRET);
//     req.user = { id: decoded.id, role: decoded.role };
//     next();
//   } catch (err) {
//     return res.status(401).json({ msg: "Invalid or expired token" });
//   }
// }


import jwt from 'jsonwebtoken';
import User from '../model/Users.js'; // Ensure this path is correct

/**
 * @typedef {Object} AuthenticatedRequest
 * @property {Object} user
 * @property {string} user.id
 * @property {string} user.email
 * @property {'user' | 'admin'} user.role
 * * @param {import('express').Request & AuthenticatedRequest} req
 * @param {import('express').Response} res
 * @param {import('express').NextFunction} next
 */
export const verifyJwt = async (req, res, next) => {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ msg: 'No token, authorization denied' });
  }

  try {
    const token = authHeader.split(' ')[1];
    
    if (!token) {
      return res.status(401).json({ msg: 'Token is malformed, authorization denied' });
    }

    // Verify token
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    
    // Add user from payload to request object
    // We fetch the user to ensure they still exist
    const user = await User.findById(decoded.id).select('-password');
    if (!user) {
      return res.status(401).json({ msg: 'User not found, authorization denied' });
    }

    req.user = user; // Now req.user contains id, email, role
    next();

  } catch (err) {
    console.error('JWT Error:', err.message);
    res.status(401).json({ msg: 'Token is not valid' });
  }
};