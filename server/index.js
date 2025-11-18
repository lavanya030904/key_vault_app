import express from 'express';
import cors from 'cors';
import mongoose from 'mongoose';
import dotenv from 'dotenv';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import authRoutes from './routes/auth.js';
import vaultRoutes from './routes/vault.js';
import auditRoutes from './routes/audit.js'; // For audit log viewing
import errorMiddleware from './middleware/error.js';

dotenv.config();

const app = express();
app.use(express.json());

// CORS for mobile: in production tighten this up
app.use(cors({
  origin: ['http://localhost:5173', 'exp://localhost:19000', 'your-production-app-domain'],
  credentials: true
}));

app.use(helmet());

const limiter = rateLimit({
  windowMs: Number(process.env.RATE_LIMIT_WINDOW_MS),
  max: Number(process.env.RATE_LIMIT_MAX),
  message: "Too many requests from this IP, please try again later"
});
app.use(limiter);

// Routes
app.use('/api/auth', authRoutes);
app.use('/api/vault', vaultRoutes);
app.use('/api/audit', auditRoutes);

// Global error handler (must be last)
app.use(errorMiddleware);

mongoose.connect(process.env.MONGODB_URI)
  .then(() => {
    app.listen(process.env.PORT, () => {
      console.log(`Server is running on port ${process.env.PORT}`);
    });
  }).catch(err => {
    console.error("Mongo connection error: ", err);
  });
