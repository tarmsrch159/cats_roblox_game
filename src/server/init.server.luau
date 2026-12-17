--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local Services = script:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local InventoryService = require(Services:WaitForChild("InventoryService"))
local FusionService = require(Services:WaitForChild("FusionService"))
local UpgradeService = require(Services:WaitForChild("UpgradeService"))
local FarmingService = require(Services:WaitForChild("FarmingService"))
local EggService = require(Services:WaitForChild("EggService"))
local MonetizationService = require(Services:WaitForChild("MonetizationService"))

Remotes.Init()
DataService.Init()
InventoryService.Init()
FusionService.Init()
UpgradeService.Init()
FarmingService.Init()
EggService.Init()
MonetizationService.Init()

print("[Server] All Cat Simulator services initialized!")
