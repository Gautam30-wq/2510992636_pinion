CREATE DATABASE IF NOT EXISTS WorldAuthoringDB;
USE WorldAuthoringDB;

CREATE TABLE Users (
  UserID        INT NOT NULL AUTO_INCREMENT,
  FirstName     VARCHAR(50)  NOT NULL,
  LastName      VARCHAR(50)  NOT NULL,
  Email         VARCHAR(100) NOT NULL,
  PasswordHash  VARCHAR(255) NOT NULL,
  Role          VARCHAR(15)  NOT NULL DEFAULT 'User',
  AccountStatus VARCHAR(10)  NOT NULL DEFAULT 'Active',
  CreatedDate   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (UserID),
  UNIQUE (Email),
  CHECK (Role IN ('User','Administrator')),
  CHECK (AccountStatus IN ('Active','Disabled'))
);

CREATE TABLE AssetCategory (
  CategoryID     INT NOT NULL AUTO_INCREMENT,
  CategoryName   VARCHAR(60) NOT NULL,
  Description    VARCHAR(255) NULL,
  CategoryStatus VARCHAR(10) NOT NULL DEFAULT 'Active',
  PRIMARY KEY (CategoryID),
  UNIQUE (CategoryName),
  CHECK (CategoryStatus IN ('Active','Inactive'))
);

CREATE TABLE Template (
  TemplateID       INT NOT NULL AUTO_INCREMENT,
  TemplateName     VARCHAR(100) NOT NULL,
  Description      VARCHAR(500) NULL,
  CreatedDate      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  TemplateStatus   VARCHAR(10) NOT NULL DEFAULT 'Active',
  PreviewReference VARCHAR(255) NULL,
  CreatedByAdminID INT NOT NULL,
  PRIMARY KEY (TemplateID),
  FOREIGN KEY (CreatedByAdminID) REFERENCES Users(UserID) ON DELETE RESTRICT,
  CHECK (TemplateStatus IN ('Active','Inactive'))   -- added in Phase 3
);

CREATE TABLE Asset (
  AssetID       INT NOT NULL AUTO_INCREMENT,
  AssetName     VARCHAR(100) NOT NULL,
  AssetType     VARCHAR(30)  NOT NULL,
  SourceType    VARCHAR(15)  NOT NULL,
  FileReference VARCHAR(255) NOT NULL,
  ImportDate    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  AssetStatus   VARCHAR(10)  NOT NULL DEFAULT 'Active',
  OwnerUserID   INT NULL,
  CategoryID    INT NULL,
  PRIMARY KEY (AssetID),
  FOREIGN KEY (OwnerUserID) REFERENCES Users(UserID) ON DELETE RESTRICT,
  FOREIGN KEY (CategoryID)  REFERENCES AssetCategory(CategoryID) ON DELETE RESTRICT,
  CHECK (SourceType IN ('Platform','UserImported')),
  CHECK (AssetStatus IN ('Active','Inactive')),     -- added in Phase 3
  CHECK ((SourceType = 'UserImported' AND OwnerUserID IS NOT NULL AND CategoryID IS NULL)
      OR (SourceType = 'Platform' AND OwnerUserID IS NULL))
);

CREATE TABLE AssetTag (
  AssetID INT NOT NULL,
  Tag     VARCHAR(40) NOT NULL,
  PRIMARY KEY (AssetID, Tag),
  FOREIGN KEY (AssetID) REFERENCES Asset(AssetID) ON DELETE CASCADE
);

CREATE TABLE Material (
  MaterialID       INT NOT NULL AUTO_INCREMENT,
  MaterialName     VARCHAR(60) NOT NULL,
  MaterialType     VARCHAR(30) NOT NULL,
  BaseColor        CHAR(7)     NOT NULL,
  Roughness        DECIMAL(3,2) NOT NULL,
  Metallic         DECIMAL(3,2) NOT NULL,
  TextureReference VARCHAR(255) NULL,
  MaterialStatus   VARCHAR(10) NOT NULL DEFAULT 'Active',
  PRIMARY KEY (MaterialID),
  CHECK (MaterialStatus IN ('Active','Inactive')),
  CHECK (Roughness BETWEEN 0 AND 1),                -- added in Phase 3
  CHECK (Metallic  BETWEEN 0 AND 1)                 -- added in Phase 3
);

CREATE TABLE Animation (
  AnimationID     INT NOT NULL AUTO_INCREMENT,
  AnimationName   VARCHAR(60) NOT NULL,
  AnimationType   VARCHAR(30) NOT NULL,
  Duration        DECIMAL(8,2) NOT NULL,
  LoopEnabled     BOOLEAN NOT NULL,
  PlaybackSpeed   DECIMAL(5,2) NOT NULL,
  AnimationStatus VARCHAR(10) NOT NULL DEFAULT 'Active',
  PRIMARY KEY (AnimationID),
  CHECK (Duration > 0),
  CHECK (PlaybackSpeed > 0)                         -- added in Phase 3
);

