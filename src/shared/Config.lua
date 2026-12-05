local Config={}
Config.StartingCash=0
Config.StartingWalkSpeed=16
Config.WalkSpeedPerUpgrade=2
Config.SpeedUpgradeBaseCost=50
Config.SpeedUpgradeCostMultiplier=1.6
Config.SlotsPerFloor=8
Config.MaxFloors=4
Config.FloorCosts={[1]=0,[2]=100_000_000,[3]=100_000_000_000,[4]=100_000_000_000_000}
Config.MeteorStartingMultiplier=1
Config.MeteorMultiplierPerUpgrade=.1
Config.MeteorUpgradeBaseCost=100
Config.MeteorUpgradeCostMultiplier=1.5
-- Enter the Developer Product ID for the product priced at 39 Robux.
Config.StealMeteorProductId=0
Config.StealMeteorPriceRobux=39
Config.IncomeTickSeconds=1
return Config
