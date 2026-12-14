-- Short blurb shown under the Press page intro video
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS press_description text NOT NULL DEFAULT '';
