const User = require('../models/User');

/**
 * Resolves the MongoDB User ID from req.auth, lazily upserting a Firebase user
 * if a request races ahead of /auth/sync.
 */
async function resolveAuthUserId(req) {
  if (req.auth?.userId) return req.auth.userId;
  if (!req.auth?.firebaseUid) return null;

  const { firebaseUid, email, phone, picture, name } = req.auth;
  let user;
  try {
    user = await User.findOneAndUpdate(
      { firebaseUid },
      {
        $setOnInsert: {
          firebaseUid,
          email: email || undefined,
          phone: phone || undefined,
          displayName: name || undefined,
          photoUrl: picture || undefined,
          role: 'customer',
          isActive: true,
        },
      },
      { new: true, upsert: true, runValidators: true }
    );
  } catch (err) {
    if (err.code === 11000) {
      user = await User.findOne({ firebaseUid });
    } else {
      throw err;
    }
  }

  if (!user || !user.isActive) return null;
  req.auth.userId = user._id.toString();
  return req.auth.userId;
}

module.exports = { resolveAuthUserId };
