-- Run as your personal lab role. Replace the role, warehouse, lab schema,
-- and every BOOTCAMP.STUDENT_ZW with your approved course source schema.
USE ROLE AI_AGENTS_ALICE;
USE SECONDARY ROLES NONE;
USE WAREHOUSE BOOTCAMP_WH;
USE SCHEMA BOOTCAMP.STUDENT_<YOURNAME>;

CREATE OR REPLACE PROCEDURE GET_SLIDE_URL(LESSON_SLUG VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
  asset_path VARCHAR;
  path_count NUMBER;
BEGIN
  IF (LESSON_SLUG IS NULL OR TRIM(LESSON_SLUG) = '') THEN
    RETURN 'Invalid input: supply an exact lesson slug.';
  END IF;

  SELECT COUNT(DISTINCT c.lesson_slug || '/' || c.deck_id || '/' || c.source_filename),
         MIN(c.lesson_slug || '/' || c.deck_id || '/' || c.source_filename)
    INTO :path_count, :asset_path
  FROM BOOTCAMP.STUDENT_ZW.SEARCH_CORPUS AS c
  WHERE c.source_type = 'slide' AND c.lesson_slug = :LESSON_SLUG;

  IF (path_count = 0) THEN
    RETURN 'No slide deck found for lesson ' || LESSON_SLUG;
  ELSEIF (path_count > 1) THEN
    RETURN 'Multiple slide decks found for lesson ' || LESSON_SLUG || '; no URL generated.';
  END IF;

  IF (NOT EXISTS (
    SELECT 1 FROM DIRECTORY(@BOOTCAMP.STUDENT_ZW.LESSON_SLIDES)
    WHERE relative_path = :asset_path
  )) THEN
    RETURN 'Slide deck is missing from the LESSON_SLIDES directory.';
  END IF;

  RETURN GET_PRESIGNED_URL(@BOOTCAMP.STUDENT_ZW.LESSON_SLIDES, :asset_path, 3600);
END;
$$;

CREATE OR REPLACE PROCEDURE GET_SLIDE_IMAGE_URL(LESSON_SLUG VARCHAR, PAGE_NUMBER NUMBER)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
  asset_path VARCHAR;
  path_count NUMBER;
BEGIN
  IF (LESSON_SLUG IS NULL OR TRIM(LESSON_SLUG) = ''
      OR PAGE_NUMBER IS NULL OR PAGE_NUMBER < 1) THEN
    RETURN 'Invalid input: supply an exact lesson slug and a positive, 1-based page number.';
  END IF;

  SELECT COUNT(DISTINCT i.image_path), MIN('blog_images/' || i.image_path)
    INTO :path_count, :asset_path
  FROM BOOTCAMP.STUDENT_ZW.SLIDE_DECKS AS d
  JOIN BOOTCAMP.STUDENT_ZW.SLIDE_IMAGES AS i ON i.deck_id = d.deck_id
  WHERE d.lesson_slug = :LESSON_SLUG AND i.page_number = :PAGE_NUMBER;

  IF (path_count = 0) THEN
    RETURN 'No rendered image found for that lesson and page.';
  ELSEIF (path_count > 1) THEN
    RETURN 'Multiple rendered images match that lesson and page; no URL generated.';
  END IF;

  IF (NOT EXISTS (
    SELECT 1 FROM DIRECTORY(@BOOTCAMP.STUDENT_ZW.LESSON_SLIDES)
    WHERE relative_path = :asset_path
  )) THEN
    RETURN 'Page image is missing from LESSON_SLIDES/blog_images/.';
  END IF;

  RETURN GET_PRESIGNED_URL(@BOOTCAMP.STUDENT_ZW.LESSON_SLIDES, :asset_path, 3600);
END;
$$;

-- Expected: a PDF URL and an image URL. Open both before they expire.
CALL GET_SLIDE_URL('unstructureddatamodelingonsnowflakeday1lecture-nov26');
CALL GET_SLIDE_IMAGE_URL('unstructureddatamodelingonsnowflakeday1lecture-nov26', 15);
-- Expected: explanatory messages, not URLs.
CALL GET_SLIDE_URL('no-such-lab-lesson');
CALL GET_SLIDE_IMAGE_URL('unstructureddatamodelingonsnowflakeday1lecture-nov26', 0);
CALL GET_SLIDE_IMAGE_URL('unstructureddatamodelingonsnowflakeday1lecture-nov26', 999999);