CREATE TABLE Project (
  ProjectID        INT NOT NULL AUTO_INCREMENT,
  ProjectName      VARCHAR(100) NOT NULL,
  Description      VARCHAR(500) NULL,
  CreatedDate      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  LastModifiedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ProjectStatus    VARCHAR(10) NOT NULL DEFAULT 'Active',
  CreatorUserID    INT NOT NULL,
  TemplateID       INT NULL,
  PRIMARY KEY (ProjectID),
  FOREIGN KEY (CreatorUserID) REFERENCES Users(UserID) ON DELETE RESTRICT,
  FOREIGN KEY (TemplateID) REFERENCES Template(TemplateID) ON DELETE SET NULL,
  CHECK (ProjectStatus IN ('Active','Archived'))
);

CREATE TABLE WorldObject (
  ProjectID     INT NOT NULL,
  WorldObjectID INT NOT NULL,      -- discriminator, numbered per project (not AUTO_INCREMENT)
  AssetID       INT NOT NULL,
  MaterialID    INT NULL,
  PositionX DECIMAL(10,4) NOT NULL, PositionY DECIMAL(10,4) NOT NULL, PositionZ DECIMAL(10,4) NOT NULL,
  RotationX DECIMAL(7,3)  NOT NULL, RotationY DECIMAL(7,3)  NOT NULL, RotationZ DECIMAL(7,3)  NOT NULL,
  ScaleX    DECIMAL(8,4)  NOT NULL, ScaleY    DECIMAL(8,4)  NOT NULL, ScaleZ    DECIMAL(8,4)  NOT NULL,
  CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ProjectID, WorldObjectID),
  FOREIGN KEY (ProjectID)  REFERENCES Project(ProjectID)   ON DELETE CASCADE,
  FOREIGN KEY (AssetID)    REFERENCES Asset(AssetID)       ON DELETE RESTRICT,
  FOREIGN KEY (MaterialID) REFERENCES Material(MaterialID) ON DELETE SET NULL
);

CREATE TABLE WorldObjectAnimation (
  ProjectID     INT NOT NULL,
  WorldObjectID INT NOT NULL,
  AnimationID   INT NOT NULL,
  PRIMARY KEY (ProjectID, WorldObjectID, AnimationID),
  FOREIGN KEY (ProjectID, WorldObjectID) REFERENCES WorldObject(ProjectID, WorldObjectID) ON DELETE CASCADE,
  FOREIGN KEY (AnimationID) REFERENCES Animation(AnimationID) ON DELETE RESTRICT
);

CREATE TABLE Interaction (
  InteractionID     INT NOT NULL AUTO_INCREMENT,
  ProjectID         INT NOT NULL,
  WorldObjectID     INT NOT NULL,
  TriggerType       VARCHAR(20) NOT NULL,
  ActionType        VARCHAR(20) NOT NULL,
  TargetReference   VARCHAR(255) NULL,
  InteractionStatus VARCHAR(10) NOT NULL DEFAULT 'Enabled',
  CreatedDate       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (InteractionID),
  FOREIGN KEY (ProjectID, WorldObjectID) REFERENCES WorldObject(ProjectID, WorldObjectID) ON DELETE CASCADE,
  CHECK (InteractionStatus IN ('Enabled','Disabled'))
);

CREATE TABLE ProjectCollaboration (
  CollaborationID     INT NOT NULL AUTO_INCREMENT,
  UserID              INT NOT NULL,
  ProjectID           INT NOT NULL,
  CollaborationRole   VARCHAR(20) NOT NULL,
  PermissionLevel     VARCHAR(10) NOT NULL,
  CollaborationStatus VARCHAR(10) NOT NULL DEFAULT 'Active',
  JoinedDate          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (CollaborationID),
  UNIQUE (UserID, ProjectID),
  FOREIGN KEY (UserID)    REFERENCES Users(UserID)     ON DELETE RESTRICT,
  FOREIGN KEY (ProjectID) REFERENCES Project(ProjectID) ON DELETE CASCADE,
  CHECK (CollaborationStatus IN ('Active','Suspended','Removed'))
);

CREATE TABLE ProjectVersion (
  VersionID         INT NOT NULL AUTO_INCREMENT,
  ProjectID         INT NOT NULL,
  VersionNumber     INT NOT NULL,
  VersionName       VARCHAR(100) NULL,
  SavedDate         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  VersionStatus     VARCHAR(10) NOT NULL,
  ChangeDescription VARCHAR(500) NULL,
  PRIMARY KEY (VersionID),
  UNIQUE (ProjectID, VersionNumber),
  FOREIGN KEY (ProjectID) REFERENCES Project(ProjectID) ON DELETE CASCADE,
  CHECK (VersionNumber > 0)                         -- added in Phase 3
);

