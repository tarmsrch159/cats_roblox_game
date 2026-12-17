--!strict

local Controllers = script:WaitForChild("Controllers")
local SoundController = require(Controllers:WaitForChild("SoundController"))
local PetRenderController = require(Controllers:WaitForChild("PetRenderController"))
local HatchAnimationController = require(Controllers:WaitForChild("HatchAnimationController"))
local HUDController = require(Controllers:WaitForChild("HUDController"))

SoundController.Init()
PetRenderController.Init()
HatchAnimationController.Init()
HUDController.Init()

print("[Client] All Cat Simulator controllers initialized!")
