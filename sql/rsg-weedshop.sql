-- rsg-weedshop creates these tables by itself (Config.AutoDatabase). Import them by hand only when that is off.
CREATE TABLE IF NOT EXISTS rsg_weedshop (id TINYINT UNSIGNED NOT NULL PRIMARY KEY, owner VARCHAR(20) NOT NULL DEFAULT '', owner_name VARCHAR(60) NOT NULL DEFAULT '', price INT UNSIGNED NOT NULL DEFAULT 0, data TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS rsg_weedshop_team (citizenid VARCHAR(20) NOT NULL PRIMARY KEY, name VARCHAR(60) NOT NULL DEFAULT '');
CREATE TABLE IF NOT EXISTS rsg_weedshop_log (id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY, name VARCHAR(60) NOT NULL DEFAULT '', kind VARCHAR(20) NOT NULL, amount INT NOT NULL DEFAULT 0, bags INT NOT NULL DEFAULT 0, created INT UNSIGNED NOT NULL, KEY created (created));
