<?php
declare(strict_types=1);

// Besondere Profil-Banner aus dem Spiel (scripts/banners.gd). Für die Vorschau auf der Seite reichen Name und Farben.
const GAME_BANNERS = [
    'bn_inferno' => ['name' => 'Inferno', 'rarity' => 2, 'c1' => 'ff3a0a', 'c2' => 'ffd23f'],
    'bn_blaufeuer' => ['name' => 'Blaues Feuer', 'rarity' => 2, 'c1' => '1f6fff', 'c2' => 'bfe9ff'],
    'bn_synthwave' => ['name' => 'Neon-Highway', 'rarity' => 3, 'c1' => 'ff3fb4', 'c2' => '1fe8ff'],
    'bn_synthwave_rot' => ['name' => 'Abendrausch', 'rarity' => 3, 'c1' => 'ff6a1f', 'c2' => 'a35bff'],
    'bn_nordlicht' => ['name' => 'Nordlicht', 'rarity' => 2, 'c1' => '3dffb0', 'c2' => 'a35bff'],
    'bn_polar' => ['name' => 'Polarnacht', 'rarity' => 2, 'c1' => 'ff3f6a', 'c2' => 'f5c518'],
    'bn_speed' => ['name' => 'Überschall', 'rarity' => 1, 'c1' => 'ff6a1f', 'c2' => 'ffffff'],
    'bn_speed_blau' => ['name' => 'Windkanal', 'rarity' => 1, 'c1' => '3d8bfd', 'c2' => 'bfe9ff'],
    'bn_waben' => ['name' => 'Energieschild', 'rarity' => 2, 'c1' => '1fd1c1', 'c2' => 'eef1f4'],
    'bn_waben_gold' => ['name' => 'Bienenstock', 'rarity' => 1, 'c1' => 'f5c518', 'c2' => 'fff1b0'],
    'bn_galaxie' => ['name' => 'Milchstraße', 'rarity' => 3, 'c1' => '7a4cff', 'c2' => 'ff6fd0'],
    'bn_flagge' => ['name' => 'Zielflagge', 'rarity' => 1, 'c1' => 'e5482f', 'c2' => 'ffffff'],
    'bn_flagge_gold' => ['name' => 'Siegerflagge', 'rarity' => 2, 'c1' => 'd4a92a', 'c2' => 'ffffff'],
    'bn_gewitter' => ['name' => 'Superzelle', 'rarity' => 2, 'c1' => '3d4c8a', 'c2' => 'bfe3ff'],
    'bn_retro' => ['name' => 'Klassiker', 'rarity' => 1, 'c1' => 'f08a24', 'c2' => 'f5c518'],
    'bn_retro_blau' => ['name' => 'Golfstrom', 'rarity' => 1, 'c1' => '1f4fa8', 'c2' => '8fd3ff'],
    'bn_carbon' => ['name' => 'Carbon Glanz', 'rarity' => 1, 'c1' => 'ff6a1f', 'c2' => 'ff6a1f'],
    'bn_carbon_blau' => ['name' => 'Carbon Eis', 'rarity' => 1, 'c1' => '3fb4ff', 'c2' => '3fb4ff'],
    'bn_lava' => ['name' => 'Vulkanherz', 'rarity' => 3, 'c1' => 'ff4a12', 'c2' => 'ffd23f'],
    'bn_matrix' => ['name' => 'Datenregen', 'rarity' => 2, 'c1' => '3dff7a', 'c2' => '3dff7a'],
    'bn_konfetti' => ['name' => 'Siegesfeier', 'rarity' => 2, 'c1' => 'a35bff', 'c2' => 'a35bff'],
    'bn_pfeile' => ['name' => 'Überholspur', 'rarity' => 0, 'c1' => 'ff6a1f', 'c2' => 'ff6a1f'],
    'bn_pfeile_gruen' => ['name' => 'Grüne Welle', 'rarity' => 0, 'c1' => '2fbf71', 'c2' => '2fbf71'],
    'bn_regenbogen' => ['name' => 'Prisma', 'rarity' => 3, 'c1' => 'ffffff', 'c2' => 'ffffff'],
    'bn_ozean' => ['name' => 'Küstenwelle', 'rarity' => 1, 'c1' => '0d5a8a', 'c2' => '1fd1c1'],
];

// Einfache Bannerfarben (jeder hat sie), wie Game.BANNERS
const GAME_BANNER_COLORS = ['f5c518', 'e5482f', '2fbf71', '3d8bfd', 'a35bff', 'ff6fae', '1fd1c1', 'f08a24'];
const GAME_BANNER_STYLES = ['Streifen', 'Carbon', 'Kurven', 'Karo'];

// Titel wie Game.TITLES
const GAME_TITLES = [
    'neuling' => 'Neuling', 'kurvenkratzer' => 'Kurvenkratzer', 'boxenprofi' => 'Boxenprofi', 'drifter' => 'Drift-König',
    'champion' => 'Champion von Velaria', 'kometenjaeger' => 'Kometenjäger', 'fieberroute' => 'Fieberroute gefahren', 'komet' => 'Der neue Komet',
    'turnier_0' => 'Bronze-Turniersieger', 'turnier_1' => 'Silber-Turniersieger', 'turnier_2' => 'Gold-Turniersieger', 'turnier_3' => 'Platin-Turniersieger',
    'turnier_4' => 'Diamant-Turniersieger', 'turnier_5' => 'Champion-Turniersieger', 'turnier_6' => 'Fieber-Legende',
    'testturnier_sieger' => 'Testturnier-Sieger',
];