CREATE TABLE Export (
  ExportID        INT NOT NULL AUTO_INCREMENT,
  VersionID       INT NOT NULL,
  ExportFormat    VARCHAR(20) NOT NULL,
  RequestedDate   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CompletionDate  DATETIME NULL,
  ExportStatus    VARCHAR(12) NOT NULL DEFAULT 'Pending',
  OutputReference VARCHAR(255) NULL,
  PRIMARY KEY (ExportID),
  FOREIGN KEY (VersionID) REFERENCES ProjectVersion(VersionID) ON DELETE CASCADE,
  CHECK (ExportStatus IN ('Pending','Processing','Completed','Failed')),
  CHECK (CompletionDate IS NULL OR (ExportStatus IN ('Completed','Failed') AND CompletionDate >= RequestedDate)),
  CHECK ((ExportStatus = 'Completed' AND OutputReference IS NOT NULL)
      OR (ExportStatus <> 'Completed' AND OutputReference IS NULL)),
  CHECK (ExportStatus NOT IN ('Completed','Failed') OR CompletionDate IS NOT NULL)
);

INSERT INTO Users (UserID, FirstName, LastName, Email, PasswordHash, Role) VALUES
 (1,'Aarav','Mehta','aarav.admin@worldauthor.com','$2b$12$hash_admin','Administrator'),
 (2,'Gautam','Singh','gautam@worldauthor.com','$2b$12$hash_gautam','User'),
 (3,'Riya','Kapoor','riya@worldauthor.com','$2b$12$hash_riya','User'),
 (4,'Kabir','Verma','kabir@worldauthor.com','$2b$12$hash_kabir','User');

INSERT INTO AssetCategory (CategoryID, CategoryName, Description) VALUES
 (1,'Furniture','Indoor furniture models'),
 (2,'Nature','Trees, rocks and terrain');

INSERT INTO Template (TemplateID, TemplateName, Description, PreviewReference, CreatedByAdminID) VALUES
 (1,'Empty Room','Basic room with lighting','/previews/room.png',1),
 (2,'Outdoor Park','Open park with ground plane','/previews/park.png',1);

INSERT INTO Asset (AssetID, AssetName, AssetType, SourceType, FileReference, OwnerUserID, CategoryID) VALUES
 (1,'Wooden Chair','Model3D','Platform','/assets/chair.glb',NULL,1),
 (2,'Oak Tree','Model3D','Platform','/assets/oak.glb',NULL,2),
 (3,'My Logo','Image','UserImported','/uploads/u2/logo.png',2,NULL);

INSERT INTO AssetTag (AssetID, Tag) VALUES
 (1,'furniture'),(1,'wood'),(2,'tree'),(2,'nature'),(3,'logo'); -- allows multiple tags for an asset cos composite key is used and it is different with different tags

INSERT INTO Material (MaterialID, MaterialName, MaterialType, BaseColor, Roughness, Metallic, TextureReference) VALUES
 (1,'Polished Oak','PBR','#8B5A2B',0.35,0.10,NULL),
 (2,'Matte Green','PBR','#2E8B57',0.90,0.00,'/tex/grass.png');

INSERT INTO Animation (AnimationID, AnimationName, AnimationType, Duration, LoopEnabled, PlaybackSpeed) VALUES
 (1,'Spin','Rotation',4.00,TRUE,1.00),
 (2,'Sway','Translation',2.50,TRUE,0.75);

INSERT INTO Project (ProjectID, ProjectName, Description, CreatorUserID, TemplateID) VALUES
 (1,'Living Room Demo','Furnished room scene',2,1),
 (2,'Park Scene','Outdoor scene with trees',3,2),
 (3,'Blank World','Built from scratch',2,NULL);

INSERT INTO WorldObject (ProjectID, WorldObjectID, AssetID, MaterialID,
  PositionX, PositionY, PositionZ, RotationX, RotationY, RotationZ, ScaleX, ScaleY, ScaleZ) VALUES
 (1,1,1,1, 0,0,0,    0,0,0,  1,1,1),
 (1,2,3,NULL, 2.5,1,0, 0,90,0, 1,1,1),
 (2,1,2,2, 5,0,-3,   0,0,0,  1.5,1.5,1.5),
 (2,2,1,NULL, -1,0,4, 0,45,0, 1,1,1);

INSERT INTO WorldObjectAnimation (ProjectID, WorldObjectID, AnimationID) VALUES
 (1,1,1),(2,1,2),(2,1,1);

INSERT INTO Interaction (ProjectID, WorldObjectID, TriggerType, ActionType, TargetReference) VALUES
 (1,1,'OnClick','PlayAnimation','AnimationID:1'),
 (2,1,'OnHover','ShowTooltip',NULL);

