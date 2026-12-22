\set ON_ERROR_STOP on
BEGIN;
ALTER TABLE life_cycle_stages ADD COLUMN IF NOT EXISTS description_en varchar(100);
UPDATE life_cycle_stages SET description_en = CASE image_key
 WHEN 'purchase-dmu50.jpg' THEN 'An overhead crane lifts a new CNC milling machine in a large factory workshop.'
 WHEN 'commissioning.jpg' THEN 'A technician in a blue shirt adjusts the inside of a CNC machine during setup.'
 WHEN 'maintenance-1.jpg' THEN 'A machinist checks a vertical CNC control panel with a keypad and buttons.'
 WHEN 'steel.jpg' THEN 'Gloved hands replace a shiny metal cutting tool on a milling machine.'
 WHEN 'repair-1.jpg' THEN 'A technician checks wiring and green circuit boards in a spindle control cabinet.'
 WHEN 'maintenance-2.jpg' THEN 'A worker inspects a large dark industrial machine during scheduled maintenance.'
 WHEN 'retrofit.jpg' THEN 'An engineer installs new wiring and electronics for a CNC drive upgrade.'
 WHEN 'maintenance-3.jpg' THEN 'Two engineers inspect cables and equipment on the factory production line.'
 WHEN 'repair-2.jpg' THEN 'Hands select a socket from a red toolbox to repair the coolant pump.'
 WHEN 'disposal.jpg' THEN 'A scrap machine hangs from a crane against a blue sky during dismantling.'
 ELSE CASE
  WHEN title LIKE 'Замена подшипников%' THEN 'A mechanic replaces worn spindle bearings on an industrial CNC machine.'
  WHEN title LIKE 'Утилизация%' THEN 'Industrial machinery is dismantled for recycling after its service life.'
  ELSE 'A technician maintains industrial equipment and tools in a workshop.'
 END
END WHERE status='опубликован' AND COALESCE(description_en,'')='';
COMMIT;
