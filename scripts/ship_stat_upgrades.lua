local TIER_BONUSES = {
  [1]  = { shipSpeed = 0.0,   fuelEfficiency = 0.000, maxFuel = 0 },
  [2]  = { shipSpeed = 0.0,   fuelEfficiency = 0.000, maxFuel = 0 },
  [3]  = { shipSpeed = 0.0,   fuelEfficiency = 0.000, maxFuel = 0 },
  [4]  = { shipSpeed = 2.25,  fuelEfficiency = 0.150, maxFuel = 250 },
  [5]  = { shipSpeed = 2.625, fuelEfficiency = 0.175, maxFuel = 500 },
  [6]  = { shipSpeed = 3.00,  fuelEfficiency = 0.200, maxFuel = 800 },
  [7]  = { shipSpeed = 3.375, fuelEfficiency = 0.225, maxFuel = 1100 },
  [8]  = { shipSpeed = 3.75,  fuelEfficiency = 0.250, maxFuel = 1500 },
  [9]  = { shipSpeed = 4.125, fuelEfficiency = 0.275, maxFuel = 2000 },
  [10] = { shipSpeed = 4.50,  fuelEfficiency = 0.300, maxFuel = 2500 }
}

local MAX_EFFICIENCY_CAP = 0.90
local CHECK_INTERVAL = 1.0

function init()
  self.timer = 0
  local ok, fuConfig = pcall(root.assetJson, "/frackinuniverse.config")
  self.hasFU = ok and fuConfig ~= nil
  sb.logInfo("[UniversalShipTiers] Script initialized (hasFU = %s)", tostring(self.hasFU))
end

function update(dt)
  self.timer = self.timer + dt
  if self.timer < CHECK_INTERVAL then return end
  self.timer = 0

  local upgrades = player.shipUpgrades()
  if not upgrades then return end

  local level = upgrades.shipLevel or 1
  local target = getBonusForTier(level)

  if self.hasFU then
    status.setPersistentEffects("universalShipTierBonuses", {
      { stat = "shipSpeed", amount = target.shipSpeed },
      { stat = "fuelEfficiency", amount = target.fuelEfficiency },
      { stat = "maxFuel", amount = target.maxFuel }
    })
  else
    applyDeltaUpgrades(upgrades, target, level)
  end
end

function getBonusForTier(level)
  if TIER_BONUSES[level] then
    return TIER_BONUSES[level]
  elseif level > 10 then
    local extra = level - 10
    local base = TIER_BONUSES[10]
    return {
      shipSpeed = base.shipSpeed + (extra * 4.0),
      fuelEfficiency = math.min(0.60, base.fuelEfficiency + (extra * 0.04)),
      maxFuel = base.maxFuel + (extra * 800)
    }
  end
  return TIER_BONUSES[1]
end

function applyDeltaUpgrades(upgrades, target, level)
  local curSpeed = upgrades.shipSpeed or 15.0
  local curEff = upgrades.fuelEfficiency or 0.0
  local curFuel = upgrades.maxFuel or 1000

  local applied = player.getProperty("univShip_applied") or { shipSpeed = 0, fuelEfficiency = 0, maxFuel = 0 }
  local lastTotals = player.getProperty("univShip_lastTotals")

  if lastTotals then
    if curSpeed < (lastTotals.shipSpeed - 0.01)
      or curEff < (lastTotals.fuelEfficiency - 0.001)
      or curFuel < (lastTotals.maxFuel - 1) then
      applied = { shipSpeed = 0, fuelEfficiency = 0, maxFuel = 0 }
    end
  end

  local deltaSpeed = target.shipSpeed - applied.shipSpeed
  local deltaEff = target.fuelEfficiency - applied.fuelEfficiency
  local deltaFuel = target.maxFuel - applied.maxFuel

  if math.abs(deltaSpeed) > 0.001 or math.abs(deltaEff) > 0.0001 or math.abs(deltaFuel) > 0.5 then
    local newSpeed = math.max(1.0, curSpeed + deltaSpeed)
    local newEff = math.max(0.0, math.min(MAX_EFFICIENCY_CAP, curEff + deltaEff))
    local newFuel = math.max(100, math.floor(curFuel + deltaFuel))

    player.upgradeShip({
      shipSpeed = newSpeed,
      fuelEfficiency = newEff,
      maxFuel = newFuel
    })

    player.setProperty("univShip_applied", target)
    player.setProperty("univShip_lastTotals", {
      shipSpeed = newSpeed,
      fuelEfficiency = newEff,
      maxFuel = newFuel
    })

    sb.logInfo("[UniversalShipTiers] Applied Tier %d stats -> speed: %.2f, eff: %.2f, maxFuel: %d",
      level, newSpeed, newEff, newFuel)
  else
    player.setProperty("univShip_lastTotals", {
      shipSpeed = curSpeed,
      fuelEfficiency = curEff,
      maxFuel = curFuel
    })
  end
end