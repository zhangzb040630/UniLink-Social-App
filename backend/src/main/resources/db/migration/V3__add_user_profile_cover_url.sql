ALTER TABLE user_profiles
  ADD COLUMN cover_url VARCHAR(255) DEFAULT NULL AFTER avatar_url;
