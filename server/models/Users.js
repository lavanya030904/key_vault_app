import mongoose from 'mongoose';

const userSchema = new mongoose.Schema({
  email: { type: String, unique: true, required: true },
  password: { type: String, required: true },
  role: { type: String, enum: ['user', 'admin'], default: 'user' },
  twofa: {
    enabled: { type: Boolean, default: false },
    secret: { type: String }
  },
  createdAt: { type: Date, default: Date.now }
});

export default mongoose.model('User', userSchema);