INSERT INTO ProjectCollaboration (UserID, ProjectID, CollaborationRole, PermissionLevel) VALUES
 (3,1,'Editor','Write'),
 (2,2,'Viewer','Read');

INSERT INTO ProjectVersion (ProjectID, VersionNumber, VersionName, VersionStatus, ChangeDescription) VALUES
 (1,1,'Initial layout','Saved','First save'),
 (1,2,'Added logo','Saved','Placed logo on wall'),
 (2,1,'Park draft','Saved','Tree and bench');

INSERT INTO Export (VersionID, ExportFormat, ExportStatus, RequestedDate, CompletionDate, OutputReference) VALUES
 (1,'HTML-ThreeJS','Completed','2026-11-10 10:00:00','2026-11-10 10:02:00','/exports/p1_v1.zip'),
 (2,'HTML-ThreeJS','Pending','2026-11-11 09:00:00',NULL,NULL),
 (3,'JSON','Failed','2026-11-12 15:00:00','2026-11-12 15:01:00',NULL);

SHOW TABLES;
DESCRIBE Asset;                     -- repeat for other tables
DESCRIBE WorldObject;
DESCRIBE Export;

SELECT TABLE_NAME, COLUMN_NAME, REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA='WorldAuthoringDB' AND REFERENCED_TABLE_NAME IS NOT NULL;

SELECT 'Users', COUNT(*) FROM Users UNION ALL SELECT 'Asset', COUNT(*) FROM Asset
UNION ALL SELECT 'WorldObject', COUNT(*) FROM WorldObject UNION ALL SELECT 'Export', COUNT(*) FROM Export;

INSERT INTO Users (UserID,FirstName,LastName,Email,PasswordHash)
 VALUES (9,'X','Y','gautam@worldauthor.com','h'); -- duplicate email
 
 INSERT INTO Project (ProjectName, CreatorUserID) VALUES ('Bad',99); -- fk constraint
 
 INSERT INTO WorldObject (ProjectID,WorldObjectID,AssetID,PositionX,PositionY,PositionZ,
  RotationX,RotationY,RotationZ,ScaleX,ScaleY,ScaleZ) VALUES (1,1,2,0,0,0,0,0,0,1,1,1); -- duplicate primary/composite key
  
  INSERT INTO Asset (AssetName,AssetType,SourceType,FileReference,OwnerUserID)
 VALUES ('Bad','Model3D','Platform','/x.glb',2); -- violates the rule where with source type platform not null, oeneruserid should be null
 
 INSERT INTO ProjectCollaboration (UserID,ProjectID,CollaborationRole,PermissionLevel)
 VALUES (3,1,'Viewer','Read'); -- reassignment of user in same project,  error.
 
 INSERT INTO Export (VersionID,ExportFormat,ExportStatus) VALUES (1,'JSON','Completed'); -- didn't include completion date and output reference(file path or else)
 
 DELETE FROM Users WHERE UserID = 2; -- fails because the user still owns a project
 
 START TRANSACTION;
DELETE FROM Project WHERE ProjectID = 1;
SELECT COUNT(*) FROM WorldObject WHERE ProjectID = 1;
SELECT COUNT(*) FROM ProjectVersion WHERE ProjectID = 1;
ROLLBACK;
SELECT COUNT(*) FROM WorldObject WHERE ProjectID = 1;

-- (a) Project, creator and template (LEFT JOIN keeps scratch projects)
SELECT p.ProjectID, p.ProjectName, CONCAT(u.FirstName,' ',u.LastName) AS Creator, t.TemplateName
FROM Project p JOIN Users u ON u.UserID = p.CreatorUserID
LEFT JOIN Template t ON t.TemplateID = p.TemplateID;

-- (b) World objects with asset, category and material
SELECT p.ProjectName, wo.WorldObjectID, a.AssetName, c.CategoryName, m.MaterialName,
       wo.PositionX, wo.PositionY, wo.PositionZ
FROM WorldObject wo
JOIN Project p ON p.ProjectID = wo.ProjectID
JOIN Asset a ON a.AssetID = wo.AssetID
LEFT JOIN AssetCategory c ON c.CategoryID = a.CategoryID
LEFT JOIN Material m ON m.MaterialID = wo.MaterialID;

-- (c) Animations per world object (M:N through WorldObjectAnimation)
SELECT p.ProjectName, wo.WorldObjectID, an.AnimationName, an.Duration
FROM WorldObjectAnimation woa
JOIN WorldObject wo ON wo.ProjectID = woa.ProjectID AND wo.WorldObjectID = woa.WorldObjectID
JOIN Project p ON p.ProjectID = wo.ProjectID
JOIN Animation an ON an.AnimationID = woa.AnimationID; -- joins makes it pick only those objects that are in all both tables

