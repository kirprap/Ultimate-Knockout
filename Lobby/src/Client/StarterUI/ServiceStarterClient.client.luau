-- Client starter script 
local Knit = require(game:GetService("ReplicatedStorage").Packages.Knit)

task.wait(0.1)--wait for all controllers to load
Knit.Start():catch(warn):await()
print("Knit started on client!")