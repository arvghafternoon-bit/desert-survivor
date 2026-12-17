class_name Balance
extends RefCounted
## All gameplay tuning numbers for Desert Survivor in one place.
## Phase 2 target: an exciting, survivable first 3 minutes.

# Player
const PLAYER_MAX_HP := 100.0
const PLAYER_SPEED := 305.0
const PLAYER_RADIUS := 26.0
const PLAYER_INVULN_TIME := 0.65
const PLAYER_CONTACT_COOLDOWN := 0.65

# Auto weapon
const WEAPON_DAMAGE := 15.0
const WEAPON_FIRE_INTERVAL := 0.40
const WEAPON_RANGE := 560.0
const PROJECTILE_SPEED := 760.0
const PROJECTILE_RADIUS := 9.0
const PROJECTILE_LIFE := 0.95
const PROJECTILE_COUNT := 1
const PROJECTILE_PIERCE := 0
const PROJECTILE_SPREAD := 0.11

# Enemy (desert scorpion)
const ENEMY_BASE_HP := 24.0
const ENEMY_HP_PER_MINUTE := 12.0
const ENEMY_BASE_SPEED := 88.0
const ENEMY_SPEED_PER_MINUTE := 11.0
const ENEMY_MAX_SPEED := 168.0
const ENEMY_RADIUS := 27.0
const ENEMY_CONTACT_DAMAGE := 11.0
const ENEMY_SEPARATION_RADIUS := 58.0
const ENEMY_SEPARATION_FORCE := 130.0
const ENEMY_MAX_ALIVE := 140

# Spawning: interval shrinks and batches grow over the first minutes.
const SPAWN_START_INTERVAL := 1.25
const SPAWN_MIN_INTERVAL := 0.68
const SPAWN_INTERVAL_RAMP_SECONDS := 170.0
const SPAWN_BATCH_START := 1
const SPAWN_BATCH_MAX := 3
const SPAWN_BATCH_RAMP_SECONDS := 300.0
const SPAWN_MARGIN := 90.0

# Experience
const XP_BASE_NEED := 5
const XP_NEED_PER_LEVEL := 4
const GEM_VALUE := 1
const GEM_RADIUS := 11.0
const MAGNET_RADIUS := 118.0
const PICKUP_RADIUS := 38.0
const GEM_FLY_SPEED := 620.0

# Camera / view
const TARGET_VISIBLE_HEIGHT := 760.0
const CAMERA_MIN_ZOOM := 0.72
const CAMERA_MAX_ZOOM := 1.65
const CAMERA_FOLLOW_SPEED := 7.5