-- (d) Tags per asset (multivalued attribute)
SELECT a.AssetName, GROUP_CONCAT(t.Tag ORDER BY t.Tag) AS Tags
FROM Asset a LEFT JOIN AssetTag t ON t.AssetID = a.AssetID GROUP BY a.AssetID, a.AssetName;

-- (e) Exports with version, project and creator
SELECT e.ExportID, e.ExportFormat, e.ExportStatus, pv.VersionNumber, p.ProjectName, u.Email
FROM Export e JOIN ProjectVersion pv ON pv.VersionID = e.VersionID
JOIN Project p ON p.ProjectID = pv.ProjectID JOIN Users u ON u.UserID = p.CreatorUserID;
-- max version number is checked for the project and snapshot is saved in projectversion table
-- (f) Collaborators
SELECT p.ProjectName, u.FirstName, pc.CollaborationRole, pc.PermissionLevel
FROM ProjectCollaboration pc JOIN Users u ON u.UserID = pc.UserID JOIN Project p ON p.ProjectID = pc.ProjectID;

-- (g) Derived attribute ObjectCount (computed, never stored)
SELECT p.ProjectID, p.ProjectName, COUNT(wo.WorldObjectID) AS ObjectCount
FROM Project p LEFT JOIN WorldObject wo ON wo.ProjectID = p.ProjectID GROUP BY p.ProjectID, p.ProjectName;

SELECT COUNT(*) AS original_rows FROM WorldObject;

SELECT COUNT(*) AS rejoined_rows
FROM WorldObject wo
JOIN Project p ON p.ProjectID = wo.ProjectID
JOIN Users u ON u.UserID = p.CreatorUserID
JOIN Asset a ON a.AssetID = wo.AssetID
LEFT JOIN AssetCategory c ON c.CategoryID = a.CategoryID
LEFT JOIN Material m ON m.MaterialID = wo.MaterialID;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_project_object_count$$

CREATE FUNCTION fn_project_object_count(p_project_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*) INTO v_count
    FROM WorldObject
    WHERE ProjectID = p_project_id;

    RETURN v_count;
END$$

DELIMITER ;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_user_can_edit$$
-- checks wheteher user can deit a project by checking he is creator or active collaborator.
CREATE FUNCTION fn_user_can_edit(p_user_id INT, p_project_id INT) -- counts objects in a project currently
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    DECLARE v_active     INT DEFAULT 0;
    DECLARE v_is_creator INT DEFAULT 0;
    DECLARE v_is_editor  INT DEFAULT 0;

    -- 1. Disabled accounts can never edit
    SELECT COUNT(*) INTO v_active
    FROM Users
    WHERE UserID = p_user_id AND AccountStatus = 'Active';

    IF v_active = 0 THEN
        RETURN FALSE;
    END IF;

    -- 2. The project creator can always edit
    SELECT COUNT(*) INTO v_is_creator
    FROM Project
    WHERE ProjectID = p_project_id AND CreatorUserID = p_user_id;

    -- 3. An active collaborator with Write permission can edit
    SELECT COUNT(*) INTO v_is_editor
    FROM ProjectCollaboration
    WHERE ProjectID = p_project_id
      AND UserID = p_user_id
      AND CollaborationStatus = 'Active'
      AND PermissionLevel = 'Write';

    RETURN (v_is_creator > 0 OR v_is_editor > 0);
END$$

DELIMITER ;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_template_admin_only$$
-- prevents non-admins from creating new pre-built templates
CREATE TRIGGER trg_template_admin_only
BEFORE INSERT ON Template
FOR EACH ROW
BEGIN
    DECLARE v_role   VARCHAR(15);
    DECLARE v_status VARCHAR(10);

    SELECT Role, AccountStatus INTO v_role, v_status
    FROM Users
    WHERE UserID = NEW.CreatedByAdminID;

    IF v_role IS NULL OR v_role <> 'Administrator' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only an Administrator can create or manage templates';
    END IF;

    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Administrator account is not active';
    END IF;
END$$

DELIMITER ;

DELIMITER $$
DROP TRIGGER IF EXISTS trg_worldobject_asset_access$$
-- who can insert worldobjects(assets) in world - only collaboartors can.
CREATE TRIGGER trg_worldobject_asset_access
BEFORE INSERT ON WorldObject
FOR EACH ROW
BEGIN
    DECLARE v_source  VARCHAR(15);
    DECLARE v_owner   INT;
    DECLARE v_status  VARCHAR(10);
    DECLARE v_allowed INT DEFAULT 0;

    SELECT SourceType, OwnerUserID, AssetStatus
      INTO v_source, v_owner, v_status
    FROM Asset
    WHERE AssetID = NEW.AssetID;

    -- Rule 1: inactive assets cannot be placed in a world
    IF v_status IS NOT NULL AND v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Inactive assets cannot be placed in a project';
    END IF;

    -- Rule 2: a user-imported asset is private to its owner (BR-8).
    -- It may only be used in a project that its owner created or actively collaborates on.
    IF v_source = 'UserImported' THEN
        SELECT COUNT(*) INTO v_allowed
        FROM Project p
        WHERE p.ProjectID = NEW.ProjectID
          AND ( p.CreatorUserID = v_owner
                OR EXISTS (SELECT 1
                           FROM ProjectCollaboration pc
                           WHERE pc.ProjectID = p.ProjectID
                             AND pc.UserID = v_owner
                             AND pc.CollaborationStatus = 'Active') );

        IF v_allowed = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Private asset: its owner is not part of this project';
        END IF;
    END IF;
