local Knit = require(game:GetService("ReplicatedStorage").Packages.Knit)

task.wait(0.1) -- Small delay to ensure all services are registered before starting Knit

Knit.AddServices(game:GetService("ServerScriptService").Server.Services)
Knit.Start():andThen(function()
    print("services started!")
end)