END$$

DELIMITER ;


DROP PROCEDURE IF EXISTS sp_add_world_object;
DELIMITER $$
CREATE PROCEDURE sp_add_world_object(
    IN  p_user_id       INT,
    IN  p_project_id    INT,
    IN  p_asset_id      INT,
    IN  p_material_id   INT,            -- NULL means "no material"
    IN  p_pos_x         DECIMAL(10,4),
    IN  p_pos_y         DECIMAL(10,4),
    IN  p_pos_z         DECIMAL(10,4),
    OUT p_new_object_id INT,
    OUT p_message       VARCHAR(255)
)
BEGIN
    DECLARE v_asset_status    VARCHAR(10);
    DECLARE v_material_status VARCHAR(10);
    DECLARE v_err             VARCHAR(255);

    -- Error handler: any SQL error or SIGNAL below ends up here
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        ROLLBACK;
        SET p_new_object_id = NULL;
        SET p_message = CONCAT('FAILED: ', v_err);
    END;

    START TRANSACTION;

    -- 1. Project must exist
    IF NOT EXISTS (SELECT 1 FROM Project WHERE ProjectID = p_project_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project does not exist';
    END IF;

    -- 2. User must be allowed to edit this project
    IF fn_user_can_edit(p_user_id, p_project_id) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User has no edit permission on this project';
    END IF;

    -- 3. Asset must exist and be active
    SELECT AssetStatus INTO v_asset_status
    FROM Asset WHERE AssetID = p_asset_id;

    IF v_asset_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Asset does not exist';
    ELSEIF v_asset_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Asset is not active';
    END IF;

    -- 4. Material (optional) must exist and be active
    IF p_material_id IS NOT NULL THEN
        SELECT MaterialStatus INTO v_material_status
        FROM Material WHERE MaterialID = p_material_id;

        IF v_material_status IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Material does not exist';
        ELSEIF v_material_status <> 'Active' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Material is not active';
        END IF;
    END IF;

    -- 5. Next WorldObjectID inside this project (the discriminator of the weak entity)
    SELECT COALESCE(MAX(WorldObjectID), 0) + 1 INTO p_new_object_id
    FROM WorldObject
    WHERE ProjectID = p_project_id
    FOR UPDATE;

    -- 6. Insert (trigger trg_worldobject_asset_access also runs here)
    INSERT INTO WorldObject
        (ProjectID, WorldObjectID, AssetID, MaterialID,
         PositionX, PositionY, PositionZ,
         RotationX, RotationY, RotationZ,
         ScaleX, ScaleY, ScaleZ)
    VALUES
        (p_project_id, p_new_object_id, p_asset_id, p_material_id,
         p_pos_x, p_pos_y, p_pos_z,
         0, 0, 0,
         1, 1, 1);

    UPDATE Project
    SET LastModifiedDate = NOW()
    WHERE ProjectID = p_project_id;

    COMMIT;
    SET p_message = CONCAT('OK: world object ', p_new_object_id,
                           ' added to project ', p_project_id);
END$$

DELIMITER ;


DELIMITER $$

DROP PROCEDURE IF EXISTS sp_request_export$$

CREATE PROCEDURE sp_request_export(
    IN  p_user_id    INT,
    IN  p_project_id INT,
    IN  p_format     VARCHAR(20),
    OUT p_export_id  INT,
    OUT p_message    VARCHAR(255)
)
BEGIN
    DECLARE v_status     VARCHAR(10);
    DECLARE v_next_no    INT;
    DECLARE v_version_id INT;
    DECLARE v_err        VARCHAR(255);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        ROLLBACK;
        SET p_export_id = NULL;
        SET p_message = CONCAT('FAILED: ', v_err);
    END;

    START TRANSACTION;

    -- 1. Checks
    SELECT ProjectStatus INTO v_status
    FROM Project WHERE ProjectID = p_project_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project does not exist';
    ELSEIF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Archived projects cannot be exported';
    END IF;

    IF fn_user_can_edit(p_user_id, p_project_id) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User has no edit permission on this project';
    END IF;

    IF fn_project_object_count(p_project_id) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project has no world objects to export';
    END IF;

    IF p_format IS NULL OR TRIM(p_format) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Export format is required';
    END IF;

    -- 2. Save a new version (numbering is per project, BR-16)
    SELECT COALESCE(MAX(VersionNumber), 0) + 1 INTO v_next_no
    FROM ProjectVersion
    WHERE ProjectID = p_project_id
    FOR UPDATE;

    INSERT INTO ProjectVersion
        (ProjectID, VersionNumber, VersionName, VersionStatus, ChangeDescription)
    VALUES
        (p_project_id, v_next_no, CONCAT('Export snapshot v', v_next_no),
         'Saved', 'Created automatically for an export request');

    SET v_version_id = LAST_INSERT_ID();

    -- 3. Queue the export for that version (BR-17)
    INSERT INTO Export (VersionID, ExportFormat, ExportStatus)
    VALUES (v_version_id, TRIM(p_format), 'Pending');

    SET p_export_id = LAST_INSERT_ID();

    COMMIT;
    SET p_message = CONCAT('OK: version ', v_next_no, ' saved and export queued (Pending)');
END$$

DELIMITER ;


DELIMITER $$

DROP PROCEDURE IF EXISTS sp_project_report$$

CREATE PROCEDURE sp_project_report()
BEGIN
    DECLARE v_done      INT DEFAULT 0;
    DECLARE v_pid       INT;
    DECLARE v_pname     VARCHAR(100);
    DECLARE v_versions  INT;
    DECLARE v_completed INT;
    DECLARE v_pending   INT;
    DECLARE v_failed    INT;
    DECLARE v_err       VARCHAR(255);

    -- Cursor: one row per project
    DECLARE cur_projects CURSOR FOR
        SELECT ProjectID, ProjectName FROM Project ORDER BY ProjectID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        DROP TEMPORARY TABLE IF EXISTS tmp_project_report;
        SELECT CONCAT('FAILED: ', v_err) AS message;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_project_report;
    CREATE TEMPORARY TABLE tmp_project_report (
        ProjectID        INT,
        ProjectName      VARCHAR(100),
        ObjectCount      INT,
        VersionCount     INT,
        CompletedExports INT,
        PendingExports   INT,
        FailedExports    INT
    );

    OPEN cur_projects;

    project_loop: LOOP
        FETCH cur_projects INTO v_pid, v_pname;
        IF v_done = 1 THEN
            LEAVE project_loop;
        END IF;

        -- COUNT(*) always returns a row, so it never triggers the NOT FOUND handler
        SELECT COUNT(*) INTO v_versions
        FROM ProjectVersion WHERE ProjectID = v_pid;

        SELECT COUNT(*) INTO v_completed
        FROM Export e JOIN ProjectVersion v ON v.VersionID = e.VersionID
        WHERE v.ProjectID = v_pid AND e.ExportStatus = 'Completed';

        SELECT COUNT(*) INTO v_pending
        FROM Export e JOIN ProjectVersion v ON v.VersionID = e.VersionID
        WHERE v.ProjectID = v_pid AND e.ExportStatus IN ('Pending','Processing');

        SELECT COUNT(*) INTO v_failed
        FROM Export e JOIN ProjectVersion v ON v.VersionID = e.VersionID
        WHERE v.ProjectID = v_pid AND e.ExportStatus = 'Failed';

        INSERT INTO tmp_project_report
        VALUES (v_pid, v_pname, fn_project_object_count(v_pid),
                v_versions, v_completed, v_pending, v_failed);
    END LOOP;

    CLOSE cur_projects;

    SELECT * FROM tmp_project_report ORDER BY ProjectID;
    DROP TEMPORARY TABLE tmp_project_report;
END$$

DELIMITER ;


DELIMITER $$

DROP PROCEDURE IF EXISTS sp_expire_pending_exports$$

CREATE PROCEDURE sp_expire_pending_exports(
    IN  p_hours   INT,
    OUT p_expired INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_done      INT DEFAULT 0;
    DECLARE v_export_id INT;
    DECLARE v_err       VARCHAR(255);

    -- Cursor: pending exports that have waited longer than p_hours
    DECLARE cur_stale CURSOR FOR
        SELECT ExportID
        FROM Export
        WHERE ExportStatus = 'Pending'
          AND RequestedDate < NOW() - INTERVAL p_hours HOUR
        ORDER BY ExportID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        ROLLBACK;
        SET p_expired = 0;
        SET p_message = CONCAT('FAILED: ', v_err);
    END;

    SET p_expired = 0;

    IF p_hours IS NULL OR p_hours <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hours must be greater than zero';
    END IF;

    START TRANSACTION;
    OPEN cur_stale;

    expire_loop: LOOP
        FETCH cur_stale INTO v_export_id;
        IF v_done = 1 THEN
            LEAVE expire_loop;
        END IF;

        -- Failed exports need a CompletionDate and no OutputReference (Phase 3 CHECKs)
        UPDATE Export
        SET ExportStatus = 'Failed', CompletionDate = NOW()
        WHERE ExportID = v_export_id;

        SET p_expired = p_expired + 1;
    END LOOP;

    CLOSE cur_stale;
    COMMIT;

    SET p_message = CONCAT('OK: ', p_expired, ' pending export(s) older than ',
                           p_hours, ' hour(s) marked Failed');
END$$

DELIMITER ;


SELECT ProjectID, ProjectName, fn_project_object_count(ProjectID) AS ObjectCount
FROM Project;

SELECT u.UserID, u.FirstName, p.ProjectID,
       fn_user_can_edit(u.UserID, p.ProjectID) AS can_edit
FROM Users u CROSS JOIN Project p
WHERE u.UserID IN (2, 3, 4)
ORDER BY u.UserID, p.ProjectID;

-- (a) a normal user (id 2) tries to create a template -> must fail
INSERT INTO Template (TemplateName, CreatedByAdminID) VALUES ('Winter Village', 2);

-- (b) the administrator (id 1) creates one -> allowed
START TRANSACTION;
INSERT INTO Template (TemplateName, CreatedByAdminID) VALUES ('Winter Village', 1);
SELECT TemplateName, CreatedByAdminID, TemplateStatus
FROM Template WHERE TemplateName = 'Winter Village';
ROLLBACK;

START TRANSACTION;
INSERT INTO WorldObject (ProjectID, WorldObjectID, AssetID,
       PositionX, PositionY, PositionZ, RotationX, RotationY, RotationZ, ScaleX, ScaleY, ScaleZ)
VALUES (3, 1, 3, 0,0,0, 0,0,0, 1,1,1);
SELECT ProjectID, WorldObjectID, AssetID FROM WorldObject WHERE ProjectID = 3;

UPDATE ProjectCollaboration SET CollaborationStatus = 'Removed'
WHERE UserID = 2 AND ProjectID = 2;

INSERT INTO WorldObject (ProjectID, WorldObjectID, AssetID,
       PositionX, PositionY, PositionZ, RotationX, RotationY, RotationZ, ScaleX, ScaleY, ScaleZ)
VALUES (2, 3, 3, 0,0,0, 0,0,0, 1,1,1);       -- fails

ROLLBACK;   -- undoes part (a) and the UPDATE (run it as a separate statement, Workbench stops at the error)


-- (a) valid call: the creator adds an Oak Tree with the Matte Green material
CALL sp_add_world_object(2, 1, 2, 2, 3, 0, 1, @new_id, @msg);
SELECT @new_id AS new_object_id, @msg AS message;

-- (b) user 4 has no rights on project 1
CALL sp_add_world_object(4, 1, 2, NULL, 0, 0, 0, @new_id, @msg);
SELECT @new_id AS new_object_id, @msg AS message;

-- (c) asset 99 does not exist
CALL sp_add_world_object(2, 1, 99, NULL, 0, 0, 0, @new_id, @msg);
SELECT @new_id AS new_object_id, @msg AS message;


SELECT wo.WorldObjectID, a.AssetName, m.MaterialName,
       wo.PositionX, wo.PositionY, wo.PositionZ
FROM WorldObject wo
JOIN Asset a ON a.AssetID = wo.AssetID
LEFT JOIN Material m ON m.MaterialID = wo.MaterialID
WHERE wo.ProjectID = 1
ORDER BY wo.WorldObjectID;



-- (a) valid call: saves version 3 of project 1 and queues an export
CALL sp_request_export(2, 1, 'HTML-ThreeJS', @export_id, @msg);
SELECT @msg AS message;

-- (b) project 3 has no world objects
CALL sp_request_export(2, 3, 'JSON', @export_id, @msg);
SELECT @msg AS message;

-- (c) user 4 has no rights on project 1
CALL sp_request_export(4, 1, 'JSON', @export_id, @msg);
SELECT @msg AS message;

CALL sp_project_report();


SELECT p.ProjectName, v.VersionNumber, v.VersionName, e.ExportFormat, e.ExportStatus
FROM Export e
JOIN ProjectVersion v ON v.VersionID = e.VersionID
JOIN Project p ON p.ProjectID = v.ProjectID
ORDER BY e.ExportID;





CALL sp_expire_pending_exports(24, @expired, @msg);
SELECT @expired AS expired, @msg AS message;

CALL sp_expire_pending_exports(0, @expired, @msg);
SELECT @expired AS expired, @msg AS message;


SELECT ExportID, ExportStatus, CompletionDate IS NOT NULL AS has_completion_date
FROM Export
WHERE ExportID <= 3
ORDER BY ExportID;